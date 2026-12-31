import Foundation
import SwiftTreeSitter
import TreeSitterBash
import TreeSitterC
import TreeSitterCPP
import TreeSitterCSS
import TreeSitterDockerfile
import TreeSitterGo
import TreeSitterHTML
import TreeSitterJSON
import TreeSitterJavaScript
import TreeSitterMarkdown
import TreeSitterPython
import TreeSitterRuby
import TreeSitterRust
import TreeSitterSwift
import TreeSitterTOML
import TreeSitterTSX
import TreeSitterTypeScript
import TreeSitterYAML

private final class BundleAnchor {}

public struct HighlightedCodeOutput: Equatable, Sendable {
    /// One HTML fragment per line (ready to wrap in table rows or `<pre><code>`).
    public let lineHTMLs: [String]
    public let usedEngine: String

    public init(lineHTMLs: [String], usedEngine: String) {
        self.lineHTMLs = lineHTMLs
        self.usedEngine = usedEngine
    }

    public var joinedPreformattedHTML: String {
        lineHTMLs.joined(separator: "\n")
    }
}

public enum CodeHighlighter {
    /// Caps inline HTML syntax `<span>` count per preview so large/minified files
    /// (300 KB+ JS userscripts, `.min.js`, `.js.map`) open and toggle wrap instantaneously in WebKit.
    public static let maxSyntaxSpans = 12_000
    /// Caps raw Tree-sitter captures collected before deduplication so huge ASTs never stall query resolution.
    private static let maxRawCaptures = 24_000
    /// Wall-clock budget for lazy Tree-sitter query iteration (seconds).
    private static let queryTimeBudgetSeconds: TimeInterval = 0.12

    private static let cacheLock = NSLock()
    nonisolated(unsafe) private static var configCache: [String: (Language, Query)] = [:]

    public static func highlight(
        code: String,
        language: LanguageDefinition
    ) -> HighlightedCodeOutput {
        guard !code.isEmpty else {
            return HighlightedCodeOutput(lineHTMLs: [""], usedEngine: "empty")
        }

        switch language.engine {
        case .treeSitter(let grammarID):
            if let spans = highlightWithTreeSitter(code: code, grammarID: grammarID) {
                let lines = renderSpansIntoLines(code: code, spans: spans)
                return HighlightedCodeOutput(lineHTMLs: lines, usedEngine: "tree-sitter:\(grammarID)")
            }
            let plainLines = code.split(separator: "\n", omittingEmptySubsequences: false).map(HTMLTextEscaper.escape)
            return HighlightedCodeOutput(lineHTMLs: plainLines, usedEngine: "plain-fallback")

        case .lexical(let family):
            let lines = LexicalHighlighter.highlightLines(code: code, family: family)
            return HighlightedCodeOutput(lineHTMLs: lines, usedEngine: "lexical:\(family.rawValue)")

        case .plainText:
            let plainLines = code.split(separator: "\n", omittingEmptySubsequences: false).map(HTMLTextEscaper.escape)
            return HighlightedCodeOutput(lineHTMLs: plainLines, usedEngine: "plain")
        }
    }

    // MARK: - Tree-sitter Execution

    private static func highlightWithTreeSitter(code: String, grammarID: String) -> [HighlightSpan]? {
        guard let (language, query) = loadGrammarAndQuery(grammarID: grammarID) else {
            return nil
        }

        let parser = Parser()
        parser.timeout = 0.15
        do {
            try parser.setLanguage(language)
        } catch {
            return nil
        }

        guard let tree = parser.parse(code) else {
            return nil
        }

        let cursor = query.execute(in: tree)
        let resolved = cursor.resolve(with: .init(string: code))

        var rawSpans: [HighlightSpan] = []
        rawSpans.reserveCapacity(min(Self.maxRawCaptures, max(64, code.utf8.count / 16)))

        let utf16Count = code.utf16.count
        let deadline = CFAbsoluteTimeGetCurrent() + Self.queryTimeBudgetSeconds
        var processedMatches = 0

        // Lazily iterate matches and stop immediately once span or time budget is reached
        // instead of eagerly resolving tens of thousands of regex predicates on 300 KB+ files.
        for match in resolved {
            processedMatches += 1
            if (processedMatches & 0xFF) == 0 && CFAbsoluteTimeGetCurrent() >= deadline {
                break
            }

            for capture in match.captures {
                guard let name = capture.name else { continue }
                let r = capture.range
                guard r.location != NSNotFound,
                      r.length > 0,
                      r.location >= 0,
                      r.location + r.length <= utf16Count,
                      let role = TokenRole.fromTreeSitterCapture(name)
                else {
                    continue
                }
                rawSpans.append(HighlightSpan(range: r, role: role))
                if rawSpans.count >= Self.maxRawCaptures {
                    break
                }
            }

            if rawSpans.count >= Self.maxRawCaptures {
                break
            }
        }

        return normalizeNonOverlappingSpans(rawSpans)
    }

