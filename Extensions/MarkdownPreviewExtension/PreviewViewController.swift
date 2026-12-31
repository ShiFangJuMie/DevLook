import Cocoa
import DevLookCore
import OSLog
import Quartz

@MainActor
final class PreviewViewController: NSViewController, QLPreviewingController {
    private static let logger = Logger(subsystem: "com.devlook.app", category: "MarkdownPreview")
    private var previewContainer: PreviewWebContainerView?
    private var activeBuildTask: Task<PreviewPayload, Error>?

    override func loadView() {
        let container = PreviewWebContainerView(frame: NSRect(x: 0, y: 0, width: 840, height: 600))
        self.previewContainer = container
        self.view = container
        self.preferredContentSize = NSSize(width: 840, height: 600)
    }

    override func viewDidDisappear() {
        super.viewDidDisappear()
        activeBuildTask?.cancel()
        activeBuildTask = nil
    }

    func preparePreviewOfFile(at url: URL) async throws {
        activeBuildTask?.cancel()

        let settings = SettingsStore.shared.load()
        let locale = PreviewLocale.current()

        let buildTask = Task.detached(priority: .userInitiated) {
            try Task.checkCancellation()
            return try PreviewDocumentBuilder.buildPreview(
                for: url,
                forceMarkdownMode: true,
                settings: settings,
                locale: locale
            )
        }
        activeBuildTask = buildTask

        do {
            let payload = try await buildTask.value
            guard !Task.isCancelled, activeBuildTask == buildTask else { return }

            if previewContainer == nil {
                loadView()
            }
            await previewContainer?.load(payload: payload)
            Self.logger.notice("Rendered Markdown preview for \(url.lastPathComponent, privacy: .public)")
        } catch is CancellationError {
            return
        }
    }
}
