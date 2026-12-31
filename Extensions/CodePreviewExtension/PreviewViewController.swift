import AVFoundation
import AVKit
import Cocoa
import DevLookCore
import OSLog
import Quartz

@MainActor
final class PreviewViewController: NSViewController, QLPreviewingController {
    private static let logger = Logger(subsystem: "com.devlook.app", category: "CodePreview")

    private let rootContainer = NSView(frame: NSRect(x: 0, y: 0, width: 820, height: 560))
    private var webContainer: PreviewWebContainerView?
    private var videoPlayerView: AVPlayerView?
    private var activeBuildTask: Task<PreviewPayload, Error>?

    override func loadView() {
        self.view = rootContainer
        self.preferredContentSize = NSSize(width: 820, height: 560)
    }

    override func viewDidDisappear() {
        super.viewDidDisappear()
        activeBuildTask?.cancel()
        activeBuildTask = nil
        videoPlayerView?.player?.pause()
    }

    func preparePreviewOfFile(at url: URL) async throws {
        if !isViewLoaded {
            loadView()
        }

        // Cancel any previous in-flight preview build when rapidly scrubbing files in Finder
        activeBuildTask?.cancel()

        let settings = SettingsStore.shared.load()
        let locale = PreviewLocale.current()
        let ext = url.pathExtension.lowercased()

        let buildTask = Task.detached(priority: .userInitiated) {
            try Task.checkCancellation()
            return try PreviewDocumentBuilder.buildPreview(
                for: url,
                forceMarkdownMode: false,
                settings: settings,
                locale: locale
            )
        }
        activeBuildTask = buildTask

        do {
            let payload = try await buildTask.value
            guard !Task.isCancelled, activeBuildTask == buildTask else { return }

            teardownVideoPlayer()
            let web = ensureWebContainer()
            await web.load(payload: payload)
            Self.logger.notice("Rendered text preview for \(url.lastPathComponent, privacy: .public) as \(payload.metadata.languageID, privacy: .public)")
        } catch is CancellationError {
            return
        } catch SafeFileReadError.binaryFileDetected(let reason) {
            guard !Task.isCancelled, activeBuildTask == buildTask else { return }
            // Because we claim `public.mpeg-2-transport-stream` / `public.avchd-mpeg-2-transport-stream`
            // so TypeScript `.ts` / `.mts` source files get highlighted, gracefully play real MPEG-TS videos
            // inline with AVPlayerView instead of breaking native video Quick Look!
            if ext == "ts" || ext == "mts" || ext == "m2ts" {
                Self.logger.notice("Detected binary MPEG-TS video (\(reason, privacy: .public)) for \(url.lastPathComponent, privacy: .public); mounting AVPlayerView")
                mountVideoPlayer(for: url)
                return
            }
            throw SafeFileReadError.binaryFileDetected(reason: reason)
        }
    }

    private func ensureWebContainer() -> PreviewWebContainerView {
        if let existing = webContainer {
            existing.isHidden = false
            return existing
        }
        let wv = PreviewWebContainerView(frame: rootContainer.bounds)
        wv.translatesAutoresizingMaskIntoConstraints = false
        rootContainer.addSubview(wv)
        NSLayoutConstraint.activate([
            wv.leadingAnchor.constraint(equalTo: rootContainer.leadingAnchor),
            wv.trailingAnchor.constraint(equalTo: rootContainer.trailingAnchor),
            wv.topAnchor.constraint(equalTo: rootContainer.topAnchor),
            wv.bottomAnchor.constraint(equalTo: rootContainer.bottomAnchor),
        ])
        self.webContainer = wv
        return wv
    }

    private func mountVideoPlayer(for url: URL) {
        webContainer?.isHidden = true
        teardownVideoPlayer()

        let pv = AVPlayerView(frame: rootContainer.bounds)
        pv.translatesAutoresizingMaskIntoConstraints = false
        pv.controlsStyle = .floating
        pv.player = AVPlayer(url: url)
        rootContainer.addSubview(pv)
        NSLayoutConstraint.activate([
            pv.leadingAnchor.constraint(equalTo: rootContainer.leadingAnchor),
            pv.trailingAnchor.constraint(equalTo: rootContainer.trailingAnchor),
            pv.topAnchor.constraint(equalTo: rootContainer.topAnchor),
            pv.bottomAnchor.constraint(equalTo: rootContainer.bottomAnchor),
        ])
        self.videoPlayerView = pv
    }

    private func teardownVideoPlayer() {
        if let pv = videoPlayerView {
            pv.player?.pause()
            pv.player = nil
            pv.removeFromSuperview()
            videoPlayerView = nil
        }
    }
}
