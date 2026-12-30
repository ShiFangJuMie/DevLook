<div align="center">
  <img src="./App/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="96" height="96" alt="DevLook Icon" />
  <h1>DevLook</h1>
  <p><strong>Natives Quick Look für Entwickler unter macOS 15+</strong></p>
  <p>
    <a href="./README.md">English</a> · <a href="./README.zh-CN.md">简体中文</a> · <a href="./README.zh-TW.md">繁體中文</a> · <a href="./README.ja.md">日本語</a> · <a href="./README.ko.md">한국어</a> · <strong>Deutsch</strong> · <a href="./README.fr.md">Français</a> · <a href="./README.es.md">Español</a>
  </p>
  <p>
    <img src="https://img.shields.io/badge/Platform-macOS%2015.0%2B-000000?logo=apple&logoColor=white" alt="macOS 15.0+" />
    <img src="https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white" alt="Swift 6.0" />
    <img src="https://img.shields.io/badge/Syntax-Tree--sitter-10B981" alt="Tree-sitter" />
    <img src="https://img.shields.io/badge/i18n-8%20Languages-6366F1" alt="8 Languages i18n" />
    <img src="https://img.shields.io/badge/License-MIT-F43F5E" alt="MIT License" />
  </p>
</div>

Drücke im Finder die **Leertaste (Space)**, um **Quellcode**, **Dotfiles** (`.env`, `.zshrc`, `.cursorrules`), **Entwicklerdateien ohne Endung** (`Dockerfile`, `Makefile`, `Justfile`), **mehrteilige Konfigurations-Wrapper** (`config.json.example`, `.env.local`, `abc.txt.bak`) und **GitHub Flavored Markdown** sofort in der Vorschau anzuzeigen — basierend auf modernen macOS Quick Look App-Erweiterungen (`.appex`), Tree-sitter-AST-Syntaxhervorhebung und einem speichersicheren Streaming-Reader.

---

## 📸 Screenshots

<p align="center">
  <img src="./docs/assets/screenshot-code-en.png" width="100%" alt="DevLook Code- & Wrapper-Endungsvorschau" />
  <br />
  <sub><strong>Mehrteilige Wrapper-Entfernung &amp; Tree-sitter-Hervorhebung</strong> — Entfernt äußere Suffixe automatisch (<code>.example → config.json</code>) mit Umbruch-/Kopiersteuerung und macOS-UTI-Diagnose</sub>
</p>

<p align="center">
  <img src="./docs/assets/screenshot-markdown-en.png" width="100%" alt="DevLook Dual-Mode GFM Markdown-Vorschau" />
  <br />
  <sub><strong>GitHub Flavored Markdown im Dual-Modus</strong> — Aufgabenlisten, Tabellen, hervorgehobene Codeblöcke und sofortiger Wechsel zwischen <strong>Gerendert / Quelltext</strong></sub>
</p>

<table>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/assets/screenshot-appearance-en.png" width="100%" alt="DevLook Erscheinungsbild-Einstellungen" />
      <br />
      <sub><strong>Erscheinungsbild</strong> — 6 Farbschemata, Monospace-Schriften, Typografie &amp; Speicherschutz für große Dateien</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/assets/screenshot-rules-en.png" width="100%" alt="DevLook Regeln-Einstellungen" />
      <br />
      <sub><strong>Regeln</strong> — Schnellzugriff auf beide Erweiterungen, 21 Wrapper-Suffixe, eigene Zuordnungen &amp; ignorierte Endungen</sub>
    </td>
  </tr>
</table>

---

## ✨ Warum DevLook?

Seit macOS Sequoia (15.0) veraltete `.qlgenerator`-Plug-ins vollständig entfernt hat, zeigt ein Druck auf die **Leertaste** bei alltäglichen Entwicklerdateien im Finder oft nur noch ein leeres Symbol:

