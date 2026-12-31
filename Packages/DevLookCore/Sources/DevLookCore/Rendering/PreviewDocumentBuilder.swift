import Foundation
import UniformTypeIdentifiers

public struct PreviewMetadata: Equatable, Sendable {
    public let filename: String
    public let effectiveFilename: String
    public let languageID: String
    public let languageDisplayName: String
    public let strippedWrappers: [String]
    public let detectedUTI: String
    public let totalFileSize: Int64
    public let readByteCount: Int
    public let lineCount: Int
    public let encodingName: String
    public let isTruncated: Bool
    public let isMarkdown: Bool

    public init(
        filename: String,
        effectiveFilename: String,
        languageID: String,
        languageDisplayName: String,
        strippedWrappers: [String],
        detectedUTI: String,
        totalFileSize: Int64,
        readByteCount: Int,
        lineCount: Int,
        encodingName: String,
        isTruncated: Bool,
        isMarkdown: Bool
    ) {
        self.filename = filename
        self.effectiveFilename = effectiveFilename
        self.languageID = languageID
        self.languageDisplayName = languageDisplayName
        self.strippedWrappers = strippedWrappers
        self.detectedUTI = detectedUTI
        self.totalFileSize = totalFileSize
        self.readByteCount = readByteCount
        self.lineCount = lineCount
        self.encodingName = encodingName
        self.isTruncated = isTruncated
        self.isMarkdown = isMarkdown
    }

    public static func formatByteSize(_ bytes: Int64) -> String {
        let kb = 1024.0
        let mb = kb * 1024.0
        let gb = mb * 1024.0
        let val = Double(bytes)
        if bytes < 1024 {
            return "\(bytes) B"
        } else if val < mb {
            return String(format: "%.1f KB", val / kb)
        } else if val < gb {
            return String(format: "%.1f MB", val / mb)
        } else {
            return String(format: "%.2f GB", val / gb)
        }
    }
}

public struct PreviewPayload: Equatable, Sendable {
    public let html: String
    public let rawSourceText: String
    public let metadata: PreviewMetadata

    public init(html: String, rawSourceText: String, metadata: PreviewMetadata) {
        self.html = html
        self.rawSourceText = rawSourceText
        self.metadata = metadata
    }
}

public enum PreviewLocale: String, CaseIterable, Equatable, Sendable {
    case english = "en"
    case simplifiedChinese = "zh-Hans"
    case traditionalChinese = "zh-Hant"
    case japanese = "ja"
    case korean = "ko"
    case german = "de"
    case french = "fr"
    case spanish = "es"

    public static func current() -> PreviewLocale {
        resolve(preferredLanguages: Locale.preferredLanguages)
    }

    public static func resolve(preferredLanguages: [String]) -> PreviewLocale {
        for rawTag in preferredLanguages {
            let tag = rawTag
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
                .replacingOccurrences(of: "_", with: "-")
            guard !tag.isEmpty else { continue }

            let parts = tag.split(separator: "-").map(String.init)
            guard let primary = parts.first else { continue }

            switch primary {
            case "zh":
                let isTraditional = parts.contains("hant")
                    || parts.contains("tw")
                    || parts.contains("hk")
                    || parts.contains("mo")
                return isTraditional ? .traditionalChinese : .simplifiedChinese
            case "en":
                return .english
            case "ja":
                return .japanese
            case "ko":
                return .korean
            case "de":
                return .german
            case "fr":
                return .french
            case "es":
                return .spanish
            default:
                continue
            }
        }
        return .english
    }
}

public enum PreviewDocumentBuilder {
    public static func buildPreview(
        for fileURL: URL,
        forceMarkdownMode: Bool = false,
        settings: DevLookSettings = SettingsStore.shared.load(),
        locale: PreviewLocale = .current()
    ) throws -> PreviewPayload {
        // Keep .svg / public.svg-image on macOS's native vector graphic Quick Look previewer
        let lowerExt = fileURL.pathExtension.lowercased()
        if lowerExt == "svg" {
            throw SafeFileReadError.excludedSystemType("SVG vector image")
        }
        if lowerExt == "csv" || lowerExt == "tsv" {
            throw SafeFileReadError.excludedSystemType("CSV / TSV table")
        }
        if let contentType = (try? fileURL.resourceValues(forKeys: [.contentTypeKey]))?.contentType {
            if contentType.conforms(to: .svg) {
                throw SafeFileReadError.excludedSystemType("SVG vector image")
            }
            if contentType.conforms(to: .commaSeparatedText) || contentType.conforms(to: .tabSeparatedText) {
                throw SafeFileReadError.excludedSystemType("CSV / TSV table")
            }
        }
        if let matchedIgnore = settings.isFileIgnored(filename: fileURL.lastPathComponent) {
            throw SafeFileReadError.excludedBySettings(pattern: matchedIgnore)
        }
        let readResult = try SafeFileReader.read(
            url: fileURL,
            maxBytes: settings.truncationLimitBytes
        )
        let firstLine = readResult.text.prefix(256).split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init)
        var detection = LanguageDetector.detect(
            fileURL: fileURL,
            firstLine: firstLine,
            settings: settings
        )

        if readResult.isDecodedBinaryPlist,
           detection.language.id == "plaintext",
           let xmlLang = LanguageCatalog.language(forID: "html")
        {
            detection = LanguageDetectionResult(
                language: xmlLang,
                matchSource: detection.matchSource,
                strippedWrappers: detection.strippedWrappers,
                effectiveFilename: detection.effectiveFilename
            )
        }

        if forceMarkdownMode, let mdLang = LanguageCatalog.language(forID: "markdown") {
            detection = LanguageDetectionResult(
                language: mdLang,
                matchSource: detection.matchSource,
                strippedWrappers: detection.strippedWrappers,
                effectiveFilename: detection.effectiveFilename
            )
        }

        let isMarkdown = forceMarkdownMode || detection.language.isMarkdown
        let metadata = PreviewMetadata(
            filename: fileURL.lastPathComponent,
            effectiveFilename: detection.effectiveFilename,
            languageID: detection.language.id,
            languageDisplayName: detection.language.displayName,
            strippedWrappers: detection.strippedWrappers,
            detectedUTI: readResult.detectedUTI ?? "public.data",
            totalFileSize: readResult.totalFileSize,
            readByteCount: readResult.readByteCount,
            lineCount: readResult.lineCount,
            encodingName: readResult.encodingName,
            isTruncated: readResult.isTruncated,
            isMarkdown: isMarkdown
        )

