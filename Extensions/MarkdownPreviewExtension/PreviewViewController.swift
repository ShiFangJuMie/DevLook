import Cocoa
import DevLookCore
import OSLog
import Quartz

@MainActor
final class PreviewViewController: NSViewController, QLPreviewingController {
    private static let logger = Logger(subsystem: "com.devlook.app", category: "MarkdownPreview")
    private var previewContainer: PreviewWebContainerView?

    override func loadView() {
        let container = PreviewWebContainerView(frame: NSRect(x: 0, y: 0, width: 840, height: 600))
        self.previewContainer = container
        self.view = container
        self.preferredContentSize = NSSize(width: 840, height: 600)
    }

    func preparePreviewOfFile(at url: URL) async throws {
        let settings = SettingsStore.shared.load()
        let locale = PreviewLocale.current()

        let payload = try await Task.detached(priority: .userInitiated) {
            try PreviewDocumentBuilder.buildPreview(
                for: url,
                forceMarkdownMode: true,
                settings: settings,
                locale: locale
            )
        }.value

        if previewContainer == nil {
            loadView()
        }
        await previewContainer?.load(payload: payload)
        Self.logger.notice("Rendered Markdown preview for \(url.lastPathComponent, privacy: .public)")
    }
}