    private static func normalizeNonOverlappingSpans(_ spans: [HighlightSpan]) -> [HighlightSpan] {
        guard spans.count > 1 else { return spans }

        // Sort by start ascending; for ties, prefer smaller inner token or higher role priority.
        let sorted = spans.sorted { lhs, rhs in
            if lhs.range.location != rhs.range.location {
                return lhs.range.location < rhs.range.location
            }
            if lhs.role.priority != rhs.role.priority {
                return lhs.role.priority > rhs.role.priority
            }
            return lhs.range.length < rhs.range.length
        }

        var result: [HighlightSpan] = []
        result.reserveCapacity(min(sorted.count, Self.maxSyntaxSpans))
        var currentEnd = 0

        for span in sorted {
            if result.count >= Self.maxSyntaxSpans {
                break
            }
            let start = span.range.location
            let end = start + span.range.length
            if end <= currentEnd {
                continue
            }
            if start < currentEnd {
                let trimmedStart = currentEnd
                let trimmedLen = end - trimmedStart
                if trimmedLen > 0 {
                    result.append(HighlightSpan(range: NSRange(location: trimmedStart, length: trimmedLen), role: span.role))
                    currentEnd = end
                }
            } else {
                result.append(span)
                currentEnd = end
            }
        }

        return result
    }

    // MARK: - Line-by-Line HTML Emission

    private static func renderSpansIntoLines(code: String, spans: [HighlightSpan]) -> [String] {
        let utf16Units = Array(code.utf16)
        let totalLen = utf16Units.count

        // Compute UTF-16 ranges for each line split by '\n' using a contiguous Swift buffer
        var lineRanges: [NSRange] = []
        lineRanges.reserveCapacity(max(16, totalLen / 40))
        var lineStart = 0
        for idx in 0..<totalLen {
            if utf16Units[idx] == 0x000A { // '\n'
                lineRanges.append(NSRange(location: lineStart, length: idx - lineStart))
                lineStart = idx + 1
            }
        }
        lineRanges.append(NSRange(location: lineStart, length: totalLen - lineStart))

        @inline(__always)
        func escapedUTF16Slice(_ start: Int, _ end: Int) -> String {
            guard end > start else { return "" }
            let slice = utf16Units[start..<end]
            var needsEscape = false
            for u in slice {
                if u == 0x26 || u == 0x3C || u == 0x3E || u == 0x22 || u == 0x27 {
                    needsEscape = true
                    break
                }
            }
            let text = String(decoding: slice, as: UTF16.self)
            return needsEscape ? HTMLTextEscaper.escape(text) : text
        }

        var outputLines: [String] = []
        outputLines.reserveCapacity(lineRanges.count)

        var spanIdx = 0
        let spanCount = spans.count

        for lineRange in lineRanges {
            let lineEnd = lineRange.location + lineRange.length
            if lineRange.length == 0 {
                outputLines.append("")
                continue
            }

            // Advance past spans ending before this line
            while spanIdx < spanCount && (spans[spanIdx].range.location + spans[spanIdx].range.length) <= lineRange.location {
                spanIdx += 1
            }

            // Fast path: line has no overlapping syntax spans
            if spanIdx >= spanCount || spans[spanIdx].range.location >= lineEnd {
                outputLines.append(escapedUTF16Slice(lineRange.location, lineEnd))
                continue
            }

            var html = ""
            html.reserveCapacity(lineRange.length + 32)
            var cursor = lineRange.location
            var localIdx = spanIdx

            while localIdx < spanCount {
                let span = spans[localIdx]
                let sStart = span.range.location
                let sEnd = sStart + span.range.length
                if sStart >= lineEnd {
                    break
                }

                let clampedStart = max(sStart, cursor)
                let clampedEnd = min(sEnd, lineEnd)

                if clampedStart > cursor {
                    html.append(escapedUTF16Slice(cursor, clampedStart))
                }

                if clampedEnd > clampedStart {
                    html.append("<span class=\"\(span.role.rawValue)\">")
                    html.append(escapedUTF16Slice(clampedStart, clampedEnd))
                    html.append("</span>")
                    cursor = clampedEnd
                }

                if sEnd <= lineEnd {
                    localIdx += 1
                } else {
                    // Span continues onto the next line; keep spanIdx so next line picks it up.
                    break
                }
            }

            if cursor < lineEnd {
                html.append(escapedUTF16Slice(cursor, lineEnd))
            }

            spanIdx = localIdx
            outputLines.append(html)
        }

        return outputLines
    }