        let html = renderHTMLDocument(
            text: readResult.text,
            language: detection.language,
            metadata: metadata,
            settings: settings,
            locale: locale
        )

        return PreviewPayload(
            html: html,
            rawSourceText: readResult.text,
            metadata: metadata
        )
    }

    public static func renderHTMLDocument(
        text: String,
        language: LanguageDefinition,
        metadata: PreviewMetadata,
        settings: DevLookSettings,
        locale: PreviewLocale = .current()
    ) -> String {
        let strings = LocalizedBarStrings(locale: locale)
        let highlighted = CodeHighlighter.highlight(code: text, language: language)
        let codeViewHTML = buildCodeViewHTML(
            lineHTMLs: highlighted.lineHTMLs,
            showLineNumbers: settings.showLineNumbers,
            fontSize: settings.fontSize,
            emptyLabel: strings.emptyFile
        )

        let markdownHTML: String? = metadata.isMarkdown
            ? MarkdownHTMLRenderer.renderHTMLBody(markdownSource: text)
            : nil

        let notebookHTML: String? = (!metadata.isMarkdown && !metadata.isTruncated && language.id == "ipynb")
            ? NotebookHTMLRenderer.renderHTMLBody(
                notebookJSON: text,
                labels: NotebookHTMLRenderer.RenderLabels(
                    cellsCount: strings.cellsCount,
                    omittedCellsNotice: strings.omittedCellsNotice
                )
            )
            : nil

        let jsonTreeHTML: String? = (!metadata.isMarkdown && !metadata.isTruncated && language.id == "json")
            ? JSONPreviewRenderer.renderTreeHTML(
                source: text,
                effectiveFilename: metadata.effectiveFilename,
                labels: JSONPreviewRenderer.RenderLabels(
                    expandAll: strings.expandAllButton,
                    collapseAll: strings.collapseAllButton,
                    copyPathTitle: strings.copyJsonPathTitle,
                    copiedPathPrefix: strings.copiedFeedback,
                    keysCount: strings.keysCount,
                    itemsCount: strings.itemsCount,
                    recordsCount: strings.recordsCount
                )
            )
            : nil

        enum DualViewKind {
            case markdown(String)
            case notebook(String)
            case jsonTree(String)
        }

        let dualView: DualViewKind?
        if let mdBody = markdownHTML {
            dualView = .markdown(mdBody)
        } else if let nbBody = notebookHTML {
            dualView = .notebook(nbBody)
        } else if let treeBody = jsonTreeHTML {
            dualView = .jsonTree(treeBody)
        } else {
            dualView = nil
        }

        let initialViewMode: String
        switch dualView {
        case .markdown:
            initialViewMode = settings.markdownDefaultMode == .rendered ? "rendered" : "source"
        case .notebook, .jsonTree:
            initialViewMode = "rendered"
        case nil:
            initialViewMode = "source"
        }

        let themeRules = ThemePalette.cssThemeRules(for: settings.theme)
        // Single-line public keys (e.g. id_rsa.pub) default to wrapped so the key type, Base64 body,
        // and trailing user@host comment are all visible at a glance without horizontal scrolling.
        let effectiveWordWrap = settings.wordWrap || language.id == "sshkey"
        let wrapInitialActive = effectiveWordWrap ? " active" : ""
        let wrapHiddenAttr = initialViewMode == "source" ? "" : " hidden"
        let sourceWrapClass = effectiveWordWrap ? " wrap-lines" : ""

        let copyButtonHTML: String
        if metadata.isTruncated {
            copyButtonHTML = ""
        } else {
            copyButtonHTML = """
            <button type="button" id="btn-copy" class="copy-btn" onclick="copyAll()">
              <svg viewBox="0 0 16 16" aria-hidden="true"><rect x="5" y="5" width="8.5" height="8.5" rx="1.8" fill="none" stroke="currentColor" stroke-width="1.3"/><path d="M10.5 5V3.4C10.5 2.63 9.87 2 9.1 2H3.4C2.63 2 2 2.63 2 3.4V9.1C2 9.87 2.63 10.5 3.4 10.5H5" fill="none" stroke="currentColor" stroke-width="1.3"/></svg>
              <span id="copy-label">\(HTMLTextEscaper.escape(strings.copyButton))</span>
            </button>
            """
        }

        let wrapperHintHTML: String
        if !metadata.strippedWrappers.isEmpty {
            let chain = metadata.strippedWrappers.map { ".\($0)" }.joined(separator: "")
            wrapperHintHTML = "<span class=\"meta-chip\" title=\"\(HTMLTextEscaper.escape(metadata.effectiveFilename))\">\(HTMLTextEscaper.escape(chain)) → \(HTMLTextEscaper.escape(metadata.effectiveFilename))</span>"
        } else {
            wrapperHintHTML = ""
        }

        let truncationBannerHTML: String
        if metadata.isTruncated {
            let totalStr = PreviewMetadata.formatByteSize(metadata.totalFileSize)
            let limitStr = PreviewMetadata.formatByteSize(Int64(metadata.readByteCount))
            let msg = strings.truncatedNotice(total: totalStr, shown: limitStr)
            truncationBannerHTML = """
            <div class="truncation-banner" role="status">
              <svg class="warn-icon" viewBox="0 0 16 16" aria-hidden="true"><path d="M8 1.75L14.75 13.5H1.25L8 1.75Z" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linejoin="round"/><path d="M8 6.2V9.4M8 11.45V11.55" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/></svg>
              <span>\(HTMLTextEscaper.escape(msg))</span>
            </div>
            """
        } else {
            truncationBannerHTML = ""
        }

        let toggleSegmentHTML: String
        if let dualView {
            let renderedActive = initialViewMode == "rendered" ? " active" : ""
            let sourceActive = initialViewMode == "source" ? " active" : ""
            let primaryTabLabel: String
            switch dualView {
            case .jsonTree:
                primaryTabLabel = strings.treeTab
            case .markdown, .notebook:
                primaryTabLabel = strings.renderedTab
            }
            toggleSegmentHTML = """
            <div class="mode-switch" role="tablist" aria-label="\(HTMLTextEscaper.escape(strings.markdownViewModeAriaLabel))">
              <button type="button" id="btn-rendered" class="seg-btn\(renderedActive)" onclick="setMode('rendered')">\(HTMLTextEscaper.escape(primaryTabLabel))</button>
              <button type="button" id="btn-source" class="seg-btn\(sourceActive)" onclick="setMode('source')">\(HTMLTextEscaper.escape(strings.sourceTab))</button>
            </div>
            """
        } else {
            toggleSegmentHTML = ""
        }

        let mainContentHTML: String
        if let dualView {
            let primaryHidden = initialViewMode == "rendered" ? "" : " hidden"
            let srcHidden = initialViewMode == "source" ? "" : " hidden"
            let primaryPaneHTML: String
            switch dualView {
            case .markdown(let mdBody):
                primaryPaneHTML = "<main id=\"pane-rendered\" class=\"markdown-body\"\(primaryHidden)>\n\(mdBody)\n</main>"
            case .notebook(let nbBody):
                primaryPaneHTML = "<main id=\"pane-rendered\" class=\"notebook-pane\"\(primaryHidden)>\n\(nbBody)\n</main>"
            case .jsonTree(let treeBody):
                primaryPaneHTML = "<main id=\"pane-rendered\" class=\"json-pane\"\(primaryHidden)>\n\(treeBody)\n</main>"
            }
            mainContentHTML = """
            \(primaryPaneHTML)
            <section id="pane-source" class="code-container\(sourceWrapClass)"\(srcHidden)>
            \(codeViewHTML)
            </section>
            """
        } else {
            mainContentHTML = """
            <main id="pane-source" class="code-container\(sourceWrapClass)">
            \(codeViewHTML)
            </main>
            """
        }

        let statsSummary = "\(strings.linesCount(metadata.lineCount)) · \(PreviewMetadata.formatByteSize(metadata.totalFileSize)) · \(metadata.encodingName)"

        return """
        <!DOCTYPE html>
        <html lang="\(locale.rawValue)">
        <head>
        <meta charset="utf-8">
        <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; img-src data:;">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <style>
        \(themeRules)
        * { box-sizing: border-box; }
        ::selection { background: var(--selection); }
        ::-webkit-scrollbar { width: 10px; height: 10px; }
        ::-webkit-scrollbar-track { background: transparent; }
        ::-webkit-scrollbar-thumb {
          background: color-mix(in srgb, var(--muted) 32%, transparent);
          border-radius: 999px;
          border: 2px solid transparent;
          background-clip: content-box;
        }
        ::-webkit-scrollbar-thumb:hover {
          background: color-mix(in srgb, var(--muted) 52%, transparent);
          border: 2px solid transparent;
          background-clip: content-box;
        }
        html, body {
          margin: 0;
          padding: 0;
          background: var(--bg);
          color: var(--fg);
          font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", "PingFang SC", "PingFang TC", "Hiragino Sans", "Apple SD Gothic Neo", sans-serif;
          -webkit-font-smoothing: antialiased;
        }
        .topbar {
          position: sticky;
          top: 0;
          z-index: 20;
          contain: layout style;
          display: flex;
          align-items: center;
          justify-content: space-between;
          gap: 12px;
          padding: 7px 14px;
          background: var(--surface);
          border-bottom: 1px solid var(--border);
          font-size: 12px;
          user-select: none;
          -webkit-user-select: none;
        }
        .topbar-left, .topbar-right {
          display: flex;
          align-items: center;
          gap: 8px;
          min-width: 0;
        }
        .lang-badge {
          font-weight: 600;
          color: var(--fg);
          background: color-mix(in srgb, var(--accent) 14%, transparent);
          border: 1px solid color-mix(in srgb, var(--accent) 32%, transparent);
          padding: 2px 8px;
          border-radius: 6px;
          letter-spacing: -0.01em;
          white-space: nowrap;
        }
        .meta-chip {
          font-family: \(settings.fontFamily.cssFontStack);
          font-size: 11px;
          color: var(--muted);
          background: color-mix(in srgb, var(--fg) 6%, transparent);
          padding: 2px 7px;
          border-radius: 5px;
          white-space: nowrap;
        }
        .meta-stats {
          color: var(--muted);
          font-variant-numeric: tabular-nums;
          white-space: nowrap;
          overflow: hidden;
          text-overflow: ellipsis;
        }
        .mode-switch {
          display: inline-flex;
          background: color-mix(in srgb, var(--fg) 7%, transparent);
          border: 1px solid var(--border);
          border-radius: 7px;
          padding: 2px;
          gap: 2px;
        }
        .seg-btn, .copy-btn {
          appearance: none;
          border: none;
          background: transparent;
          color: var(--muted);
          font: inherit;
          font-size: 11.5px;
          font-weight: 500;
          padding: 3px 9px;
          border-radius: 5px;
          cursor: pointer;
          transition: background 120ms ease-out, color 120ms ease-out;
        }
        .seg-btn:hover, .copy-btn:hover {
          color: var(--fg);
        }
        .seg-btn.active {
          background: var(--bg);
          color: var(--fg);
          box-shadow: 0 1px 2px rgba(0, 0, 0, 0.08);
        }
        .copy-btn {
          display: inline-flex;
          align-items: center;
          gap: 5px;
          border: 1px solid var(--border);
          background: var(--bg);
          color: var(--fg);
          border-radius: 6px;
          padding: 3px 9px;
        }
        .copy-btn.active {
          background: color-mix(in srgb, var(--accent) 15%, var(--bg));
          border-color: color-mix(in srgb, var(--accent) 45%, var(--border));
          color: var(--fg);
        }
        .copy-btn:active {
          transform: translateY(0.5px);
        }
        .copy-btn svg {
          width: 12px;
          height: 12px;
        }
        .truncation-banner {
          display: flex;
          align-items: center;
          gap: 8px;
          padding: 7px 14px;
          background: var(--warn-bg);
          border-bottom: 1px solid var(--warn-border);
          color: var(--warn-fg);
          font-size: 12px;
          font-weight: 500;
        }
        .warn-icon {
          width: 14px;
          height: 14px;
          flex-shrink: 0;
        }
        .code-container {
          width: 100%;
          overflow-x: auto;
          padding: 10px 0 18px 0;
        }
        .code-view {
          font-family: \(settings.fontFamily.cssFontStack);
          font-size: \(settings.fontSize)px;
          line-height: 1.55;
          tab-size: \(settings.tabWidth);
        }
        .code-chunk {
          content-visibility: auto;
          contain: layout style;
          min-width: 100%;
          width: max-content;
        }
        .code-container.wrap-lines .code-chunk {
          width: 100%;
          min-width: 0;
        }
        .cl {
          position: relative;
          display: block;
          min-height: 1.55em;
          padding: 0 16px 0 var(--gutter-w, 56px);
          white-space: pre;
        }
        .code-view.no-gutter .cl {
          padding-left: 16px;
        }
        .code-view:not(.no-gutter) .cl::before {
          content: attr(data-ln);
          position: absolute;
          left: 0;
          top: 0;
          width: calc(var(--gutter-w, 56px) - 14px);
          text-align: right;
          color: var(--gutter);
          font-variant-numeric: tabular-nums;
          user-select: none;
          -webkit-user-select: none;
          pointer-events: none;
        }
        .code-container.wrap-lines .cl {
          white-space: pre-wrap;
          overflow-wrap: anywhere;
          word-break: break-word;
        }
        .empty-state {
          padding: 28px 18px;
          color: var(--muted);
          font-size: 13px;
          font-style: italic;
        }
        /* Syntax Tokens */
        .hl-kw { color: var(--hl-kw); font-weight: 500; }
        .hl-ty { color: var(--hl-ty); }
        .hl-fn { color: var(--hl-fn); }
        .hl-str { color: var(--hl-str); }
        .hl-num { color: var(--hl-num); }
        .hl-con { color: var(--hl-con); }
        .hl-prop { color: var(--hl-prop); }
        .hl-bi { color: var(--hl-bi); }
        .hl-tag { color: var(--hl-tag); }
        .hl-attr { color: var(--hl-attr); }
        .hl-op { color: var(--hl-op); }
        .hl-cmt { color: var(--hl-cmt); font-style: italic; }
        .hl-hd { color: var(--hl-hd); font-weight: 600; }
        .hl-add { color: var(--hl-add-fg); background: var(--hl-add-bg); display: inline-block; width: 100%; }
        .hl-del { color: var(--hl-del-fg); background: var(--hl-del-bg); display: inline-block; width: 100%; }

        /* Markdown Typography (68ch readable measure) */
        .markdown-body {
          max-width: 72ch;
          margin: 0 auto;
          padding: 24px 28px 44px 28px;
          font-size: \(max(13, settings.fontSize + 1))px;
          line-height: 1.68;
          color: var(--fg);
          overflow-wrap: break-word;
        }
        .markdown-body > *:first-child { margin-top: 0 !important; }
        .markdown-body h1, .markdown-body h2, .markdown-body h3,
        .markdown-body h4, .markdown-body h5, .markdown-body h6 {
          margin-top: 1.55em;
          margin-bottom: 0.55em;
          font-weight: 650;
          line-height: 1.28;
          letter-spacing: -0.02em;
          text-wrap: balance;
        }
        .markdown-body h1 { font-size: 1.75em; padding-bottom: 0.28em; border-bottom: 1px solid var(--border); }
        .markdown-body h2 { font-size: 1.38em; padding-bottom: 0.24em; border-bottom: 1px solid var(--border); }
        .markdown-body h3 { font-size: 1.16em; }
        .markdown-body h4 { font-size: 1.02em; }
        .markdown-body p, .markdown-body ul, .markdown-body ol, .markdown-body blockquote, .markdown-body .table-wrap, .markdown-body .fence-block {
          margin-top: 0;
          margin-bottom: 1.05em;
        }
        .markdown-body ul, .markdown-body ol { padding-left: 1.6em; }
        .markdown-body li + li { margin-top: 0.28em; }
        .markdown-body li > p { margin-bottom: 0.35em; }
        .markdown-body li.task-item {
          list-style: none;
          margin-left: -1.35em;
          display: flex;
          align-items: flex-start;
          gap: 8px;
        }
        .task-box {
          display: inline-flex;
          width: 16px;
          height: 16px;
          margin-top: 4px;
          flex-shrink: 0;
        }
        .task-box svg { width: 16px; height: 16px; }
        .box-empty { fill: none; stroke: var(--border); stroke-width: 1.5; }
        .box-fill { fill: var(--accent); stroke: var(--accent); stroke-width: 1.5; }
        .box-tick { fill: none; stroke: #FFFFFF; stroke-width: 1.8; stroke-linecap: round; stroke-linejoin: round; }
        .task-body { flex: 1; min-width: 0; }
        .markdown-body a {
          color: var(--accent);
          text-decoration: underline;
          text-underline-offset: 0.18em;
        }
        .markdown-body code {
          font-family: \(settings.fontFamily.cssFontStack);
          font-size: 0.88em;
          background: var(--surface);
          border: 1px solid var(--border);
          padding: 0.14em 0.38em;
          border-radius: 5px;
        }
        .markdown-body blockquote {
          margin-left: 0;
          padding: 2px 0 2px 14px;
          color: var(--muted);
          border-left: 1px solid var(--border);
        }
        .markdown-body hr {
          border: none;
          border-top: 1px solid var(--border);
          margin: 1.6em 0;
        }
        .fence-block {
          background: var(--surface);
          border: 1px solid var(--border);
          border-radius: 10px;
          overflow: hidden;
        }
        .fence-header {
          padding: 5px 12px;
          font-size: 11px;
          font-weight: 500;
          color: var(--muted);
          border-bottom: 1px solid var(--border);
          user-select: none;
          -webkit-user-select: none;
        }
        .fence-block pre {
          margin: 0;
          padding: 12px 14px;
          overflow-x: auto;
          font-family: \(settings.fontFamily.cssFontStack);
          font-size: \(settings.fontSize)px;
          line-height: 1.52;
          tab-size: \(settings.tabWidth);
        }
        .fence-block pre code {
          background: transparent;
          border: none;
          padding: 0;
          font-size: inherit;
        }
        .table-wrap { overflow-x: auto; }
        .markdown-body table {
          width: 100%;
          border-collapse: collapse;
          font-size: 0.94em;
          font-variant-numeric: tabular-nums;
        }
        .markdown-body th, .markdown-body td {
          border: 1px solid var(--border);
          padding: 7px 12px;
        }
        .markdown-body th {
          background: var(--surface);
          font-weight: 600;
        }
        .offline-img-pill {
          display: inline-block;
          font-size: 0.86em;
          color: var(--muted);
          background: var(--surface);
          border: 1px solid var(--border);
          border-radius: 6px;
          padding: 2px 8px;
        }
        /* Front Matter Card */
        .frontmatter-card {
          margin: 0 0 1.4em 0;
          background: var(--surface);
          border: 1px solid var(--border);
          border-radius: 10px;
          overflow: hidden;
          font-size: 0.9em;
        }
        .frontmatter-head {
          padding: 6px 12px;
          border-bottom: 1px solid var(--border);
          display: flex;
          align-items: center;
        }
        .frontmatter-badge {
          font-size: 11px;
          font-weight: 600;
          color: var(--muted);
          letter-spacing: 0.01em;
        }
        .markdown-body table.frontmatter-table {
          width: 100%;
          border-collapse: collapse;
          margin: 0;
          font-size: 12.5px;
        }
        .markdown-body table.frontmatter-table th.fm-key,
        .markdown-body table.frontmatter-table td.fm-val {
          border: none;
          border-bottom: 1px solid color-mix(in srgb, var(--border) 65%, transparent);
          padding: 6px 12px;
          text-align: left;
          vertical-align: top;
          background: transparent;
        }
        .markdown-body table.frontmatter-table tr:last-child th.fm-key,
        .markdown-body table.frontmatter-table tr:last-child td.fm-val {
          border-bottom: none;
        }
        .markdown-body table.frontmatter-table th.fm-key {
          width: 24%;
          min-width: 100px;
          font-family: \(settings.fontFamily.cssFontStack);
          font-weight: 500;
          color: var(--muted);
          white-space: nowrap;
        }
        .fm-pills {
          display: flex;
          flex-wrap: wrap;
          gap: 5px;
        }
        .fm-pill {
          display: inline-block;
          padding: 1px 7px;
          border-radius: 999px;
          background: color-mix(in srgb, var(--accent) 12%, transparent);
          border: 1px solid color-mix(in srgb, var(--accent) 26%, transparent);
          color: var(--fg);
          font-size: 11.5px;
          line-height: 1.45;
        }
        .fm-empty { color: var(--muted); }

        /* Structured JSON Tree */
        .json-pane {
          padding: 10px 18px 28px 18px;
          font-family: \(settings.fontFamily.cssFontStack);
          font-size: \(settings.fontSize)px;
          line-height: 1.6;
        }
        .json-toolbar {
          display: flex;
          align-items: center;
          justify-content: space-between;
          gap: 10px;
          margin-bottom: 10px;
          font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", sans-serif;
          font-size: 11.5px;
          user-select: none;
          -webkit-user-select: none;
        }
        .json-toolbar-actions {
          display: flex;
          align-items: center;
          gap: 6px;
        }
        .json-mini-btn {
          appearance: none;
          border: 1px solid var(--border);
          background: var(--surface);
          color: var(--muted);
          font: inherit;
          padding: 2px 9px;
          border-radius: 6px;
          cursor: pointer;
          transition: color 120ms ease-out, border-color 120ms ease-out;
        }
        .json-mini-btn:hover {
          color: var(--fg);
          border-color: color-mix(in srgb, var(--accent) 40%, var(--border));
        }
        .json-path-toast {
          font-family: \(settings.fontFamily.cssFontStack);
          font-size: 11px;
          color: var(--accent);
          opacity: 0;
          transition: opacity 150ms ease-out;
          overflow: hidden;
          text-overflow: ellipsis;
          white-space: nowrap;
        }
        .json-path-toast.visible { opacity: 1; }
        .json-tree details.jt-node {
          margin: 1px 0;
        }
        .json-tree summary.jt-summary {
          list-style: none;
          cursor: pointer;
          padding: 1px 6px;
          border-radius: 5px;
          display: flex;
          align-items: baseline;
          gap: 4px;
          flex-wrap: wrap;
        }
        .json-tree summary.jt-summary::-webkit-details-marker { display: none; }
        .json-tree summary.jt-summary::before {
          content: "▸";
          display: inline-block;
          width: 12px;
          color: var(--muted);
          font-size: 10px;
          transition: transform 110ms ease-out;
          flex-shrink: 0;
        }
        .json-tree details.jt-node[open] > summary.jt-summary::before {
          transform: rotate(90deg);
        }
        .json-tree summary.jt-summary:hover,
        .json-tree .jt-leaf:hover {
          background: color-mix(in srgb, var(--fg) 4%, transparent);
        }
        .json-tree .jt-children {
          margin-left: 14px;
          padding-left: 10px;
          border-left: 1px solid color-mix(in srgb, var(--border) 70%, transparent);
        }
        .json-tree .jt-leaf {
          padding: 1px 6px 1px 18px;
          border-radius: 5px;
          display: flex;
          align-items: baseline;
          gap: 2px;
          flex-wrap: wrap;
        }
        .jt-key, .jt-idx { cursor: pointer; }
        .jt-idx { color: var(--muted); font-size: 0.92em; }
        .jt-colon, .jt-brace { color: var(--muted); }
        .jt-count {
          font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", sans-serif;
          font-size: 10.5px;
          color: var(--muted);
          background: color-mix(in srgb, var(--fg) 6%, transparent);
          padding: 0 6px;
          border-radius: 999px;
          margin-left: 2px;
        }
        .jt-str {
          overflow-wrap: anywhere;
          word-break: break-word;
        }
        .jt-path-btn {
          appearance: none;
          border: none;
          background: transparent;
          color: var(--muted);
          font-family: \(settings.fontFamily.cssFontStack);
          font-size: 10.5px;
          margin-left: auto;
          padding: 0 5px;
          border-radius: 4px;
          cursor: pointer;
          opacity: 0;
          max-width: 40%;
          overflow: hidden;
          text-overflow: ellipsis;
          white-space: nowrap;
          transition: opacity 100ms ease-out, color 100ms ease-out;
        }
        .json-tree summary.jt-summary:hover > .jt-path-btn,
        .json-tree .jt-leaf:hover > .jt-path-btn,
        .jt-path-btn:focus-visible {
          opacity: 0.85;
        }
        .jt-path-btn:hover {
          color: var(--accent);
          opacity: 1;
        }

        /* Jupyter Notebook Preview */
        .notebook-pane {
          max-width: 82ch;
          margin: 0 auto;
          padding: 18px 24px 40px 24px;
        }
        .nb-meta {
          display: flex;
          align-items: center;
          justify-content: space-between;
          gap: 10px;
          padding: 0 2px 12px 2px;
          margin-bottom: 14px;
          border-bottom: 1px solid var(--border);
          font-size: 12px;
          color: var(--muted);
        }
        .nb-kernel {
          font-weight: 600;
          color: var(--fg);
        }
        .nb-cell {
          margin-bottom: 16px;
        }
        .nb-md-body {
          max-width: none;
          margin: 0;
          padding: 2px 4px;
        }
        .nb-code-frame {
          background: var(--surface);
          border: 1px solid var(--border);
          border-radius: 10px;
          overflow: hidden;
        }
        .nb-prompt {
          padding: 4px 12px;
          font-family: \(settings.fontFamily.cssFontStack);
          font-size: 11px;
          color: var(--muted);
          border-bottom: 1px solid var(--border);
          user-select: none;
          -webkit-user-select: none;
        }
        .nb-code-pre, .nb-raw-pre {
          margin: 0;
          padding: 11px 14px;
          overflow-x: auto;
          font-family: \(settings.fontFamily.cssFontStack);
          font-size: \(settings.fontSize)px;
          line-height: 1.52;
          tab-size: \(settings.tabWidth);
        }
        .nb-raw-pre {
          background: var(--surface);
          border: 1px solid var(--border);
          border-radius: 10px;
        }
        .nb-outputs {
          margin-top: 6px;
          padding-left: 12px;
          border-left: 2px solid var(--border);
          display: flex;
          flex-direction: column;
          gap: 6px;
        }
        .nb-output pre {
          margin: 0;
          padding: 8px 11px;
          background: color-mix(in srgb, var(--surface) 75%, transparent);
          border: 1px solid color-mix(in srgb, var(--border) 75%, transparent);
          border-radius: 7px;
          overflow-x: auto;
          font-family: \(settings.fontFamily.cssFontStack);
          font-size: \(max(11, settings.fontSize - 1))px;
          line-height: 1.48;
          white-space: pre-wrap;
          overflow-wrap: anywhere;
        }
        .nb-output.nb-stderr pre {
          background: var(--warn-bg);
          border-color: var(--warn-border);
          color: var(--warn-fg);
        }
        .nb-output.nb-error {
          background: var(--hl-del-bg);
          border: 1px solid color-mix(in srgb, var(--hl-del-fg) 35%, var(--border));
          border-radius: 8px;
          overflow: hidden;
        }
        .nb-error-title {
          padding: 5px 11px;
          font-family: \(settings.fontFamily.cssFontStack);
          font-size: 12px;
          font-weight: 600;
          color: var(--hl-del-fg);
          border-bottom: 1px solid color-mix(in srgb, var(--hl-del-fg) 22%, transparent);
        }
        .nb-output.nb-error pre {
          background: transparent;
          border: none;
          border-radius: 0;
          color: var(--hl-del-fg);
        }
        .nb-img {
          display: block;
          max-width: 100%;
          height: auto;
          border-radius: 6px;
          background: #FFFFFF;
          padding: 4px;
          border: 1px solid var(--border);
        }
        .nb-omitted {
          text-align: center;
          padding: 10px;
          font-size: 12px;
          color: var(--muted);
        }
        [hidden] { display: none !important; }
        </style>
        </head>
        <body>
        <header class="topbar">
          <div class="topbar-left">
            <span class="lang-badge">\(HTMLTextEscaper.escape(metadata.languageDisplayName))</span>
            \(wrapperHintHTML)
            <span class="meta-stats">\(HTMLTextEscaper.escape(statsSummary))</span>
          </div>
          <div class="topbar-right">
            \(toggleSegmentHTML)
            <button type="button" id="btn-wrap" class="copy-btn\(wrapInitialActive)" onclick="toggleWrap()"\(wrapHiddenAttr)>
              <span>\(HTMLTextEscaper.escape(strings.wrapButton))</span>
            </button>
            \(copyButtonHTML)
          </div>
        </header>
        \(truncationBannerHTML)
        \(mainContentHTML)
        <script>
        function setMode(mode) {
          var r = document.getElementById('pane-rendered');
          var s = document.getElementById('pane-source');
          var br = document.getElementById('btn-rendered');
          var bs = document.getElementById('btn-source');
          var bw = document.getElementById('btn-wrap');
          if (!r || !s) return;
          if (mode === 'rendered') {
            r.hidden = false; s.hidden = true;
            if (br) br.classList.add('active');
            if (bs) bs.classList.remove('active');
            if (bw) bw.hidden = true;
          } else {
            r.hidden = true; s.hidden = false;
            if (bs) bs.classList.add('active');
            if (br) br.classList.remove('active');
            if (bw) bw.hidden = false;
          }
        }
        function setAllJsonDetails(expanded) {
          var nodes = document.querySelectorAll('.json-tree details.jt-node');
          for (var i = 0; i < nodes.length; i++) {
            nodes[i].open = expanded;
          }
        }
        var toastTimer = null;
        function copyJsonPath(e, el) {
          if (e) { e.stopPropagation(); e.preventDefault(); }
          var path = el && el.getAttribute ? el.getAttribute('data-jpath') : '';
          if (!path) return;
          if (!sendToNativePasteboard(path) && navigator.clipboard) {
            navigator.clipboard.writeText(path);
          }
          var toast = document.getElementById('json-path-toast');
          if (toast) {
            toast.textContent = '\(HTMLTextEscaper.escape(strings.copiedFeedback)): ' + path;
            toast.classList.add('visible');
            if (toastTimer) clearTimeout(toastTimer);
            toastTimer = setTimeout(function() { toast.classList.remove('visible'); }, 1500);
          }
        }
        function toggleWrap() {
          var pane = document.getElementById('pane-source');
          if (!pane) return;
          var wrapped = pane.classList.toggle('wrap-lines');
          var bw = document.getElementById('btn-wrap');
          if (bw) bw.classList.toggle('active', wrapped);
        }
        function sendToNativePasteboard(selectionText) {
          if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.devlookCopy) {
            window.webkit.messageHandlers.devlookCopy.postMessage({ selection: selectionText || '' });
            return true;
          }
          return false;
        }
        var copyResetTimer = null;
        function copyAll() {
          var sel = window.getSelection ? window.getSelection().toString() : '';
          var label = document.getElementById('copy-label');
          if (!sendToNativePasteboard(sel) && navigator.clipboard) {
            if (sel) {
              navigator.clipboard.writeText(sel);
            } else {
              var rows = document.querySelectorAll('.cl');
              var lines = Array.prototype.map.call(rows, function(el) { return el.textContent; });
              navigator.clipboard.writeText(lines.join('\\n'));
            }
          }
          if (label) {
            label.textContent = '\(HTMLTextEscaper.escape(strings.copiedFeedback))';
            if (copyResetTimer) clearTimeout(copyResetTimer);
            copyResetTimer = setTimeout(function() {
              label.textContent = '\(HTMLTextEscaper.escape(strings.copyButton))';
            }, 1400);
          }
        }
        document.addEventListener('copy', function(e) {
          var sel = window.getSelection ? window.getSelection().toString() : '';
          if (sel && sendToNativePasteboard(sel)) {
            e.preventDefault();
          }
        });
        document.addEventListener('keydown', function(e) {
          if ((e.metaKey || e.ctrlKey) && !e.shiftKey && !e.altKey && (e.key === 'c' || e.key === 'C')) {
            var sel = window.getSelection ? window.getSelection().toString() : '';
            if (sel && sendToNativePasteboard(sel)) {
              e.preventDefault();
            }
          }
        });
        </script>
        </body>
        </html>
        """
    }

    private static func buildCodeViewHTML(
        lineHTMLs: [String],
        showLineNumbers: Bool,
        fontSize: Int,
        emptyLabel: String
    ) -> String {
        if lineHTMLs.count == 1 && lineHTMLs[0].isEmpty {
            return "<div class=\"empty-state\">\(HTMLTextEscaper.escape(emptyLabel))</div>"
        }

        let chunkSize = 80
        let totalLines = lineHTMLs.count
        let gutterDigits = max(2, String(totalLines).count)
        let lineHeightPx = Int((Double(fontSize) * 1.55).rounded())
        let viewClass = showLineNumbers ? "code-view" : "code-view no-gutter"
        let styleAttr = showLineNumbers ? " style=\"--gutter-w: calc(\(gutterDigits)ch + 30px);\"" : ""

        var html = "<div class=\"\(viewClass)\"\(styleAttr)>"
        html.reserveCapacity(totalLines * 64)

        var start = 0
        while start < totalLines {
            let end = min(start + chunkSize, totalLines)
            let chunkHeight = max(lineHeightPx, (end - start) * lineHeightPx)
            html.append("<div class=\"code-chunk\" style=\"contain-intrinsic-block-size: auto \(chunkHeight)px;\">")
            if showLineNumbers {
                for idx in start..<end {
                    html.append("<div class=\"cl\" data-ln=\"\(idx + 1)\">\(lineHTMLs[idx])</div>")
                }
            } else {
                for idx in start..<end {
                    html.append("<div class=\"cl\">\(lineHTMLs[idx])</div>")
                }
            }
            html.append("</div>")
            start = end
        }

        html.append("</div>")
        return html
    }
}

