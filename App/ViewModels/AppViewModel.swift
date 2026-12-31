import AppKit
import DevLookCore
import Foundation
import Observation

public enum NavigationSection: String, CaseIterable, Identifiable {
    case appearance
    case rules
    case playground

    public var id: String { rawValue }

    public var titleKey: String {
        switch self {
        case .appearance: return "nav.appearance"
        case .rules: return "nav.rules"
        case .playground: return "nav.playground"
        }
    }

    public var systemImage: String {
        switch self {
        case .appearance: return "paintbrush"
        case .rules: return "slider.horizontal.3"
        case .playground: return "eye"
        }
    }
}

public struct SamplePreset: Identifiable, Equatable, Sendable {
    public let id: String
    public let filename: String
    public let content: String

    public static let allPresets: [SamplePreset] = [
        SamplePreset(
            id: "json-example",
            filename: "config.json.example",
            content: """
            {
              "appName": "DevLook",
              "environment": "development",
              "server": {
                "host": "127.0.0.1",
                "port": 8080,
                "tls": false
              },
              "features": ["wrapper-stripping", "tree-sitter", "dual-appex"]
            }
            """
        ),
        SamplePreset(
            id: "typescript-ts",
            filename: "server.ts",
            content: """
            export interface ServerOptions {
              host: string;
              port: number;
              tls?: boolean;
            }

            export function createEndpoint(opts: ServerOptions): string {
              const scheme = opts.tls ? "https" : "http";
              return `${scheme}://${opts.host}:${opts.port}`;
            }
            """
        ),
        SamplePreset(
            id: "dockerfile-sample",
            filename: "Dockerfile.sample",
            content: """
            # Build & package service image
            FROM swift:6.0-noble AS builder
            WORKDIR /workspace
            COPY Package.* ./
            RUN swift package resolve
            COPY . .
            RUN swift build -c release

            FROM ubuntu:24.04
            WORKDIR /srv
            COPY --from=builder /workspace/.build/release/service /srv/service
            EXPOSE 8080
            ENTRYPOINT ["/srv/service"]
            """
        ),
        SamplePreset(
            id: "compose-yaml",
            filename: "docker-compose.yml",
            content: """
            services:
              api:
                build:
                  context: .
                  dockerfile: Dockerfile
                ports:
                  - "8080:8080"
                env_file:
                  - .env.local
                restart: unless-stopped
            """
        ),
        SamplePreset(
            id: "dotenv-local",
            filename: ".env.local",
            content: """
            # Local developer overrides
            APP_ENV=development
            PORT=8080
            LOG_LEVEL="debug"
            ENABLE_CACHE=true
            API_BASE_URL="https://api.example.internal/v1"
            """
        ),
        SamplePreset(
            id: "readme-md",
            filename: "README.md",
            content: """
            ---
            title: DevLook Guide
            platform: macOS 15+
            tags: [quicklook, tree-sitter, swift]
            ---

            # DevLook — Quick Look for Developers

            Press **Space** in Finder to inspect code, dotfiles, multi-dot templates, and Markdown.

            ## Highlights

            - [x] Automatic wrapper extension stripping (`.example`, `.bak`, `.sample`)
            - [x] Dual Quick Look extensions (toggle Markdown independently from Code)
            - [x] Streaming read cap to stay well below Quick Look's memory ceiling

            | Filename | Stripped To | Engine |
            | :--- | :--- | :--- |
            | `config.json.example` | `config.json` | Tree-sitter JSON |
            | `Dockerfile.sample` | `Dockerfile` | Tree-sitter Dockerfile |
            | `abc.txt.bak` | `abc.txt` | Plain Text |

            ```swift
            struct Greeting {
                let target: String
                func message() -> String {
                    "Hello, \\(target)!"
                }
            }
            ```
            """
        ),
        SamplePreset(
            id: "notebook-ipynb",
            filename: "metrics.ipynb",
            content: """
            {
              "nbformat": 4,
              "nbformat_minor": 5,
              "metadata": {
                "kernelspec": {
                  "display_name": "Python 3",
                  "language": "python",
                  "name": "python3"
                }
              },
              "cells": [
                {
                  "cell_type": "markdown",
                  "metadata": {},
                  "source": [
                    "## Quick Look Latency Check\\n",
                    "Inspecting **p50 / p95** render times across sample files."
                  ]
                },
                {
                  "cell_type": "code",
                  "execution_count": 1,
                  "metadata": {},
                  "source": [
                    "latencies_ms = [12, 15, 18, 21, 24]\\n",
                    "print(f\\"median={latencies_ms[2]}ms, max={max(latencies_ms)}ms\\")"
                  ],
                  "outputs": [
                    {
                      "output_type": "stream",
                      "name": "stdout",
                      "text": ["median=18ms, max=24ms\\n"]
                    }
                  ]
                }
              ]
            }
            """
        ),
    ]
}

@MainActor
@Observable
final class AppViewModel {
    var selectedSection: NavigationSection = .appearance
    var settings: DevLookSettings {
        didSet {
            if settings != oldValue {
                persistSettings()
            }
        }
    }

    var saveErrorMessage: String?

    // Playground state
    var selectedPresetID: String = SamplePreset.allPresets[0].id
    var droppedFileURL: URL?
    var activePreviewPayload: PreviewPayload?
    var playgroundDiagnosticError: String?

