import Foundation

public enum TokenRole: String, Equatable, Sendable {
    case keyword = "hl-kw"
    case type = "hl-ty"
    case function = "hl-fn"
    case string = "hl-str"
    case number = "hl-num"
    case constant = "hl-con"
    case property = "hl-prop"
    case builtin = "hl-bi"
    case tag = "hl-tag"
    case attribute = "hl-attr"
    case operatorPunct = "hl-op"
    case comment = "hl-cmt"
    case heading = "hl-hd"
    case addition = "hl-add"
    case deletion = "hl-del"

    /// Higher priority wins when two captures start at the exact same range.
    public var priority: Int {
        switch self {
        case .comment: return 100
        case .string: return 95
        case .addition, .deletion: return 92
        case .heading: return 90
        case .keyword: return 85
        case .builtin, .constant, .number: return 80
        case .function: return 75
        case .type, .tag: return 70
        case .attribute, .property: return 65
        case .operatorPunct: return 40
        }
    }

    public static func fromTreeSitterCapture(_ captureName: String) -> TokenRole? {
        let lower = captureName.lowercased()
        if lower.hasPrefix("comment") {
            return .comment
        }
        if lower.hasPrefix("string") || lower == "escape" || lower.hasPrefix("character") || lower.hasPrefix("markup.raw") || lower.hasPrefix("text.literal") {
            return .string
        }
        if lower.hasPrefix("number") || lower.hasPrefix("float") || lower.hasPrefix("constant.numeric") {
            return .number
        }
        if lower.hasPrefix("boolean") || lower.hasPrefix("constant.builtin") {
            return .constant
        }
        if lower.hasPrefix("constant") {
            return .constant
        }
        if lower.hasPrefix("keyword") || lower.hasPrefix("conditional") || lower.hasPrefix("repeat") || lower.hasPrefix("include") || lower.hasPrefix("exception") || lower.hasPrefix("storageclass") || lower.hasPrefix("preproc") {
            return .keyword
        }
        if lower.hasPrefix("function") || lower.hasPrefix("method") {
            return .function
        }
        if lower.hasPrefix("type") || lower.hasPrefix("constructor") || lower.hasPrefix("namespace") || lower.hasPrefix("module") {
            return .type
        }
        if lower.hasPrefix("tag") {
            return .tag
        }
        if lower.hasPrefix("attribute") || lower.hasPrefix("decorator") {
            return .attribute
        }
        if lower.hasPrefix("property") || lower.hasPrefix("field") || lower.hasPrefix("label") || lower.hasPrefix("markup.link") || lower.hasPrefix("text.uri") {
            return .property
        }
        if lower == "variable.builtin" || lower == "variable.parameter" || lower == "parameter" {
            return .builtin
        }
        if lower.hasPrefix("text.title") || lower.hasPrefix("markup.heading") || lower.hasPrefix("markup.strong") {
            return .heading
        }
        if lower == "operator" || lower == "punctuation.special" {
            return .operatorPunct
        }
        return nil
    }
}

public struct HighlightSpan: Equatable, Sendable {
    public let range: NSRange
    public let role: TokenRole

    public init(range: NSRange, role: TokenRole) {
        self.range = range
        self.role = role
    }
}

public enum HTMLTextEscaper {
    public static func escape(_ raw: Substring) -> String {
        let utf8 = raw.utf8
        // Fast path: skip allocation/scanning when no HTML special bytes exist.
        var needsEscape = false
        for byte in utf8 {
            if byte == 0x26 || byte == 0x3C || byte == 0x3E || byte == 0x22 || byte == 0x27 {
                needsEscape = true
                break
            }
        }
        guard needsEscape else {
            return String(raw)
        }

        var out = ""
        out.reserveCapacity(utf8.count + 16)
        var sliceStart = utf8.startIndex
        var idx = sliceStart

        while idx < utf8.endIndex {
            let replacement: String?
            switch utf8[idx] {
            case 0x26: replacement = "&amp;"
            case 0x3C: replacement = "&lt;"
            case 0x3E: replacement = "&gt;"
            case 0x22: replacement = "&quot;"
            case 0x27: replacement = "&#39;"
            default: replacement = nil
            }
            if let replacement {
                if sliceStart < idx {
                    out.append(contentsOf: String(decoding: utf8[sliceStart..<idx], as: UTF8.self))
                }
                out.append(replacement)
                idx = utf8.index(after: idx)
                sliceStart = idx
            } else {
                idx = utf8.index(after: idx)
            }
        }

        if sliceStart < utf8.endIndex {
            out.append(contentsOf: String(decoding: utf8[sliceStart..<utf8.endIndex], as: UTF8.self))
        }
        return out
    }

    public static func escape(_ raw: String) -> String {
        escape(raw[...])
    }
}