private struct LocalizedBarStrings {
    let locale: PreviewLocale

    var markdownViewModeAriaLabel: String {
        switch locale {
        case .english: return "Markdown view mode"
        case .simplifiedChinese: return "Markdown 视图模式"
        case .traditionalChinese: return "Markdown 檢視模式"
        case .japanese: return "Markdown 表示モード"
        case .korean: return "Markdown 보기 모드"
        case .german: return "Markdown-Ansichtsmodus"
        case .french: return "Mode d’affichage Markdown"
        case .spanish: return "Modo de vista Markdown"
        }
    }

    var renderedTab: String {
        switch locale {
        case .english: return "Rendered"
        case .simplifiedChinese: return "渲染"
        case .traditionalChinese: return "渲染"
        case .japanese: return "プレビュー"
        case .korean: return "렌더링"
        case .german: return "Gerendert"
        case .french: return "Rendu"
        case .spanish: return "Vista"
        }
    }

    var treeTab: String {
        switch locale {
        case .english: return "Tree"
        case .simplifiedChinese: return "树形"
        case .traditionalChinese: return "樹狀"
        case .japanese: return "ツリー"
        case .korean: return "트리"
        case .german: return "Baum"
        case .french: return "Arbre"
        case .spanish: return "Árbol"
        }
    }

