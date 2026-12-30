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

public enum PreviewLocale: String, Sendable {
    case english = "en"
    case simplifiedChinese = "zh-Hans"

    public static func current() -> PreviewLocale {
        for lang in Locale.preferredLanguages {
            if lang.lowercased().hasPrefix("zh") {
                return .simplifiedChinese
            }
            if lang.lowercased().hasPrefix("en") {
                return .english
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
        if fileURL.pathExtension.lowercased() == "svg" {
            throw SafeFileReadError.excludedSystemType("SVG vector image")
        }
        if let contentType = (try? fileURL.resourceValues(forKeys: [.contentTypeKey]))?.contentType,
           contentType.conforms(to: .svg)
        {
            throw SafeFileReadError.excludedSystemType("SVG vector image")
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
        let codeTableHTML = buildCodeTableHTML(
            lineHTMLs: highlighted.lineHTMLs,
            showLineNumbers: settings.showLineNumbers,
            emptyLabel: strings.emptyFile
        )

        let markdownHTML: String? = metadata.isMarkdown
            ? MarkdownHTMLRenderer.renderHTMLBody(markdownSource: text)
            : nil

        let defaultMarkdownView = settings.markdownDefaultMode == .rendered ? "rendered" : "source"
        let themeRules = ThemePalette.cssThemeRules(for: settings.theme)
        let wrapInitialActive = settings.wordWrap ? " active" : ""
        let bodyWrapClass = settings.wordWrap ? " class=\"wrap-lines\"" : ""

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
        if metadata.isMarkdown {
            let renderedActive = defaultMarkdownView == "rendered" ? " active" : ""
            let sourceActive = defaultMarkdownView == "source" ? " active" : ""
            toggleSegmentHTML = """
            <div class="mode-switch" role="tablist" aria-label="Markdown view mode">
              <button type="button" id="btn-rendered" class="seg-btn\(renderedActive)" onclick="setMode('rendered')">\(HTMLTextEscaper.escape(strings.renderedTab))</button>
              <button type="button" id="btn-source" class="seg-btn\(sourceActive)" onclick="setMode('source')">\(HTMLTextEscaper.escape(strings.sourceTab))</button>
            </div>
            """
        } else {
            toggleSegmentHTML = ""
        }

        let mainContentHTML: String
        if let mdBody = markdownHTML {
            let mdHidden = defaultMarkdownView == "rendered" ? "" : " hidden"
            let srcHidden = defaultMarkdownView == "source" ? "" : " hidden"
            mainContentHTML = """
            <main id="pane-rendered" class="markdown-body"\(mdHidden)>
            \(mdBody)
            </main>
            <section id="pane-source" class="code-container"\(srcHidden)>
            \(codeTableHTML)
            </section>
            """
        } else {
            mainContentHTML = """
            <main id="pane-source" class="code-container">
            \(codeTableHTML)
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
          font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", "PingFang SC", sans-serif;
          -webkit-font-smoothing: antialiased;
        }
        .topbar {
          position: sticky;
          top: 0;
          z-index: 20;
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
        table.code-table {
          width: 100%;
          border-collapse: collapse;
          font-family: \(settings.fontFamily.cssFontStack);
          font-size: \(settings.fontSize)px;
          line-height: 1.55;
          tab-size: \(settings.tabWidth);
        }
        table.code-table td {
          padding: 0;
          vertical-align: top;
        }
        td.ln {
          width: 1%;
          min-width: 44px;
          padding: 0 12px 0 14px !important;
          text-align: right;
          color: var(--gutter);
          user-select: none;
          -webkit-user-select: none;
          font-variant-numeric: tabular-nums;
          white-space: nowrap;
        }
        td.lc {
          padding: 0 16px 0 4px !important;
          white-space: pre;
        }
        body.wrap-lines td.lc {
          white-space: pre-wrap;
          overflow-wrap: anywhere;
          word-break: break-word;
        }
        td.lc.no-gutter {
          padding-left: 16px !important;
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
        [hidden] { display: none !important; }
        </style>
        </head>
        <body\(bodyWrapClass)>
        <header class="topbar">
          <div class="topbar-left">
            <span class="lang-badge">\(HTMLTextEscaper.escape(metadata.languageDisplayName))</span>
            \(wrapperHintHTML)
            <span class="meta-stats">\(HTMLTextEscaper.escape(statsSummary))</span>
          </div>
          <div class="topbar-right">
            \(toggleSegmentHTML)
            <button type="button" id="btn-wrap" class="copy-btn\(wrapInitialActive)" onclick="toggleWrap()">
              <span>\(HTMLTextEscaper.escape(strings.wrapButton))</span>
            </button>
            <button type="button" id="btn-copy" class="copy-btn" onclick="copyAll()">
              <svg viewBox="0 0 16 16" aria-hidden="true"><rect x="5" y="5" width="8.5" height="8.5" rx="1.8" fill="none" stroke="currentColor" stroke-width="1.3"/><path d="M10.5 5V3.4C10.5 2.63 9.87 2 9.1 2H3.4C2.63 2 2 2.63 2 3.4V9.1C2 9.87 2.63 10.5 3.4 10.5H5" fill="none" stroke="currentColor" stroke-width="1.3"/></svg>
              <span id="copy-label">\(HTMLTextEscaper.escape(strings.copyButton))</span>
            </button>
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
          if (!r || !s) return;
          if (mode === 'rendered') {
            r.hidden = false; s.hidden = true;
            br.classList.add('active'); bs.classList.remove('active');
          } else {
            r.hidden = true; s.hidden = false;
            bs.classList.add('active'); br.classList.remove('active');
          }
        }
        function toggleWrap() {
          var wrapped = document.body.classList.toggle('wrap-lines');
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
        function copyAll() {
          var sel = window.getSelection ? window.getSelection().toString() : '';
          var label = document.getElementById('copy-label');
          if (!sendToNativePasteboard(sel) && navigator.clipboard) {
            if (sel) {
              navigator.clipboard.writeText(sel);
            } else {
              var cells = document.querySelectorAll('td.lc');
              var lines = Array.prototype.map.call(cells, function(td) { return td.textContent; });
              navigator.clipboard.writeText(lines.join('\\n'));
            }
          }
          if (label) {
            var prev = label.textContent;
            label.textContent = '\(HTMLTextEscaper.escape(strings.copiedFeedback))';
            setTimeout(function() { label.textContent = prev; }, 1400);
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

    private static func buildCodeTableHTML(
        lineHTMLs: [String],
        showLineNumbers: Bool,
        emptyLabel: String
    ) -> String {
        if lineHTMLs.count == 1 && lineHTMLs[0].isEmpty {
            return "<div class=\"empty-state\">\(HTMLTextEscaper.escape(emptyLabel))</div>"
        }

        var html = "<table class=\"code-table\"><tbody>"
        html.reserveCapacity(lineHTMLs.count * 72)

        for (index, lineContent) in lineHTMLs.enumerated() {
            let safeLine = lineContent.isEmpty ? "&#8203;" : lineContent
            if showLineNumbers {
                html.append("<tr><td class=\"ln\">\(index + 1)</td><td class=\"lc\">\(safeLine)</td></tr>")
            } else {
                html.append("<tr><td class=\"lc no-gutter\">\(safeLine)</td></tr>")
            }
        }
        html.append("</tbody></table>")
        return html
    }
}

private struct LocalizedBarStrings {
    let locale: PreviewLocale

    var renderedTab: String {
        locale == .simplifiedChinese ? "渲染" : "Rendered"
    }

    var sourceTab: String {
        locale == .simplifiedChinese ? "源码" : "Source"
    }

    var copyButton: String {
        locale == .simplifiedChinese ? "复制" : "Copy"
    }

    var wrapButton: String {
        locale == .simplifiedChinese ? "折行" : "Wrap"
    }

    var copiedFeedback: String {
        locale == .simplifiedChinese ? "已复制" : "Copied"
    }

    var emptyFile: String {
        locale == .simplifiedChinese ? "空文件（0 字节）" : "Empty file (0 bytes)"
    }

    func linesCount(_ count: Int) -> String {
        locale == .simplifiedChinese ? "\(count) 行" : "\(count) lines"
    }

    func truncatedNotice(total: String, shown: String) -> String {
        switch locale {
        case .simplifiedChinese:
            return "文件较大（共 \(total)），为保护快速查看内存已截断预览前 \(shown)"
        case .english:
            return "Large file (\(total)) — preview truncated to first \(shown) to stay within Quick Look memory limits"
        }
    }
}
