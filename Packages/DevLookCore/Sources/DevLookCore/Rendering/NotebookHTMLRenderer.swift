import Foundation

/// Renders Jupyter Notebook (`.ipynb`) JSON files into a clean, offline-safe HTML preview
/// reusing `MarkdownHTMLRenderer`, `CodeHighlighter`, and strict Base64 image validation.
public enum NotebookHTMLRenderer {
    public struct RenderLabels: Sendable {
        public let cellsCount: @Sendable (Int) -> String
        public let omittedCellsNotice: @Sendable (Int) -> String

        public init(
            cellsCount: @escaping @Sendable (Int) -> String,
            omittedCellsNotice: @escaping @Sendable (Int) -> String
        ) {
            self.cellsCount = cellsCount
            self.omittedCellsNotice = omittedCellsNotice
        }
    }

    private static let maxRenderedCells = 200
    private static let maxTextOutputChars = 16_384
    private static let maxBase64ImageChars = 2_000_000

    /// Attempts to parse and render a `.ipynb` JSON string.
    /// Returns `nil` when the file is truncated or not a valid Jupyter Notebook schema.
    public static func renderHTMLBody(
        notebookJSON: String,
        labels: RenderLabels
    ) -> String? {
        guard let data = notebookJSON.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let cells = root["cells"] as? [[String: Any]]
        else {
            return nil
        }

        let metadata = root["metadata"] as? [String: Any] ?? [:]
        let kernelInfo = resolveKernel(from: metadata)

        var html = "<div class=\"nb-doc\">\n"
        html.reserveCapacity(cells.count * 256)

        // Compact header strip showing kernel & cell count
        html.append(
            """
            <div class="nb-meta">
              <span class="nb-kernel">\(HTMLTextEscaper.escape(kernelInfo.displayName))</span>
              <span class="nb-count">\(HTMLTextEscaper.escape(labels.cellsCount(cells.count)))</span>
            </div>
            """
        )

        let renderedCount = min(cells.count, maxRenderedCells)
        for idx in 0..<renderedCount {
            let cell = cells[idx]
            let cellType = (cell["cell_type"] as? String ?? "raw").lowercased()
            let sourceText = joinNotebookStrings(cell["source"])

            switch cellType {
            case "markdown":
                let resolvedMD = inlineAttachments(
                    in: sourceText,
                    attachments: cell["attachments"] as? [String: Any]
                )
                let mdHTML = MarkdownHTMLRenderer.renderHTMLBody(markdownSource: resolvedMD)
                html.append(
                    """
                    <section class="nb-cell nb-markdown">
                      <div class="markdown-body nb-md-body">
                        \(mdHTML)
                      </div>
                    </section>
                    """
                )

            case "code":
                let execCount = formatExecutionCount(cell["execution_count"])
                let trimmedCode = sourceText.hasSuffix("\n") ? String(sourceText.dropLast()) : sourceText
                let highlighted = CodeHighlighter.highlight(code: trimmedCode, language: kernelInfo.language)
                let outputsHTML = renderOutputs(cell["outputs"] as? [[String: Any]] ?? [])

                html.append(
                    """
                    <section class="nb-cell nb-code">
                      <div class="nb-code-frame">
                        <div class="nb-prompt">In [\(HTMLTextEscaper.escape(execCount))]</div>
                        <pre class="nb-code-pre"><code>\(highlighted.joinedPreformattedHTML)</code></pre>
                      </div>
                      \(outputsHTML)
                    </section>
                    """
                )

            default:
                html.append(
                    """
                    <section class="nb-cell nb-raw">
                      <pre class="nb-raw-pre">\(HTMLTextEscaper.escape(sourceText))</pre>
                    </section>
                    """
                )
            }
        }

        if cells.count > maxRenderedCells {
            let omitted = cells.count - maxRenderedCells
            html.append("<div class=\"nb-omitted\">\(HTMLTextEscaper.escape(labels.omittedCellsNotice(omitted)))</div>\n")
        }

        html.append("</div>\n")
        return html
    }

    // MARK: - Kernel & Cell Helpers

    private struct KernelInfo {
        let displayName: String
        let language: LanguageDefinition
    }