    var expandAllButton: String {
        switch locale {
        case .english: return "Expand all"
        case .simplifiedChinese: return "全部展开"
        case .traditionalChinese: return "全部展開"
        case .japanese: return "すべて展開"
        case .korean: return "모두 펼치기"
        case .german: return "Alle aufklappen"
        case .french: return "Tout déplier"
        case .spanish: return "Expandir todo"
        }
    }

    var collapseAllButton: String {
        switch locale {
        case .english: return "Collapse all"
        case .simplifiedChinese: return "全部折叠"
        case .traditionalChinese: return "全部摺疊"
        case .japanese: return "すべて折りたたむ"
        case .korean: return "모두 접기"
        case .german: return "Alle zuklappen"
        case .french: return "Tout replier"
        case .spanish: return "Contraer todo"
        }
    }

    var copyJsonPathTitle: String {
        switch locale {
        case .english: return "Copy JSONPath"
        case .simplifiedChinese: return "复制 JSONPath"
        case .traditionalChinese: return "複製 JSONPath"
        case .japanese: return "JSONPath をコピー"
        case .korean: return "JSONPath 복사"
        case .german: return "JSONPath kopieren"
        case .french: return "Copier le JSONPath"
        case .spanish: return "Copiar JSONPath"
        }
    }

    func keysCount(_ count: Int) -> String {
        switch locale {
        case .english: return count == 1 ? "1 key" : "\(count) keys"
        case .simplifiedChinese: return "\(count) 个键"
        case .traditionalChinese: return "\(count) 個鍵"
        case .japanese: return "\(count) キー"
        case .korean: return "키 \(count)개"
        case .german: return count == 1 ? "1 Schlüssel" : "\(count) Schlüssel"
        case .french: return count <= 1 ? "\(count) clé" : "\(count) clés"
        case .spanish: return count == 1 ? "1 clave" : "\(count) claves"
        }
    }

