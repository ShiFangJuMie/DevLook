<div align="center">
  <img src="./App/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="96" height="96" alt="DevLook Icon" />
  <h1>DevLook</h1>
  <p><strong>Native Quick Look for Developers on macOS 15+</strong></p>
  <p>
    <strong>English</strong> · <a href="./README.zh-CN.md">简体中文</a> · <a href="./README.zh-TW.md">繁體中文</a> · <a href="./README.ja.md">日本語</a> · <a href="./README.ko.md">한국어</a> · <a href="./README.de.md">Deutsch</a> · <a href="./README.fr.md">Français</a> · <a href="./README.es.md">Español</a>
  </p>
  <p>
    <img src="https://img.shields.io/badge/Platform-macOS%2015.0%2B-000000?logo=apple&logoColor=white" alt="macOS 15.0+" />
    <img src="https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white" alt="Swift 6.0" />
    <img src="https://img.shields.io/badge/Syntax-Tree--sitter-10B981" alt="Tree-sitter" />
    <img src="https://img.shields.io/badge/i18n-8%20Languages-6366F1" alt="8 Languages i18n" />
    <img src="https://img.shields.io/badge/License-MIT-F43F5E" alt="MIT License" />
  </p>
</div>

Press **Space** in Finder to instantly preview **source code**, **dotfiles** (`.env`, `.zshrc`, `.cursorrules`), **extensionless developer files** (`Dockerfile`, `Makefile`, `Justfile`), **multi-dot config wrappers** (`config.json.example`, `.env.local`, `abc.txt.bak`), **structured JSON / JSONC / JSONL trees**, **Jupyter Notebooks** (`.ipynb`), **Binary Property Lists** (`bplist00`), and **GitHub Flavored Markdown** (with YAML/TOML Front Matter & `.mdc`) — powered by modern macOS Quick Look App Extensions (`.appex`), Tree-sitter AST highlighting, and a memory-safe streaming reader.

---

## 📸 Screenshots

<p align="center">
  <img src="./docs/assets/screenshot-code-en.png" width="100%" alt="DevLook Code & Multi-Dot Wrapper Preview" />
  <br />
  <sub><strong>Multi-Dot Wrapper Stripping &amp; Tree-sitter Highlighting</strong> — Automatically strips outer suffixes (<code>.example → config.json</code>) with inline Wrap / Copy controls and macOS UTI diagnostics</sub>
</p>

<p align="center">
  <img src="./docs/assets/screenshot-markdown-en.png" width="100%" alt="DevLook Dual-Mode GFM Markdown Preview" />
  <br />
  <sub><strong>GitHub Flavored Markdown Dual-Mode Preview</strong> — Task lists, tables, highlighted fenced code blocks, and instant <strong>Rendered / Source</strong> switching</sub>
</p>

<table>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/assets/screenshot-appearance-en.png" width="100%" alt="DevLook Appearance Settings" />
      <br />
      <sub><strong>Appearance</strong> — 6 built-in themes, monospace font stacks, typography &amp; large-file memory cap</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/assets/screenshot-rules-en.png" width="100%" alt="DevLook Rules Settings" />
      <br />
      <sub><strong>Rules</strong> — Dual extension shortcuts, 21 interactive wrapper suffixes, custom mappings &amp; ignored extensions</sub>
    </td>
  </tr>
</table>

---

## ✨ Why DevLook?

Since macOS Sequoia (15.0) completely removed legacy `.qlgenerator` plugins, pressing **Space** on everyday developer files in Finder often shows nothing more than a blank icon:

- **Dotfiles & extensionless files** (`Dockerfile`, `Makefile`, `.env`, `.gitignore`, `.zshrc`) have no recognized system text UTI.
- **Multi-dot config templates & backups** (`config.json.example`, `docker-compose.yml.bak`, `.env.production.local`) lose their inner syntax type because macOS only inspects the outermost suffix.
- **TypeScript `.ts` / `.mts` files** are misclassified by macOS as MPEG-2 transport video streams (`public.mpeg-2-transport-stream`).
- **Multi-hundred-megabyte `.log` / `.jsonl` files** crash traditional Quick Look plugins due to macOS's strict ~100 MB extension memory ceiling.

**DevLook** solves every one of these edge cases natively within Apple's sandboxed App Extension architecture.

---

## 🚀 Key Features

