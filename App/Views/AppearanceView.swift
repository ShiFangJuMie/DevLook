import DevLookCore
import SwiftUI

struct AppearanceView: View {
    @Bindable var viewModel: AppViewModel

    private let themeColumns = [
        GridItem(.adaptive(minimum: 150, maximum: 220), spacing: 10),
    ]

    var body: some View {
        Form {
            Section {
                LazyVGrid(columns: themeColumns, spacing: 10) {
                    ForEach(DevLookTheme.allCases) { theme in
                        ThemeSwatchButton(
                            theme: theme,
                            title: themeDisplayName(theme),
                            isSelected: viewModel.settings.theme == theme
                        ) {
                            viewModel.settings.theme = theme
                        }
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text(String(localized: "appearance.section.theme"))
            }

            Section {
                Picker(String(localized: "appearance.font_family"), selection: $viewModel.settings.fontFamily) {
                    ForEach(DevLookFontFamily.allCases) { font in
                        Text(font.displayName).tag(font)
                    }
                }

                LabeledContent(String(localized: "appearance.font_size")) {
                    HStack(spacing: 10) {
                        Slider(
                            value: Binding(
                                get: { Double(viewModel.settings.fontSize) },
                                set: { viewModel.settings.fontSize = Int($0.rounded()) }
                            ),
                            in: 11...20,
                            step: 1
                        )
                        .frame(width: 160)

                        Text("\(viewModel.settings.fontSize) pt")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .frame(width: 44, alignment: .trailing)
                    }
                }

                Toggle(String(localized: "appearance.line_numbers"), isOn: $viewModel.settings.showLineNumbers)
                Toggle(String(localized: "appearance.word_wrap"), isOn: $viewModel.settings.wordWrap)

                Picker(String(localized: "appearance.tab_width"), selection: $viewModel.settings.tabWidth) {
                    ForEach(DevLookSettings.supportedTabWidths, id: \.self) { width in
                        Text("\(width)").tag(width)
                    }
                }
                .pickerStyle(.segmented)
            } header: {
                Text(String(localized: "appearance.section.typography"))
            }

            Section {
                Picker(String(localized: "appearance.markdown_default"), selection: $viewModel.settings.markdownDefaultMode) {
                    Text(String(localized: "appearance.markdown_mode.rendered")).tag(MarkdownDefaultMode.rendered)
                    Text(String(localized: "appearance.markdown_mode.source")).tag(MarkdownDefaultMode.source)
                }
                .pickerStyle(.segmented)

                Picker(String(localized: "appearance.truncation_limit"), selection: $viewModel.settings.truncationLimitKB) {
                    Text("256 KB").tag(256)
                    Text(String(localized: "appearance.truncation.512kb_default")).tag(512)
                    Text("1 MB").tag(1024)
                    Text("2 MB").tag(2048)
                }
            } header: {
                Text(String(localized: "appearance.section.markdown_and_limits"))
            } footer: {
                Text(String(localized: "appearance.truncation.footer"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private func themeDisplayName(_ theme: DevLookTheme) -> String {
        switch theme {
        case .system:
            return String(localized: "theme.system")
        case .githubLight:
            return "GitHub Light"
        case .githubDark:
            return "GitHub Dark"
        case .nord:
            return "Nord"
        case .dracula:
            return "Dracula"
        case .solarizedLight:
            return "Solarized Light"
        }
    }
}

private struct ThemeSwatchButton: View {
    let theme: DevLookTheme
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                swatchPreview
                    .frame(height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
                    )

                HStack(spacing: 6) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
                        .font(.system(size: 13))
                    Text(title)
                        .font(.system(size: 12.5, weight: isSelected ? .semibold : .regular))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                }
            }
            .padding(9)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? Color.accentColor.opacity(0.10) : Color.primary.opacity(0.03))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(isSelected ? Color.accentColor : Color.primary.opacity(0.08), lineWidth: isSelected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var swatchPreview: some View {
        if theme == .system {
            HStack(spacing: 0) {
                miniCodeBars(palette: .githubLight)
                miniCodeBars(palette: .githubDark)
            }
        } else {
            miniCodeBars(palette: palette(for: theme))
        }
    }

    private func miniCodeBars(palette: ThemePalette) -> some View {
        ZStack(alignment: .leading) {
            Color(hex: palette.background)
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 5) {
                    Capsule().fill(Color(hex: palette.keyword)).frame(width: 22, height: 4.5)
                    Capsule().fill(Color(hex: palette.function)).frame(width: 30, height: 4.5)
                }
                HStack(spacing: 5) {
                    Capsule().fill(Color(hex: palette.property)).frame(width: 18, height: 4.5)
                    Capsule().fill(Color(hex: palette.string)).frame(width: 36, height: 4.5)
                }
                Capsule().fill(Color(hex: palette.comment)).frame(width: 44, height: 4)
            }
            .padding(.horizontal, 10)
        }
    }

    private func palette(for theme: DevLookTheme) -> ThemePalette {
        switch theme {
        case .system, .githubLight: return .githubLight
        case .githubDark: return .githubDark
        case .nord: return .nord
        case .dracula: return .dracula
        case .solarizedLight: return .solarizedLight
        }
    }
}

private extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var rgb: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&rgb)
        let r = Double((rgb >> 16) & 0xFF) / 255.0
        let g = Double((rgb >> 8) & 0xFF) / 255.0
        let b = Double(rgb & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}