    func itemsCount(_ count: Int) -> String {
        switch locale {
        case .english: return count == 1 ? "1 item" : "\(count) items"
        case .simplifiedChinese: return "\(count) 项"
        case .traditionalChinese: return "\(count) 項"
        case .japanese: return "\(count) 件"
        case .korean: return "항목 \(count)개"
        case .german: return count == 1 ? "1 Element" : "\(count) Elemente"
        case .french: return count <= 1 ? "\(count) élément" : "\(count) éléments"
        case .spanish: return count == 1 ? "1 elemento" : "\(count) elementos"
        }
    }

    func recordsCount(_ count: Int) -> String {
        switch locale {
        case .english: return count == 1 ? "1 record" : "\(count) records"
        case .simplifiedChinese: return "\(count) 条记录"
        case .traditionalChinese: return "\(count) 筆記錄"
        case .japanese: return "\(count) レコード"
        case .korean: return "레코드 \(count)개"
        case .german: return count == 1 ? "1 Eintrag" : "\(count) Einträge"
        case .french: return count <= 1 ? "\(count) entrée" : "\(count) entrées"
        case .spanish: return count == 1 ? "1 registro" : "\(count) registros"
        }
    }

    func cellsCount(_ count: Int) -> String {
        switch locale {
        case .english: return count == 1 ? "1 cell" : "\(count) cells"
        case .simplifiedChinese: return "\(count) 个单元格"
        case .traditionalChinese: return "\(count) 個儲存格"
        case .japanese: return "\(count) セル"
        case .korean: return "셀 \(count)개"
        case .german: return count == 1 ? "1 Zelle" : "\(count) Zellen"
        case .french: return count <= 1 ? "\(count) cellule" : "\(count) cellules"
        case .spanish: return count == 1 ? "1 celda" : "\(count) celdas"
        }
    }