    // MARK: - Grammar & Query Loading

    private struct GrammarSpec {
        let language: Language
        /// Ordered list of `(bundleName, queryRelativeFile)` sources to combine (primary + inherited base).
        let querySources: [(bundle: String, file: String)]
    }

    private static func loadGrammarAndQuery(grammarID: String) -> (Language, Query)? {
        cacheLock.lock()
        if let cached = configCache[grammarID] {
            cacheLock.unlock()
            return cached
        }
        cacheLock.unlock()

        guard let spec = grammarSpec(for: grammarID) else {
            return nil
        }

        var queryParts: [String] = []
        for source in spec.querySources {
            if let text = readQueryFile(bundleName: source.bundle, relativeFile: source.file) {
                queryParts.append(text)
            }
        }
        guard !queryParts.isEmpty else {
            return nil
        }

        // Try combined query first; if inherited query contains an incompatible node name, compile stanza-by-stanza or primary query.
        let combinedText = queryParts.joined(separator: "\n\n")
        let compiledQuery: Query?
        if let q = try? Query(language: spec.language, data: Data(combinedText.utf8)) {
            compiledQuery = q
        } else {
            compiledQuery = compileCompatibleQueryParts(queryParts, language: spec.language)
        }

        guard let query = compiledQuery else {
            return nil
        }

        cacheLock.lock()
        configCache[grammarID] = (spec.language, query)
        cacheLock.unlock()
        return (spec.language, query)
    }

    private static func compileCompatibleQueryParts(_ parts: [String], language: Language) -> Query? {
        // First try just the last/primary query file if available, or filter valid top-level S-expressions.
        var validExpressions: [String] = []
        for part in parts {
            if (try? Query(language: language, data: Data(part.utf8))) != nil {
                validExpressions.append(part)
            } else {
                for expr in splitTopLevelSExpressions(part) {
                    if (try? Query(language: language, data: Data(expr.utf8))) != nil {
                        validExpressions.append(expr)
                    }
                }
            }
        }
        guard !validExpressions.isEmpty else { return nil }
        let merged = validExpressions.joined(separator: "\n")
        return try? Query(language: language, data: Data(merged.utf8))
    }

    private static func splitTopLevelSExpressions(_ source: String) -> [String] {
        var chunks: [String] = []
        var current = ""
        var depth = 0
        var inString = false
        var isEscaped = false
        var inComment = false

        for ch in source {
            if inComment {
                current.append(ch)
                if ch == "\n" {
                    inComment = false
                    if depth == 0 {
                        chunks.append(current)
                        current = ""
                    }
                }
                continue
            }
            if inString {
                current.append(ch)
                if isEscaped {
                    isEscaped = false
                } else if ch == "\\" {
                    isEscaped = true
                } else if ch == "\"" {
                    inString = false
                }
                continue
            }

            if ch == ";" {
                inComment = true
                current.append(ch)
                continue
            }
            if ch == "\"" {
                inString = true
                current.append(ch)
                continue
            }
            if ch == "(" || ch == "[" {
                depth += 1
                current.append(ch)
            } else if ch == ")" || ch == "]" {
                depth = max(0, depth - 1)
                current.append(ch)
            } else if ch == "\n" && depth == 0 {
                current.append(ch)
                let trimmed = current.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty && !trimmed.hasPrefix(";") && trimmed.contains("@") {
                    chunks.append(current)
                    current = ""
                }
            } else {
                current.append(ch)
            }
        }

        let trimmed = current.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty && trimmed.contains("@") {
            chunks.append(current)
        }
        return chunks
    }

