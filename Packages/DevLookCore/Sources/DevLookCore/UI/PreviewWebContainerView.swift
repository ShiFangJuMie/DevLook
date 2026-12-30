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
    private var currentRawSourceText: String = ""
    private var pendingLoadContinuation: CheckedContinuation<Void, Never>?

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

    /// Loads a `PreviewPayload` and suspends until WebKit finishes rendering the offline HTML
    /// (with a short safety timeout so QuickLook never stalls).
    public func load(payload: PreviewPayload) async {
        resumePendingContinuationIfNeeded()
        currentRawSourceText = payload.rawSourceText

        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            self.pendingLoadContinuation = continuation
            self.webView.loadHTMLString(payload.html, baseURL: URL(string: "about:blank"))

            // Safety timeout (1.5s) in case WebKit cancels navigation during rapid Finder scrubbing
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                self?.resumePendingContinuationIfNeeded()
            }
        }
    }

    public func loadHTMLDirectly(_ html: String, rawSourceText: String = "") {
        resumePendingContinuationIfNeeded()
        currentRawSourceText = rawSourceText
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
        } else {
            textToCopy = currentRawSourceText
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
