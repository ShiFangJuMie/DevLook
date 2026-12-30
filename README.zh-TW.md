<div align="center">
  <img src="./App/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="96" height="96" alt="DevLook Icon" />
  <h1>DevLook</h1>
  <p><strong>專為開發者打造的 macOS 15+ 原生「快速查看（Quick Look）」延伸功能</strong></p>
  <p>
    <a href="./README.md">English</a> · <a href="./README.zh-CN.md">简体中文</a> · <strong>繁體中文</strong> · <a href="./README.ja.md">日本語</a> · <a href="./README.ko.md">한국어</a> · <a href="./README.de.md">Deutsch</a> · <a href="./README.fr.md">Français</a> · <a href="./README.es.md">Español</a>
  </p>
  <p>
    <img src="https://img.shields.io/badge/Platform-macOS%2015.0%2B-000000?logo=apple&logoColor=white" alt="macOS 15.0+" />
    <img src="https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white" alt="Swift 6.0" />
    <img src="https://img.shields.io/badge/Syntax-Tree--sitter-10B981" alt="Tree-sitter" />
    <img src="https://img.shields.io/badge/i18n-8%20%E8%AA%9E%E7%A8%AE%E5%9C%8B%E9%9A%9B%E5%8C%96-6366F1" alt="8 語種國際化" />
    <img src="https://img.shields.io/badge/License-MIT-F43F5E" alt="MIT License" />
  </p>
</div>

在 Finder 中按下 **空白鍵（Space）**，即可秒開預覽 **各類程式語言原始碼**、**隱藏設定檔（Dotfiles）**（`.env`、`.zshrc`、`.cursorrules`）、**無副檔名開發檔**（`Dockerfile`、`Makefile`、`Justfile`）、**多段外殼副檔名設定**（`config.json.example`、`.env.local`、`abc.txt.bak`）以及 **GitHub 風格 Markdown 文件**——基於 macOS 現代沙盒應用延伸功能（`.appex`）、Tree-sitter 語法樹高亮引擎與記憶體安全的串流分塊讀取器打造。

---

## 📸 介面預覽

<p align="center">
  <img src="./docs/assets/screenshot-code-zh.png" width="100%" alt="DevLook 程式碼與多段外殼副檔名語法高亮預覽" />
  <br />
  <sub><strong>多段外殼副檔名剝離與 Tree-sitter 語法高亮</strong> — 自動剝離外層範本/備份副檔名（<code>.example → config.json</code>），內建一鍵換行 / 複製與系統 UTI 即時診斷</sub>
</p>

<p align="center">
  <img src="./docs/assets/screenshot-markdown-zh.png" width="100%" alt="DevLook GFM Markdown 雙模渲染預覽" />
  <br />
  <sub><strong>GitHub 風格 Markdown 雙模預覽</strong> — 原生支援任務清單、表格、Tree-sitter 高亮程式碼區塊，以及頂欄 <strong>渲染 / 原始碼</strong> 即時切換</sub>
</p>

<table>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/assets/screenshot-appearance-zh.png" width="100%" alt="DevLook 外觀設定" />
      <br />
      <sub><strong>外觀設定</strong> — 6 套精選配色主題、等寬字體堆疊、排版參數與大型檔案串流截斷保護</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/assets/screenshot-rules-zh.png" width="100%" alt="DevLook 規則設定" />
      <br />
      <sub><strong>規則設定</strong> — 雙獨立延伸功能快捷跳轉、21 種多段外殼副檔名勾選、自訂對應與忽略副檔名</sub>
    </td>
  </tr>
</table>

---

## ✨ 為什麼需要 DevLook？

自 macOS Sequoia (15.0) 徹底移除舊版 `.qlgenerator` 外掛機制後，開發者在 Finder 按空白鍵檢視日常專案檔案時，常常只能看到一個空白圖示：