- **Dotfiles & Dateien ohne Endung** (`Dockerfile`, `Makefile`, `.env`, `.gitignore`, `.zshrc`) besitzen keinen erkannten Text-UTI im System.
- **Mehrteilige Konfigurationsvorlagen & Backups** (`config.json.example`, `docker-compose.yml.bak`, `.env.production.local`) verlieren ihren inneren Syntaxtyp, da macOS nur das äußerste Suffix prüft.
- **TypeScript-Dateien (`.ts` / `.mts`)** werden von macOS fälschlicherweise als MPEG-2-Transport-Videostreams (`public.mpeg-2-transport-stream`) eingestuft.
- **Hunderte Megabyte große `.log`- / `.jsonl`-Dateien** bringen klassische Quick Look-Erweiterungen wegen des strikten ~100-MB-Speicherlimits zum Absturz.

**DevLook** löst all diese Grenzfälle nativ innerhalb der Sandbox-geschützten App-Extension-Architektur von Apple.

---

## 🚀 Hauptfunktionen

### 1. Zwei unabhängige Quick Look-Erweiterungen (`.appex`)
DevLook liefert zwei getrennte Quick Look-Erweiterungen, die unter **Systemeinstellungen → Allgemein → Anmeldeobjekte & Erweiterungen → Quick Look (Übersicht)** unabhängig voneinander geschaltet werden können:
- **`DevLook — Code & Konfigurationsdateien` (`Code & Dotfiles`)**: Syntaxhervorhebung für über 150 Quellcode-Endungen, JSON/YAML/TOML-Konfigurationen, Dotfiles, Dateien ohne Endung und mehrteilige Wrapper-Dateien.
- **`DevLook — Markdown-Vorschau`**: Sauberes GitHub Flavored Markdown-Rendering (Tabellen, Aufgabenlisten, Zitate und mit Tree-sitter hervorgehobene Codeblöcke) inklusive direktem **Gerendert / Quelltext**-Umschalter im Vorschaufenster.
  > Du nutzt bereits Typora, iA Writer oder eine andere Markdown-Vorschau? Deaktiviere in den Systemeinstellungen einfach **`DevLook — Markdown-Vorschau`**, während **`DevLook — Code & Konfigurationsdateien`** aktiv bleibt.

### 2. Entfernung mehrteiliger Wrapper-Endungen + 8-KB-Binärschutz
- Deklariert **21 gängige Wrapper-Suffixe** in `UTImportedTypeDeclarations` vorab (`.example`, `.sample`, `.template`, `.tmpl`, `.tpl`, `.bak`, `.backup`, `.dist`, `.orig`, `.old`, `.local`, `.default`, `.save`, `.disabled`, `.in`, `.dev`, `.development`, `.prod`, `.production`, `.staging`, `.test`).
- Entfernt äußere Wrapper-Endungen iterativ und hebt nach dem wahren inneren Format hervor:
  - `config.json.example` → **JSON**
  - `Dockerfile.sample` → **Dockerfile**
  - `.env.production.local` → **Dotenv / Config**
  - `notes.txt.bak` → **Klartext (Plain Text)**
- Ein **8-KB-Binär-Header-Sniffer** (Magic-Bytes + NUL-/Steuerzeichen-Prüfung) überspringt binäre Backups wie `photo.png.bak` oder `archive.zip.old` zuverlässig, statt Zeichensalat anzuzeigen.

### 3. Intelligente `.ts`- / `.mts`-Unterstützung (TypeScript + MPEG-TS-Video)
macOS ordnet `.ts` und `.mts` standardmäßig `public.mpeg-2-transport-stream` bzw. `public.avchd-mpeg-2-transport-stream` zu. DevLook prüft vor dem Rendern die ersten 8 KB (einschließlich der 188-Byte-`0x47`-Sync-Pakete):
- **UTF-8-TypeScript-Quelltext** → Syntaxhervorhebung mit Tree-sitter TypeScript.
- **Echter MPEG-TS-Videostream** → nahtlose Inline-Wiedergabe über das native `AVPlayerView` von macOS.

