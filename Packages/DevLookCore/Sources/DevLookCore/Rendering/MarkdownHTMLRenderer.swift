import Foundation
import Markdown

/// Walks a `swift-markdown` (cmark-gfm) AST to emit sanitized, offline-safe HTML
/// with Tree-sitter syntax highlighting inside fenced code blocks and YAML/TOML Front Matter cards.
public struct MarkdownHTMLRenderer {
    public enum FrontMatterFormat: String, Equatable, Sendable {
        case yaml = "YAML"
        case toml = "TOML"
    }

    public struct FrontMatterEntry: Equatable, Sendable {
        public let key: String
        public let value: String
        public let items: [String]
    }

    public struct ExtractedFrontMatter: Equatable, Sendable {
        public let format: FrontMatterFormat
        public let entries: [FrontMatterEntry]
        public let remainingBody: String
    }

    private static let maxFrontMatterBytes = 16 * 1024

    public static func renderHTMLBody(markdownSource: String) -> String {
        var prefixHTML = ""
        let bodySource: String

        if let fm = extractFrontMatter(from: markdownSource) {
            prefixHTML = renderFrontMatterCard(fm)
            bodySource = fm.remainingBody
        } else {
            bodySource = markdownSource
        }

        let document = Document(parsing: bodySource)
        var visitor = Visitor()
        return prefixHTML + visitor.visit(document)
    }

    /// Extracts leading YAML (`---`) or TOML (`+++`) Front Matter if it contains at least one
    /// valid key-value pair and closes cleanly within `maxFrontMatterBytes`.
    public static func extractFrontMatter(from source: String) -> ExtractedFrontMatter? {
        let lines = source.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        guard lines.count >= 3 else { return nil }

        let firstTrimmed = lines[0].trimmingCharacters(in: .whitespaces)
        let format: FrontMatterFormat
        let closingMarkers: Set<String>

        if firstTrimmed == "---" {
            format = .yaml
            closingMarkers = ["---", "..."]
        } else if firstTrimmed == "+++" {
            format = .toml
            closingMarkers = ["+++"]
        } else {
            return nil
        }

        var closingIndex: Int?
        var byteCount = lines[0].utf8.count
        for idx in 1..<lines.count {
            let trimmed = lines[idx].trimmingCharacters(in: .whitespaces)
            if closingMarkers.contains(trimmed) {
                closingIndex = idx
                break
            }
            byteCount += lines[idx].utf8.count + 1
            if byteCount > maxFrontMatterBytes {
                return nil
            }
        }

        guard let endIdx = closingIndex, endIdx > 1 else {
            return nil
        }

        let fmLines = Array(lines[1..<endIdx])
        let entries: [FrontMatterEntry]
        switch format {
        case .yaml:
            entries = parseYAMLFrontMatter(lines: fmLines)
        case .toml:
            entries = parseTOMLFrontMatter(lines: fmLines)
        }

        guard !entries.isEmpty else {
            return nil
        }

        let remaining = lines.dropFirst(endIdx + 1).joined(separator: "\n")
        return ExtractedFrontMatter(
            format: format,
            entries: entries,
            remainingBody: remaining
        )
    }

    private static func parseYAMLFrontMatter(lines: [String]) -> [FrontMatterEntry] {
        var entries: [FrontMatterEntry] = []
        var i = 0

        while i < lines.count {
            let line = lines[i]
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty || trimmed.hasPrefix("#") {
                i += 1
                continue
            }

            // Top-level YAML key (not indented, not a list bullet)
            guard !line.hasPrefix(" "), !line.hasPrefix("\t"), !trimmed.hasPrefix("-"),
                  let colonIdx = line.firstIndex(of: ":")
            else {
                i += 1
                continue
            }

            let rawKey = String(line[..<colonIdx]).trimmingCharacters(in: .whitespaces)
            let key = unquoteScalar(rawKey)
            guard !key.isEmpty else {
                i += 1
                continue
            }

            let afterColon = line.index(after: colonIdx)
            let rawRest = String(line[afterColon...]).trimmingCharacters(in: .whitespaces)

            // Case 1: Inline array `[a, b, c]`
            if rawRest.hasPrefix("[") && rawRest.hasSuffix("]") {
                let items = parseInlineArray(rawRest)
                entries.append(FrontMatterEntry(key: key, value: "", items: items))
                i += 1
                continue
            }

            // Case 2: Multi-line block scalar (`|`, `>`, `|-`, `>-`) or indented children / sequence
            if rawRest.isEmpty || rawRest == "|" || rawRest == ">" || rawRest == "|-" || rawRest == ">-" {
                var listItems: [String] = []
                var textLines: [String] = []
                var j = i + 1
                while j < lines.count {
                    let sub = lines[j]
                    let subTrim = sub.trimmingCharacters(in: .whitespaces)
                    if subTrim.isEmpty {
                        j += 1
                        continue
                    }
                    let isIndented = sub.hasPrefix(" ") || sub.hasPrefix("\t")
                    let isTopSequenceItem = rawRest.isEmpty && subTrim.hasPrefix("- ")
                    guard isIndented || isTopSequenceItem else { break }

                    if rawRest.isEmpty, subTrim.hasPrefix("- ") {
                        let itemVal = unquoteScalar(String(subTrim.dropFirst(2)).trimmingCharacters(in: .whitespaces))
                        if !itemVal.isEmpty {
                            listItems.append(itemVal)
                        }
                    } else {
                        textLines.append(subTrim)
                    }
                    j += 1
                }

                if !listItems.isEmpty {
                    entries.append(FrontMatterEntry(key: key, value: "", items: listItems))
                } else {
                    let joined = textLines.joined(separator: " ")
                    entries.append(FrontMatterEntry(key: key, value: joined, items: []))
                }
                i = j
                continue
            }

            // Case 3: Single-line scalar
            entries.append(FrontMatterEntry(key: key, value: unquoteScalar(rawRest), items: []))
            i += 1
        }

        return entries
    }

