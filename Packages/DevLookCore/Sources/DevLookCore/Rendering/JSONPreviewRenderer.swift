import CoreFoundation
import Foundation

/// Renders valid JSON / JSONC / JSON5 / JSONL text into a lightweight, offline-safe
/// collapsible HTML tree with container counts and clickable JSONPath copy triggers.
public enum JSONPreviewRenderer {
    public struct RenderLabels: Sendable {
        public let expandAll: String
        public let collapseAll: String
        public let copyPathTitle: String
        public let copiedPathPrefix: String
        public let keysCount: @Sendable (Int) -> String
        public let itemsCount: @Sendable (Int) -> String
        public let recordsCount: @Sendable (Int) -> String

        public init(
            expandAll: String,
            collapseAll: String,
            copyPathTitle: String,
            copiedPathPrefix: String,
            keysCount: @escaping @Sendable (Int) -> String,
            itemsCount: @escaping @Sendable (Int) -> String,
            recordsCount: @escaping @Sendable (Int) -> String
        ) {
            self.expandAll = expandAll
            self.collapseAll = collapseAll
            self.copyPathTitle = copyPathTitle
            self.copiedPathPrefix = copiedPathPrefix
            self.keysCount = keysCount
            self.itemsCount = itemsCount
            self.recordsCount = recordsCount
        }
    }

    private static let maxRenderedNodes = 8_000
    private static let maxJSONLRecords = 400
    private static let defaultExpandedDepth = 2

    /// Attempts to build a collapsible JSON tree HTML body.
    /// Returns `nil` when the input is not parseable JSON/JSONL or exceeds the safe DOM node cap.
    public static func renderTreeHTML(
        source: String,
        effectiveFilename: String,
        labels: RenderLabels
    ) -> String? {
        let lowerName = effectiveFilename.lowercased()
        let isLineDelimited = lowerName.hasSuffix(".jsonl") || lowerName.hasSuffix(".ndjson")

        let rootObject: Any
        let isRecordList: Bool

        if isLineDelimited {
            guard let records = parseJSONLines(source) else {
                return nil
            }
            rootObject = records
            isRecordList = true
        } else if let parsed = parseSingleJSON(source) {
            rootObject = parsed
            isRecordList = false
        } else if let records = parseJSONLines(source), records.count > 1 {
            rootObject = records
            isRecordList = true
        } else {
            return nil
        }

        // Only bother showing a structured tree for objects or arrays (primitives don't benefit over source view)
        guard rootObject is [String: Any] || rootObject is [Any] else {
            return nil
        }

        var budget = NodeBudget(limit: maxRenderedNodes)
        let treeHTML = renderValue(
            rootObject,
            key: nil,
            jsonPath: "$",
            depth: 0,
            isTopLevelJSONL: isRecordList,
            labels: labels,
            budget: &budget
        )
        guard !budget.exceeded else {
            return nil
        }

        return """
        <div class="json-toolbar">
          <div class="json-toolbar-actions">
            <button type="button" class="json-mini-btn" onclick="setAllJsonDetails(true)">\(HTMLTextEscaper.escape(labels.expandAll))</button>
            <button type="button" class="json-mini-btn" onclick="setAllJsonDetails(false)">\(HTMLTextEscaper.escape(labels.collapseAll))</button>
          </div>
          <span id="json-path-toast" class="json-path-toast" aria-live="polite"></span>
        </div>
        <div class="json-tree">
        \(treeHTML)
        </div>
        """
    }

    // MARK: - Parsing (JSON / JSONC / JSON5-lite / JSONL)

    private static func parseSingleJSON(_ text: String) -> Any? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if let data = trimmed.data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
        {
            return obj
        }