### 4. Hybride Tree-sitter-AST- + verzögerungsfreie Lexikal-Hervorhebung
- **18 Tree-sitter-AST-Grammatiken**: Swift, Rust, Go, Python, JavaScript (+ JSX), TypeScript, TSX, JSON (`jsonc`, `json5`, `jsonl`, `xcstrings`), YAML, TOML, Markdown, Shell (`bash`, `zsh`), HTML / XML (`plist`, `vue`, `svelte`, `astro`), CSS (`scss`, `less`), C, C++ / Shader (`metal`, `glsl`, `hlsl`, `cu`), Ruby (`Gemfile`, `Podfile`, `Brewfile`) und Dockerfile (`Containerfile`).
- **Schnelle lexikalische Highlighter**: Speziell abgestimmt für Dotenv / INI / Config (`.env`, `.gitconfig`, `.editorconfig`, `.xcconfig`), Makefiles (`Makefile`, `Justfile`, `CMakeLists.txt`, `meson.build`), SQL / GraphQL / Prisma, Diff / Patch sowie über 50 weitere Sprachen (`Java`, `Kotlin`, `C#`, `Dart`, `Zig`, `Terraform/HCL`, `Nix`, `Protobuf`, `Elixir`, `Lua` u. v. m.).
- **Schutz bei minifizierten Bundles**: Begrenzt Inline-Syntax-`<span>`-Knoten auf `25.000` pro Vorschau, damit einzeilige `.min.js`- oder `.js.map`-Dateien ohne WebKit-Verzögerung laden.

### 5. Speichersicherer Streaming-Dateileser (`SafeFileReader`)
- Liest nur den Anfang großer Dateien in 64-KB-`FileHandle`-Blöcken bis zu einem einstellbaren Limit (**256 KB / 512 KB Standard / 1 MB / 2 MB**) und bleibt damit sicher unter dem ~100-MB-Speicherlimit von Quick Look.
- Erkennt automatisch **UTF-8** (mit/ohne BOM), **UTF-16 LE/BE**, **Windows-1252** und **ISO-8859-1** inklusive sauberer Mehrbyte-UTF-8-Grenzen ohne abgeschnittene Sonderzeichen oder Emojis.

### 6. Aufgeräumte SwiftUI-App & native Oberfläche in 8 Sprachen
Reduziertes Design mit nativer Lokalisierung in **8 Sprachen** (`English`, `简体中文`, `繁體中文`, `日本語`, `한국어`, `Deutsch`, `Français`, `Español`) über Xcode String Catalogs (`.xcstrings`):
- **Erscheinungsbild (Appearance)**: 6 Farbschemata (`System (Auto)`, `GitHub Light`, `GitHub Dark`, `Nord`, `Dracula`, `Solarized Light`), 4 Monospace-Schriften (`SF Mono`, `Menlo`, `JetBrains Mono`, `Fira Code`), Schriftgröße (`11–20 pt`), Zeilennummern, Zeilenumbruch, Tabulatorbreite (`2 / 4 / 8`), Standard-Markdown-Ansicht und Vorschaulimit.
- **Regeln (Rules)**: Direktlink zu den macOS Quick Look-Erweiterungen & `qlmanage -r`, schalt- und erweiterbare Wrapper-Suffixe, eigene Dateinamen-/Endungsregeln (z. B. `.myconf → YAML`, `Jenkinsfile → Code`) sowie ignorierte Endungen (Rückfall auf die integrierte macOS-Vorschau, z. B. `.csv`).
- **Vorschau (Preview)**: Integrierte Beispiele plus Drag & Drop aus dem Finder zur Live-Prüfung von Syntaxhervorhebung, entfernten Suffixketten, erkanntem macOS-UTI, Dateigröße und Codierung.

---