- **無副檔名檔案與隱藏設定**（`Dockerfile`、`Makefile`、`.env`、`.gitignore`、`.zshrc`）未被系統對應為純文字 UTI，無法直接預覽；
- **多段副檔名設定範本與備份檔**（`config.json.example`、`docker-compose.yml.bak`、`.env.production.local`）因系統只辨識最外層副檔名而失去真實語法高亮；
- **TypeScript `.ts` / `.mts` 原始碼** 被 macOS 預設歸類為 MPEG-2 視訊傳輸串流（`public.mpeg-2-transport-stream`），導致空白鍵預覽失效；
- **動輒數百 MB 的 `.log` / `.jsonl` 大型日誌** 極易觸發 macOS 快速查看延伸功能約 100 MB 的記憶體上限而直接閃退。

**DevLook** 基於 Apple 官方現代 App Extension 架構，從底層一次性補齊上述全部開發者預覽痛點。

---

## 🚀 核心特性

### 1. 獨立雙延伸功能架構（程式碼與 Markdown 互不干擾）
DevLook 內建兩個相互獨立的快速查看應用延伸功能（`.appex`），可在 **系統設定 → 一般 → 登入項目與延伸功能 → 快速查看** 中分別開關：
- **`DevLook — 程式碼與設定檔`（`Code & Dotfiles`）**：支援 150+ 種原始碼副檔名、JSON/YAML/TOML 設定、Dotfiles、無副檔名建置檔及多段外殼副檔名檔案的語法高亮。
- **`DevLook — Markdown 預覽`**：支援 GitHub Flavored Markdown（表格、任務清單、引用區塊及基於 Tree-sitter 高亮的圍欄程式碼區塊），並在快速查看視窗頂部提供即時的 **「渲染 / 原始碼」** 一鍵切換列。
  > 如果你的 Mac 已安裝 Typora、iA Writer 等自帶 Markdown 預覽的軟體，只需在系統設定中單獨關閉 **`DevLook — Markdown 預覽`**，即可將 `.md` 無縫讓位給其他軟體，同時保留程式碼與設定檔語法高亮。

### 2. 多段外殼副檔名自動剝離 + 8 KB 二進位檔頭防亂碼保護
- 在 `UTImportedTypeDeclarations` 中預置註冊 **21 種常見工程外殼副檔名**（`.example`、`.sample`、`.template`、`.tmpl`、`.tpl`、`.bak`、`.backup`、`.dist`、`.orig`、`.old`、`.local`、`.default`、`.save`、`.disabled`、`.in`、`.dev`、`.development`、`.prod`、`.production`、`.staging`、`.test`）。
- 支援多層巢狀迭代剝離，自動還原內層真實語法格式：
  - `config.json.example` → **JSON**
  - `Dockerfile.sample` → **Dockerfile**
  - `.env.production.local` → **Dotenv / Config**
  - `notes.txt.bak` → **純文字（Plain Text）**
- 內建 **8 KB 檔頭嗅探守衛**（常見二進位魔數簽章 + `NUL` 位元組與控制字元比例檢測），遇到 `photo.png.bak`、`archive.zip.old` 等二進位備份檔時自動安全攔截，絕不渲染亂碼。

### 3. 智慧 `.ts` / `.mts` 雙模辨識（TypeScript 程式碼 + MPEG-TS 視訊）
macOS 預設將 `.ts` 與 `.mts` 歸類為 `public.mpeg-2-transport-stream` 與 `public.avchd-mpeg-2-transport-stream`。DevLook 接管這兩個 UTI 後會在預覽前嗅探檔案開頭（含 188 位元組週期的 `0x47` MPEG-TS 同步封包特徵）：
- **UTF-8 TypeScript 原始碼檔案** → 使用 Tree-sitter TypeScript 語法樹精準高亮；
- **真實 MPEG-TS 視訊串流檔案** → 自動掛載 macOS 原生 `AVPlayerView` 直接內嵌播放影片，絕不破壞系統原有的影片預覽體驗。