    func omittedCellsNotice(_ omitted: Int) -> String {
        switch locale {
        case .english: return "\(omitted) more cells omitted — switch to Source to inspect raw JSON"
        case .simplifiedChinese: return "已省略其余 \(omitted) 个单元格 — 可切换至「源码」查看原始 JSON"
        case .traditionalChinese: return "已略過其餘 \(omitted) 個儲存格 — 可切換至「原始碼」檢視原始 JSON"
        case .japanese: return "残り \(omitted) セルを省略しました — 生 JSON は「ソース」で確認できます"
        case .korean: return "나머지 \(omitted)개 셀이 생략되었습니다 — 원본 JSON은 ‘소스’에서 확인하세요"
        case .german: return "\(omitted) weitere Zellen ausgelassen — im Tab „Quelltext“ Roh-JSON anzeigen"
        case .french: return "\(omitted) cellules supplémentaires masquées — passez à « Source » pour le JSON brut"
        case .spanish: return "\(omitted) celdas adicionales omitidas — cambia a «Código» para ver el JSON sin procesar"
        }
    }

    var sourceTab: String {
        switch locale {
        case .english: return "Source"
        case .simplifiedChinese: return "源码"
        case .traditionalChinese: return "原始碼"
        case .japanese: return "ソース"
        case .korean: return "소스"
        case .german: return "Quelltext"
        case .french: return "Source"
        case .spanish: return "Código"
        }
    }

