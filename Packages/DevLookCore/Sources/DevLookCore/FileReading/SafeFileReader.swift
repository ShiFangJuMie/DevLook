import Foundation
import UniformTypeIdentifiers

public enum SafeFileReadError: Error, Equatable, LocalizedError, Sendable {
    case directoryNotSupported
    case fileNotFound
    case excludedSystemType(String)
    case excludedBySettings(pattern: String)
    case binaryFileDetected(reason: String)
    case unreadableContent(String)

    public var errorDescription: String? {
        localizedMessage(locale: .current())
    }

    public func localizedMessage(locale: PreviewLocale) -> String {
        switch self {
        case .directoryNotSupported:
            switch locale {
            case .english: return "Directories and bundles are not text files."
            case .simplifiedChinese: return "文件夹与包目录不是纯文本文件。"
            case .traditionalChinese: return "資料夾與套件目錄不是純文字檔案。"
            case .japanese: return "フォルダやパッケージはテキストファイルではありません。"
            case .korean: return "폴더 및 번들은 텍스트 파일이 아닙니다."
            case .german: return "Ordner und Pakete sind keine Textdateien."
            case .french: return "Les dossiers et paquets ne sont pas des fichiers texte."
            case .spanish: return "Las carpetas y paquetes no son archivos de texto."
            }
        case .fileNotFound:
            switch locale {
            case .english: return "The target file does not exist."
            case .simplifiedChinese: return "目标文件不存在。"
            case .traditionalChinese: return "目標檔案不存在。"
            case .japanese: return "対象のファイルが存在しません。"
            case .korean: return "대상 파일이 존재하지 않습니다."
            case .german: return "Die Zieldatei existiert nicht."
            case .french: return "Le fichier cible est introuvable."
            case .spanish: return "El archivo de destino no existe."
            }
        case .excludedSystemType(let label):
            switch locale {
            case .english: return "Skipped \(label) so macOS native Quick Look preview handles it."
            case .simplifiedChinese: return "已跳过 \(label)，交由 macOS 系统原生快速查看处理。"
            case .traditionalChinese: return "已略過 \(label)，交由 macOS 系統原生快速查看處理。"
            case .japanese: return "macOS 標準のクイックルックで表示するため \(label) をスキップしました。"
            case .korean: return "macOS 기본 미리보기에서 처리하도록 \(label) 항목을 건너뛰었습니다."
            case .german: return "\(label) übersprungen, damit die native macOS-Vorschau verwendet wird."
            case .french: return "\(label) ignoré afin d’utiliser l’aperçu natif Coup d’œil de macOS."
            case .spanish: return "Se omitió \(label) para que lo gestione la Vista Rápida nativa de macOS."
            }
        case .excludedBySettings(let pattern):
            switch locale {
            case .english: return "Skipped because \(pattern) is in your Ignored Extensions list (falls back to macOS native preview)."
            case .simplifiedChinese: return "已跳过：\(pattern) 位于你的「忽略后缀」列表中（将退回 macOS 系统自带预览）。"
            case .traditionalChinese: return "已略過：\(pattern) 位於你的「忽略副檔名」清單中（將退回 macOS 系統內建預覽）。"
            case .japanese: return "\(pattern) は「除外する拡張子」に含まれているためスキップしました（macOS 標準プレビューを使用）。"
            case .korean: return "\(pattern) 항목이 ‘제외할 확장자’ 목록에 있어 건너뛰었습니다 (macOS 기본 미리보기 사용)."
            case .german: return "Übersprungen, da \(pattern) in „Ignorierte Endungen“ steht (macOS-Standardvorschau wird verwendet)."
            case .french: return "Ignoré car \(pattern) figure dans vos extensions ignorées (retour à l’aperçu natif macOS)."
            case .spanish: return "Omitido porque \(pattern) está en la lista de extensiones ignoradas (usa la vista previa nativa de macOS)."
            }
        case .binaryFileDetected(let reason):
            switch locale {
            case .english: return "Binary file skipped (\(reason))."
            case .simplifiedChinese: return "已跳过二进制文件（\(reason)）。"
            case .traditionalChinese: return "已略過二進位檔案（\(reason)）。"
            case .japanese: return "バイナリファイルをスキップしました（\(reason)）。"
            case .korean: return "바이너리 파일을 건너뛰었습니다 (\(reason))."
            case .german: return "Binärdatei übersprungen (\(reason))."
            case .french: return "Fichier binaire ignoré (\(reason))."
            case .spanish: return "Archivo binario omitido (\(reason))."
            }
        case .unreadableContent(let detail):
            switch locale {
            case .english: return "Unable to read text content: \(detail)"
            case .simplifiedChinese: return "无法读取文本内容：\(detail)"
            case .traditionalChinese: return "無法讀取文字內容：\(detail)"
            case .japanese: return "テキスト内容を読み取れませんでした：\(detail)"
            case .korean: return "텍스트 내용을 읽을 수 없습니다: \(detail)"
            case .german: return "Textinhalt konnte nicht gelesen werden: \(detail)"
            case .french: return "Impossible de lire le contenu texte : \(detail)"
            case .spanish: return "No se pudo leer el contenido de texto: \(detail)"
            }
        }
    }
}