### 4. Tree-sitter 語法樹 + 零延遲詞法高亮雙引擎
- **18 種 Tree-sitter AST 語法**：Swift、Rust、Go、Python、JavaScript（含 JSX）、TypeScript、TSX、JSON（含 `jsonc`、`json5`、`jsonl`、`xcstrings`）、YAML、TOML、Markdown、Shell（`bash`、`zsh`）、HTML / XML（含 `plist`、`vue`、`svelte`、`astro`）、CSS（`scss`、`less`）、C、C++ / 著色器（`metal`、`glsl`、`hlsl`、`cu`）、Ruby（`Gemfile`、`Podfile`、`Brewfile`）及 Dockerfile（`Containerfile`）。
- **輕量高速詞法高亮器**：涵蓋 Dotenv / INI / Config（`.env`、`.gitconfig`、`.editorconfig`、`.xcconfig`）、Makefile（`Makefile`、`Justfile`、`CMakeLists.txt`、`meson.build`）、SQL / GraphQL / Prisma、Diff / Patch，以及 50+ 種 C 系 / JVM / .NET / 基礎設施語言（`Java`、`Kotlin`、`C#`、`Dart`、`Zig`、`Terraform/HCL`、`Nix`、`Protobuf`、`Elixir`、`Lua` 等）。
- **壓縮單行產物保護**：單次預覽的語法高亮 `<span>` 節點上限控制在 `25,000` 個以內，預覽 `.min.js` 或 `.js.map` 等超長單行壓縮產物時依然瞬時回應、不卡頓。

### 5. 記憶體安全的串流檔案讀取器（`SafeFileReader`）
- 透過 `FileHandle` 以 64 KB 分塊僅串流讀取大檔案開頭（支援 **256 KB / 預設 512 KB / 1 MB / 2 MB** 可調截斷上限），從根源上避免超大型日誌撐爆 Quick Look 約 100 MB 的行程記憶體上限。
- 自動辨識 **UTF-8**（含 BOM / 無 BOM）、**UTF-16 LE/BE**、**Windows-1252** 與 **ISO-8859-1** 編碼，並在截斷邊界自動修剪不完整的多位元組 UTF-8 序列，確保漢字與 Emoji 在截斷處絕不出現半個亂碼字元。

### 6. 克制清爽的 SwiftUI 主程式 + 原生全球 8 語種介面
秉持「做減法」設計理念，透過 Xcode String Catalogs（`.xcstrings`）原生支援 **全球 8 語種**（`简体中文`、`繁體中文`、`English`、`日本語`、`한국어`、`Deutsch`、`Français`、`Español`）：
- **外觀（Appearance）**：內建 6 款配色主題（`跟隨系統`、`GitHub Light`、`GitHub Dark`、`Nord`、`Dracula`、`Solarized Light`）、4 套等寬字體堆疊（`SF Mono`、`Menlo`、`JetBrains Mono`、`Fira Code`）、字級調節（`11–20 pt`）、行號顯示、自動換行、Tab 縮排寬度（`2 / 4 / 8`）、Markdown 預設檢視以及大型檔案截斷上限。
- **規則（Rules）**：一鍵跳轉系統「快速查看」延伸功能設定與複製 `qlmanage -r` 快取重整指令；按需勾選或新增多段外殼副檔名；自訂副檔名/檔名到目標語言的對應（如 `.myconf → YAML`、`Jenkinsfile → Code`）；設定忽略副檔名清單（如將 `.csv` 退回 macOS 系統原生表格預覽）。
- **測試預覽（Preview）**：內建多種典型樣例預設，並支援從 Finder 直接拖入任意檔案，即時診斷語法高亮效果、外殼剝離鏈路、系統 UTI 辨識結果、檔案大小與字元編碼。

---

## 📦 支援格式速覽

