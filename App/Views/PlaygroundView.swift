import DevLookCore
import SwiftUI
import UniformTypeIdentifiers

struct PlaygroundView: View {
    @Bindable var viewModel: AppViewModel

    @State private var isDropTargeted: Bool = false
    @State private var isShowingFileImporter: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            // Top sample & file selector bar
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(SamplePreset.allPresets) { preset in
                        let isSelected = (viewModel.droppedFileURL == nil && viewModel.selectedPresetID == preset.id)
                        Button {
                            viewModel.selectPreset(preset)
                        } label: {
                            Text(preset.filename)
                                .font(.system(size: 12, weight: isSelected ? .semibold : .regular, design: .monospaced))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    Capsule()
                                        .fill(isSelected ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.05))
                                )
                                .overlay(
                                    Capsule()
                                        .strokeBorder(isSelected ? Color.accentColor : Color.primary.opacity(0.10), lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }

                    Divider()
                        .frame(height: 18)

                    Button {
                        isShowingFileImporter = true
                    } label: {
                        Label(String(localized: "playground.choose_file"), systemImage: "folder")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .controlSize(.small)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
            }
            .background(.bar)

            Divider()

            // Main preview surface (supports Finder drag-and-drop)
            ZStack {
                if let payload = viewModel.activePreviewPayload {
                    PreviewWebViewRepresentable(payload: payload)
                } else if let diagnosticError = viewModel.playgroundDiagnosticError {
                    VStack(spacing: 10) {
                        Image(systemName: "doc.badge.gearshape")
                            .font(.system(size: 32))
                            .foregroundStyle(.secondary)
                        Text(String(localized: "playground.binary_or_skipped.title"))
                            .font(.headline)
                        Text(diagnosticError)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 420)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding()
                }

                if isDropTargeted {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.accentColor, style: StrokeStyle(lineWidth: 2, dash: [7, 5]))
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color.accentColor.opacity(0.08))
                        )
                        .overlay {
                            Label(String(localized: "playground.drop_overlay"), systemImage: "arrow.down.doc")
                                .font(.headline)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(.regularMaterial, in: Capsule())
                        }
                        .padding(12)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
                guard let first = providers.first else { return false }
                _ = first.loadObject(ofClass: URL.self) { url, _ in
                    guard let url else { return }
                    Task { @MainActor in
                        viewModel.inspectExternalFile(url: url)
                    }
                }
                return true
            }

            Divider()

            // Quiet single-line diagnostic footer (replaces clunky "Inquiry File" dialog)
            diagnosticFooter
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(.bar)
        }
        .fileImporter(
            isPresented: $isShowingFileImporter,
            allowedContentTypes: [.item],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let first = urls.first {
                viewModel.inspectExternalFile(url: first)
            }
        }
    }

    @ViewBuilder
    private var diagnosticFooter: some View {
        HStack(spacing: 10) {
            if let meta = viewModel.activePreviewPayload?.metadata {
                Label(meta.filename, systemImage: "doc.text")
                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                    .lineLimit(1)

                Text("·").foregroundStyle(.tertiary)

                if meta.strippedWrappers.isEmpty {
                    Text(meta.languageDisplayName)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                } else {
                    Text("\(meta.languageDisplayName) (\(meta.effectiveFilename))")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                }

                Text("·").foregroundStyle(.tertiary)

                Text("UTI: \(meta.detectedUTI)")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Spacer()

                Text("\(PreviewMetadata.formatByteSize(meta.totalFileSize)) · \(meta.encodingName)")
                    .font(.system(size: 11))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            } else if let dropped = viewModel.droppedFileURL {
                Label(dropped.lastPathComponent, systemImage: "doc")
                    .font(.system(size: 11.5, design: .monospaced))
                Spacer()
                Text(String(localized: "playground.footer_drop_hint"))
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
            } else {
                Text(String(localized: "playground.footer_drop_hint"))
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                Spacer()
            }
        }
    }
}