public struct SafeFileReadResult: Equatable, Sendable {
    public let text: String
    public let encodingName: String
    public let totalFileSize: Int64
    public let readByteCount: Int
    public let lineCount: Int
    public let isTruncated: Bool
    public let detectedUTI: String?
    public let isDecodedBinaryPlist: Bool

    public init(
        text: String,
        encodingName: String,
        totalFileSize: Int64,
        readByteCount: Int,
        lineCount: Int,
        isTruncated: Bool,
        detectedUTI: String?,
        isDecodedBinaryPlist: Bool = false
    ) {
        self.text = text
        self.encodingName = encodingName
        self.totalFileSize = totalFileSize
        self.readByteCount = readByteCount
        self.lineCount = lineCount
        self.isTruncated = isTruncated
        self.detectedUTI = detectedUTI
        self.isDecodedBinaryPlist = isDecodedBinaryPlist
    }
}

public enum SafeFileReader {
    private static let sniffSampleBytes = 8 * 1024
    private static let readChunkBytes = 64 * 1024
    private static let maxBinaryPlistReadBytes = 4 * 1024 * 1024
    private static let binaryPlistMagic: [UInt8] = [0x62, 0x70, 0x6C, 0x69, 0x73, 0x74, 0x30, 0x30]

    public static func read(
        url: URL,
        maxBytes: Int = 512 * 1024
    ) throws -> SafeFileReadResult {
        let clampedLimit = max(1024, maxBytes)

        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) else {
            throw SafeFileReadError.fileNotFound
        }
        if isDir.boolValue {
            throw SafeFileReadError.directoryNotSupported
        }

        let resourceValues = try? url.resourceValues(forKeys: [
            .isDirectoryKey,
            .isPackageKey,
            .fileSizeKey,
            .contentTypeKey,
        ])
        if resourceValues?.isDirectory == true || resourceValues?.isPackage == true {
            throw SafeFileReadError.directoryNotSupported
        }

        let reportedSize = Int64(resourceValues?.fileSize ?? 0)
        let detectedUTI = resourceValues?.contentType?.identifier ?? Self.fallbackUTI(for: url)

        let handle: FileHandle
        do {
            handle = try FileHandle(forReadingFrom: url)
        } catch {
            throw SafeFileReadError.unreadableContent(error.localizedDescription)
        }
        defer {
            try? handle.close()
        }

        // Read at most clampedLimit + 1 bytes in chunks so we never spike QuickLook memory.
        let targetRead = clampedLimit + 1
        var buffer = Data()
        buffer.reserveCapacity(min(targetRead, Int(max(reportedSize, 4096))))

        var checkedBinaryPlist = false

        while buffer.count < targetRead {
            let remaining = targetRead - buffer.count
            let chunkSize = min(Self.readChunkBytes, remaining)
            let chunk: Data?
            do {
                chunk = try handle.read(upToCount: chunkSize)
            } catch {
                throw SafeFileReadError.unreadableContent(error.localizedDescription)
            }
            guard let chunk, !chunk.isEmpty else { break }
            buffer.append(chunk)

            // Detect Apple Binary Property Lists (`bplist00`) on first read and decode to readable XML.
            if !checkedBinaryPlist && buffer.count >= Self.binaryPlistMagic.count {
                checkedBinaryPlist = true
                if buffer.prefix(Self.binaryPlistMagic.count).elementsEqual(Self.binaryPlistMagic) {
                    return try Self.decodeBinaryPlist(
                        initialBuffer: buffer,
                        handle: handle,
                        reportedSize: reportedSize,
                        maxOutputBytes: clampedLimit,
                        detectedUTI: detectedUTI
                    )
                }
            }

            // Perform early binary check as soon as we have our initial 8 KB sample.
            if buffer.count >= Self.sniffSampleBytes {
                if let binaryReason = Self.detectBinaryReason(in: buffer.prefix(Self.sniffSampleBytes)) {
                    throw SafeFileReadError.binaryFileDetected(reason: binaryReason)
                }
            }
        }