    var copyButton: String {
        switch locale {
        case .english: return "Copy"
        case .simplifiedChinese: return "复制"
        case .traditionalChinese: return "複製"
        case .japanese: return "コピー"
        case .korean: return "복사"
        case .german: return "Kopieren"
        case .french: return "Copier"
        case .spanish: return "Copiar"
        }
    }

    var wrapButton: String {
        switch locale {
        case .english: return "Wrap"
        case .simplifiedChinese: return "折行"
        case .traditionalChinese: return "換行"
        case .japanese: return "折り返し"
        case .korean: return "줄바꿈"
        case .german: return "Umbruch"
        case .french: return "Retour ligne"
        case .spanish: return "Ajuste"
        }
    }

    var copiedFeedback: String {
        switch locale {
        case .english: return "Copied"
        case .simplifiedChinese: return "已复制"
        case .traditionalChinese: return "已複製"
        case .japanese: return "コピー済み"
        case .korean: return "복사됨"
        case .german: return "Kopiert"
        case .french: return "Copié"
        case .spanish: return "Copiado"
        }
    }

    var emptyFile: String {
        switch locale {
        case .english: return "Empty file (0 bytes)"
        case .simplifiedChinese: return "空文件（0 字节）"
        case .traditionalChinese: return "空檔案（0 位元組）"
        case .japanese: return "空のファイル（0 バイト）"
        case .korean: return "빈 파일 (0 바이트)"
        case .german: return "Leere Datei (0 Byte)"
        case .french: return "Fichier vide (0 octet)"
        case .spanish: return "Archivo vacío (0 bytes)"
        }
    }

