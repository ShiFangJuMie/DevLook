import Foundation
import Markdown

/// Walks a `swift-markdown` (cmark-gfm) AST to emit sanitized, offline-safe HTML
/// with Tree-sitter syntax highlighting inside fenced code blocks.
public struct MarkdownHTMLRenderer {
    public static func renderHTMLBody(markdownSource: String) -> String {
        let document = Document(parsing: markdownSource)
        var visitor = Visitor()
        return visitor.visit(document)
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
