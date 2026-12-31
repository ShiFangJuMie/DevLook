import Foundation
import Testing
@testable import DevLookCore

@Suite("LanguageDetector & Wrapper Extension Stripping")
struct LanguageDetectorTests {
    @Test("Strips single wrapper extensions like .bak, .example, .sample")
    func singleWrapperStripping() {
        let bak = LanguageDetector.detect(filename: "abc.txt.bak")
        #expect(bak.language.id == "plaintext")
        #expect(bak.strippedWrappers == ["bak"])
        #expect(bak.effectiveFilename == "abc.txt")

        let jsonExample = LanguageDetector.detect(filename: "xxx.json.example")
        #expect(jsonExample.language.id == "json")
        #expect(jsonExample.strippedWrappers == ["example"])
        #expect(jsonExample.effectiveFilename == "xxx.json")

        let dockerSample = LanguageDetector.detect(filename: "Dockerfile.sample")
        #expect(dockerSample.language.id == "dockerfile")
        #expect(dockerSample.strippedWrappers == ["sample"])
        #expect(dockerSample.effectiveFilename == "Dockerfile")

        let tsBak = LanguageDetector.detect(filename: "server.ts.bak")
        #expect(tsBak.language.id == "typescript")
        #expect(tsBak.strippedWrappers == ["bak"])
    }

    @Test("Strips chained wrapper extensions up to inner format")
    func chainedWrapperStripping() {
        let res = LanguageDetector.detect(filename: "config.yaml.example.old")
        #expect(res.language.id == "yaml")
        #expect(res.strippedWrappers == ["old", "example"])
        #expect(res.effectiveFilename == "config.yaml")
    }

    @Test("Handles dotfiles, .env variants, and extensionless developer files")
    func dotfilesAndExtensionless() {
        #expect(LanguageDetector.detect(filename: "Dockerfile").language.id == "dockerfile")
        #expect(LanguageDetector.detect(filename: "Dockerfile.prod").language.id == "dockerfile")
        #expect(LanguageDetector.detect(filename: "docker-compose.yml").language.id == "yaml")
        #expect(LanguageDetector.detect(filename: "Makefile").language.id == "makefile")
        #expect(LanguageDetector.detect(filename: ".env").language.id == "dotenv")
        #expect(LanguageDetector.detect(filename: ".env.local").language.id == "dotenv")
        #expect(LanguageDetector.detect(filename: ".env.production.example").language.id == "dotenv")
        #expect(LanguageDetector.detect(filename: ".zshrc").language.id == "bash")
        #expect(LanguageDetector.detect(filename: ".prettierrc").language.id == "json")
        #expect(LanguageDetector.detect(filename: ".gitignore").language.id == "plaintext")
        #expect(LanguageDetector.detect(filename: "rules.mdc").language.id == "markdown")
        #expect(LanguageDetector.detect(filename: "SKILL.md").language.id == "markdown")
        #expect(LanguageDetector.detect(filename: "demo.ipynb").language.id == "ipynb")
        #expect(LanguageDetector.detect(filename: "id_ed25519.pub").language.id == "sshkey")
        #expect(LanguageDetector.detect(filename: "id_rsa.pub.bak").language.id == "sshkey")
        #expect(LanguageDetector.detect(filename: "authorized_keys").language.id == "sshkey")
        #expect(LanguageDetector.detect(filename: "known_hosts").language.id == "sshkey")
        #expect(
            LanguageDetector.detect(
                filename: "deploy_key",
                firstLine: "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl ops@prod"
            ).language.id == "sshkey"
        )
    }

    @Test("Respects custom rules and wrapper toggle setting")
    func customRulesAndToggle() {
        var settings = DevLookSettings()
        settings.customRules = [
            CustomExtensionRule(pattern: ".myconf", languageID: "toml"),
            CustomExtensionRule(pattern: " MyBuildFile ", languageID: "python"),
        ]

        let direct = LanguageDetector.detect(filename: "service.myconf", settings: settings)
        #expect(direct.language.id == "toml")

        let wrappedCustom = LanguageDetector.detect(filename: "service.myconf.bak", settings: settings)
        #expect(wrappedCustom.language.id == "toml")
        #expect(wrappedCustom.strippedWrappers == ["bak"])

        let exactCustom = LanguageDetector.detect(filename: "MyBuildFile", settings: settings)
        #expect(exactCustom.language.id == "python")

        settings.stripWrapperExtensions = false
        let unstripped = LanguageDetector.detect(filename: "xxx.json.example", settings: settings)
        #expect(unstripped.language.id == "plaintext")
        #expect(unstripped.strippedWrappers.isEmpty)
    }

    @Test("Detects language from shebang on extensionless scripts")
    func shebangDetection() {
        let py = LanguageDetector.detect(
            filename: "deploy-tool",
            firstLine: "#!/usr/bin/env -S python3 -u"
        )
        #expect(py.language.id == "python")

        let zsh = LanguageDetector.detect(
            filename: "bootstrap",
            firstLine: "#!/bin/zsh"
        )
        #expect(zsh.language.id == "bash")

        let node = LanguageDetector.detect(
            filename: "cli-bin",
            firstLine: "#!/usr/bin/env node"
        )
        #expect(node.language.id == "javascript")
    }
}