    private static func grammarSpec(for id: String) -> GrammarSpec? {
        switch id {
        case "json":
            return GrammarSpec(
                language: Language(tree_sitter_json()),
                querySources: [("TreeSitterJSON_TreeSitterJSON", "highlights.scm")]
            )
        case "yaml":
            return GrammarSpec(
                language: Language(tree_sitter_yaml()),
                querySources: [("TreeSitterYAML_TreeSitterYAML", "highlights.scm")]
            )
        case "toml":
            return GrammarSpec(
                language: Language(tree_sitter_toml()),
                querySources: [("TreeSitterTOML_TreeSitterTOML", "highlights.scm")]
            )
        case "dockerfile":
            return GrammarSpec(
                language: Language(tree_sitter_dockerfile()),
                querySources: [("TreeSitterDockerfile_TreeSitterDockerfile", "highlights.scm")]
            )
        case "markdown":
            return GrammarSpec(
                language: Language(tree_sitter_markdown()),
                querySources: [("TreeSitterMarkdown_TreeSitterMarkdown", "highlights.scm")]
            )
        case "swift":
            return GrammarSpec(
                language: Language(tree_sitter_swift()),
                querySources: [("TreeSitterSwift_TreeSitterSwift", "highlights.scm")]
            )
        case "rust":
            return GrammarSpec(
                language: Language(tree_sitter_rust()),
                querySources: [("TreeSitterRust_TreeSitterRust", "highlights.scm")]
            )
        case "go":
            return GrammarSpec(
                language: Language(tree_sitter_go()),
                querySources: [("TreeSitterGo_TreeSitterGo", "highlights.scm")]
            )
        case "python":
            return GrammarSpec(
                language: Language(tree_sitter_python()),
                querySources: [("TreeSitterPython_TreeSitterPython", "highlights.scm")]
            )
        case "javascript":
            return GrammarSpec(
                language: Language(tree_sitter_javascript()),
                querySources: [
                    ("TreeSitterJavaScript_TreeSitterJavaScript", "highlights.scm"),
                    ("TreeSitterJavaScript_TreeSitterJavaScript", "highlights-jsx.scm"),
                ]
            )
        case "typescript":
            return GrammarSpec(
                language: Language(tree_sitter_typescript()),
                querySources: [
                    ("TreeSitterJavaScript_TreeSitterJavaScript", "highlights.scm"),
                    ("TreeSitterTypeScript_TreeSitterTypeScript", "highlights.scm"),
                ]
            )
        case "tsx":
            return GrammarSpec(
                language: Language(tree_sitter_tsx()),
                querySources: [
                    ("TreeSitterJavaScript_TreeSitterJavaScript", "highlights.scm"),
                    ("TreeSitterJavaScript_TreeSitterJavaScript", "highlights-jsx.scm"),
                    ("TreeSitterTypeScript_TreeSitterTypeScript", "highlights.scm"),
                ]
            )
        case "bash":
            return GrammarSpec(
                language: Language(tree_sitter_bash()),
                querySources: [("TreeSitterBash_TreeSitterBash", "highlights.scm")]
            )
        case "html":
            return GrammarSpec(
                language: Language(tree_sitter_html()),
                querySources: [("TreeSitterHTML_TreeSitterHTML", "highlights.scm")]
            )
        case "css":
            return GrammarSpec(
                language: Language(tree_sitter_css()),
                querySources: [("TreeSitterCSS_TreeSitterCSS", "highlights.scm")]
            )
        case "c":
            return GrammarSpec(
                language: Language(tree_sitter_c()),
                querySources: [("TreeSitterC_TreeSitterC", "highlights.scm")]
            )
        case "cpp":
            return GrammarSpec(
                language: Language(tree_sitter_cpp()),
                querySources: [
                    ("TreeSitterC_TreeSitterC", "highlights.scm"),
                    ("TreeSitterCPP_TreeSitterCPP", "highlights.scm"),
                ]
            )
        case "ruby":
            return GrammarSpec(
                language: Language(tree_sitter_ruby()),
                querySources: [("TreeSitterRuby_TreeSitterRuby", "highlights.scm")]
            )
        default:
            return nil
        }
    }