## 📦 Unterstützte Formate im Überblick

| Kategorie | Typische Formate & Dateinamen | Engine |
| :--- | :--- | :--- |
| **Web & Frontend** | `.js`, `.mjs`, `.cjs`, `.jsx`, `.ts`, `.mts`, `.cts`, `.tsx`, `.html`, `.css`, `.scss`, `.less`, `.vue`, `.svelte`, `.astro` | Tree-sitter |
| **System & Nativ** | `.swift`, `Package.swift`, `.rs`, `.go`, `go.mod`, `.c`, `.h`, `.cpp`, `.hpp`, `.m`, `.mm`, `.metal`, `.glsl`, `.hlsl`, `.zig` | Tree-sitter / Lexical |
| **Backend & Skripte** | `.py`, `.pyi`, `BUILD.bazel`, `.rb`, `Gemfile`, `Podfile`, `Brewfile`, `.sh`, `.bash`, `.zsh`, `.fish`, `.java`, `.kt`, `.cs`, `.dart`, `.php`, `.lua`, `.ex` | Tree-sitter / Lexical |
| **Daten & Konfiguration** | `.json`, `.jsonc`, `.json5`, `.jsonl`, `.xcstrings`, `.yaml`, `.yml`, `.toml`, `Cargo.toml`, `pyproject.toml`, `.plist`, `.xml` | Tree-sitter |
| **Dotfiles & KI-Regeln** | `.env`, `.gitignore`, `.gitconfig`, `.editorconfig`, `.npmrc`, `.zshrc`, `.bashrc`, `.vimrc`, `.clang-format`, `.cursorrules`, `.windsurfrules`, `CLAUDE.md`, `AGENTS.md` | Tree-sitter / Lexical |
| **Build, Infra & Schema** | `Dockerfile`, `Containerfile`, `Makefile`, `Justfile`, `CMakeLists.txt`, `.tf`, `.tfvars`, `.hcl`, `.nix`, `.proto`, `.sql`, `.graphql`, `.prisma`, `.diff`, `.patch` | Tree-sitter / Lexical |
| **Markdown & Doku** | `.md`, `.markdown`, `.mdx`, `.rmd`, `.qmd`, `README.md`, `CHANGELOG.md` | `swift-markdown` + Tree-sitter |
| **Mehrteilige Wrapper** | `*.example`, `*.sample`, `*.template`, `*.tmpl`, `*.tpl`, `*.bak`, `*.backup`, `*.dist`, `*.orig`, `*.old`, `*.local`, `*.default`, `*.dev`, `*.prod`, `*.staging`, `*.test` | Iterativer Stripper + 8-KB-Sniffer |

---

## 🛠️ Build, Test & Installation

### Voraussetzungen
- **macOS 15.0 (Sequoia)** oder neuer auf **Apple Silicon (`arm64`)**
- **Xcode 16.0+** mit Swift-6.0-Toolchain

### Schnellstart (aus dem Quellcode)

```bash
# Repository klonen
git clone https://github.com/ShiFangJuMie/DevLook.git
cd DevLook

# DevLookCore- & WebKit-Rendering-Tests ausführen
make test

# Release-App bauen, nach /Applications/DevLook.app installieren,
# bei LaunchServices / PlugInKit registrieren und Quick Look neu laden
make build
```

> **Hinweis:** Starte **`/Applications/DevLook.app`** nach der Installation einmalig, falls macOS die Erweiterungen noch nicht aktiviert hat, oder prüfe **Systemeinstellungen → Allgemein → Anmeldeobjekte & Erweiterungen → Quick Look**.

### Wichtige `Makefile`-Ziele

