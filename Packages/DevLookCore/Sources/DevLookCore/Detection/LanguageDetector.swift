import Foundation

public enum LanguageMatchSource: Equatable, Sendable {
    case customRule(pattern: String)
    case wrapperStripped([String])
    case exactFilename
    case prefixPattern
    case compoundExtension
    case fileExtension
    case shebang(String)
    case fallbackPlainText
}

public struct LanguageDetectionResult: Equatable, Sendable {
    public let language: LanguageDefinition
    public let matchSource: LanguageMatchSource
    /// Outer wrapper extensions stripped in order from outermost to innermost (e.g. `["old", "bak"]`).
    public let strippedWrappers: [String]
    /// Effective filename after stripping wrapper extensions (e.g. `"abc.txt"` from `"abc.txt.bak"`).
    public let effectiveFilename: String

    public init(
        language: LanguageDefinition,
        matchSource: LanguageMatchSource,
        strippedWrappers: [String] = [],
        effectiveFilename: String
    ) {
        self.language = language
        self.matchSource = matchSource
        self.strippedWrappers = strippedWrappers
        self.effectiveFilename = effectiveFilename
    }
}

public enum LanguageDetector {
    private static let maxWrapperStripDepth = 4

    public static func detect(
        fileURL: URL,
        firstLine: String? = nil,
        settings: DevLookSettings = DevLookSettings()
    ) -> LanguageDetectionResult {
        detect(
            filename: fileURL.lastPathComponent,
            firstLine: firstLine,
            settings: settings
        )
    }

    public static func detect(
        filename: String,
        firstLine: String? = nil,
        settings: DevLookSettings = DevLookSettings()
    ) -> LanguageDetectionResult {
        let trimmedName = filename.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            return LanguageDetectionResult(
                language: LanguageCatalog.plainText,
                matchSource: .fallbackPlainText,
                effectiveFilename: filename
            )
        }

        // Tier 1 (Direct): Check user custom rules against the original filename first
        if let customMatch = matchCustomRules(for: trimmedName, rules: settings.customRules) {
            return LanguageDetectionResult(
                language: customMatch.language,
                matchSource: .customRule(pattern: customMatch.pattern),
                effectiveFilename: trimmedName
            )
        }

        // Tier 2: Wrapper extension stripping (e.g. abc.txt.bak -> abc.txt, config.json.example -> config.json)
        var effectiveName = trimmedName
        var stripped: [String] = []

        if settings.stripWrapperExtensions {
            let wrapperSet = Set(settings.enabledWrapperExtensions.map { $0.lowercased() })
            for _ in 0..<Self.maxWrapperStripDepth {
                guard let (stem, outerExt) = splitOuterExtension(of: effectiveName),
                      wrapperSet.contains(outerExt.lowercased())
                else {
                    break
                }
                stripped.append(outerExt.lowercased())
                effectiveName = stem
            }
        }

        // Re-check user custom rules on the stripped inner filename (e.g. foo.myconf.bak -> foo.myconf)
        if !stripped.isEmpty,
           let customMatch = matchCustomRules(for: effectiveName, rules: settings.customRules)
        {
            return LanguageDetectionResult(
                language: customMatch.language,
                matchSource: .customRule(pattern: customMatch.pattern),
                strippedWrappers: stripped,
                effectiveFilename: effectiveName
            )
        }

        // Tier 3: Match effective filename against exact names, prefix families, compound extensions, and standard extensions
        if let (lang, innerSource) = resolveBuiltInLanguage(for: effectiveName) {
            let finalSource: LanguageMatchSource = stripped.isEmpty ? innerSource : .wrapperStripped(stripped)
            return LanguageDetectionResult(
                language: lang,
                matchSource: finalSource,
                strippedWrappers: stripped,
                effectiveFilename: effectiveName
            )
        }

        // Tier 4: Shebang or OpenSSH / PEM key header fallback for extensionless files
        if let firstLine {
            if let (lang, interpreter) = detectFromShebang(firstLine) {
                return LanguageDetectionResult(
                    language: lang,
                    matchSource: .shebang(interpreter),
                    strippedWrappers: stripped,
                    effectiveFilename: effectiveName
                )
            }
            if let sshLang = detectFromKeyHeader(firstLine) {
                return LanguageDetectionResult(
                    language: sshLang,
                    matchSource: .shebang("ssh-key"),
                    strippedWrappers: stripped,
                    effectiveFilename: effectiveName
                )
            }
        }