    /// Resolves Tree-sitter SPM resource bundles across Host App, `.appex` plugins, and `swift test`.
    private static func readQueryFile(bundleName: String, relativeFile: String) -> String? {
        guard let bundleURL = locateResourceBundleURL(named: bundleName) else {
            return nil
        }
        let candidates = [
            bundleURL.appendingPathComponent("queries/\(relativeFile)"),
            bundleURL.appendingPathComponent("Contents/Resources/queries/\(relativeFile)"),
            bundleURL.appendingPathComponent(relativeFile),
            bundleURL.appendingPathComponent("Contents/Resources/\(relativeFile)"),
        ]
        for url in candidates where FileManager.default.isReadableFile(atPath: url.path) {
            if let content = try? String(contentsOf: url, encoding: .utf8) {
                return content
            }
        }
        return nil
    }

    private static func locateResourceBundleURL(named bundleName: String) -> URL? {
        var searchBundles: [Bundle] = [Bundle.main, Bundle(for: BundleAnchor.self)]
        // When running inside `DevLook.app/Contents/PlugIns/*.appex`, also check the parent `DevLook.app` bundle
        let mainURL = Bundle.main.bundleURL
        if mainURL.pathExtension == "appex" {
            let hostAppURL = mainURL
                .deletingLastPathComponent() // PlugIns
                .deletingLastPathComponent() // Contents
                .deletingLastPathComponent() // DevLook.app
            if let hostBundle = Bundle(url: hostAppURL) {
                searchBundles.append(hostBundle)
            }
        }
        searchBundles.append(contentsOf: Bundle.allFrameworks)
        searchBundles.append(contentsOf: Bundle.allBundles)

        var visited = Set<URL>()
        for bundle in searchBundles {
            let bURL = bundle.bundleURL.standardizedFileURL
            guard !visited.contains(bURL) else { continue }
            visited.insert(bURL)

            if let direct = bundle.url(forResource: bundleName, withExtension: "bundle") {
                return direct
            }
            let resourcesCandidate = bURL.appendingPathComponent("Contents/Resources/\(bundleName).bundle")
            if FileManager.default.fileExists(atPath: resourcesCandidate.path) {
                return resourcesCandidate
            }
            let sibling = bURL.deletingLastPathComponent().appendingPathComponent("\(bundleName).bundle")
            if FileManager.default.fileExists(atPath: sibling.path) {
                return sibling
            }
        }
        return nil
    }
}

// MARK: - Fast Lexical Highlighter for Long-Tail Config & Developer Formats

enum LexicalHighlighter {
    static func highlightLines(code: String, family: LexicalFamily) -> [String] {
        let rawLines = code.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        switch family {
        case .diff:
            return rawLines.map(highlightDiffLine)
        case .dotenv:
            return rawLines.map(highlightDotenvLine)
        case .makefile:
            return rawLines.map(highlightMakefileLine)
        case .sql:
            return rawLines.map { highlightKeywordLine($0, keywords: Self.sqlKeywords, lineComment: "--", hashComment: true) }
        case .sshKey:
            return rawLines.map(highlightSSHKeyLine)
        case .cfamily:
            return rawLines.map { highlightKeywordLine($0, keywords: Self.cFamilyKeywords, lineComment: "//", hashComment: true) }
        }
    }

    private static func span(_ role: TokenRole, _ text: String) -> String {
        "<span class=\"\(role.rawValue)\">\(HTMLTextEscaper.escape(text))</span>"
    }

    private static func highlightDiffLine(_ line: String) -> String {
        if line.hasPrefix("+++") || line.hasPrefix("---") || line.hasPrefix("diff ") || line.hasPrefix("index ") {
            return span(.heading, line)
        }
        if line.hasPrefix("@@") {
            return span(.function, line)
        }
        if line.hasPrefix("+") {
            return span(.addition, line)
        }
        if line.hasPrefix("-") {
            return span(.deletion, line)
        }
        return HTMLTextEscaper.escape(line)
    }

    private static func isOpenSSHKeyTypeToken(_ token: Substring) -> Bool {
        token.hasPrefix("ssh-")
            || token.hasPrefix("ecdsa-sha2-")
            || token.hasPrefix("sk-ssh-")
            || token.hasPrefix("sk-ecdsa-")
            || token.hasSuffix("-cert-v01@openssh.com")
    }