@Suite("SafeFileReader & SettingsStore")
struct SafeFileReaderTests {
    private func makeTempDir() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("DevLookTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test("Rejects binary files disguised with .bak or extensionless names")
    func rejectsBinaryFiles() throws {
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        // PNG disguised as .png.bak
        let pngBak = dir.appendingPathComponent("screenshot.png.bak")
        try Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x01]).write(to: pngBak)
        #expect(throws: SafeFileReadError.self) {
            _ = try SafeFileReader.read(url: pngBak)
        }

        // MPEG-TS video stream (0x47 at 0, 188, 376)
        var tsVideo = Data(repeating: 0x41, count: 400)
        tsVideo[0] = 0x47
        tsVideo[188] = 0x47
        tsVideo[376] = 0x47
        let tsFile = dir.appendingPathComponent("clip.ts")
        try tsVideo.write(to: tsFile)
        #expect(throws: SafeFileReadError.self) {
            _ = try SafeFileReader.read(url: tsFile)
        }

        // Arbitrary NUL-containing binary data
        let rawBin = dir.appendingPathComponent("unknown_blob")
        try Data([0x48, 0x65, 0x6C, 0x00, 0x6F]).write(to: rawBin)
        #expect(throws: SafeFileReadError.self) {
            _ = try SafeFileReader.read(url: rawBin)
        }

        // Binary Microsoft Publisher OLE2 .pub document must still be rejected cleanly
        let msPub = dir.appendingPathComponent("brochure.pub")
        try Data([0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1, 0x00, 0x00]).write(to: msPub)
        #expect(throws: SafeFileReadError.binaryFileDetected(reason: "OLE2 Compound Document")) {
            _ = try SafeFileReader.read(url: msPub)
        }
    }

    @Test("Truncates large UTF-8 CJK files cleanly without corrupting split codepoints")
    func truncatesMultiByteUTF8Cleanly() throws {
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        // Each Chinese character is 3 bytes in UTF-8. Choose a limit (2048 bytes) that is NOT divisible by 3!
        let repeated = String(repeating: "开发者快速查看预览测试🚀\n", count: 300)
        let fileURL = dir.appendingPathComponent("large.log")
        try Data(repeated.utf8).write(to: fileURL)

        let res = try SafeFileReader.read(url: fileURL, maxBytes: 2048)
        #expect(res.isTruncated == true)
        #expect(res.encodingName == "UTF-8")
        #expect(!res.text.isEmpty)
        #expect(!res.text.contains("\u{FFFD}")) // Zero replacement mojibake characters!
        #expect(res.totalFileSize > 2048)
    }

    @Test("Decodes UTF-16 LE BOM text without false binary rejection")
    func decodesUTF16BOM() throws {
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let sample = "key = \"你好 DevLook\"\nport = 8080\n"
        var utf16Data = Data([0xFF, 0xFE])
        utf16Data.append(sample.data(using: .utf16LittleEndian)!)

        let url = dir.appendingPathComponent("utf16.conf")
        try utf16Data.write(to: url)

        let res = try SafeFileReader.read(url: url)
        #expect(res.isTruncated == false)
        #expect(res.encodingName == "UTF-16 LE")
        #expect(res.text.contains("你好 DevLook"))
    }

    @Test("Automatically decodes Binary Property Lists (bplist00) to readable XML")
    func decodesBinaryPropertyList() throws {
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let plistDict: [String: Any] = [
            "AppName": "DevLook",
            "Version": 1,
            "Enabled": true,
            "Extensions": ["swift", "json", "mdc"],
        ]
        let binaryData = try PropertyListSerialization.data(
            fromPropertyList: plistDict,
            format: .binary,
            options: 0
        )
        let plistURL = dir.appendingPathComponent("com.devlook.sample.plist")
        try binaryData.write(to: plistURL)

        let res = try SafeFileReader.read(url: plistURL)
        #expect(res.isDecodedBinaryPlist == true)
        #expect(res.encodingName == "Binary Plist → XML")
        #expect(res.text.contains("<key>AppName</key>"))
        #expect(res.text.contains("<string>DevLook</string>"))
        #expect(res.text.contains("<true/>"))

        // Extensionless binary plist should still decode and highlight as XML in PreviewDocumentBuilder
        let extlessURL = dir.appendingPathComponent("PreferencesBlob")
        try binaryData.write(to: extlessURL)
        let payload = try PreviewDocumentBuilder.buildPreview(for: extlessURL, settings: DevLookSettings())
        #expect(payload.metadata.languageID == "html")
        #expect(payload.metadata.encodingName == "Binary Plist → XML")
        #expect(payload.html.contains("DevLook"))

        // Corrupted bplist00 header should fall back to binary rejection cleanly
        let brokenURL = dir.appendingPathComponent("corrupt.plist")
        try Data([0x62, 0x70, 0x6C, 0x69, 0x73, 0x74, 0x30, 0x30, 0xFF, 0x00, 0x01]).write(to: brokenURL)
        #expect(throws: SafeFileReadError.binaryFileDetected(reason: "Binary Property List")) {
            _ = try SafeFileReader.read(url: brokenURL)
        }
    }

    @Test("Persists and loads DevLookSettings via SettingsStore")
    func settingsStoreRoundTrip() throws {
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let store = SettingsStore(fileURL: dir.appendingPathComponent("settings.json"))
        var custom = DevLookSettings(
            theme: .nord,
            fontFamily: .jetBrainsMono,
            fontSize: 15,
            showLineNumbers: false,
            wordWrap: true,
            tabWidth: 2,
            truncationLimitKB: 1024,
            markdownDefaultMode: .source
        )
        custom.customRules = [CustomExtensionRule(pattern: "confx", languageID: "yaml")]
        try store.save(custom)

        let loaded = store.load()
        #expect(loaded == custom)
    }

    @Test("Migrates v1 settings JSON to include new multi-environment wrapper suffixes")
    func migratesLegacySettingsSchema() throws {
        let legacyJSON = """
        {
          "theme": "nord",
          "fontSize": 14,
          "enabledWrapperExtensions": ["example", "bak"]
        }
        """
        let decoded = try JSONDecoder().decode(DevLookSettings.self, from: Data(legacyJSON.utf8))
        #expect(decoded.schemaVersion == DevLookSettings.currentSchemaVersion)
        #expect(decoded.theme == .nord)
        #expect(decoded.fontSize == 14)
        #expect(decoded.enabledWrapperExtensions.contains("example"))
        #expect(decoded.enabledWrapperExtensions.contains("prod"))
        #expect(decoded.enabledWrapperExtensions.contains("staging"))
    }
}