| 類別 | 代表性副檔名與檔名 | 高亮引擎 |
| :--- | :--- | :--- |
| **前端與 Web** | `.js`, `.mjs`, `.cjs`, `.jsx`, `.ts`, `.mts`, `.cts`, `.tsx`, `.html`, `.css`, `.scss`, `.less`, `.vue`, `.svelte`, `.astro` | Tree-sitter |
| **系統與原生開發** | `.swift`, `Package.swift`, `.rs`, `.go`, `go.mod`, `.c`, `.h`, `.cpp`, `.hpp`, `.m`, `.mm`, `.metal`, `.glsl`, `.hlsl`, `.zig` | Tree-sitter / 詞法引擎 |
| **後端與腳本語言** | `.py`, `.pyi`, `BUILD.bazel`, `.rb`, `Gemfile`, `Podfile`, `Brewfile`, `.sh`, `.bash`, `.zsh`, `.fish`, `.java`, `.kt`, `.cs`, `.dart`, `.php`, `.lua`, `.ex` | Tree-sitter / 詞法引擎 |
| **資料與結構化設定** | `.json`, `.jsonc`, `.json5`, `.jsonl`, `.xcstrings`, `.yaml`, `.yml`, `.toml`, `Cargo.toml`, `pyproject.toml`, `.plist`, `.xml` | Tree-sitter |
| **Dotfiles 與 AI 規則** | `.env`, `.gitignore`, `.gitconfig`, `.editorconfig`, `.npmrc`, `.zshrc`, `.bashrc`, `.vimrc`, `.clang-format`, `.cursorrules`, `.windsurfrules`, `CLAUDE.md`, `AGENTS.md` | Tree-sitter / 詞法引擎 |
| **建置、基礎設施與 Schema** | `Dockerfile`, `Containerfile`, `Makefile`, `Justfile`, `CMakeLists.txt`, `.tf`, `.tfvars`, `.hcl`, `.nix`, `.proto`, `.sql`, `.graphql`, `.prisma`, `.diff`, `.patch` | Tree-sitter / 詞法引擎 |
| **Markdown 與文件** | `.md`, `.markdown`, `.mdx`, `.rmd`, `.qmd`, `README.md`, `CHANGELOG.md` | `swift-markdown` + Tree-sitter |
| **多段外殼副檔名** | `*.example`, `*.sample`, `*.template`, `*.tmpl`, `*.tpl`, `*.bak`, `*.backup`, `*.dist`, `*.orig`, `*.old`, `*.local`, `*.default`, `*.dev`, `*.prod`, `*.staging`, `*.test` | 迭代剝離器 + 8 KB 檔頭嗅探 |

---

## 🛠️ 編譯、測試與安裝

### 環境需求
- **macOS 15.0 (Sequoia)** 及以上版本（**Apple Silicon `arm64`**）
- **Xcode 16.0+**（含 Swift 6.0 工具鏈）

### 從原始碼建置並安裝

```bash
# 複製儲存庫
git clone https://github.com/ShiFangJuMie/DevLook.git
cd DevLook

# 執行 DevLookCore 核心邏輯與 WebKit DOM 渲染單元測試
make test

# 編譯目前晶片架構的 Release 版 DevLook.app，自動安裝至 /Applications/DevLook.app，
# 並完成 LaunchServices / PlugInKit 延伸功能註冊與 Quick Look 快取重整
make build
```

> **提示：** 安裝完成後，若首次按空白鍵尚未生效，請啟動一次 **`/Applications/DevLook.app`**，或前往 **系統設定 → 一般 → 登入項目與延伸功能 → 快速查看** 確認延伸功能開關已勾選。

### 常用 `Makefile` 指令

