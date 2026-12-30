import DevLookCore
import SwiftUI

struct MainWindowView: View {
    @Bindable var viewModel: AppViewModel

    var body: some View {
        NavigationSplitView {
            List(NavigationSection.allCases, selection: $viewModel.selectedSection) { section in
                Label(localizedSectionTitle(section), systemImage: section.systemImage)
                    .tag(section)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 180, ideal: 205, max: 240)
            .safeAreaInset(edge: .bottom) {
                VStack(alignment: .leading, spacing: 6) {
                    Divider()
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.shield")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                        Text(String(localized: "sidebar.dual_ext_hint"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                }
            }
        } detail: {
            Group {
                switch viewModel.selectedSection {
                case .appearance:
                    AppearanceView(viewModel: viewModel)
                case .rules:
                    RulesView(viewModel: viewModel)
                case .playground:
                    PlaygroundView(viewModel: viewModel)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationTitle(localizedSectionTitle(viewModel.selectedSection))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    viewModel.openSystemQuickLookExtensionSettings()
                } label: {
                    Label(
                        String(localized: "toolbar.open_ql_settings"),
                        systemImage: "gearshape.arrow.triangle.2.circlepath"
                    )
                }
                .help(String(localized: "toolbar.open_ql_settings.help"))
            }
        }
    }

    private func localizedSectionTitle(_ section: NavigationSection) -> String {
        switch section {
        case .appearance:
            return String(localized: "nav.appearance")
        case .rules:
            return String(localized: "nav.rules")
        case .playground:
            return String(localized: "nav.playground")
        }
    }
}
