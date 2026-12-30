import Darwin
import Foundation

public final class SettingsStore: Sendable {
    public static let shared = SettingsStore()

    public let settingsFileURL: URL

    public init(fileURL: URL? = nil) {
        if let fileURL {
            self.settingsFileURL = fileURL
        } else {
            self.settingsFileURL = Self.resolveDefaultSettingsFileURL()
        }
    }

    public func load() -> DevLookSettings {
        guard FileManager.default.fileExists(atPath: settingsFileURL.path),
              let data = try? Data(contentsOf: settingsFileURL),
              let decoded = try? JSONDecoder().decode(DevLookSettings.self, from: data)
        else {
            return DevLookSettings()
        }
        return decoded
    }

    public func save(_ settings: DevLookSettings) throws {
        let directory = settingsFileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(settings)
        try data.write(to: settingsFileURL, options: [.atomic])
    }

    /// Resolves a shared settings file path accessible by both the sandboxed host app
    /// (read-write) and the sandboxed QuickLook extensions (read-only), regardless of
    /// whether the app is signed locally ad-hoc or with a Developer ID / App Group.
    public static func resolveDefaultSettingsFileURL() -> URL {
        let realHome = realUserHomeDirectory()
        let sharedDir = realHome
            .appendingPathComponent("Library", isDirectory: true)
            .appendingPathComponent("Application Support", isDirectory: true)
            .appendingPathComponent("DevLook", isDirectory: true)
        return sharedDir.appendingPathComponent("settings.json", isDirectory: false)
    }

    public static func realUserHomeDirectory() -> URL {
        if let pw = getpwuid(getuid()), let dirPtr = pw.pointee.pw_dir {
            let path = String(cString: dirPtr)
            if !path.isEmpty {
                return URL(fileURLWithPath: path, isDirectory: true)
            }
        }
        return FileManager.default.homeDirectoryForCurrentUser
    }
}
