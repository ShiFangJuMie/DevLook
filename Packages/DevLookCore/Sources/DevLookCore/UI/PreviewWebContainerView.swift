import AppKit
import WebKit

@MainActor
private final class WeakScriptMessageProxy: NSObject, WKScriptMessageHandler {
    weak var target: PreviewWebContainerView?

    init(target: PreviewWebContainerView) {
        self.target = target
        super.init()
    }

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        target?.handleScriptMessage(message)
    }
}

/// Shared AppKit + WebKit container view used by both QuickLook `.appex` controllers
/// and the Host App's interactive Preview Playground.
@MainActor
public final class PreviewWebContainerView: NSView, WKNavigationDelegate {
    private static let copyHandlerName = "devlookCopy"

    private let webView: WKWebView
    private let contentController: WKUserContentController
    private var currentRawSourceText: String = ""
    private var allowCopyAll: Bool = true
    private var pendingLoadContinuation: CheckedContinuation<Void, Never>?
    private var loadTimeoutTask: Task<Void, Never>?
    private var isTornDown: Bool = false

    public override init(frame frameRect: NSRect) {
        let contentController = WKUserContentController()
        let config = WKWebViewConfiguration()
        config.userContentController = contentController
        config.websiteDataStore = .nonPersistent()
        config.suppressesIncrementalRendering = false

        let wv = WKWebView(frame: frameRect, configuration: config)
        wv.translatesAutoresizingMaskIntoConstraints = false
        wv.underPageBackgroundColor = .windowBackgroundColor
        self.webView = wv
        self.contentController = contentController

        super.init(frame: frameRect)

        let proxy = WeakScriptMessageProxy(target: self)
        contentController.add(proxy, name: Self.copyHandlerName)
        wv.navigationDelegate = self

        addSubview(wv)
        NSLayoutConstraint.activate([
            wv.leadingAnchor.constraint(equalTo: leadingAnchor),
            wv.trailingAnchor.constraint(equalTo: trailingAnchor),
            wv.topAnchor.constraint(equalTo: topAnchor),
            wv.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Releases WebKit message handlers, cancels pending load waits, and clears transient memory.
    public func teardown() {
        guard !isTornDown else { return }
        isTornDown = true
        loadTimeoutTask?.cancel()
        loadTimeoutTask = nil
        resumePendingContinuationIfNeeded()
        currentRawSourceText = ""
        webView.stopLoading()
        webView.navigationDelegate = nil
        contentController.removeScriptMessageHandler(forName: Self.copyHandlerName)
    }

    /// Loads a `PreviewPayload` and suspends until WebKit finishes rendering the offline HTML
    /// (with a short safety timeout so QuickLook never stalls).
    public func load(payload: PreviewPayload) async {
        guard !isTornDown else { return }
        loadTimeoutTask?.cancel()
        resumePendingContinuationIfNeeded()
        allowCopyAll = !payload.metadata.isTruncated
        currentRawSourceText = allowCopyAll ? payload.rawSourceText : ""

        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            self.pendingLoadContinuation = continuation
            self.webView.stopLoading()
            self.webView.loadHTMLString(payload.html, baseURL: URL(string: "about:blank"))

            // Safety timeout (1.5s) in case WebKit cancels navigation during rapid Finder scrubbing
            self.loadTimeoutTask = Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                guard !Task.isCancelled else { return }
                self?.resumePendingContinuationIfNeeded()
            }
        }
    }

    public func loadHTMLDirectly(_ html: String, rawSourceText: String = "", allowCopyAll: Bool = true) {
        guard !isTornDown else { return }
        loadTimeoutTask?.cancel()
        resumePendingContinuationIfNeeded()
        self.allowCopyAll = allowCopyAll
        currentRawSourceText = allowCopyAll ? rawSourceText : ""
        webView.stopLoading()
        webView.loadHTMLString(html, baseURL: URL(string: "about:blank"))
    }

    /// Evaluates JavaScript in the underlying `WKWebView` (used by automated rendering tests).
    public func evaluateJavaScriptString(_ script: String) async throws -> String {
        let result = try await webView.evaluateJavaScript(script)
        if let str = result as? String {
            return str
        }
        return result.map { "\($0)" } ?? ""
    }

    private func resumePendingContinuationIfNeeded() {
        loadTimeoutTask?.cancel()
        loadTimeoutTask = nil
        if let cont = pendingLoadContinuation {
            pendingLoadContinuation = nil
            cont.resume()
        }
    }

    fileprivate func handleScriptMessage(_ message: WKScriptMessage) {
        guard message.name == Self.copyHandlerName else { return }
        let textToCopy: String
        if let dict = message.body as? [String: Any],
           let selected = dict["selection"] as? String,
           !selected.isEmpty
        {
            textToCopy = selected
        } else if allowCopyAll {
            textToCopy = currentRawSourceText
        } else {
            return
        }
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(textToCopy, forType: .string)
    }

    // MARK: - WKNavigationDelegate

    public func webView(
        _ webView: WKWebView,
        didFinish navigation: WKNavigation!
    ) {
        resumePendingContinuationIfNeeded()
    }

    public func webView(
        _ webView: WKWebView,
        didFail navigation: WKNavigation!,
        withError error: any Error
    ) {
        resumePendingContinuationIfNeeded()
    }

    public func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: any Error
    ) {
        resumePendingContinuationIfNeeded()
    }

    public func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void
    ) {
        let scheme = navigationAction.request.url?.scheme?.lowercased() ?? ""

        // User clicked a link inside rendered Markdown
        if navigationAction.navigationType == .linkActivated,
           let url = navigationAction.request.url
        {
            if scheme == "https" || scheme == "http" || scheme == "mailto" {
                NSWorkspace.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            // Allow in-document `#heading` anchor jumps on about:blank / applewebdata
            if scheme == "about" || scheme == "applewebdata" {
                decisionHandler(.allow)
                return
            }
            decisionHandler(.cancel)
            return
        }

        // Allow local programmatic HTML loads (`about:blank`, `applewebdata://`, `data:`);
        // block all external network document navigations (`http`, `https`, etc.).
        if scheme == "about" || scheme == "applewebdata" || scheme == "data" || scheme.isEmpty {
            decisionHandler(.allow)
            return
        }

        decisionHandler(.cancel)
    }
}