### 1. Independent Dual Quick Look Extensions (`.appex`)
DevLook bundles two separate Quick Look extensions that can be toggled independently in **System Settings → General → Login Items & Extensions → Quick Look**:
- **`DevLook — Code & Dotfiles`**: Syntax highlighting for 150+ source code extensions, structured JSON/JSONC/JSON5/JSONL collapsible trees (with JSONPath copy), Jupyter Notebooks (`.ipynb`), auto-decoded Binary Property Lists (`bplist00`), dotfiles, extensionless build files, and multi-dot wrapper files. (`.svg`, `.csv`, and `.tsv` are handed straight back to macOS native Quick Look.)
- **`DevLook — Markdown`**: Clean GitHub Flavored Markdown rendering (YAML/TOML Front Matter cards, tables, task lists, blockquotes, `.mdc` Cursor Rules, and Tree-sitter highlighted fenced code blocks) with a live **Rendered / Source** toggle bar right inside the Quick Look window.
  > Already have Typora, iA Writer, or another Markdown Quick Look provider? Simply uncheck **`DevLook — Markdown`** in System Settings while keeping **`DevLook — Code & Dotfiles`** active.

### 2. Multi-Dot Wrapper Extension Stripping + Binary Header Guard
- Pre-declares **21 common wrapper suffixes** in `UTImportedTypeDeclarations` (`.example`, `.sample`, `.template`, `.tmpl`, `.tpl`, `.bak`, `.backup`, `.dist`, `.orig`, `.old`, `.local`, `.default`, `.save`, `.disabled`, `.in`, `.dev`, `.development`, `.prod`, `.production`, `.staging`, `.test`).
- Iteratively strips outer wrapper extensions to highlight by the true inner format:
  - `config.json.example` → **JSON**
  - `Dockerfile.sample` → **Dockerfile**
  - `.env.production.local` → **Dotenv / Config**
  - `notes.txt.bak` → **Plain Text**
- Protected by an **8 KB binary header sniffer** (magic signatures + NUL/control-byte ratio check) so binary backups like `photo.png.bak` or `archive.zip.old` are safely skipped instead of rendering garbled bytes.

### 3. Smart `.ts` / `.mts` Dual-Mode Support (TypeScript + MPEG-TS Video)
macOS assigns bare `.ts` and `.mts` files to `public.mpeg-2-transport-stream` and `public.avchd-mpeg-2-transport-stream`. DevLook claims both UTIs in `CodePreviewExtension` and inspects the first 8 KB (including 188-byte `0x47` MPEG-TS sync packets) before rendering:
- **UTF-8 TypeScript source** → highlighted with Tree-sitter TypeScript.
- **Binary MPEG-TS video stream** → seamlessly played inline using macOS native `AVPlayerView`.

### 4. Hybrid Tree-sitter + Zero-Lag Lexical Highlighting
- **18 Tree-sitter AST Grammars**: Swift, Rust, Go, Python, JavaScript (+ JSX), TypeScript, TSX, JSON (`jsonc`, `json5`, `jsonl`, `xcstrings`), YAML, TOML, Markdown, Shell (`bash`, `zsh`), HTML / XML (`plist`, `vue`, `svelte`, `astro`), CSS (`scss`, `less`), C, C++ / Shaders (`metal`, `glsl`, `hlsl`, `cu`), Ruby (`Gemfile`, `Podfile`, `Brewfile`), and Dockerfile (`Containerfile`).
- **Fast Lexical Highlighters**: Tailored highlighters for Dotenv / INI / Config (`.env`, `.gitconfig`, `.editorconfig`, `.xcconfig`), Makefiles (`Makefile`, `Justfile`, `CMakeLists.txt`, `meson.build`), SQL / GraphQL / Prisma, Diff / Patch, and 50+ C-family / JVM / .NET / infrastructure formats (`Java`, `Kotlin`, `C#`, `Dart`, `Zig`, `Terraform/HCL`, `Nix`, `Protobuf`, `Elixir`, `Lua`, etc.).
- **Minified Bundle Protection**: Caps inline syntax `<span>` output at `25,000` spans per preview so single-line `.min.js` or `.js.map` files render without WebKit layout stalls.

### 5. Memory-Safe Streaming File Reader (`SafeFileReader`)
- Streams only the head of large files in 64 KB `FileHandle` chunks up to a configurable threshold (**256 KB / 512 KB default / 1 MB / 2 MB**), staying safely under Quick Look's ~100 MB memory ceiling.
- Auto-detects **UTF-8** (with/without BOM), **UTF-16 LE/BE**, **Windows-1252**, and **ISO-8859-1**, with multi-byte UTF-8 boundary trimming so truncated CJK characters or emoji are never sliced mid-codepoint.

