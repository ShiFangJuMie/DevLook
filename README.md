# DevLook

**Quick Look for Developers on macOS 15+** — Press **Space** in Finder to preview source code, dotfiles, extensionless developer files (`Dockerfile`, `Makefile`, `.env`), multi-dot wrapper files (`config.json.example`, `abc.txt.bak`), and GitHub Flavored Markdown.

---

## Key Features

- **Dual Quick Look App Extensions (`.appex`)**
  - **`DevLook — Code & Dotfiles`**: Syntax highlighting for source code, YAML/JSON/TOML, dotfiles, extensionless text files, and multi-dot wrapper files.
  - **`DevLook — Markdown`**: Rendered GFM Markdown (tables, task lists, Tree-sitter highlighted fenced code blocks) with an instant **Rendered / Source** toggle bar inside the Quick Look popup. Can be toggled off independently in **System Settings → General → Login Items & Extensions → Quick Look** if you prefer Typora or iA Writer for `.md`.
- **Multi-Dot Wrapper Extension Stripping**
  - Pre-declares common wrapper suffixes (`.example`, `.sample`, `.template`, `.bak`, `.dist`, `.orig`, `.old`, `.local`, etc.) in `UTImportedTypeDeclarations` and strips them iteratively (`config.json.example → JSON`, `Dockerfile.sample → Dockerfile`, `abc.txt.bak → Plain Text`), guarded by an 8 KB binary header sniffer so binary backups (`photo.png.bak`) never render garbled text.
- **Memory-Safe Streaming Reader**
  - Reads files via `FileHandle` in bounded chunks (default **512 KB**, configurable up to 2 MB) with multi-byte UTF-8 boundary trimming so large logs never hit Quick Look's memory ceiling.
- **Clean, Subtraction-First Host App + Bilingual i18n**
  - Only three focused sections: **Appearance**, **Rules**, and **Preview** (drag-and-drop playground with live UTI & wrapper-stripping diagnostics).
  - Native English (`en`) and Simplified Chinese (`zh-Hans`) localization via Xcode String Catalogs (`.xcstrings`).

---

## Project Architecture

```text
DevLook/
├── Config/formats.json               # Single source of truth for wrapper suffixes & UTI declarations
├── scripts/
│   ├── build.sh                      # Builds Release app, copies to /Applications & activates Quick Look
│   ├── generate_project.py           # Generates Info.plist UTI tables & DevLook.xcodeproj
│   └── generate_icon.swift           # Generates macOS AppIcon.appiconset PNGs
├── Packages/DevLookCore/             # Shared Swift 6 package (SafeFileReader, LanguageDetector,
│                                     # Tree-sitter CodeHighlighter, MarkdownHTMLRenderer, SettingsStore)
├── App/                              # DevLook.app SwiftUI host application + .xcstrings catalogs
└── Extensions/
    ├── CodePreviewExtension/         # QLPreviewingController for code, dotfiles & wrapper suffixes
    └── MarkdownPreviewExtension/     # QLPreviewingController for GFM Markdown (Rendered <-> Source)
```

---

## Build, Test & Install

```bash
# Run core & WebKit DOM unit tests
make test

# Build Release DevLook.app, copy to /Applications/DevLook.app, and activate Quick Look extensions
make build
# (or run ./scripts/build.sh directly; pass --no-install for CI builds without copying to /Applications)
```

## Smart `.ts` / `.mts` Dual-Mode Support (TypeScript + MPEG-TS Video)

macOS maps bare `.ts` and `.mts` files to `public.mpeg-2-transport-stream` and `public.avchd-mpeg-2-transport-stream`. DevLook claims both UTIs in `CodePreviewExtension` and performs an 8 KB header sniff before rendering:
- **UTF-8 TypeScript source** → highlighted with Tree-sitter TypeScript.
- **Binary MPEG-TS video stream** → automatically played inline with macOS native `AVPlayerView`.

## License

MIT
