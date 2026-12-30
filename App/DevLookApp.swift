import DevLookCore
import SwiftUI

@main
struct DevLookApp: App {
    @State private var viewModel = AppViewModel()

    var body: some Scene {
        WindowGroup("DevLook") {
            MainWindowView(viewModel: viewModel)
                .frame(minWidth: 740, idealWidth: 860, minHeight: 520, idealHeight: 620)
        }
        .defaultSize(width: 860, height: 620)

        Settings {
            MainWindowView(viewModel: viewModel)
                .frame(minWidth: 740, minHeight: 520)
        }
    }
}