    func linesCount(_ count: Int) -> String {
        switch locale {
        case .english:
            return count == 1 ? "1 line" : "\(count) lines"
        case .simplifiedChinese, .traditionalChinese, .japanese:
            return "\(count) 行"
        case .korean:
            return "\(count)줄"
        case .german:
            return count == 1 ? "1 Zeile" : "\(count) Zeilen"
        case .french:
            return count <= 1 ? "\(count) ligne" : "\(count) lignes"
        case .spanish:
            return count == 1 ? "1 línea" : "\(count) líneas"
        }
    }

    func truncatedNotice(total: String, shown: String) -> String {
        switch locale {
        case .english:
            return "Large file (\(total)) — preview truncated to first \(shown) to stay within Quick Look memory limits"
        case .simplifiedChinese:
            return "文件较大（共 \(total)），为保护快速查看内存已截断预览前 \(shown)"
        case .traditionalChinese:
            return "檔案較大（共 \(total)），為保護快速查看記憶體已截斷預覽前 \(shown)"
        case .japanese:
            return "大容量ファイル（合計 \(total)）— クイックルックのメモリ上限を保護するため先頭 \(shown) のみ表示しています"
        case .korean:
            return "대용량 파일(\(total)) — 훑어보기 메모리 제한 보호를 위해 앞부분 \(shown)까지만 미리보기로 표시합니다"
        case .german:
            return "Große Datei (\(total)) — Vorschau auf die ersten \(shown) gekürzt, um das Quick Look-Speicherlimit einzuhalten"
        case .french:
            return "Fichier volumineux (\(total)) — aperçu tronqué aux premiers \(shown) pour respecter la limite mémoire de Coup d’œil"
        case .spanish:
            return "Archivo grande (\(total)) — vista previa truncada a los primeros \(shown) para respetar el límite de memoria de Vista Rápida"
        }
    }
}