    private static func highlightSSHKeyLine(_ line: String) -> String {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty {
            return ""
        }
        if trimmed.hasPrefix("#") {
            return span(.comment, line)
        }
        if (trimmed.hasPrefix("-----BEGIN ") && trimmed.hasSuffix("-----"))
            || (trimmed.hasPrefix("-----END ") && trimmed.hasSuffix("-----"))
            || (trimmed.hasPrefix("---- BEGIN ") && trimmed.hasSuffix("----"))
            || (trimmed.hasPrefix("---- END ") && trimmed.hasSuffix("----"))
        {
            return span(.heading, line)
        }

        // Split into whitespace-delimited tokens while locating `<key-type> <base64> [comment...]`
        var tokenRanges: [Range<String.Index>] = []
        var idx = line.startIndex
        while idx < line.endIndex {
            while idx < line.endIndex && (line[idx] == " " || line[idx] == "\t") {
                idx = line.index(after: idx)
            }
            guard idx < line.endIndex else { break }
            let start = idx
            while idx < line.endIndex && line[idx] != " " && line[idx] != "\t" {
                idx = line.index(after: idx)
            }
            tokenRanges.append(start..<idx)
        }

        if let keyTypePos = tokenRanges.firstIndex(where: { isOpenSSHKeyTypeToken(line[$0]) }) {
            let typeRange = tokenRanges[keyTypePos]
            var out = ""

            // Optional prefix options or known_hosts hostnames before key type
            if typeRange.lowerBound > line.startIndex {
                out += span(.attribute, String(line[..<typeRange.lowerBound]))
            }
            out += span(.keyword, String(line[typeRange]))

            if keyTypePos + 1 < tokenRanges.count {
                let blobRange = tokenRanges[keyTypePos + 1]
                out += HTMLTextEscaper.escape(line[typeRange.upperBound..<blobRange.lowerBound])
                out += span(.string, String(line[blobRange]))

                // Optional trailing comment (e.g. `user@host`)
                if blobRange.upperBound < line.endIndex {
                    out += span(.function, String(line[blobRange.upperBound...]))
                }
            } else if typeRange.upperBound < line.endIndex {
                out += HTMLTextEscaper.escape(line[typeRange.upperBound...])
            }
            return out
        }

        // RFC 4716 / PGP header metadata lines (e.g. `Comment: "2048-bit RSA"`)
        if let colonIdx = line.firstIndex(of: ":"), !trimmed.contains(" ") || line[..<colonIdx].allSatisfy({ $0.isLetter || $0 == "-" }) {
            let keyPart = String(line[..<colonIdx])
            if !keyPart.isEmpty, keyPart.allSatisfy({ $0.isASCII && ($0.isLetter || $0 == "-") }) {
                let afterColon = line.index(after: colonIdx)
                return span(.property, keyPart)
                    + span(.operatorPunct, ":")
                    + span(.function, String(line[afterColon...]))
            }
        }

        // Pure Base64 body line inside PEM / PGP / SSH2 armored blocks
        return span(.string, line)
    }

    private static func highlightDotenvLine(_ line: String) -> String {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("#") || trimmed.hasPrefix(";") {
            return span(.comment, line)
        }
        if trimmed.hasPrefix("[") && trimmed.hasSuffix("]") {
            return span(.heading, line)
        }
        // Optional `export ` prefix + KEY = VALUE
        if let eqIdx = line.firstIndex(of: "=") ?? line.firstIndex(of: ":") {
            let lhs = String(line[..<eqIdx])
            let sep = String(line[eqIdx])
            let rhs = String(line[line.index(after: eqIdx)...])

            var lhsHTML = ""
            if lhs.hasPrefix("export ") {
                lhsHTML += span(.keyword, "export") + " " + span(.property, String(lhs.dropFirst(7)))
            } else {
                lhsHTML += span(.property, lhs)
            }
            return lhsHTML + span(.operatorPunct, sep) + highlightConfigValue(rhs)
        }
        return HTMLTextEscaper.escape(line)
    }

    private static func highlightConfigValue(_ rhs: String) -> String {
        let trimmed = rhs.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty {
            return HTMLTextEscaper.escape(rhs)
        }
        if (trimmed.hasPrefix("\"") && trimmed.hasSuffix("\"")) || (trimmed.hasPrefix("'") && trimmed.hasSuffix("'")) {
            return span(.string, rhs)
        }
        let lower = trimmed.lowercased()
        if ["true", "false", "yes", "no", "null", "none", "on", "off"].contains(lower) {
            return span(.constant, rhs)
        }
        if Double(trimmed) != nil {
            return span(.number, rhs)
        }
        if let hashRange = rhs.range(of: " #") {
            let valPart = String(rhs[..<hashRange.lowerBound])
            let cmtPart = String(rhs[hashRange.lowerBound...])
            return span(.string, valPart) + span(.comment, cmtPart)
        }
        return span(.string, rhs)
    }