| Befehl | Beschreibung |
| :--- | :--- |
| `make build` | Inkrementeller `arm64`-Release-Build, atomare Installation nach `/Applications/DevLook.app` und Aktivierung der Erweiterungen |
| `make build-only` | Baut `DevLook.app` nach `./dist/DevLook.app`, ohne `/Applications` zu verändern |
| `make test` | Führt die `DevLookCore`-Unit-Tests aus (nutzt externes `DerivedData` & globalen SwiftPM-Cache) |
| `make generate` | Generiert `Info.plist`-UTI-Tabellen und `DevLook.xcodeproj` aus `Config/formats.json` neu |
| `make reset-ql` | Startet die Quick Look-Erweiterungen neu, aktiviert sie via `pluginkit` und leert den Cache mit `qlmanage -r` |
| `make clean` | Entfernt lokale Build-Artefakte (`dist/`, `build/`, `.build/`) |
| `make clean-derived` | Gibt externe `~/Library/Developer/Xcode/DerivedData/DevLook-*`-Caches frei |

---

## 🏗️ Projektarchitektur

```text
DevLook/
├── Config/
│   └── formats.json                  # Zentrale Definition aller Wrapper-Suffixe & UTI-Deklarationen
├── docs/assets/                      # Retina-UI-Screenshots
├── scripts/
│   ├── build.sh                      # Baut Release-App, installiert nach /Applications & aktiviert PlugInKit
│   ├── generate_project.py           # Erzeugt Info.plist-UTI-Tabellen & DevLook.xcodeproj aus formats.json
│   └── generate_icon.swift           # Erzeugt macOS AppIcon.appiconset PNG-Assets
├── Packages/DevLookCore/             # Gemeinsames dynamisches Swift-6-Framework
│   ├── Sources/DevLookCore/
│   │   ├── FileReading/              # SafeFileReader (64-KB-Streaming, 8-KB-Binär-Sniffer, UTF-8-Grenzschutz)
│   │   ├── Detection/                # LanguageCatalog & iterativer LanguageDetector
│   │   ├── Highlighting/             # SwiftTreeSitter-AST-Engine + schneller LexicalHighlighter
│   │   ├── Rendering/                # GFM MarkdownHTMLRenderer, ThemePalette & PreviewDocumentBuilder
│   │   ├── Settings/                 # Über App Group geteilter SettingsStore
│   │   └── UI/                       # Gemeinsamer WKWebView-Container PreviewWebContainerView
│   └── Tests/DevLookCoreTests/       # Kern- & WebKit-DOM-Rendering-Tests
├── App/                              # DevLook.app SwiftUI-Host-App + 8-sprachige .xcstrings
└── Extensions/
    ├── CodePreviewExtension/         # QLPreviewingController für Code, Dotfiles, Wrapper & .ts-Dual-Modus
    └── MarkdownPreviewExtension/     # QLPreviewingController für GFM Markdown (Gerendert <-> Quelltext)
```

---

## 🔧 Fehlerbehebung

- **Der Finder zeigt nach der Installation weiterhin nur ein leeres Symbol:**
  Führe `make reset-ql` (oder `qlmanage -r` im Terminal) aus und prüfe unter **Systemeinstellungen → Allgemein → Anmeldeobjekte & Erweiterungen → Quick Look**, ob sowohl **`DevLook — Code & Konfigurationsdateien`** als auch **`DevLook — Markdown-Vorschau`** aktiviert sind.
- **`.md`-Vorschauen einer anderen App überlassen (z. B. Typora / iA Writer):**
  Deaktiviere unter **Systemeinstellungen → Allgemein → Anmeldeobjekte & Erweiterungen → Quick Look** einfach **`DevLook — Markdown-Vorschau`**. Code- und Dotfile-Vorschauen bleiben unverändert aktiv.
- **Bestimmte Endung (z. B. `.csv` oder `.log`) an die Standardvorschau von macOS zurückgeben:**
  Öffne **DevLook → Regeln → Ignorierte Endungen** und füge `csv` oder `log` hinzu.

---

## 📄 Lizenz

Veröffentlicht unter der [MIT-Lizenz](./LICENSE).