    private static func resolveKernel(from metadata: [String: Any]) -> KernelInfo {
        let kernelspec = metadata["kernelspec"] as? [String: Any]
        let langInfo = metadata["language_info"] as? [String: Any]

        let rawLang = (langInfo?["name"] as? String)
            ?? (kernelspec?["language"] as? String)
            ?? (kernelspec?["name"] as? String)
            ?? "python"

        let displayName = (kernelspec?["display_name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedLang = resolveLanguage(token: rawLang)

        let label: String
        if let displayName, !displayName.isEmpty {
            label = displayName
        } else {
            label = resolvedLang.displayName
        }
        return KernelInfo(displayName: label, language: resolvedLang)
    }

    private static func resolveLanguage(token: String) -> LanguageDefinition {
        let lower = token.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if lower.contains("python") {
            return LanguageCatalog.language(forID: "python") ?? LanguageCatalog.plainText
        }
        if lower.contains("typescript") || lower == "ts" {
            return LanguageCatalog.language(forID: "typescript") ?? LanguageCatalog.plainText
        }
        if lower.contains("javascript") || lower == "js" || lower == "node" {
            return LanguageCatalog.language(forID: "javascript") ?? LanguageCatalog.plainText
        }
        if lower.contains("rust") {
            return LanguageCatalog.language(forID: "rust") ?? LanguageCatalog.plainText
        }
        if lower.contains("swift") {
            return LanguageCatalog.language(forID: "swift") ?? LanguageCatalog.plainText
        }
        if lower == "go" || lower == "golang" {
            return LanguageCatalog.language(forID: "go") ?? LanguageCatalog.plainText
        }
        if lower.contains("bash") || lower.contains("shell") || lower == "sh" {
            return LanguageCatalog.language(forID: "bash") ?? LanguageCatalog.plainText
        }
        if let byID = LanguageCatalog.language(forID: lower) {
            return byID
        }
        if let byExt = LanguageCatalog.language(forExtension: lower) {
            return byExt
        }
        return LanguageCatalog.language(forID: "python") ?? LanguageCatalog.plainText
    }

    private static func formatExecutionCount(_ value: Any?) -> String {
        if let num = value as? Int {
            return String(num)
        }
        if let num = value as? NSNumber, !(value is NSNull) {
            return num.stringValue
        }
        return " "
    }

    private static func joinNotebookStrings(_ value: Any?) -> String {
        if let arr = value as? [String] {
            return arr.joined()
        }
        if let str = value as? String {
            return str
        }
        return ""
    }

    // MARK: - Outputs Rendering

    private static func renderOutputs(_ outputs: [[String: Any]]) -> String {
        guard !outputs.isEmpty else { return "" }
        var blocks: [String] = []

        for output in outputs {
            let outputType = (output["output_type"] as? String ?? "").lowercased()

            switch outputType {
            case "stream":
                let name = (output["name"] as? String ?? "stdout").lowercased()
                let raw = joinNotebookStrings(output["text"])
                guard !raw.isEmpty else { continue }
                let cleaned = truncateOutput(stripANSIEscapes(raw))
                let cls = name == "stderr" ? "nb-output nb-stderr" : "nb-output nb-stream"
                blocks.append("<div class=\"\(cls)\"><pre>\(HTMLTextEscaper.escape(cleaned))</pre></div>")

            case "execute_result", "display_data":
                guard let data = output["data"] as? [String: Any] else { continue }
                if let rendered = renderRichOutputData(data) {
                    blocks.append("<div class=\"nb-output nb-rich\">\(rendered)</div>")
                }

            case "error":
                let ename = output["ename"] as? String ?? "Error"
                let evalue = output["evalue"] as? String ?? ""
                let tracebackArr = output["traceback"] as? [String] ?? []
                let tracebackText: String
                if !tracebackArr.isEmpty {
                    tracebackText = truncateOutput(stripANSIEscapes(tracebackArr.joined(separator: "\n")))
                } else {
                    tracebackText = "\(ename): \(evalue)"
                }
                blocks.append(
                    """
                    <div class="nb-output nb-error">
                      <div class="nb-error-title">\(HTMLTextEscaper.escape("\(ename): \(evalue)"))</div>
                      <pre>\(HTMLTextEscaper.escape(tracebackText))</pre>
                    </div>
                    """
                )

            default:
                continue
            }
        }

        guard !blocks.isEmpty else { return "" }
        return "<div class=\"nb-outputs\">\n\(blocks.joined(separator: "\n"))\n</div>"
    }

    private static func renderRichOutputData(_ data: [String: Any]) -> String? {
        // 1. Raster images (safe data URI under CSP `img-src data:`)
        let imageMimes = ["image/png", "image/jpeg", "image/gif", "image/webp"]
        for mime in imageMimes {
            if let raw = data[mime] {
                let b64 = joinNotebookStrings(raw)
                    .components(separatedBy: .whitespacesAndNewlines)
                    .joined()
                if isValidBase64(b64), b64.count <= maxBase64ImageChars {
                    return "<img class=\"nb-img\" src=\"data:\(mime);base64,\(b64)\" alt=\"Notebook output image\">"
                }
            }
        }

        // 2. SVG rendered inside an <img> data URI (never raw inline SVG) to prevent script execution
        if let rawSVG = data["image/svg+xml"] {
            let svgText = joinNotebookStrings(rawSVG)
            if !svgText.isEmpty, svgText.utf8.count <= maxBase64ImageChars {
                let b64 = Data(svgText.utf8).base64EncodedString()
                return "<img class=\"nb-img\" src=\"data:image/svg+xml;base64,\(b64)\" alt=\"Notebook SVG output\">"
            }
        }

        // 3. Markdown output
        if let rawMD = data["text/markdown"] {
            let md = joinNotebookStrings(rawMD)
            if !md.isEmpty {
                return "<div class=\"markdown-body nb-md-body\">\(MarkdownHTMLRenderer.renderHTMLBody(markdownSource: md))</div>"
            }
        }

        // 4. Plain text fallback (also covers Pandas DataFrames safely without untrusted raw HTML)
        if let rawPlain = data["text/plain"] {
            let plain = truncateOutput(stripANSIEscapes(joinNotebookStrings(rawPlain)))
            if !plain.isEmpty {
                return "<pre>\(HTMLTextEscaper.escape(plain))</pre>"
            }
        }

        return nil
    }

    private static func inlineAttachments(in markdown: String, attachments: [String: Any]?) -> String {
        guard let attachments, !attachments.isEmpty, markdown.contains("attachment:") else {
            return markdown
        }
        var result = markdown
        for (name, rawEntry) in attachments {
            guard let mimeDict = rawEntry as? [String: Any] else { continue }
            let supported = ["image/png", "image/jpeg", "image/gif", "image/webp"]
            for mime in supported {
                guard let raw = mimeDict[mime] else { continue }
                let b64 = joinNotebookStrings(raw)
                    .components(separatedBy: .whitespacesAndNewlines)
                    .joined()
                if isValidBase64(b64), b64.count <= maxBase64ImageChars {
                    result = result.replacingOccurrences(
                        of: "attachment:\(name)",
                        with: "data:\(mime);base64,\(b64)"
                    )
                    break
                }
            }
        }
        return result
    }

    private static func isValidBase64(_ str: String) -> Bool {
        guard !str.isEmpty else { return false }
        return str.unicodeScalars.allSatisfy { scalar in
            let v = scalar.value
            return (v >= 65 && v <= 90) // A-Z
                || (v >= 97 && v <= 122) // a-z
                || (v >= 48 && v <= 57) // 0-9
                || v == 43 // +
                || v == 47 // /
                || v == 61 // =
        }
    }

    private static func truncateOutput(_ text: String) -> String {
        guard text.count > maxTextOutputChars else { return text }
        let prefix = text.prefix(maxTextOutputChars)
        return "\(prefix)\n… (output truncated)"
    }

    /// Strips ANSI CSI/OSC escape sequences (e.g. `\u{1B}[31m`) from Jupyter stream/traceback text.
    static func stripANSIEscapes(_ input: String) -> String {
        guard input.contains("\u{1B}") else { return input }
        var out = ""
        out.reserveCapacity(input.count)
        let scalars = Array(input.unicodeScalars)
        let n = scalars.count
        var i = 0

        while i < n {
            if scalars[i].value == 0x1B, i + 1 < n {
                let next = scalars[i + 1].value
                if next == 0x5B { // CSI: ESC [ ... final byte 0x40..0x7E
                    i += 2
                    while i < n {
                        let v = scalars[i].value
                        i += 1
                        if v >= 0x40 && v <= 0x7E {
                            break
                        }
                    }
                    continue
                } else if next == 0x5D { // OSC: ESC ] ... BEL or ST
                    i += 2
                    while i < n {
                        if scalars[i].value == 0x07 {
                            i += 1
                            break
                        }
                        if scalars[i].value == 0x1B, i + 1 < n, scalars[i + 1].value == 0x5C {
                            i += 2
                            break
                        }
                        i += 1
                    }
                    continue
                }
            }
            out.unicodeScalars.append(scalars[i])
            i += 1
        }
        return out
    }
}