        if buffer.isEmpty {
            return SafeFileReadResult(
                text: "",
                encodingName: "UTF-8",
                totalFileSize: reportedSize,
                readByteCount: 0,
                lineCount: 1,
                isTruncated: false,
                detectedUTI: detectedUTI
            )
        }

        // Final binary check if total read was smaller than sniffSampleBytes.
        let sample = buffer.prefix(Self.sniffSampleBytes)
        if let binaryReason = Self.detectBinaryReason(in: sample) {
            throw SafeFileReadError.binaryFileDetected(reason: binaryReason)
        }

        let exceededReadWindow = buffer.count > clampedLimit
        let isTruncated = exceededReadWindow || (reportedSize > Int64(clampedLimit))
        let rawSlice = exceededReadWindow ? Data(buffer.prefix(clampedLimit)) : buffer

        let (decodedText, encodingName) = try Self.decodeText(from: rawSlice, isTruncated: isTruncated)
        let normalized = Self.normalizeLineEndings(decodedText)
        let lineCount = Self.countLines(in: normalized)
        let totalSize = max(reportedSize, Int64(buffer.count))

        return SafeFileReadResult(
            text: normalized,
            encodingName: encodingName,
            totalFileSize: totalSize,
            readByteCount: rawSlice.count,
            lineCount: lineCount,
            isTruncated: isTruncated,
            detectedUTI: detectedUTI
        )
    }

    // MARK: - Binary Property List Decoding

    private static func decodeBinaryPlist(
        initialBuffer: Data,
        handle: FileHandle,
        reportedSize: Int64,
        maxOutputBytes: Int,
        detectedUTI: String?
    ) throws -> SafeFileReadResult {
        if reportedSize > Int64(Self.maxBinaryPlistReadBytes) {
            throw SafeFileReadError.binaryFileDetected(reason: "Binary Property List")
        }

        var fullData = initialBuffer
        let cap = Self.maxBinaryPlistReadBytes + 1
        while fullData.count < cap {
            let remaining = cap - fullData.count
            let chunkSize = min(Self.readChunkBytes, remaining)
            let chunk: Data?
            do {
                chunk = try handle.read(upToCount: chunkSize)
            } catch {
                throw SafeFileReadError.unreadableContent(error.localizedDescription)
            }
            guard let chunk, !chunk.isEmpty else { break }
            fullData.append(chunk)
        }

        if fullData.count > Self.maxBinaryPlistReadBytes {
            throw SafeFileReadError.binaryFileDetected(reason: "Binary Property List")
        }

        let xmlData: Data
        do {
            var format: PropertyListSerialization.PropertyListFormat = .binary
            let plistObject = try PropertyListSerialization.propertyList(
                from: fullData,
                options: [],
                format: &format
            )
            xmlData = try PropertyListSerialization.data(
                fromPropertyList: plistObject,
                format: .xml,
                options: 0
            )
        } catch {
            throw SafeFileReadError.binaryFileDetected(reason: "Binary Property List")
        }

        let isTruncated = xmlData.count > maxOutputBytes
        let xmlSlice = isTruncated ? Self.trimIncompleteTrailingUTF8(Data(xmlData.prefix(maxOutputBytes))) : xmlData
        let decodedXML = String(decoding: xmlSlice, as: UTF8.self)
        let normalized = Self.normalizeLineEndings(decodedXML)
        let lineCount = Self.countLines(in: normalized)
        let totalSize = max(reportedSize, Int64(fullData.count))

        return SafeFileReadResult(
            text: normalized,
            encodingName: "Binary Plist → XML",
            totalFileSize: totalSize,
            readByteCount: xmlSlice.count,
            lineCount: lineCount,
            isTruncated: isTruncated,
            detectedUTI: detectedUTI,
            isDecodedBinaryPlist: true
        )
    }

    // MARK: - Binary Sniffing

    public static func detectBinaryReason(in sample: Data) -> String? {
        let bytes = [UInt8](sample)
        guard !bytes.isEmpty else { return nil }

        // 1. Check UTF BOMs first so UTF-16 text files are not rejected for containing 0x00 bytes.
        if bytes.starts(with: [0xEF, 0xBB, 0xBF]) {
            return nil // UTF-8 BOM
        }
        if bytes.starts(with: [0xFF, 0xFE, 0x00, 0x00]) || bytes.starts(with: [0x00, 0x00, 0xFE, 0xFF]) {
            return "UTF-32 / binary header"
        }
        if bytes.starts(with: [0xFF, 0xFE]) || bytes.starts(with: [0xFE, 0xFF]) {
            return nil // UTF-16 LE / BE BOM
        }

        // 2. Known binary magic signatures
        let signatures: [(prefix: [UInt8], label: String)] = [
            ([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A], "PNG image"),
            ([0xFF, 0xD8, 0xFF], "JPEG image"),
            ([0x47, 0x49, 0x46, 0x38], "GIF image"),
            ([0x25, 0x50, 0x44, 0x46, 0x2D], "PDF document"),
            ([0x50, 0x4B, 0x03, 0x04], "ZIP archive"),
            ([0x50, 0x4B, 0x05, 0x06], "ZIP archive"),
            ([0x1F, 0x8B], "GZIP archive"),
            ([0x28, 0xB5, 0x2F, 0xFD], "Zstandard archive"),
            ([0xFD, 0x37, 0x7A, 0x58, 0x5A, 0x00], "XZ archive"),
            ([0x42, 0x5A, 0x68], "BZip2 archive"),
            ([0x37, 0x7A, 0xBC, 0xAF, 0x27, 0x1C], "7-Zip archive"),
            ([0x53, 0x51, 0x4C, 0x69, 0x74, 0x65, 0x20, 0x66, 0x6F, 0x72, 0x6D, 0x61, 0x74, 0x20, 0x33, 0x00], "SQLite database"),
            ([0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1], "OLE2 Compound Document"),
            ([0x62, 0x70, 0x6C, 0x69, 0x73, 0x74, 0x30, 0x30], "Binary Property List"),
            ([0xCF, 0xFA, 0xED, 0xFE], "Mach-O binary"),
            ([0xCE, 0xFA, 0xED, 0xFE], "Mach-O binary"),
            ([0xFE, 0xED, 0xFA, 0xCF], "Mach-O binary"),
            ([0xFE, 0xED, 0xFA, 0xCE], "Mach-O binary"),
            ([0xCA, 0xFE, 0xBA, 0xBE], "Universal Mach-O / Java class"),
            ([0x7F, 0x45, 0x4C, 0x46], "ELF binary"),
            ([0x00, 0x61, 0x73, 0x6D], "WebAssembly binary"),
        ]
        for sig in signatures where bytes.starts(with: sig.prefix) {
            return sig.label
        }
        if bytes.count >= 12,
           bytes.starts(with: [0x52, 0x49, 0x46, 0x46]),
           Array(bytes[8..<12]) == [0x57, 0x45, 0x42, 0x50]
        {
            return "WebP image"
        }

        // MPEG-2 Transport Stream (0x47 sync byte every 188 bytes)
        if bytes.count >= 377, bytes[0] == 0x47, bytes[188] == 0x47, bytes[376] == 0x47 {
            return "MPEG-2 transport stream"
        }

        // 3. NUL byte & suspicious control character inspection
        var suspiciousControlCount = 0
        for byte in bytes {
            if byte == 0x00 {
                return "NUL byte in sample"
            }
            // Allow Tab (0x09), LF (0x0A), FF (0x0C), CR (0x0D), and ANSI ESC (0x1B)
            if (byte >= 0x01 && byte <= 0x08) || byte == 0x0B || (byte >= 0x0E && byte <= 0x1A) || (byte >= 0x1C && byte <= 0x1F) {
                suspiciousControlCount += 1
            }
        }

        if bytes.count >= 32 && Double(suspiciousControlCount) / Double(bytes.count) > 0.10 {
            return "high control-byte ratio"
        }

        return nil
    }

    // MARK: - Truncation-Safe Decoding

    private static func decodeText(from data: Data, isTruncated: Bool) throws -> (String, String) {
        let bytes = [UInt8](data)

        // UTF-8 with BOM
        if bytes.starts(with: [0xEF, 0xBB, 0xBF]) {
            let body = Data(bytes.dropFirst(3))
            let trimmed = isTruncated ? trimIncompleteTrailingUTF8(body) : body
            if let text = String(data: trimmed, encoding: .utf8) {
                return (text, "UTF-8 (BOM)")
            }
        }

        // UTF-16 LE with BOM
        if bytes.starts(with: [0xFF, 0xFE]) {
            var body = Data(bytes.dropFirst(2))
            if isTruncated && body.count % 2 != 0 {
                body = body.dropLast()
            }
            if let text = String(data: body, encoding: .utf16LittleEndian) {
                return (text, "UTF-16 LE")
            }
        }

        // UTF-16 BE with BOM
        if bytes.starts(with: [0xFE, 0xFF]) {
            var body = Data(bytes.dropFirst(2))
            if isTruncated && body.count % 2 != 0 {
                body = body.dropLast()
            }
            if let text = String(data: body, encoding: .utf16BigEndian) {
                return (text, "UTF-16 BE")
            }
        }

        // Standard UTF-8 (trim incomplete trailing multi-byte sequence when truncated)
        let utf8Candidate = isTruncated ? trimIncompleteTrailingUTF8(data) : data
        if let text = String(data: utf8Candidate, encoding: .utf8) {
            return (text, "UTF-8")
        }

        // Legacy single-byte fallback (ISO-8859-1 / Windows-1252)
        if let win1252 = String(data: data, encoding: .windowsCP1252) {
            return (win1252, "Windows-1252")
        }
        if let latin1 = String(data: data, encoding: .isoLatin1) {
            return (latin1, "ISO-8859-1")
        }

        return (String(decoding: utf8Candidate, as: UTF8.self), "UTF-8 (Lossy)")
    }

    /// Trims 1–3 trailing bytes if a UTF-8 multi-byte codepoint was sliced mid-sequence at the truncation boundary.
    public static func trimIncompleteTrailingUTF8(_ data: Data) -> Data {
        guard !data.isEmpty else { return data }
        let bytes = [UInt8](data)
        let count = bytes.count

        // Inspect up to the last 4 bytes to find any leading byte of an unfinished multi-byte sequence.
        var trailingContinuation = 0
        var idx = count - 1
        while idx >= 0 && trailingContinuation < 3 && (bytes[idx] & 0b1100_0000) == 0b1000_0000 {
            trailingContinuation += 1
            idx -= 1
        }

        guard idx >= 0 else { return data }
        let lead = bytes[idx]

        // ASCII byte (0xxxxxxx): everything up to `idx` is complete; only orphan continuations (if any) trail.
        if (lead & 0b1000_0000) == 0 {
            return trailingContinuation == 0 ? data : Data(bytes.prefix(count - trailingContinuation))
        }

        let expectedLength: Int
        if (lead & 0b1110_0000) == 0b1100_0000 {
            expectedLength = 2
        } else if (lead & 0b1111_0000) == 0b1110_0000 {
            expectedLength = 3
        } else if (lead & 0b1111_1000) == 0b1111_0000 {
            expectedLength = 4
        } else {
            return data
        }

        let actualLength = 1 + trailingContinuation
        if actualLength < expectedLength {
            return Data(bytes.prefix(idx))
        }
        return data
    }

    private static func normalizeLineEndings(_ input: String) -> String {
        if !input.contains("\r") {
            return input
        }
        return input
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
    }

    private static func countLines(in normalizedText: String) -> Int {
        guard !normalizedText.isEmpty else { return 1 }
        var lines = 1
        for byte in normalizedText.utf8 where byte == 0x0A {
            lines += 1
        }
        if normalizedText.utf8.last == 0x0A && lines > 1 {
            lines -= 1
        }
        return lines
    }

    private static func fallbackUTI(for url: URL) -> String? {
        let ext = url.pathExtension
        guard !ext.isEmpty else { return UTType.data.identifier }
        return UTType(filenameExtension: ext)?.identifier
    }
}