        // Fallback: strip JSONC/JSON5 comments & trailing commas safely outside string literals.
        let cleaned = stripJSONCommentsAndTrailingCommas(trimmed)
        guard let cleanedData = cleaned.data(using: .utf8) else { return nil }
        return try? JSONSerialization.jsonObject(with: cleanedData, options: [.fragmentsAllowed])
    }

    private static func parseJSONLines(_ text: String) -> [Any]? {
        var records: [Any] = []
        let lines = text.split(separator: "\n", omittingEmptySubsequences: true)
        guard !lines.isEmpty else { return nil }

        for rawLine in lines {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty else { continue }
            guard records.count < maxJSONLRecords else {
                return nil
            }
            guard let parsed = parseSingleJSON(line) else {
                return nil
            }
            records.append(parsed)
        }
        return records.isEmpty ? nil : records
    }

    /// Strips `//` line comments, `/* ... */` block comments, and trailing commas before `}` or `]`
    /// while preserving string literals verbatim.
    static func stripJSONCommentsAndTrailingCommas(_ input: String) -> String {
        let chars = Array(input)
        let n = chars.count
        var noComments: [Character] = []
        noComments.reserveCapacity(n)

        var i = 0
        var inString = false
        var escaped = false

        while i < n {
            let c = chars[i]
            if inString {
                noComments.append(c)
                if escaped {
                    escaped = false
                } else if c == "\\" {
                    escaped = true
                } else if c == "\"" {
                    inString = false
                }
                i += 1
                continue
            }

            if c == "\"" {
                inString = true
                noComments.append(c)
                i += 1
                continue
            }

            // Line comment `// ...`
            if c == "/", i + 1 < n, chars[i + 1] == "/" {
                i += 2
                while i < n, chars[i] != "\n" {
                    i += 1
                }
                continue
            }

            // Block comment `/* ... */`
            if c == "/", i + 1 < n, chars[i + 1] == "*" {
                i += 2
                while i + 1 < n, !(chars[i] == "*" && chars[i + 1] == "/") {
                    i += 1
                }
                i = min(n, i + 2)
                continue
            }

            noComments.append(c)
            i += 1
        }

        // Second pass: drop trailing commas before `}` or `]` outside strings.
        let m = noComments.count
        var result: [Character] = []
        result.reserveCapacity(m)
        inString = false
        escaped = false
        i = 0

        while i < m {
            let c = noComments[i]
            if inString {
                result.append(c)
                if escaped {
                    escaped = false
                } else if c == "\\" {
                    escaped = true
                } else if c == "\"" {
                    inString = false
                }
                i += 1
                continue
            }

            if c == "\"" {
                inString = true
                result.append(c)
                i += 1
                continue
            }

            if c == "," {
                var j = i + 1
                while j < m, noComments[j].isWhitespace {
                    j += 1
                }
                if j < m, noComments[j] == "}" || noComments[j] == "]" {
                    i += 1
                    continue
                }
            }

            result.append(c)
            i += 1
        }

        return String(result)
    }

    // MARK: - Recursive Tree HTML Emission

    private struct NodeBudget {
        let limit: Int
        var count: Int = 0
        var exceeded: Bool = false

        mutating func consume() -> Bool {
            count += 1
            if count > limit {
                exceeded = true
                return false
            }
            return true
        }
    }

    private static func renderValue(
        _ value: Any,
        key: String?,
        jsonPath: String,
        depth: Int,
        isTopLevelJSONL: Bool,
        labels: RenderLabels,
        budget: inout NodeBudget
    ) -> String {
        guard budget.consume() else { return "" }

        if let dict = value as? [String: Any] {
            let sortedKeys = dict.keys.sorted()
            let countBadge = labels.keysCount(sortedKeys.count)
            let keyHTML = renderKeyHTML(key: key, jsonPath: jsonPath, copyTitle: labels.copyPathTitle)

            if sortedKeys.isEmpty {
                return """
                <div class="jt-leaf">\(keyHTML)<span class="jt-brace">{}</span> <span class="jt-count">\(HTMLTextEscaper.escape(countBadge))</span>\(renderCopyTrigger(jsonPath: jsonPath, title: labels.copyPathTitle))</div>
                """
            }

            let openAttr = depth < defaultExpandedDepth ? " open" : ""
            var childrenHTML = ""
            childrenHTML.reserveCapacity(sortedKeys.count * 96)

            for childKey in sortedKeys {
                guard !budget.exceeded, let childVal = dict[childKey] else { break }
                let childPath = appendObjectKey(childKey, to: jsonPath)
                childrenHTML.append(
                    renderValue(
                        childVal,
                        key: childKey,
                        jsonPath: childPath,
                        depth: depth + 1,
                        isTopLevelJSONL: false,
                        labels: labels,
                        budget: &budget
                    )
                )
            }

            return """
            <details class="jt-node"\(openAttr)>
              <summary class="jt-summary">\(keyHTML)<span class="jt-brace">{…}</span> <span class="jt-count">\(HTMLTextEscaper.escape(countBadge))</span>\(renderCopyTrigger(jsonPath: jsonPath, title: labels.copyPathTitle))</summary>
              <div class="jt-children">\(childrenHTML)</div>
            </details>
            """
        }

        if let array = value as? [Any] {
            let countBadge = isTopLevelJSONL ? labels.recordsCount(array.count) : labels.itemsCount(array.count)
            let keyHTML = renderKeyHTML(key: key, jsonPath: jsonPath, copyTitle: labels.copyPathTitle)

            if array.isEmpty {
                return """
                <div class="jt-leaf">\(keyHTML)<span class="jt-brace">[]</span> <span class="jt-count">\(HTMLTextEscaper.escape(countBadge))</span>\(renderCopyTrigger(jsonPath: jsonPath, title: labels.copyPathTitle))</div>
                """
            }

            let openAttr = depth < defaultExpandedDepth ? " open" : ""
            var childrenHTML = ""
            childrenHTML.reserveCapacity(array.count * 84)

            for (index, element) in array.enumerated() {
                guard !budget.exceeded else { break }
                let childPath = "\(jsonPath)[\(index)]"
                childrenHTML.append(
                    renderValue(
                        element,
                        key: "[\(index)]",
                        jsonPath: childPath,
                        depth: depth + 1,
                        isTopLevelJSONL: false,
                        labels: labels,
                        budget: &budget
                    )
                )
            }

            return """
            <details class="jt-node"\(openAttr)>
              <summary class="jt-summary">\(keyHTML)<span class="jt-brace">[…]</span> <span class="jt-count">\(HTMLTextEscaper.escape(countBadge))</span>\(renderCopyTrigger(jsonPath: jsonPath, title: labels.copyPathTitle))</summary>
              <div class="jt-children">\(childrenHTML)</div>
            </details>
            """
        }

        let keyHTML = renderKeyHTML(key: key, jsonPath: jsonPath, copyTitle: labels.copyPathTitle)
        let primitiveHTML = renderPrimitive(value)
        return "<div class=\"jt-leaf\">\(keyHTML)\(primitiveHTML)\(renderCopyTrigger(jsonPath: jsonPath, title: labels.copyPathTitle))</div>\n"
    }

    private static func renderKeyHTML(key: String?, jsonPath: String, copyTitle: String) -> String {
        guard let key else { return "" }
        let escapedPath = HTMLTextEscaper.escape(jsonPath)
        let escapedTitle = HTMLTextEscaper.escape("\(copyTitle): \(jsonPath)")
        if key.hasPrefix("[") && key.hasSuffix("]") {
            return "<span class=\"jt-idx\" data-jpath=\"\(escapedPath)\" title=\"\(escapedTitle)\" onclick=\"copyJsonPath(event, this)\">\(HTMLTextEscaper.escape(key))</span><span class=\"jt-colon\">: </span>"
        }
        return "<span class=\"jt-key hl-prop\" data-jpath=\"\(escapedPath)\" title=\"\(escapedTitle)\" onclick=\"copyJsonPath(event, this)\">\"\(HTMLTextEscaper.escape(key))\"</span><span class=\"jt-colon\">: </span>"
    }

    private static func renderCopyTrigger(jsonPath: String, title: String) -> String {
        let escapedPath = HTMLTextEscaper.escape(jsonPath)
        let escapedTitle = HTMLTextEscaper.escape("\(title): \(jsonPath)")
        return "<button type=\"button\" class=\"jt-path-btn\" data-jpath=\"\(escapedPath)\" title=\"\(escapedTitle)\" onclick=\"copyJsonPath(event, this)\">\(escapedPath)</button>"
    }

    private static func renderPrimitive(_ value: Any) -> String {
        if value is NSNull {
            return "<span class=\"hl-con\">null</span>"
        }
        if let str = value as? String {
            let formatted = formatJSONString(str)
            return "<span class=\"hl-str jt-str\">\(HTMLTextEscaper.escape(formatted))</span>"
        }
        if let num = value as? NSNumber {
            if CFGetTypeID(num) == CFBooleanGetTypeID() {
                let boolStr = num.boolValue ? "true" : "false"
                return "<span class=\"hl-con\">\(boolStr)</span>"
            }
            return "<span class=\"hl-num\">\(HTMLTextEscaper.escape(num.stringValue))</span>"
        }
        return "<span class=\"hl-str\">\(HTMLTextEscaper.escape(String(describing: value)))</span>"
    }

    private static func formatJSONString(_ str: String) -> String {
        var escaped = "\""
        escaped.reserveCapacity(str.count + 2)
        for ch in str {
            switch ch {
            case "\"": escaped.append("\\\"")
            case "\\": escaped.append("\\\\")
            case "\n": escaped.append("\\n")
            case "\r": escaped.append("\\r")
            case "\t": escaped.append("\\t")
            default: escaped.append(ch)
            }
        }
        escaped.append("\"")
        return escaped
    }

    static func appendObjectKey(_ key: String, to basePath: String) -> String {
        if isSimpleIdentifier(key) {
            return "\(basePath).\(key)"
        }
        let escaped = key
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        return "\(basePath)[\"\(escaped)\"]"
    }

    private static func isSimpleIdentifier(_ key: String) -> Bool {
        guard let first = key.first,
              first.isASCII && (first.isLetter || first == "_" || first == "$")
        else {
            return false
        }
        return key.allSatisfy { ch in
            ch.isASCII && (ch.isLetter || ch.isNumber || ch == "_" || ch == "$")
        }
    }
}
