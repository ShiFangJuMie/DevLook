import Foundation
import Testing
@testable import DevLookCore

@Suite("CodeHighlighter & Markdown Dual-Mode Rendering")
struct RenderingTests {
    @Test("Highlights all 18 Tree-sitter grammars with real query bundles")
    func highlightsAllTreeSitterGrammars() {
        let samples: [(id: String, snippet: String)] = [
            ("json", #"{"name": "DevLook", "port": 8080, "active": true}"#),
            ("yaml", "services:\n  web:\n    image: nginx:alpine\n    ports:\n      - 8080:80\n"),
            ("toml", "[package]\nname = \"devlook\"\nversion = \"1.0.0\"\n"),
            ("dockerfile", "FROM swift:6.0\nWORKDIR /app\nRUN swift build -c release\n"),
            ("markdown", "# Title\n\nSome **bold** text and `code`.\n"),
            ("swift", "import Foundation\nstruct App {\n    func run() -> Int { return 42 }\n}\n"),
            ("rust", "pub fn add(a: i32, b: i32) -> i32 {\n    a + b // sum\n}\n"),
            ("go", "package main\nfunc main() {\n\tprintln(\"hi\")\n}\n"),
            ("python", "def greet(name: str) -> str:\n    return f\"hello {name}\"\n"),
            ("javascript", "export function sum(a, b) {\n  return a + b;\n}\n"),
            ("typescript", "interface User { id: number; name: string; }\nconst u: User = { id: 1, name: 'a' };\n"),
            ("tsx", "export const Badge = ({ label }: { label: string }) => <span className=\"pill\">{label}</span>;\n"),
            ("bash", "#!/usr/bin/env bash\nset -euo pipefail\necho \"hello $USER\"\n"),
            ("html", "<div class=\"card\"><p>Hello</p></div>"),
            ("css", ".card { color: #0969da; padding: 12px; }"),
            ("c", "int main(void) { return 0; }"),
            ("cpp", "#include <vector>\nclass Box { public: int size() const { return 0; } };"),
            ("ruby", "class Greeter\n  def hello(name)\n    puts \"Hi #{name}\"\n  end\nend\n"),
        ]

        for sample in samples {
            guard let lang = LanguageCatalog.language(forID: sample.id) else {
                Issue.record("Missing language in catalog: \(sample.id)")
                continue
            }
            let out = CodeHighlighter.highlight(code: sample.snippet, language: lang)
            #expect(out.usedEngine == "tree-sitter:\(sample.id)", "Expected Tree-sitter engine for \(sample.id), got \(out.usedEngine)")
            let joined = out.joinedPreformattedHTML
            #expect(joined.contains("<span class=\"hl-"), "Expected highlighted spans for \(sample.id)")
        }
    }

    @Test("Renders GFM Markdown with tables, task lists, fenced code blocks, and XSS escaping")
    func rendersGFMMarkdownAndDualMode() throws {
        let md = """
        # DevLook Guide

        - [x] Multi-dot wrapper stripping
        - [ ] Binary formats

        | File | Language |
        | :--- | :---: |
        | `config.json.example` | JSON |

        ```swift
        let greeting = "Hello <world>"
        ```

        <script>alert('xss')</script>
        """

        let body = MarkdownHTMLRenderer.renderHTMLBody(markdownSource: md)
        #expect(body.contains("<h1>DevLook Guide</h1>"))
        #expect(body.contains("class=\"task-box checked\""))
        #expect(body.contains("<table>"))
        #expect(body.contains("class=\"fence-block\""))
        #expect(body.contains("hl-kw")) // Swift keyword highlighted inside Markdown fence!
        #expect(!body.contains("<script>alert")) // Raw script block safely escaped!

        // Verify dual-mode PreviewDocumentBuilder output
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("DevLookMD-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let mdURL = dir.appendingPathComponent("README.md")
        try Data(md.utf8).write(to: mdURL)

        let payload = try PreviewDocumentBuilder.buildPreview(
            for: mdURL,
            forceMarkdownMode: true,
            settings: DevLookSettings(),
            locale: .simplifiedChinese
        )
        #expect(payload.metadata.isMarkdown == true)
        #expect(payload.html.contains("id=\"pane-rendered\""))
        #expect(payload.html.contains("id=\"pane-source\""))
        #expect(payload.html.contains("渲染"))
        #expect(payload.html.contains("源码"))
    }

    @Test("PreviewWebContainerView loads offline HTML into real WKWebView without blanking out")
    @MainActor
    func webContainerRendersNonEmptyDOM() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("DevLookWV-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let fileURL = dir.appendingPathComponent("config.json.example")
        try Data(#"{"service":"devlook","ok":true}"#.utf8).write(to: fileURL)

        let payload = try PreviewDocumentBuilder.buildPreview(
            for: fileURL,
            settings: DevLookSettings(),
            locale: .simplifiedChinese
        )
        let container = PreviewWebContainerView(frame: NSRect(x: 0, y: 0, width: 640, height: 420))
        await container.load(payload: payload)

        let badge = try await container.evaluateJavaScriptString("document.querySelector('.lang-badge')?.textContent ?? ''")
        let bodyText = try await container.evaluateJavaScriptString("document.body?.innerText ?? ''")
        #expect(badge == "JSON")
        #expect(bodyText.contains("devlook"))
    }

    @Test("Ignored extensions throw excludedBySettings so QuickLook falls back natively")
    func ignoredExtensionsSkipPreview() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("DevLookIgn-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let logURL = dir.appendingPathComponent("server.log")
        try Data("INFO ready\n".utf8).write(to: logURL)

        let settings = DevLookSettings(ignoredExtensions: [".log", "txt"])
        #expect(throws: SafeFileReadError.excludedBySettings(pattern: ".log")) {
            _ = try PreviewDocumentBuilder.buildPreview(for: logURL, settings: settings)
        }
    }

    @Test("SVG, CSV, and TSV files are explicitly excluded so macOS native Quick Look handles them")
    func svgAndCsvFilesExcludedFromTextPreview() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("DevLookExcl-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let svgURL = dir.appendingPathComponent("icon.svg")
        try Data("<svg xmlns=\"http://www.w3.org/2000/svg\"></svg>".utf8).write(to: svgURL)
        #expect(throws: SafeFileReadError.excludedSystemType("SVG vector image")) {
            _ = try PreviewDocumentBuilder.buildPreview(for: svgURL, settings: DevLookSettings())
        }

        let csvURL = dir.appendingPathComponent("report.csv")
        try Data("a,b,c\n1,2,3\n".utf8).write(to: csvURL)
        #expect(throws: SafeFileReadError.excludedSystemType("CSV / TSV table")) {
            _ = try PreviewDocumentBuilder.buildPreview(for: csvURL, settings: DevLookSettings())
        }

        let tsvURL = dir.appendingPathComponent("report.tsv")
        try Data("a\tb\n1\t2\n".utf8).write(to: tsvURL)
        #expect(throws: SafeFileReadError.excludedSystemType("CSV / TSV table")) {
            _ = try PreviewDocumentBuilder.buildPreview(for: tsvURL, settings: DevLookSettings())
        }
    }

    @Test("Renders YAML and TOML Front Matter cards without breaking normal horizontal rules")
    func rendersFrontMatterCards() {
        let yamlMD = """
        ---
        title: "Agent Skill"
        version: 1.1
        tags: [swift, macos, quicklook]
        authors:
          - Alice
          - Bob
        ---

        # Overview
        Hello world.
        """
        let yamlHTML = MarkdownHTMLRenderer.renderHTMLBody(markdownSource: yamlMD)
        #expect(yamlHTML.contains("class=\"frontmatter-card\""))
        #expect(yamlHTML.contains("YAML Front Matter"))
        #expect(yamlHTML.contains("Agent Skill"))
        #expect(yamlHTML.contains("class=\"fm-pill\">swift</span>"))
        #expect(yamlHTML.contains("class=\"fm-pill\">Alice</span>"))
        #expect(yamlHTML.contains("<h1>Overview</h1>"))

        let tomlMD = """
        +++
        title = "Hugo Post"
        draft = false
        categories = ["dev", "tools"]
        +++

        Body text.
        """
        let tomlHTML = MarkdownHTMLRenderer.renderHTMLBody(markdownSource: tomlMD)
        #expect(tomlHTML.contains("TOML Front Matter"))
        #expect(tomlHTML.contains("Hugo Post"))
        #expect(tomlHTML.contains("class=\"fm-pill\">dev</span>"))
        #expect(tomlHTML.contains("<p>Body text.</p>"))

        // Leading horizontal rule without key-value pairs should NOT become frontmatter
        let plainHR = "---\n\nJust a divider paragraph.\n---\n"
        let plainHTML = MarkdownHTMLRenderer.renderHTMLBody(markdownSource: plainHR)
        #expect(!plainHTML.contains("frontmatter-card"))
        #expect(plainHTML.contains("<hr>"))
    }

    @Test("Renders structured JSON / JSONC / JSONL Tree view with JSONPath and safe truncation fallback")
    func rendersStructuredJSONTree() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("DevLookJSON-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        // Minified JSON with nested objects, booleans, numbers, arrays
        let minifiedURL = dir.appendingPathComponent("payload.json")
        try Data(#"{"active":true,"count":42,"server":{"host":"127.0.0.1","ports":[80,443]}}"#.utf8).write(to: minifiedURL)
        let payload = try PreviewDocumentBuilder.buildPreview(
            for: minifiedURL,
            settings: DevLookSettings(),
            locale: .english
        )
        #expect(payload.html.contains("class=\"json-tree\""))
        #expect(payload.html.contains("data-jpath=\"$.server.host\""))
        #expect(payload.html.contains("data-jpath=\"$.server.ports[1]\""))
        #expect(payload.html.contains(">true<"))
        #expect(payload.html.contains(">42<"))
        #expect(payload.html.contains(">Tree<"))
        #expect(payload.html.contains(">Source<"))

        // JSONC with comments and trailing commas
        let jsoncURL = dir.appendingPathComponent("tsconfig.jsonc")
        try Data("""
        {
          // Compiler settings
          "compilerOptions": {
            "strict": true, /* trailing comma allowed */
          },
        }
        """.utf8).write(to: jsoncURL)
        let jsoncPayload = try PreviewDocumentBuilder.buildPreview(for: jsoncURL, settings: DevLookSettings(), locale: .english)
        #expect(jsoncPayload.html.contains("class=\"json-tree\""))
        #expect(jsoncPayload.html.contains("data-jpath=\"$.compilerOptions.strict\""))

        // JSONL records
        let jsonlURL = dir.appendingPathComponent("events.jsonl")
        try Data("{\"id\":1,\"ok\":true}\n{\"id\":2,\"ok\":false}\n".utf8).write(to: jsonlURL)
        let jsonlPayload = try PreviewDocumentBuilder.buildPreview(for: jsonlURL, settings: DevLookSettings(), locale: .english)
        #expect(jsonlPayload.html.contains("class=\"json-tree\""))
        #expect(jsonlPayload.html.contains("2 records"))
        #expect(jsonlPayload.html.contains("data-jpath=\"$[1].ok\""))

        // Truncated JSON safely falls back to Source-only view without crashing
        let hugeURL = dir.appendingPathComponent("big.json")
        let bigBody = "[" + Array(repeating: #"{"item":"value"}"#, count: 200).joined(separator: ",") + "]"
        try Data(bigBody.utf8).write(to: hugeURL)
        var tinyCap = DevLookSettings()
        tinyCap.truncationLimitKB = 1
        let truncatedPayload = try PreviewDocumentBuilder.buildPreview(for: hugeURL, settings: tinyCap, locale: .english)
        #expect(truncatedPayload.metadata.isTruncated == true)
        #expect(!truncatedPayload.html.contains("class=\"json-tree\""))
    }

    @Test("Renders Jupyter Notebook (.ipynb) cells, ANSI-stripped streams, errors, and inline base64 images")
    func rendersJupyterNotebook() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("DevLookNB-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let tinyPNG = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII="
        let nbJSON = """
        {
          "nbformat": 4,
          "nbformat_minor": 5,
          "metadata": {
            "kernelspec": {
              "display_name": "Python 3 (ipykernel)",
              "language": "python",
              "name": "python3"
            }
          },
          "cells": [
            {
              "cell_type": "markdown",
              "metadata": {},
              "source": ["# Experiment\\n", "Testing **DevLook** notebook preview."]
            },
            {
              "cell_type": "code",
              "execution_count": 3,
              "metadata": {},
              "source": ["def add(a, b):\\n", "    return a + b\\n", "print(add(2, 3))"],
              "outputs": [
                {
                  "output_type": "stream",
                  "name": "stdout",
                  "text": ["\\u001b[32m5\\u001b[0m\\n"]
                },
                {
                  "output_type": "display_data",
                  "data": {
                    "image/png": "\(tinyPNG)"
                  }
                },
                {
                  "output_type": "error",
                  "ename": "ValueError",
                  "evalue": "bad input",
                  "traceback": ["\\u001b[31mValueError\\u001b[0m: bad input"]
                }
              ]
            }
          ]
        }
        """

        let nbURL = dir.appendingPathComponent("analysis.ipynb")
        try Data(nbJSON.utf8).write(to: nbURL)

        let payload = try PreviewDocumentBuilder.buildPreview(
            for: nbURL,
            settings: DevLookSettings(),
            locale: .english
        )
        #expect(payload.metadata.languageID == "ipynb")
        #expect(payload.metadata.languageDisplayName == "Jupyter Notebook")
        #expect(payload.html.contains("class=\"notebook-pane\""))
        #expect(payload.html.contains("Python 3 (ipykernel)"))
        #expect(payload.html.contains("2 cells"))
        #expect(payload.html.contains("<h1>Experiment</h1>"))
        #expect(payload.html.contains("In [3]"))
        #expect(payload.html.contains("hl-kw")) // Tree-sitter Python highlighting
        #expect(payload.html.contains("data:image/png;base64,\(tinyPNG)"))
        #expect(payload.html.contains("ValueError: bad input"))
        #expect(!payload.html.contains("\u{1B}[32m")) // ANSI escapes cleanly stripped
        #expect(payload.html.contains("id=\"pane-source\""))
    }

    @Test("Resolves all 8 supported global locales and renders localized preview chrome")
    func globalEightLocalesResolutionAndRendering() throws {
        #expect(PreviewLocale.allCases.count == 8)
        #expect(PreviewLocale.resolve(preferredLanguages: ["zh-Hans-CN"]) == .simplifiedChinese)
        #expect(PreviewLocale.resolve(preferredLanguages: ["zh-CN"]) == .simplifiedChinese)
        #expect(PreviewLocale.resolve(preferredLanguages: ["zh-Hant-TW"]) == .traditionalChinese)
        #expect(PreviewLocale.resolve(preferredLanguages: ["zh-HK"]) == .traditionalChinese)
        #expect(PreviewLocale.resolve(preferredLanguages: ["en-US"]) == .english)
        #expect(PreviewLocale.resolve(preferredLanguages: ["ja-JP"]) == .japanese)
        #expect(PreviewLocale.resolve(preferredLanguages: ["ko-KR"]) == .korean)
        #expect(PreviewLocale.resolve(preferredLanguages: ["de-DE"]) == .german)
        #expect(PreviewLocale.resolve(preferredLanguages: ["fr-FR"]) == .french)
        #expect(PreviewLocale.resolve(preferredLanguages: ["es-419"]) == .spanish)
        #expect(PreviewLocale.resolve(preferredLanguages: ["it-IT", "fr-CA"]) == .french)
        #expect(PreviewLocale.resolve(preferredLanguages: ["pt-BR"]) == .english)

        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("DevLookI18N-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let largeMD = dir.appendingPathComponent("GUIDE.md")
        let body = "# Global Guide\n\n" + String(repeating: "Hello world line.\n", count: 250)
        try Data(body.utf8).write(to: largeMD)

        let shortMD = dir.appendingPathComponent("SHORT.md")
        try Data("# Short Guide\n\nHello world.\n".utf8).write(to: shortMD)

        let expectedCopyLabels: [PreviewLocale: String] = [
            .english: "Copy",
            .simplifiedChinese: "复制",
            .traditionalChinese: "複製",
            .japanese: "コピー",
            .korean: "복사",
            .german: "Kopieren",
            .french: "Copier",
            .spanish: "Copiar",
        ]

        var smallCapSettings = DevLookSettings()
        smallCapSettings.truncationLimitKB = 1 // 1 KB cap to exercise localized truncation banner

        for locale in PreviewLocale.allCases {
            // Non-truncated files show the localized Copy button
            let fullPayload = try PreviewDocumentBuilder.buildPreview(
                for: shortMD,
                forceMarkdownMode: true,
                settings: DevLookSettings(),
                locale: locale
            )
            #expect(fullPayload.metadata.isTruncated == false)
            #expect(fullPayload.html.contains("id=\"btn-copy\""))
            #expect(fullPayload.html.contains(expectedCopyLabels[locale]!))

            // Truncated files omit the Copy button so partial content is never copied silently
            let truncatedPayload = try PreviewDocumentBuilder.buildPreview(
                for: largeMD,
                forceMarkdownMode: true,
                settings: smallCapSettings,
                locale: locale
            )
            #expect(truncatedPayload.metadata.isTruncated == true)
            #expect(truncatedPayload.html.contains("<html lang=\"\(locale.rawValue)\">"))
            #expect(truncatedPayload.html.contains("class=\"truncation-banner\""))
            #expect(!truncatedPayload.html.contains("id=\"btn-copy\""))

            let errMsg = SafeFileReadError.excludedBySettings(pattern: ".csv").localizedMessage(locale: locale)
            #expect(errMsg.contains(".csv"))
        }
    }

    @Test("Renders a 305 KB JavaScript file quickly using chunked block layout and smooth wrap toggling")
    @MainActor
    func largeJavaScriptPerformanceAndChunkedLayout() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("DevLookPerfJS-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let unit = """
        function computeDamageReduction(armor, bonus, multiplier) {
          const clamped = Math.max(0, Math.min(0.95, (armor + bonus) * multiplier));
          return { raw: armor, effective: Number(clamped.toFixed(4)), label: "pokebonk-shield-reduction-calculation-sample" };
        }

        """
        // ~310 KB realistic multi-line JavaScript file
        let repeatCount = max(1, (310 * 1024) / unit.utf8.count)
        let bigJS = String(repeating: unit, count: repeatCount)
        let jsURL = dir.appendingPathComponent("userscript.user.js")
        try Data(bigJS.utf8).write(to: jsURL)

        let buildStart = CFAbsoluteTimeGetCurrent()
        let payload = try PreviewDocumentBuilder.buildPreview(
            for: jsURL,
            settings: DevLookSettings(),
            locale: .simplifiedChinese
        )
        let buildElapsed = CFAbsoluteTimeGetCurrent() - buildStart

        #expect(payload.metadata.isTruncated == false)
        #expect(payload.html.contains("id=\"btn-copy\""))
        #expect(payload.html.contains("class=\"code-chunk\""))
        #expect(!payload.html.contains("table.code-table"))
        #expect(buildElapsed < 1.5, "Expected 310 KB JS preview build under 1.5s in debug, took \(buildElapsed)s")

        let container = PreviewWebContainerView(frame: NSRect(x: 0, y: 0, width: 720, height: 480))
        await container.load(payload: payload)

        let chunkCountStr = try await container.evaluateJavaScriptString("String(document.querySelectorAll('.code-chunk').length)")
        #expect((Int(chunkCountStr) ?? 0) > 20)

        let wrapToggleMsStr = try await container.evaluateJavaScriptString("""
        (function() {
          var t0 = performance.now();
          toggleWrap();
          var pane = document.getElementById('pane-source');
          var hasWrap = pane.classList.contains('wrap-lines');
          var dt = performance.now() - t0;
          return hasWrap ? String(Math.round(dt)) : 'fail';
        })()
        """)
        #expect(wrapToggleMsStr != "fail")
        #expect((Int(wrapToggleMsStr) ?? 9999) < 200, "Expected wrap toggle to stay snappy, took \(wrapToggleMsStr)ms")
    }

    @Test("Renders OpenSSH .pub public keys with algorithm/comment highlighting and automatic soft wrap")
    func rendersOpenSSHPublicKey() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("DevLookSSH-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let pubURL = dir.appendingPathComponent("id_ed25519.pub")
        let pubKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl dev@macbook.local\n"
        try Data(pubKey.utf8).write(to: pubURL)

        let payload = try PreviewDocumentBuilder.buildPreview(
            for: pubURL,
            settings: DevLookSettings(wordWrap: false),
            locale: .english
        )
        #expect(payload.metadata.languageID == "sshkey")
        #expect(payload.metadata.languageDisplayName == "SSH / Public Key")
        #expect(payload.html.contains("<span class=\"hl-kw\">ssh-ed25519</span>"))
        #expect(payload.html.contains("<span class=\"hl-fn\"> dev@macbook.local</span>"))
        // Even when global wordWrap is false, single-line .pub keys default to wrapped so comment is visible
        #expect(payload.html.contains("class=\"code-container wrap-lines\""))
    }
}
