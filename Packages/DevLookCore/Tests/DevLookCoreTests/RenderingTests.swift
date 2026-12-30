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

        let csvURL = dir.appendingPathComponent("report.csv")
        try Data("a,b,c\n1,2,3\n".utf8).write(to: csvURL)

        let settings = DevLookSettings(ignoredExtensions: [".csv", "log"])
        #expect(throws: SafeFileReadError.excludedBySettings(pattern: ".csv")) {
            _ = try PreviewDocumentBuilder.buildPreview(for: csvURL, settings: settings)
        }
    }

    @Test("SVG files are explicitly excluded so macOS native vector Quick Look preview handles them")
    func svgFilesExcludedFromTextPreview() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("DevLookSVG-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let svgURL = dir.appendingPathComponent("icon.svg")
        try Data("<svg xmlns=\"http://www.w3.org/2000/svg\"></svg>".utf8).write(to: svgURL)

        #expect(throws: SafeFileReadError.excludedSystemType("SVG vector image")) {
            _ = try PreviewDocumentBuilder.buildPreview(for: svgURL, settings: DevLookSettings())
        }
    }
}
