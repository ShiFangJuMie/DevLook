import Foundation

public enum DevLookTheme: String, CaseIterable, Codable, Identifiable, Sendable {
    case system = "system"
    case githubLight = "github-light"
    case githubDark = "github-dark"
    case nord = "nord"
    case dracula = "dracula"
    case solarizedLight = "solarized-light"

    public var id: String { rawValue }
}

public enum DevLookFontFamily: String, CaseIterable, Codable, Identifiable, Sendable {
    case sfMono = "sf-mono"
    case menlo = "menlo"
    case jetBrainsMono = "jetbrains-mono"
    case firaCode = "fira-code"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .sfMono: return "SF Mono"
        case .menlo: return "Menlo"
        case .jetBrainsMono: return "JetBrains Mono"
        case .firaCode: return "Fira Code"
        }
    }

    public var cssFontStack: String {
        switch self {
        case .sfMono:
            return #"ui-monospace, "SF Mono", SFMono-Regular, Menlo, Monaco, monospace"#
        case .menlo:
            return #"Menlo, Monaco, ui-monospace, monospace"#
        case .jetBrainsMono:
            return #""JetBrains Mono", ui-monospace, "SF Mono", Menlo, monospace"#
        case .firaCode:
            return #""Fira Code", ui-monospace, "SF Mono", Menlo, monospace"#
        }
    }
}

public enum MarkdownDefaultMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case rendered = "rendered"
    case source = "source"

    public var id: String { rawValue }
}

public struct CustomExtensionRule: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    /// Extension without leading dot (e.g. "myconf") or exact filename (e.g. "Jenkinsfile").
    public var pattern: String
    /// Target language identifier in `LanguageCatalog` (e.g. "yaml", "json", "bash").
    public var languageID: String
    public var isEnabled: Bool

    public init(
        id: UUID = UUID(),
        pattern: String,
        languageID: String,
        isEnabled: Bool = true
    ) {
        self.id = id
        self.pattern = pattern.trimmingCharacters(in: .whitespacesAndNewlines)
        self.languageID = languageID
        self.isEnabled = isEnabled
    }
}

public struct DevLookSettings: Codable, Equatable, Sendable {
    public static let defaultWrapperExtensions: [String] = [
        "example",
        "sample",
        "template",
        "tmpl",
        "tpl",
        "bak",
        "backup",
        "dist",
        "orig",
        "old",
        "local",
        "default",
        "save",
        "disabled",
        "in",
        "dev",
        "development",
        "prod",
        "production",
        "staging",
        "test",
    ]

    public static let currentSchemaVersion: Int = 2
    public static let supportedTruncationLimitsKB: [Int] = [256, 512, 1024, 2048]
    public static let supportedTabWidths: [Int] = [2, 4, 8]

    public var schemaVersion: Int
    public var theme: DevLookTheme
    public var fontFamily: DevLookFontFamily
    public var fontSize: Int
    public var showLineNumbers: Bool
    public var wordWrap: Bool
    public var tabWidth: Int
    public var truncationLimitKB: Int
    public var markdownDefaultMode: MarkdownDefaultMode

    public var stripWrapperExtensions: Bool
    public var enabledWrapperExtensions: [String]
    public var ignoredExtensions: [String]
    public var customRules: [CustomExtensionRule]

    public init(
        schemaVersion: Int = DevLookSettings.currentSchemaVersion,
        theme: DevLookTheme = .system,
        fontFamily: DevLookFontFamily = .sfMono,
        fontSize: Int = 13,
        showLineNumbers: Bool = true,
        wordWrap: Bool = false,
        tabWidth: Int = 4,
        truncationLimitKB: Int = 512,
        markdownDefaultMode: MarkdownDefaultMode = .rendered,
        stripWrapperExtensions: Bool = true,
        enabledWrapperExtensions: [String] = DevLookSettings.defaultWrapperExtensions,
        ignoredExtensions: [String] = [],
        customRules: [CustomExtensionRule] = []
    ) {
        self.schemaVersion = schemaVersion
        self.theme = theme
        self.fontFamily = fontFamily
        self.fontSize = min(max(fontSize, 10), 24)
        self.showLineNumbers = showLineNumbers
        self.wordWrap = wordWrap
        self.tabWidth = Self.supportedTabWidths.contains(tabWidth) ? tabWidth : 4
        self.truncationLimitKB = max(64, truncationLimitKB)
        self.markdownDefaultMode = markdownDefaultMode
        self.stripWrapperExtensions = stripWrapperExtensions
        self.enabledWrapperExtensions = Self.normalizeExtensions(enabledWrapperExtensions)
        self.ignoredExtensions = Self.normalizeExtensions(ignoredExtensions)
        self.customRules = customRules
    }