    private static func highlightMakefileLine(_ line: String) -> String {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("#") {
            return span(.comment, line)
        }
        if !line.hasPrefix("\t"), let colonIdx = line.firstIndex(of: ":"), !trimmed.contains("=") {
            let target = String(line[..<colonIdx])
            let rest = String(line[colonIdx...])
            return span(.function, target) + HTMLTextEscaper.escape(rest)
        }
        return highlightKeywordLine(line, keywords: Self.makeKeywords, lineComment: nil, hashComment: true)
    }

    private static func highlightKeywordLine(
        _ line: String,
        keywords: Set<String>,
        lineComment: String?,
        hashComment: Bool
    ) -> String {
        let chars = Array(line)
        let n = chars.count
        var i = 0
        var out = ""

        while i < n {
            let ch = chars[i]
            if hashComment && ch == "#" {
                out += span(.comment, String(chars[i..<n]))
                break
            }
            if let lc = lineComment, lc.count == 2, i + 1 < n {
                let two = String(chars[i...(i + 1)])
                if two == lc {
                    out += span(.comment, String(chars[i..<n]))
                    break
                }
            }
            if ch == "\"" || ch == "'" {
                let quote = ch
                var j = i + 1
                var escaped = false
                while j < n {
                    if escaped {
                        escaped = false
                    } else if chars[j] == "\\" {
                        escaped = true
                    } else if chars[j] == quote {
                        j += 1
                        break
                    }
                    j += 1
                }
                out += span(.string, String(chars[i..<j]))
                i = j
                continue
            }
            if ch.isNumber {
                var j = i + 1
                while j < n && (chars[j].isNumber || chars[j] == "." || chars[j] == "_" || chars[j].isHexDigit || chars[j] == "x") {
                    j += 1
                }
                out += span(.number, String(chars[i..<j]))
                i = j
                continue
            }
            if ch.isLetter || ch == "_" || ch == "@" {
                var j = i + 1
                while j < n && (chars[j].isLetter || chars[j].isNumber || chars[j] == "_") {
                    j += 1
                }
                let word = String(chars[i..<j])
                if word.hasPrefix("@") {
                    out += span(.attribute, word)
                } else if keywords.contains(word) || keywords.contains(word.lowercased()) {
                    out += span(.keyword, word)
                } else if let first = word.first, first.isUppercase {
                    out += span(.type, word)
                } else {
                    out += HTMLTextEscaper.escape(word)
                }
                i = j
                continue
            }
            out += HTMLTextEscaper.escape(String(ch))
            i += 1
        }

        return out
    }

    private static let makeKeywords: Set<String> = [
        "ifeq", "ifneq", "ifdef", "ifndef", "else", "endif", "include", "export",
        "override", "define", "endef", ".PHONY", "project", "add_executable", "add_library", "set",
    ]

    private static let sqlKeywords: Set<String> = [
        "select", "from", "where", "insert", "into", "values", "update", "set", "delete",
        "create", "table", "index", "view", "drop", "alter", "join", "left", "right", "inner",
        "outer", "on", "group", "by", "order", "having", "limit", "offset", "as", "and", "or",
        "not", "null", "primary", "key", "foreign", "references", "unique", "default", "distinct",
        "union", "all", "case", "when", "then", "else", "end", "exists", "in", "between", "like",
        "model", "datasource", "generator", "type", "query", "mutation", "enum", "true", "false",
    ]

    private static let cFamilyKeywords: Set<String> = [
        "abstract", "async", "await", "break", "case", "catch", "class", "const", "continue",
        "def", "default", "defer", "do", "else", "enum", "export", "extends", "false", "final",
        "finally", "fn", "for", "fun", "func", "function", "if", "implements", "import", "in",
        "interface", "internal", "let", "local", "match", "module", "mut", "namespace", "new",
        "nil", "null", "object", "override", "package", "private", "protected", "pub", "public",
        "resource", "return", "sealed", "static", "struct", "super", "switch", "this", "throw",
        "throws", "trait", "true", "try", "type", "use", "using", "val", "var", "variable",
        "virtual", "void", "when", "while", "with", "yield",
    ]
}