### 6. Focused SwiftUI Host App & Native 8-Language UI
Built with a subtraction-first design and native localization across **8 global languages** (`English`, `简体中文`, `繁體中文`, `日本語`, `한국어`, `Deutsch`, `Français`, `Español`) via Xcode String Catalogs (`.xcstrings`):
- **Appearance**: 6 color themes (`System Auto`, `GitHub Light`, `GitHub Dark`, `Nord`, `Dracula`, `Solarized Light`), 4 monospace font stacks (`SF Mono`, `Menlo`, `JetBrains Mono`, `Fira Code`), font size (`11–20 pt`), line numbers, soft word wrap, tab width (`2 / 4 / 8`), default Markdown view, and truncation limit.
- **Rules**: Quick shortcut to macOS Quick Look Extension Settings & `qlmanage -r`, per-suffix wrapper toggles + custom wrapper suffixes, custom filename/extension → language rules (e.g. `.myconf → YAML`, `Jenkinsfile → Code`), and ignored extensions (fall back to macOS native Quick Look, e.g. `.csv`).
- **Preview Playground**: Built-in presets plus drag-and-drop from Finder to inspect live syntax highlighting, stripped wrapper chains, detected macOS UTIs, file size, and encoding.

---

## 📦 Supported Formats Overview

| Category | Representative Formats & Filenames | Engine |
| :--- | :--- | :--- |
| **Web & Frontend** | `.js`, `.mjs`, `.cjs`, `.jsx`, `.ts`, `.mts`, `.cts`, `.tsx`, `.html`, `.css`, `.scss`, `.less`, `.vue`, `.svelte`, `.astro` | Tree-sitter |
| **Systems & Native** | `.swift`, `Package.swift`, `.rs`, `.go`, `go.mod`, `.c`, `.h`, `.cpp`, `.hpp`, `.m`, `.mm`, `.metal`, `.glsl`, `.hlsl`, `.zig` | Tree-sitter / Lexical |
| **Backend & Scripting** | `.py`, `.pyi`, `BUILD.bazel`, `.rb`, `Gemfile`, `Podfile`, `Brewfile`, `.sh`, `.bash`, `.zsh`, `.fish`, `.java`, `.kt`, `.cs`, `.dart`, `.php`, `.lua`, `.ex` | Tree-sitter / Lexical |
| **Data & Config** | `.json`, `.jsonc`, `.json5`, `.jsonl` (Tree ↔ Source), `.xcstrings`, `.yaml`, `.yml`, `.toml`, `Cargo.toml`, `pyproject.toml`, `.plist` (XML & `bplist00`), `.xml` | Tree-sitter + JSON Tree |
| **Notebooks & Docs** | `.ipynb` (Markdown + Code + Base64 Images), `.md`, `.markdown`, `.mdx`, `.mdc`, `.rmd`, `.qmd`, `README.md`, `SKILL.md` | `swift-markdown` + Tree-sitter |
| **Dotfiles & AI Rules** | `.env`, `.gitignore`, `.gitconfig`, `.editorconfig`, `.npmrc`, `.zshrc`, `.bashrc`, `.vimrc`, `.clang-format`, `.cursorrules`, `.windsurfrules`, `CLAUDE.md`, `AGENTS.md` | Tree-sitter / Lexical |
| **Build, Infra & Schema** | `Dockerfile`, `Containerfile`, `Makefile`, `Justfile`, `CMakeLists.txt`, `.tf`, `.tfvars`, `.hcl`, `.nix`, `.proto`, `.sql`, `.graphql`, `.prisma`, `.diff`, `.patch` | Tree-sitter / Lexical |
| **Multi-Dot Wrappers** | `*.example`, `*.sample`, `*.template`, `*.tmpl`, `*.tpl`, `*.bak`, `*.backup`, `*.dist`, `*.orig`, `*.old`, `*.local`, `*.default`, `*.dev`, `*.prod`, `*.staging`, `*.test` | Iterative Stripper + 8 KB Sniffer |

---

## 🛠️ Build, Test & Install

### Requirements
- **macOS 15.0 (Sequoia)** or later on **Apple Silicon (`arm64`)**
- **Xcode 16.0+** with Swift 6.0 toolchain

### Install Prebuilt Release (DMG / Homebrew)