    private static func parseTOMLFrontMatter(lines: [String]) -> [FrontMatterEntry] {
        var entries: [FrontMatterEntry] = []
        var currentSection: String?

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty || trimmed.hasPrefix("#") {
                continue
            }
            if trimmed.hasPrefix("[") && trimmed.hasSuffix("]") {
                let sec = String(trimmed.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces)
                if !sec.isEmpty {
                    currentSection = sec
                }
                continue
            }
            guard let eqIdx = trimmed.firstIndex(of: "=") else {
                continue
            }
            let rawKey = unquoteScalar(String(trimmed[..<eqIdx]).trimmingCharacters(in: .whitespaces))
            guard !rawKey.isEmpty else { continue }
            let fullKey = currentSection.map { "\($0).\(rawKey)" } ?? rawKey
            let rawVal = String(trimmed[trimmed.index(after: eqIdx)...]).trimmingCharacters(in: .whitespaces)

            if rawVal.hasPrefix("[") && rawVal.hasSuffix("]") {
                entries.append(FrontMatterEntry(key: fullKey, value: "", items: parseInlineArray(rawVal)))
            } else {
                entries.append(FrontMatterEntry(key: fullKey, value: unquoteScalar(rawVal), items: []))
            }
        }
        return entries
    }

    private static func parseInlineArray(_ raw: String) -> [String] {
        let inner = String(raw.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces)
        guard !inner.isEmpty else { return [] }
        var items: [String] = []
        var current = ""
        var quote: Character?
        var escaped = false

        for ch in inner {
            if let q = quote {
                if escaped {
                    current.append(ch)
                    escaped = false
                } else if ch == "\\" {
                    escaped = true
                } else if ch == q {
                    quote = nil
                } else {
                    current.append(ch)
                }
            } else if ch == "\"" || ch == "'" {
                quote = ch
            } else if ch == "," {
                let cleaned = unquoteScalar(current.trimmingCharacters(in: .whitespaces))
                if !cleaned.isEmpty {
                    items.append(cleaned)
                }
                current = ""
            } else {
                current.append(ch)
            }
        }
        let last = unquoteScalar(current.trimmingCharacters(in: .whitespaces))
        if !last.isEmpty {
            items.append(last)
        }
        return items
    }

    private static func unquoteScalar(_ raw: String) -> String {
        let s = raw.trimmingCharacters(in: .whitespaces)
        if s.count >= 2 {
            if (s.hasPrefix("\"") && s.hasSuffix("\"")) || (s.hasPrefix("'") && s.hasSuffix("'")) {
                return String(s.dropFirst().dropLast())
            }
        }
        return s
    }

    private static func renderFrontMatterCard(_ fm: ExtractedFrontMatter) -> String {
        var rows = ""
        rows.reserveCapacity(fm.entries.count * 80)

        for entry in fm.entries {
            let valHTML: String
            if !entry.items.isEmpty {
                let pills = entry.items
                    .map { "<span class=\"fm-pill\">\(HTMLTextEscaper.escape($0))</span>" }
                    .joined(separator: " ")
                valHTML = "<div class=\"fm-pills\">\(pills)</div>"
            } else if entry.value.isEmpty {
                valHTML = "<span class=\"fm-empty\">—</span>"
            } else {
                valHTML = HTMLTextEscaper.escape(entry.value)
            }
            rows.append("<tr><th class=\"fm-key\">\(HTMLTextEscaper.escape(entry.key))</th><td class=\"fm-val\">\(valHTML)</td></tr>\n")
        }

        return """
        <section class="frontmatter-card" aria-label="\(fm.format.rawValue) Front Matter">
          <div class="frontmatter-head">
            <span class="frontmatter-badge">\(fm.format.rawValue) Front Matter</span>
          </div>
          <table class="frontmatter-table">
            <tbody>
            \(rows)
            </tbody>
          </table>
        </section>
        """
    }

    private struct Visitor: MarkupVisitor {
        typealias Result = String

        mutating func defaultVisit(_ markup: any Markup) -> String {
            renderChildren(of: markup)
        }

        private mutating func renderChildren(of markup: any Markup) -> String {
            var out = ""
            for child in markup.children {
                out.append(visit(child))
            }
            return out
        }

        mutating func visitDocument(_ document: Document) -> String {
            renderChildren(of: document)
        }

        mutating func visitHeading(_ heading: Heading) -> String {
            let level = min(max(heading.level, 1), 6)
            let inner = renderChildren(of: heading)
            return "<h\(level)>\(inner)</h\(level)>\n"
        }

        mutating func visitParagraph(_ paragraph: Paragraph) -> String {
            let inner = renderChildren(of: paragraph)
            // Inside tight list items, avoid extra paragraph wrapper margins via CSS `li > p`
            return "<p>\(inner)</p>\n"
        }

        mutating func visitText(_ text: Text) -> String {
            HTMLTextEscaper.escape(text.string)
        }

        mutating func visitSoftBreak(_ softBreak: SoftBreak) -> String {
            "\n"
        }

        mutating func visitLineBreak(_ lineBreak: LineBreak) -> String {
            "<br>\n"
        }

        mutating func visitInlineCode(_ inlineCode: InlineCode) -> String {
            "<code>\(HTMLTextEscaper.escape(inlineCode.code))</code>"
        }

        mutating func visitStrong(_ strong: Strong) -> String {
            "<strong>\(renderChildren(of: strong))</strong>"
        }

        mutating func visitEmphasis(_ emphasis: Emphasis) -> String {
            "<em>\(renderChildren(of: emphasis))</em>"
        }

        mutating func visitStrikethrough(_ strikethrough: Strikethrough) -> String {
            "<del>\(renderChildren(of: strikethrough))</del>"
        }

        mutating func visitBlockQuote(_ blockQuote: BlockQuote) -> String {
            "<blockquote>\n\(renderChildren(of: blockQuote))</blockquote>\n"
        }

        mutating func visitThematicBreak(_ thematicBreak: ThematicBreak) -> String {
            "<hr>\n"
        }

        mutating func visitUnorderedList(_ unorderedList: UnorderedList) -> String {
            "<ul>\n\(renderChildren(of: unorderedList))</ul>\n"
        }

        mutating func visitOrderedList(_ orderedList: OrderedList) -> String {
            let startAttr = orderedList.startIndex == 1 ? "" : " start=\"\(orderedList.startIndex)\""
            return "<ol\(startAttr)>\n\(renderChildren(of: orderedList))</ol>\n"
        }

        mutating func visitListItem(_ listItem: ListItem) -> String {
            if let checkbox = listItem.checkbox {
                let isChecked = (checkbox == .checked)
                let cls = isChecked ? "task-box checked" : "task-box"
                let svg = isChecked
                    ? #"<svg viewBox="0 0 16 16" aria-hidden="true"><rect x="1.5" y="1.5" width="13" height="13" rx="3.5" class="box-fill"/><path d="M4.5 8.2L7 10.7L11.6 5.5" class="box-tick"/></svg>"#
                    : #"<svg viewBox="0 0 16 16" aria-hidden="true"><rect x="1.5" y="1.5" width="13" height="13" rx="3.5" class="box-empty"/></svg>"#
                return "<li class=\"task-item\"><span class=\"\(cls)\">\(svg)</span><div class=\"task-body\">\(renderChildren(of: listItem))</div></li>\n"
            }
            return "<li>\(renderChildren(of: listItem))</li>\n"
        }

        mutating func visitCodeBlock(_ codeBlock: CodeBlock) -> String {
            let rawLang = codeBlock.language?
                .split(whereSeparator: { $0 == " " || $0 == "\t" })
                .first
                .map(String.init) ?? ""
            let cleanedLang = rawLang.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

            // Strip trailing single newline added by cmark code block parser
            var source = codeBlock.code
            if source.hasSuffix("\n") {
                source.removeLast()
            }

            let resolvedLang = Self.resolveFenceLanguage(cleanedLang)
            let highlighted = CodeHighlighter.highlight(code: source, language: resolvedLang)
            let badgeLabel = cleanedLang.isEmpty ? "" : "<div class=\"fence-header\"><span>\(HTMLTextEscaper.escape(resolvedLang.displayName))</span></div>"

            return """
            <div class="fence-block">
              \(badgeLabel)
              <pre><code>\(highlighted.joinedPreformattedHTML)</code></pre>
            </div>
            """
        }

        mutating func visitLink(_ link: Link) -> String {
            let inner = renderChildren(of: link)
            let dest = (link.destination ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard Self.isSafeHref(dest) else {
                return inner
            }
            return "<a href=\"\(HTMLTextEscaper.escape(dest))\">\(inner)</a>"
        }

        mutating func visitImage(_ image: Image) -> String {
            let altText = image.plainText.isEmpty ? "Image" : image.plainText
            let src = (image.source ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if src.hasPrefix("data:image/") {
                return "<img src=\"\(HTMLTextEscaper.escape(src))\" alt=\"\(HTMLTextEscaper.escape(altText))\">"
            }
            // Offline QuickLook sandbox blocks remote network image tracking; render a clean inline placeholder pill.
            let caption = src.isEmpty ? altText : "\(altText) (\(src))"
            return "<span class=\"offline-img-pill\">\(HTMLTextEscaper.escape(caption))</span>"
        }

        mutating func visitHTMLBlock(_ html: HTMLBlock) -> String {
            // Escape raw HTML blocks so untrusted Markdown files cannot execute arbitrary DOM/script payloads.
            "<pre class=\"raw-html-block\"><code>\(HTMLTextEscaper.escape(html.rawHTML))</code></pre>\n"
        }

        mutating func visitInlineHTML(_ inlineHTML: InlineHTML) -> String {
            let tag = inlineHTML.rawHTML.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if tag == "<br>" || tag == "<br/>" || tag == "<br />" {
                return "<br>"
            }
            return "<code>\(HTMLTextEscaper.escape(inlineHTML.rawHTML))</code>"
        }

        // MARK: - GFM Tables

        mutating func visitTable(_ table: Table) -> String {
            let alignments = table.columnAlignments
            var html = "<div class=\"table-wrap\"><table>\n"

            let headCells = Array(table.head.cells)
            if !headCells.isEmpty {
                html += "<thead><tr>"
                for (colIdx, cell) in headCells.enumerated() {
                    let alignStyle = Self.alignmentAttr(colIdx < alignments.count ? alignments[colIdx] : nil)
                    html += "<th\(alignStyle)>\(renderChildren(of: cell))</th>"
                }
                html += "</tr></thead>\n"
            }

            let rows = Array(table.body.rows)
            if !rows.isEmpty {
                html += "<tbody>\n"
                for row in rows {
                    html += "<tr>"
                    for (colIdx, cell) in row.cells.enumerated() {
                        let alignStyle = Self.alignmentAttr(colIdx < alignments.count ? alignments[colIdx] : nil)
                        html += "<td\(alignStyle)>\(renderChildren(of: cell))</td>"
                    }
                    html += "</tr>\n"
                }
                html += "</tbody>\n"
            }

            html += "</table></div>\n"
            return html
        }

        private static func alignmentAttr(_ align: Table.ColumnAlignment?) -> String {
            switch align {
            case .left: return " style=\"text-align:left\""
            case .center: return " style=\"text-align:center\""
            case .right: return " style=\"text-align:right\""
            case nil: return ""
            }
        }

        private static func isSafeHref(_ href: String) -> Bool {
            let lower = href.lowercased()
            if lower.hasPrefix("javascript:") || lower.hasPrefix("vbscript:") || lower.hasPrefix("data:") {
                return false
            }
            return !lower.isEmpty
        }

        private static func resolveFenceLanguage(_ token: String) -> LanguageDefinition {
            guard !token.isEmpty else { return LanguageCatalog.plainText }
            let aliases: [String: String] = [
                "js": "javascript",
                "jsx": "javascript",
                "ts": "typescript",
                "py": "python",
                "rb": "ruby",
                "rs": "rust",
                "sh": "bash",
                "shell": "bash",
                "zsh": "bash",
                "console": "bash",
                "yml": "yaml",
                "md": "markdown",
                "c++": "cpp",
                "objc": "cpp",
                "objective-c": "cpp",
                "docker": "dockerfile",
                "env": "dotenv",
                "ini": "dotenv",
                "make": "makefile",
                "patch": "diff",
                "xml": "html",
            ]
            if let mapped = aliases[token], let lang = LanguageCatalog.language(forID: mapped) {
                return lang
            }
            if let byID = LanguageCatalog.language(forID: token) {
                return byID
            }
            if let byExt = LanguageCatalog.language(forExtension: token) {
                return byExt
            }
            return LanguageCatalog.plainText
        }
    }
}