| 指令 | 說明 |
| :--- | :--- |
| `make build` | 增量編譯 `arm64` Release 版 `DevLook.app`，原子部署至 `/Applications` 並啟用快速查看延伸功能 |
| `make build-only` | 僅編譯 `arm64` Release 版至 `./dist/DevLook.app`，不複製到 `/Applications` |
| `make test` | 執行 `DevLookCore` 單元測試（複用外部 `DerivedData` 與全域 SwiftPM 快取，專案目錄零污染） |
| `make generate` | 依據 `Config/formats.json` 重新產生各 `Info.plist` 的 UTI 宣告表與 `DevLook.xcodeproj` |
| `make reset-ql` | 重新啟動兩個快速查看延伸功能行程、透過 `pluginkit` 重新啟用並執行 `qlmanage -r` 重整快取 |
| `make clean` | 清理儲存庫內殘留建置目錄（`dist/`、`build/`、`.build/`） |
| `make clean-derived` | 長期封版時回收外部 `~/Library/Developer/Xcode/DerivedData/DevLook-*` 編譯快取 |

---

## 🏗️ 專案架構

```text
DevLook/
├── Config/
│   └── formats.json                  # 外殼副檔名清單與系統/自訂 UTI 宣告的唯一資料來源
├── docs/assets/                      # Retina 高解析度介面截圖（中 / 英雙版本）
├── scripts/
│   ├── build.sh                      # 編譯 Release 應用、安裝至 /Applications 並透過 PlugInKit 啟用延伸功能
│   ├── generate_project.py           # 由 formats.json 自動產生 Info.plist UTI 表與 DevLook.xcodeproj
│   └── generate_icon.swift           # 產生 macOS AppIcon.appiconset 各尺寸圖示資源
├── Packages/DevLookCore/             # 跨主程式與雙延伸功能共享的 Swift 6 動態框架
│   ├── Sources/DevLookCore/
│   │   ├── FileReading/              # SafeFileReader（64 KB 分塊串流讀取、8 KB 二進位嗅探、UTF-8 邊界修剪）
│   │   ├── Detection/                # LanguageCatalog 語言目錄與支援迭代剝離外殼的 LanguageDetector
│   │   ├── Highlighting/             # SwiftTreeSitter AST 高亮引擎 + 輕量 LexicalHighlighter
│   │   ├── Rendering/                # GFM MarkdownHTMLRenderer、配色主題與 PreviewDocumentBuilder
│   │   ├── Settings/                 # 基於 App Group 的跨行程共享設定儲存 SettingsStore
│   │   └── UI/                       # 共享 WKWebView 容器 PreviewWebContainerView
│   └── Tests/DevLookCoreTests/       # 核心檢測、讀取、高亮與 WebKit 渲染單元測試
├── App/                              # DevLook.app SwiftUI 主程式（外觀 / 規則 / 測試預覽）與 8 語種 .xcstrings
└── Extensions/
    ├── CodePreviewExtension/         # 程式碼、Dotfiles、多段外殼副檔名及 .ts 雙模預覽延伸功能
    └── MarkdownPreviewExtension/     # GFM Markdown 獨立預覽延伸功能（支援渲染 <-> 原始碼即時切換）
```

---

## 🔧 常見問題排解

- **安裝後在 Finder 按空白鍵仍然是空白圖示：**
  在終端機執行 `make reset-ql`（或 `qlmanage -r`），隨後前往 **系統設定 → 一般 → 登入項目與延伸功能 → 快速查看**，確認 **`DevLook — 程式碼與設定檔`** 與 **`DevLook — Markdown 預覽`** 皆處於開啟狀態。
- **希望把 `.md` 預覽交給其他軟體（如 Typora / iA Writer）：**
  前往 **系統設定 → 一般 → 登入項目與延伸功能 → 快速查看**，僅關閉 **`DevLook — Markdown 預覽`** 開關即可，程式碼與設定檔預覽不受任何影響。
- **希望某個特定副檔名（如 `.csv` 或 `.log`）退回 macOS 系統內建預覽：**
  打開 **DevLook 主程式 → 規則 → 忽略副檔名**，新增 `csv` 或 `log` 即可。

---

## 📄 開源授權

本專案基於 [MIT License](./LICENSE) 開源釋出。