        // Tier 5: Plain text fallback
        let fallbackSource: LanguageMatchSource = stripped.isEmpty ? .fallbackPlainText : .wrapperStripped(stripped)
        return LanguageDetectionResult(
            language: LanguageCatalog.plainText,
            matchSource: fallbackSource,
            strippedWrappers: stripped,
            effectiveFilename: effectiveName
        )
    }

    // MARK: - Helpers

    /// Splits `"abc.txt.bak"` -> `("abc.txt", "bak")`, and `".env.local"` -> `(".env", "local")`,
    /// while refusing to split single-dot dotfiles like `".env"` or `".gitignore"` into an empty stem!
    public static func splitOuterExtension(of filename: String) -> (stem: String, ext: String)? {
        guard let lastDot = filename.lastIndex(of: ".") else {
            return nil
        }
        // Do not split if the only dot is at index 0 (e.g. ".env", ".gitignore", ".bak")
        if lastDot == filename.startIndex {
            return nil
        }
        let stem = String(filename[..<lastDot])
        let extIndex = filename.index(after: lastDot)
        guard extIndex < filename.endIndex else {
            return nil
        }
        let ext = String(filename[extIndex...])
        guard !stem.isEmpty, !ext.isEmpty else {
            return nil
        }
        return (stem, ext)
    }

    private static func matchCustomRules(
        for filename: String,
        rules: [CustomExtensionRule]
    ) -> (language: LanguageDefinition, pattern: String)? {
        let lowerFile = filename.lowercased()
        let fileExt = extractExtensionOrDotfileToken(from: lowerFile)

        for rule in rules where rule.isEnabled {
            let rawPattern = rule.pattern.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !rawPattern.isEmpty,
                  let targetLang = LanguageCatalog.language(forID: rule.languageID)
            else {
                continue
            }
            let lowerPattern = rawPattern.lowercased()

            // Exact filename match (e.g. "Jenkinsfile" or ".myrc")
            if lowerFile == lowerPattern {
                return (targetLang, rawPattern)
            }

            // Suffix / extension match (e.g. ".myconf" or "myconf")
            let normalizedExt = DevLookSettings.normalizeExtensionToken(lowerPattern)
            if !normalizedExt.isEmpty {
                if fileExt == normalizedExt || lowerFile.hasSuffix(".\(normalizedExt)") {
                    return (targetLang, rawPattern)
                }
            }
        }
        return nil
    }

    private static func resolveBuiltInLanguage(
        for filename: String
    ) -> (LanguageDefinition, LanguageMatchSource)? {
        let lower = filename.lowercased()

        // 1. Exact filename (Dockerfile, Makefile, Gemfile, .env, .zshrc, package.json, etc.)
        if let exact = LanguageCatalog.language(forExactFilename: lower) {
            return (exact, .exactFilename)
        }

        // 2. Well-known prefix families (Dockerfile.prod, Containerfile.dev, .env.production, docker-compose.override.yml)
        if lower.hasPrefix("dockerfile.") || lower.hasPrefix("containerfile.") {
            if let lang = LanguageCatalog.language(forID: "dockerfile") {
                return (lang, .prefixPattern)
            }
        }
        if lower == ".env" || lower.hasPrefix(".env.") {
            if let lang = LanguageCatalog.language(forID: "dotenv") {
                return (lang, .prefixPattern)
            }
        }
        if lower.hasPrefix("makefile.") {
            if let lang = LanguageCatalog.language(forID: "makefile") {
                return (lang, .prefixPattern)
            }
        }

        // 3. Compound extensions (.d.ts, .d.mts, .d.cts)
        if lower.hasSuffix(".d.ts") || lower.hasSuffix(".d.mts") || lower.hasSuffix(".d.cts") {
            if let lang = LanguageCatalog.language(forID: "typescript") {
                return (lang, .compoundExtension)
            }
        }

        // 4. Standard extension or leading-dot token (e.g. ".gitignore" -> "gitignore")
        if let ext = extractExtensionOrDotfileToken(from: lower),
           let lang = LanguageCatalog.language(forExtension: ext)
        {
            return (lang, .fileExtension)
        }

        return nil
    }

    private static func extractExtensionOrDotfileToken(from lowerFilename: String) -> String? {
        if let (_, ext) = splitOuterExtension(of: lowerFilename) {
            return ext
        }
        if lowerFilename.hasPrefix(".") && lowerFilename.count > 1 {
            return String(lowerFilename.dropFirst())
        }
        return nil
    }

    public static func detectFromShebang(_ firstLine: String) -> (LanguageDefinition, String)? {
        let trimmed = firstLine.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("#!") else { return nil }

        let body = String(trimmed.dropFirst(2)).trimmingCharacters(in: .whitespaces)
        let tokens = body.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
        guard let firstToken = tokens.first else { return nil }

        let execName = URL(fileURLWithPath: firstToken).lastPathComponent.lowercased()
        var interpreter = execName

        if execName == "env" {
            // Skip flags like -S, -i, or VAR=val assignments after /usr/bin/env
            for tok in tokens.dropFirst() {
                if tok.hasPrefix("-") || tok.contains("=") {
                    continue
                }
                interpreter = URL(fileURLWithPath: tok).lastPathComponent.lowercased()
                break
            }
        }

        let languageID: String?
        if interpreter.hasPrefix("python") || interpreter == "uv" || interpreter == "pytest" {
            languageID = "python"
        } else if ["sh", "bash", "zsh", "fish", "ksh", "dash", "ash"].contains(interpreter) {
            languageID = "bash"
        } else if ["node", "nodejs", "deno", "bun"].contains(interpreter) {
            languageID = "javascript"
        } else if ["ts-node", "tsx"].contains(interpreter) {
            languageID = "typescript"
        } else if interpreter.hasPrefix("ruby") {
            languageID = "ruby"
        } else if interpreter == "swift" {
            languageID = "swift"
        } else if ["perl", "php", "lua"].contains(interpreter) {
            languageID = "cfamily"
        } else {
            languageID = nil
        }

        guard let id = languageID, let lang = LanguageCatalog.language(forID: id) else {
            return nil
        }
        return (lang, interpreter)
    }

    private static func detectFromKeyHeader(_ firstLine: String) -> LanguageDefinition? {
        let trimmed = firstLine.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let sshPrefixes = [
            "ssh-ed25519 ",
            "ssh-rsa ",
            "ssh-dss ",
            "ecdsa-sha2-",
            "sk-ssh-ed25519@",
            "sk-ecdsa-sha2-",
            "---- BEGIN SSH2 PUBLIC KEY ----",
            "-----BEGIN PUBLIC KEY-----",
            "-----BEGIN RSA PUBLIC KEY-----",
            "-----BEGIN OPENSSH ",
            "-----BEGIN PGP PUBLIC KEY BLOCK-----",
            "-----BEGIN CERTIFICATE REQUEST-----",
        ]
        if sshPrefixes.contains(where: { trimmed.hasPrefix($0) }) {
            return LanguageCatalog.language(forID: "sshkey")
        }
        return nil
    }
}