    private enum CodingKeys: String, CodingKey {
        case schemaVersion
        case theme
        case fontFamily
        case fontSize
        case showLineNumbers
        case wordWrap
        case tabWidth
        case truncationLimitKB
        case markdownDefaultMode
        case stripWrapperExtensions
        case enabledWrapperExtensions
        case ignoredExtensions
        case customRules
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let savedSchema = try c.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        var wrappers = try c.decodeIfPresent([String].self, forKey: .enabledWrapperExtensions) ?? DevLookSettings.defaultWrapperExtensions
        if savedSchema < 2 {
            // Merge v1.0 multi-environment wrapper suffixes into pre-schema settings files
            for newExt in ["dev", "development", "prod", "production", "staging", "test"] where !wrappers.contains(newExt) {
                wrappers.append(newExt)
            }
        }
        self.init(
            schemaVersion: Self.currentSchemaVersion,
            theme: try c.decodeIfPresent(DevLookTheme.self, forKey: .theme) ?? .system,
            fontFamily: try c.decodeIfPresent(DevLookFontFamily.self, forKey: .fontFamily) ?? .sfMono,
            fontSize: try c.decodeIfPresent(Int.self, forKey: .fontSize) ?? 13,
            showLineNumbers: try c.decodeIfPresent(Bool.self, forKey: .showLineNumbers) ?? true,
            wordWrap: try c.decodeIfPresent(Bool.self, forKey: .wordWrap) ?? false,
            tabWidth: try c.decodeIfPresent(Int.self, forKey: .tabWidth) ?? 4,
            truncationLimitKB: try c.decodeIfPresent(Int.self, forKey: .truncationLimitKB) ?? 512,
            markdownDefaultMode: try c.decodeIfPresent(MarkdownDefaultMode.self, forKey: .markdownDefaultMode) ?? .rendered,
            stripWrapperExtensions: try c.decodeIfPresent(Bool.self, forKey: .stripWrapperExtensions) ?? true,
            enabledWrapperExtensions: wrappers,
            ignoredExtensions: try c.decodeIfPresent([String].self, forKey: .ignoredExtensions) ?? [],
            customRules: try c.decodeIfPresent([CustomExtensionRule].self, forKey: .customRules) ?? []
        )
    }

    /// Checks whether a filename or its extension matches the user's ignored list.
    public func isFileIgnored(filename: String) -> String? {
        guard !ignoredExtensions.isEmpty else { return nil }
        let lower = filename.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let ignoredSet = Set(ignoredExtensions.map { $0.lowercased() })
        if ignoredSet.contains(lower) {
            return lower
        }
        if lower.hasPrefix(".") && ignoredSet.contains(String(lower.dropFirst())) {
            return lower
        }
        for ext in ignoredSet where lower.hasSuffix(".\(ext)") {
            return ".\(ext)"
        }
        return nil
    }

    public var truncationLimitBytes: Int {
        truncationLimitKB * 1024
    }

    public static func normalizeExtensionToken(_ raw: String) -> String {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        while cleaned.hasPrefix(".") {
            cleaned.removeFirst()
        }
        return cleaned
    }

    public static func normalizeExtensions(_ list: [String]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        for item in list {
            let norm = normalizeExtensionToken(item)
            guard !norm.isEmpty, !seen.contains(norm) else { continue }
            seen.insert(norm)
            result.append(norm)
        }
        return result
    }
}
