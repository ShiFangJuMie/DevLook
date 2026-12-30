import DevLookCore
import SwiftUI

struct PreviewWebViewRepresentable: NSViewRepresentable {
    let payload: PreviewPayload

    func makeNSView(context: Context) -> PreviewWebContainerView {
        let view = PreviewWebContainerView(frame: .zero)
        view.loadHTMLDirectly(payload.html, rawSourceText: payload.rawSourceText)
        context.coordinator.lastHTML = payload.html
        return view
    }

    func updateNSView(_ nsView: PreviewWebContainerView, context: Context) {
        guard context.coordinator.lastHTML != payload.html else { return }
        context.coordinator.lastHTML = payload.html
        nsView.loadHTMLDirectly(payload.html, rawSourceText: payload.rawSourceText)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator {
        var lastHTML: String = ""
    }
}