    private let store: SettingsStore

    init(store: SettingsStore = .shared) {
        self.store = store
        self.settings = store.load()
        refreshPlayground()
    }

    func persistSettings() {
        do {
            try store.save(settings)
            saveErrorMessage = nil
            refreshPlayground()
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }

    func toggleWrapperExtension(_ ext: String) {
        let norm = DevLookSettings.normalizeExtensionToken(ext)
        guard !norm.isEmpty else { return }
        if let idx = settings.enabledWrapperExtensions.firstIndex(of: norm) {
            settings.enabledWrapperExtensions.remove(at: idx)
        } else {
            settings.enabledWrapperExtensions.append(norm)
        }
    }

    func addWrapperExtension(_ raw: String) -> Bool {
        let norm = DevLookSettings.normalizeExtensionToken(raw)
        guard !norm.isEmpty, !norm.contains(" "), !norm.contains("/") else {
            return false
        }
        if !settings.enabledWrapperExtensions.contains(norm) {
            settings.enabledWrapperExtensions.append(norm)
        }
        return true
    }

    func resetWrapperExtensionsToDefault() {
        settings.enabledWrapperExtensions = DevLookSettings.defaultWrapperExtensions
        settings.stripWrapperExtensions = true
    }

    func addCustomRule(pattern: String, languageID: String) -> Bool {
        let cleaned = pattern.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, LanguageCatalog.language(forID: languageID) != nil else {
            return false
        }
        // Replace existing rule with same case-insensitive pattern if present
        if let existingIdx = settings.customRules.firstIndex(where: { $0.pattern.lowercased() == cleaned.lowercased() }) {
            settings.customRules[existingIdx].languageID = languageID
            settings.customRules[existingIdx].isEnabled = true
        } else {
            settings.customRules.insert(
                CustomExtensionRule(pattern: cleaned, languageID: languageID, isEnabled: true),
                at: 0
            )
        }
        return true
    }

    func removeCustomRule(id: UUID) {
        settings.customRules.removeAll { $0.id == id }
    }

    func addIgnoredExtension(_ raw: String) -> Bool {
        let norm = DevLookSettings.normalizeExtensionToken(raw)
        guard !norm.isEmpty, !norm.contains(" "), !norm.contains("/") else {
            return false
        }
        if !settings.ignoredExtensions.contains(norm) {
            settings.ignoredExtensions.append(norm)
        }
        return true
    }

    func removeIgnoredExtension(_ ext: String) {
        let norm = DevLookSettings.normalizeExtensionToken(ext)
        settings.ignoredExtensions.removeAll { $0 == norm }
    }

    func selectPreset(_ preset: SamplePreset) {
        droppedFileURL = nil
        selectedPresetID = preset.id
        refreshPlayground()
    }

    func inspectExternalFile(url: URL) {
        droppedFileURL = url
        refreshPlayground()
    }

    func refreshPlayground() {
        playgroundDiagnosticError = nil
        let locale = PreviewLocale.current()

        if let url = droppedFileURL {
            let accessed = url.startAccessingSecurityScopedResource()
            defer {
                if accessed {
                    url.stopAccessingSecurityScopedResource()
                }
            }

            do {
                activePreviewPayload = try PreviewDocumentBuilder.buildPreview(
                    for: url,
                    forceMarkdownMode: false,
                    settings: settings,
                    locale: locale
                )
            } catch {
                activePreviewPayload = nil
                playgroundDiagnosticError = error.localizedDescription
            }
            return
        }

        let preset = SamplePreset.allPresets.first(where: { $0.id == selectedPresetID }) ?? SamplePreset.allPresets[0]
        if let matchedIgnore = settings.isFileIgnored(filename: preset.filename) {
            activePreviewPayload = nil
            playgroundDiagnosticError = SafeFileReadError.excludedBySettings(pattern: matchedIgnore).localizedDescription
            return
        }
        let firstLine = preset.content.split(separator: "\n", maxSplits: 1).first.map(String.init)
        let detection = LanguageDetector.detect(
            filename: preset.filename,
            firstLine: firstLine,
            settings: settings
        )
        let bytes = preset.content.utf8.count
        let lines = max(1, preset.content.split(separator: "\n", omittingEmptySubsequences: false).count)
        let meta = PreviewMetadata(
            filename: preset.filename,
            effectiveFilename: detection.effectiveFilename,
            languageID: detection.language.id,
            languageDisplayName: detection.language.displayName,
            strippedWrappers: detection.strippedWrappers,
            detectedUTI: detection.language.isMarkdown ? "net.daringfireball.markdown" : "public.source-code",
            totalFileSize: Int64(bytes),
            readByteCount: bytes,
            lineCount: lines,
            encodingName: "UTF-8",
            isTruncated: false,
            isMarkdown: detection.language.isMarkdown
        )
        let html = PreviewDocumentBuilder.renderHTMLDocument(
            text: preset.content,
            language: detection.language,
            metadata: meta,
            settings: settings,
            locale: locale
        )
        activePreviewPayload = PreviewPayload(
            html: html,
            rawSourceText: preset.content,
            metadata: meta
        )
    }

    func openSystemQuickLookExtensionSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }
}
