import AppKit
import DevLookCore
import SwiftUI

struct RulesView: View {
    @Bindable var viewModel: AppViewModel

    @State private var newWrapperSuffix: String = ""
    @State private var newIgnoredSuffix: String = ""
    @State private var newRulePattern: String = ""
    @State private var newRuleLanguageID: String = "yaml"
    @State private var copiedResetCommand: Bool = false

    private var allKnownWrappers: [String] {
        var list = DevLookSettings.defaultWrapperExtensions
        for item in viewModel.settings.enabledWrapperExtensions where !list.contains(item) {
            list.append(item)
        }
        return list
    }

    private let chipColumns = [
        GridItem(.adaptive(minimum: 88, maximum: 130), spacing: 8),
    ]

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Text(String(localized: "rules.dual_ext.description"))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 10) {
                        Button {
                            viewModel.openSystemQuickLookExtensionSettings()
                        } label: {
                            Label(
                                String(localized: "rules.open_system_extensions"),
                                systemImage: "arrow.up.forward.app"
                            )
                        }
                        .buttonStyle(.borderedProminent)

                        Button {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString("qlmanage -r", forType: .string)
                            copiedResetCommand = true
                            Task { @MainActor in
                                try? await Task.sleep(nanoseconds: 1_600_000_000)
                                copiedResetCommand = false
                            }
                        } label: {
                            Label(
                                copiedResetCommand
                                    ? String(localized: "rules.copied_qlmanage")
                                    : String(localized: "rules.copy_qlmanage"),
                                systemImage: copiedResetCommand ? "checkmark" : "terminal"
                            )
                        }
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text(String(localized: "rules.section.extensions"))
            }

            Section {
                Toggle(
                    String(localized: "rules.wrapper.toggle"),
                    isOn: $viewModel.settings.stripWrapperExtensions
                )

                if viewModel.settings.stripWrapperExtensions {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(String(localized: "rules.wrapper.examples"))
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        LazyVGrid(columns: chipColumns, alignment: .leading, spacing: 8) {
                            ForEach(allKnownWrappers, id: \.self) { ext in
                                let isEnabled = viewModel.settings.enabledWrapperExtensions.contains(ext)
                                Button {
                                    viewModel.toggleWrapperExtension(ext)
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: isEnabled ? "checkmark.circle.fill" : "circle")
                                            .font(.caption)
                                            .foregroundStyle(isEnabled ? Color.accentColor : Color.secondary)
                                        Text(".\(ext)")
                                            .font(.system(.caption, design: .monospaced))
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(
                                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                                            .fill(isEnabled ? Color.accentColor.opacity(0.12) : Color.primary.opacity(0.04))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                                            .strokeBorder(isEnabled ? Color.accentColor.opacity(0.45) : Color.primary.opacity(0.10), lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        HStack(spacing: 8) {
                            TextField(
                                String(localized: "rules.wrapper.add_placeholder"),
                                text: $newWrapperSuffix
                            )
                            .textFieldStyle(.roundedBorder)
                            .frame(maxWidth: 240)
                            .onSubmit(submitNewWrapper)

                            Button(String(localized: "rules.add_button"), action: submitNewWrapper)
                                .disabled(newWrapperSuffix.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                            Spacer()

                            Button(String(localized: "rules.wrapper.reset_defaults")) {
                                viewModel.resetWrapperExtensionsToDefault()
                            }
                            .controlSize(.small)
                        }
                    }
                    .padding(.vertical, 4)
                }
            } header: {
                Text(String(localized: "rules.section.wrapper_stripping"))
            }

            Section {
                HStack(spacing: 8) {
                    TextField(
                        String(localized: "rules.custom.pattern_placeholder"),
                        text: $newRulePattern
                    )
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(submitCustomRule)

                    Picker(String(localized: "rules.custom.language_picker"), selection: $newRuleLanguageID) {
                        ForEach(LanguageCatalog.selectableLanguages) { lang in
                            Text(lang.displayName).tag(lang.id)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 155)

                    Button(String(localized: "rules.add_button"), action: submitCustomRule)
                        .disabled(newRulePattern.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                if viewModel.settings.customRules.isEmpty {
                    Text(String(localized: "rules.custom.empty_hint"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 4)
                } else {
                    ForEach($viewModel.settings.customRules) { $rule in
                        HStack(spacing: 10) {
                            Toggle("", isOn: $rule.isEnabled)
                                .labelsHidden()

                            Text(rule.pattern)
                                .font(.system(.body, design: .monospaced))

                            Image(systemName: "arrow.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Text(LanguageCatalog.language(forID: rule.languageID)?.displayName ?? rule.languageID)
                                .foregroundStyle(.secondary)

                            Spacer()

                            Button(role: .destructive) {
                                viewModel.removeCustomRule(id: rule.id)
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                }
            } header: {
                Text(String(localized: "rules.section.custom_mappings"))
            }

            Section {
                HStack(spacing: 8) {
                    TextField(
                        String(localized: "rules.ignored.placeholder"),
                        text: $newIgnoredSuffix
                    )
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 280)
                    .onSubmit(submitIgnoredSuffix)

                    Button(String(localized: "rules.add_button"), action: submitIgnoredSuffix)
                        .disabled(newIgnoredSuffix.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                if viewModel.settings.ignoredExtensions.isEmpty {
                    Text(String(localized: "rules.ignored.empty_hint"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 2)
                } else {
                    LazyVGrid(columns: chipColumns, alignment: .leading, spacing: 8) {
                        ForEach(viewModel.settings.ignoredExtensions, id: \.self) { ext in
                            HStack(spacing: 6) {
                                Text(".\(ext)")
                                    .font(.system(.caption, design: .monospaced))
                                    .lineLimit(1)
                                Spacer(minLength: 2)
                                Button {
                                    viewModel.removeIgnoredExtension(ext)
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(Color.primary.opacity(0.05))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
                            )
                        }
                    }
                }
            } header: {
                Text(String(localized: "rules.section.ignored_extensions"))
            } footer: {
                Text(String(localized: "rules.system_limits.footer"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private func submitNewWrapper() {
        if viewModel.addWrapperExtension(newWrapperSuffix) {
            newWrapperSuffix = ""
        }
    }

    private func submitIgnoredSuffix() {
        if viewModel.addIgnoredExtension(newIgnoredSuffix) {
            newIgnoredSuffix = ""
        }
    }

    private func submitCustomRule() {
        if viewModel.addCustomRule(pattern: newRulePattern, languageID: newRuleLanguageID) {
            newRulePattern = ""
        }
    }
}