Download the latest `DevLook-*-arm64.dmg` from [GitHub Releases](https://github.com/ShiFangJuMie/DevLook/releases), drag **`DevLook.app`** into `/Applications`, and clear the quarantine attribute once (DevLook is ad-hoc signed without a paid Apple Developer ID):

```bash
xattr -cr /Applications/DevLook.app
```

Or install via Homebrew Cask:

```bash
brew install --cask --no-quarantine https://raw.githubusercontent.com/ShiFangJuMie/DevLook/main/Casks/devlook.rb
```

### Quick Start (From Source)

```bash
# Clone the repository
git clone https://github.com/ShiFangJuMie/DevLook.git
cd DevLook

# Run DevLookCore & WebKit rendering unit tests
make test

# Build Release DevLook.app (native arch), install to /Applications/DevLook.app,
# register with LaunchServices / PlugInKit, and reload Quick Look
make build
```

> **Note:** Launch **`/Applications/DevLook.app`** once after installation if macOS has not yet activated the extensions, or check **System Settings → General → Login Items & Extensions → Quick Look**.

### Useful `Makefile` Targets

| Command | Description |
| :--- | :--- |
| `make build` | Incremental `arm64` Release build, atomic deploy to `/Applications/DevLook.app`, and activate Quick Look extensions |
| `make build-only` | Build `arm64` Release `DevLook.app` into `./dist/DevLook.app` without touching `/Applications` |
| `make dmg` | Build `arm64` Release and package `.dmg`, `.zip`, and `SHA256SUMS.txt` into `./dist/` |
| `make test` | Run `DevLookCore` Swift Package unit tests (uses external `DerivedData` & global SwiftPM cache) |
| `make generate` | Regenerate `Info.plist` UTI tables and `DevLook.xcodeproj` from `Config/formats.json` |
| `make reset-ql` | Restart Quick Look extensions, re-enable via `pluginkit`, and flush `qlmanage -r` cache |
| `make clean` | Clean stray local build artifacts (`dist/`, `build/`, `.build/`) |
| `make clean-derived` | Reclaim external `~/Library/Developer/Xcode/DerivedData/DevLook-*` caches when archiving the project |

---

## 🏗️ Project Architecture

```text
DevLook/
├── Config/
│   └── formats.json                  # Single source of truth for wrapper suffixes & UTI declarations
├── docs/assets/                      # Retina UI screenshots (English & Chinese)
├── scripts/
│   ├── build.sh                      # Builds Release app, installs to /Applications & activates PlugInKit
│   ├── generate_project.py           # Generates Info.plist UTI tables & DevLook.xcodeproj from formats.json
│   └── generate_icon.swift           # Generates macOS AppIcon.appiconset PNG assets
├── Packages/DevLookCore/             # Shared Swift 6 dynamic framework
│   ├── Sources/DevLookCore/
│   │   ├── FileReading/              # SafeFileReader (64 KB chunked streaming, 8 KB binary sniffer, UTF-8 trim)
│   │   ├── Detection/                # LanguageCatalog & iterative wrapper-stripping LanguageDetector
│   │   ├── Highlighting/             # SwiftTreeSitter AST engine + fast LexicalHighlighter
│   │   ├── Rendering/                # GFM MarkdownHTMLRenderer, ThemePalette & PreviewDocumentBuilder
│   │   ├── Settings/                 # App Group shared SettingsStore
│   │   └── UI/                       # Shared WKWebView PreviewWebContainerView
│   └── Tests/DevLookCoreTests/       # Core & WebKit DOM rendering tests
├── App/                              # DevLook.app SwiftUI host app + 8-language .xcstrings
└── Extensions/
    ├── CodePreviewExtension/         # QLPreviewingController for code, dotfiles, wrappers & .ts dual-mode
    └── MarkdownPreviewExtension/     # QLPreviewingController for GFM Markdown (Rendered <-> Source toggle)
```

---

## 🔧 Troubleshooting

- **Finder still shows a blank icon after installing:**
  Run `make reset-ql` (or `qlmanage -r` in Terminal), then verify both **`DevLook — Code & Dotfiles`** and **`DevLook — Markdown`** are enabled in **System Settings → General → Login Items & Extensions → Quick Look**.
- **Handing `.md` previews over to another app (e.g. Typora / iA Writer):**
  Open **System Settings → General → Login Items & Extensions → Quick Look** and toggle off **`DevLook — Markdown`**. Your code and dotfile previews will continue working unaffected.
- **Skipping a specific extension (e.g. `.log` or `.lock`) back to macOS default Quick Look:**
  Open **DevLook → Rules → Ignored Extensions** and add `log` or `lock`. (Note: `.svg`, `.csv`, and `.tsv` already fall back to macOS native Quick Look automatically.)

---

## 📄 License

Released under the [MIT License](./LICENSE).
