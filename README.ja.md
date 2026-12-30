<div align="center">
  <img src="./App/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="96" height="96" alt="DevLook Icon" />
  <h1>DevLook</h1>
  <p><strong>開発者のための macOS 15+ ネイティブ「クイックルック（Quick Look）」機能拡張</strong></p>
  <p>
    <a href="./README.md">English</a> · <a href="./README.zh-CN.md">简体中文</a> · <a href="./README.zh-TW.md">繁體中文</a> · <strong>日本語</strong> · <a href="./README.ko.md">한국어</a> · <a href="./README.de.md">Deutsch</a> · <a href="./README.fr.md">Français</a> · <a href="./README.es.md">Español</a>
  </p>
  <p>
    <img src="https://img.shields.io/badge/Platform-macOS%2015.0%2B-000000?logo=apple&logoColor=white" alt="macOS 15.0+" />
    <img src="https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white" alt="Swift 6.0" />
    <img src="https://img.shields.io/badge/Syntax-Tree--sitter-10B981" alt="Tree-sitter" />
    <img src="https://img.shields.io/badge/i18n-8%20Languages-6366F1" alt="8 Languages i18n" />
    <img src="https://img.shields.io/badge/License-MIT-F43F5E" alt="MIT License" />
  </p>
</div>

Finder で **スペースキー（Space）** を押すだけで、**各種ソースコード**、**ドットファイル（Dotfiles）**（`.env`、`.zshrc`、`.cursorrules`）、**拡張子なしファイル**（`Dockerfile`、`Makefile`、`Justfile`）、**多重ドット外殻設定ファイル**（`config.json.example`、`.env.local`、`abc.txt.bak`）、および **GitHub Flavored Markdown** を瞬時にプレビューできます。最新の macOS クイックルック App Extension（`.appex`）、Tree-sitter 構文木ハイライトエンジン、メモリ安全なストリーミングリーダーで構築されています。

---

## 📸 スクリーンショット

<p align="center">
  <img src="./docs/assets/screenshot-code-en.png" width="100%" alt="DevLook コードおよび多重ドット拡張子プレビュー" />
  <br />
  <sub><strong>多重ドット外殻拡張子の除去と Tree-sitter ハイライト</strong> — 外側の拡張子（<code>.example → config.json</code>）を自動除去し、折り返し / コピー操作と macOS UTI 診断をインライン表示</sub>
</p>

<p align="center">
  <img src="./docs/assets/screenshot-markdown-en.png" width="100%" alt="DevLook GFM Markdown デュアルモードプレビュー" />
  <br />
  <sub><strong>GitHub Flavored Markdown デュアルモードプレビュー</strong> — タスクリスト、テーブル、ハイライト付きコードブロック、上部バーでの <strong>プレビュー / ソース</strong> 即時切り替え</sub>
</p>

<table>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/assets/screenshot-appearance-en.png" width="100%" alt="DevLook 外観設定" />
      <br />
      <sub><strong>外観設定</strong> — 6 種類のカラーテーマ、等幅フォント、タイポグラフィ、大容量ファイルのメモリ保護上限</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/assets/screenshot-rules-en.png" width="100%" alt="DevLook ルール設定" />
      <br />
      <sub><strong>ルール設定</strong> — 独立した 2 拡張機能へのショートカット、21 種類の外殻拡張子トグル、カスタムルールと除外拡張子</sub>
    </td>
  </tr>
</table>

---

## ✨ なぜ DevLook なのか？

macOS Sequoia (15.0) で従来の `.qlgenerator` プラグインが完全に廃止されて以降、日常的な開発ファイルでスペースキーを押しても白紙アイコンしか表示されない問題が多発しています。

- **ドットファイルや拡張子なしファイル**（`Dockerfile`、`Makefile`、`.env`、`.gitignore`、`.zshrc`）にシステムのテキスト UTI が割り当てられていない。
- **多重ドットの設定テンプレートやバックアップ**（`config.json.example`、`docker-compose.yml.bak`、`.env.production.local`）は、macOS が最外層の拡張子しか見ないため本来の構文ハイライトが失われる。
- **TypeScript の `.ts` / `.mts` ファイル** が MPEG-2 トランスポート動画ストリーム（`public.mpeg-2-transport-stream`）と誤認される。
- **数百 MB の `.log` / `.jsonl` 大容量ファイル** が、クイックルック拡張の約 100 MB メモリ上限を超えてクラッシュする。

**DevLook** は Apple のサンドボックス化された最新 App Extension アーキテクチャ上で、これらすべての課題をネイティブに解決します。

---

## 🚀 主な機能

### 1. 独立した 2 つのクイックルック機能拡張（`.appex`）
**システム設定 → 一般 → ログイン項目と機能拡張 → クイックルック** から個別にオン・オフできる 2 つの機能拡張を同梱しています。
- **`DevLook — コードと設定ファイル`（`Code & Dotfiles`）**：150 以上のソースコード拡張子、JSON/YAML/TOML 設定、ドットファイル、拡張子なしビルドファイル、多重ドット外殻ファイルの構文ハイライト。
- **`DevLook — Markdown プレビュー`**：GitHub Flavored Markdown（テーブル、タスクリスト、引用、Tree-sitter ハイライト付きコードブロック）の美しいレンダリングと、クイックルック画面内での **プレビュー / ソース** リアルタイム切り替え。
  > Typora や iA Writer など他の Markdown プレビュー拡張を優先したい場合は、システム設定で **`DevLook — Markdown プレビュー`** だけをオフにすれば、コードのハイライトはそのまま維持できます。

### 2. 多重ドット外殻拡張子の自動除去 + 8 KB バイナリ先頭ガード
- `UTImportedTypeDeclarations` に **21 種類の一般的な外殻拡張子**（`.example`、`.sample`、`.template`、`.tmpl`、`.tpl`、`.bak`、`.backup`、`.dist`、`.orig`、`.old`、`.local`、`.default`、`.save`、`.disabled`、`.in`、`.dev`、`.development`、`.prod`、`.production`、`.staging`、`.test`）を事前定義。
- 外側の拡張子を反復的に取り除き、内側の本来の形式で構文ハイライト：
  - `config.json.example` → **JSON**
  - `Dockerfile.sample` → **Dockerfile**
  - `.env.production.local` → **Dotenv / Config**
  - `notes.txt.bak` → **プレーンテキスト（Plain Text）**
- **8 KB バイナリ先頭スニファ**（マジックバイト署名 + NUL / 制御文字比率検査）により、`photo.png.bak` や `archive.zip.old` などのバイナリバックアップを文字化けさせずに安全にスキップします。

### 3. スマート `.ts` / `.mts` デュアルモード対応（TypeScript + MPEG-TS 動画）
macOS 標準で `public.mpeg-2-transport-stream` / `public.avchd-mpeg-2-transport-stream` に割り当てられる `.ts` / `.mts` ファイルの先頭 8 KB（188 バイト周期の `0x47` 同期パケットを含む）を検査します。
- **UTF-8 の TypeScript ソース** → Tree-sitter TypeScript で構文ハイライト。
- **本物のバイナリ MPEG-TS 動画ストリーム** → macOS ネイティブの `AVPlayerView` でそのままインライン再生。

### 4. Tree-sitter AST + ゼロ遅延レキシカルのハイブリッドエンジン
- **18 種類の Tree-sitter AST 文法**：Swift、Rust、Go、Python、JavaScript（JSX 含む）、TypeScript、TSX、JSON（`jsonc`、`json5`、`jsonl`、`xcstrings`）、YAML、TOML、Markdown、Shell（`bash`、`zsh`）、HTML / XML（`plist`、`vue`、`svelte`、`astro`）、CSS（`scss`、`less`）、C、C++ / シェーダー（`metal`、`glsl`、`hlsl`、`cu`）、Ruby（`Gemfile`、`Podfile`、`Brewfile`）、Dockerfile（`Containerfile`）。
- **高速レキシカルハイライタ**：Dotenv / INI / Config（`.env`、`.gitconfig`、`.editorconfig`、`.xcconfig`）、Makefile（`Makefile`、`Justfile`、`CMakeLists.txt`、`meson.build`）、SQL / GraphQL / Prisma、Diff / Patch、および 50 以上の言語（`Java`、`Kotlin`、`C#`、`Dart`、`Zig`、`Terraform/HCL`、`Nix`、`Protobuf`、`Elixir`、`Lua` など）。
- **圧縮バンドル保護**：1 プレビューあたりの構文 `<span>` 数を最大 `25,000` 個に制限し、1 行の巨大な `.min.js` や `.js.map` でも WebKit のレイアウト遅延を防ぎます。

### 5. メモリ安全なストリーミング読み込み（`SafeFileReader`）
- `FileHandle` で先頭から 64 KB チャンク単位のストリーミング読み込みを行い、設定可能な上限（**256 KB / 推奨 512 KB / 1 MB / 2 MB**）で安全に切り詰めることで、約 100 MB のメモリ上限を確実に下回ります。
- **UTF-8**（BOM あり/なし）、**UTF-16 LE/BE**、**Windows-1252**、**ISO-8859-1** を自動検出し、マルチバイト UTF-8 文字境界を自動調整するため日本語や絵文字が途中で文字化けしません。

### 6. シンプルな SwiftUI ホストアプリ & 8 言語ネイティブ対応
引き算の設計思想に基づき、Xcode String Catalogs（`.xcstrings`）で **世界 8 言語**（`English`、`简体中文`、`繁體中文`、`日本語`、`한국어`、`Deutsch`、`Français`、`Español`）にネイティブ対応しています。
- **外観（Appearance）**：6 種類のカラーテーマ（`システム（自動）`、`GitHub Light`、`GitHub Dark`、`Nord`、`Dracula`、`Solarized Light`）、4 種類の等幅フォント（`SF Mono`、`Menlo`、`JetBrains Mono`、`Fira Code`）、フォントサイズ（`11–20 pt`）、行番号、折り返し、タブ幅（`2 / 4 / 8`）、Markdown デフォルト表示、読み込み上限。
- **ルール（Rules）**：macOS クイックルック機能拡張設定へのショートカットと `qlmanage -r` コピー、外殻拡張子の個別オン/オフと追加、カスタム拡張子・ファイル名マッピング（例：`.myconf → YAML`、`Jenkinsfile → Code`）、除外する拡張子（例：`.csv` を macOS 標準プレビューに戻す）。
- **テストプレビュー（Preview）**：内蔵プリセットおよび Finder からのドラッグ＆ドロップで、構文ハイライト、除去された外殻チェーン、macOS UTI、ファイルサイズ、文字コードをリアルタイム診断。

---

## 📦 対応フォーマット一覧

| カテゴリ | 代表的な拡張子・ファイル名 | エンジン |
| :--- | :--- | :--- |
| **Web & フロントエンド** | `.js`, `.mjs`, `.cjs`, `.jsx`, `.ts`, `.mts`, `.cts`, `.tsx`, `.html`, `.css`, `.scss`, `.less`, `.vue`, `.svelte`, `.astro` | Tree-sitter |
| **システム & ネイティブ** | `.swift`, `Package.swift`, `.rs`, `.go`, `go.mod`, `.c`, `.h`, `.cpp`, `.hpp`, `.m`, `.mm`, `.metal`, `.glsl`, `.hlsl`, `.zig` | Tree-sitter / Lexical |
| **バックエンド & スクリプト** | `.py`, `.pyi`, `BUILD.bazel`, `.rb`, `Gemfile`, `Podfile`, `Brewfile`, `.sh`, `.bash`, `.zsh`, `.fish`, `.java`, `.kt`, `.cs`, `.dart`, `.php`, `.lua`, `.ex` | Tree-sitter / Lexical |
| **データ & 設定** | `.json`, `.jsonc`, `.json5`, `.jsonl`, `.xcstrings`, `.yaml`, `.yml`, `.toml`, `Cargo.toml`, `pyproject.toml`, `.plist`, `.xml` | Tree-sitter |
| **Dotfiles & AI ルール** | `.env`, `.gitignore`, `.gitconfig`, `.editorconfig`, `.npmrc`, `.zshrc`, `.bashrc`, `.vimrc`, `.clang-format`, `.cursorrules`, `.windsurfrules`, `CLAUDE.md`, `AGENTS.md` | Tree-sitter / Lexical |
| **ビルド・インフラ・スキーマ** | `Dockerfile`, `Containerfile`, `Makefile`, `Justfile`, `CMakeLists.txt`, `.tf`, `.tfvars`, `.hcl`, `.nix`, `.proto`, `.sql`, `.graphql`, `.prisma`, `.diff`, `.patch` | Tree-sitter / Lexical |
| **Markdown & ドキュメント** | `.md`, `.markdown`, `.mdx`, `.rmd`, `.qmd`, `README.md`, `CHANGELOG.md` | `swift-markdown` + Tree-sitter |
| **多重ドット外殻拡張子** | `*.example`, `*.sample`, `*.template`, `*.tmpl`, `*.tpl`, `*.bak`, `*.backup`, `*.dist`, `*.orig`, `*.old`, `*.local`, `*.default`, `*.dev`, `*.prod`, `*.staging`, `*.test` | 反復ストリッパ + 8 KB スニファ |

---

## 🛠️ ビルド・テスト・インストール

### 動作要件
- **macOS 15.0 (Sequoia)** 以降（**Apple Silicon `arm64`**）
- **Xcode 16.0+**（Swift 6.0 ツールチェーン）

### クイックスタート（ソースからビルド）

```bash
# リポジトリをクローン
git clone https://github.com/ShiFangJuMie/DevLook.git
cd DevLook

# DevLookCore と WebKit レンダリングの単体テストを実行
make test

# Release 版 DevLook.app をビルドし、/Applications/DevLook.app へ自動配置、
# LaunchServices / PlugInKit 登録および Quick Look キャッシュを更新
make build
```

> **補足：** インストール直後に機能拡張がまだ有効になっていない場合は、一度 **`/Applications/DevLook.app`** を起動するか、**システム設定 → 一般 → ログイン項目と機能拡張 → クイックルック** を確認してください。

### 主な `Makefile` ターゲット

| コマンド | 説明 |
| :--- | :--- |
| `make build` | `arm64` Release ビルド、`/Applications/DevLook.app` へのアトミック配置、クイックルック機能拡張の有効化 |
| `make build-only` | `/Applications` を変更せず `./dist/DevLook.app` に Release ビルドを出力 |
| `make test` | `DevLookCore` Swift Package 単体テストを実行（外部 `DerivedData` と共有 SwiftPM キャッシュを使用） |
| `make generate` | `Config/formats.json` から `Info.plist` の UTI テーブルと `DevLook.xcodeproj` を再生成 |
| `make reset-ql` | クイックルック拡張を再起動し、`pluginkit` 再有効化と `qlmanage -r` キャッシュクリアを実行 |
| `make clean` | ローカルの一時ビルド生成物（`dist/`、`build/`、`.build/`）を削除 |
| `make clean-derived` | 外部 `~/Library/Developer/Xcode/DerivedData/DevLook-*` ビルドキャッシュを回収 |

---

## 🏗️ プロジェクト構成

```text
DevLook/
├── Config/
│   └── formats.json                  # 外殻拡張子と UTI 宣言の単一データソース
├── docs/assets/                      # Retina UI スクリーンショット
├── scripts/
│   ├── build.sh                      # Release ビルド、/Applications 配置、PlugInKit 有効化
│   ├── generate_project.py           # formats.json から Info.plist と DevLook.xcodeproj を生成
│   └── generate_icon.swift           # macOS AppIcon.appiconset PNG アセット生成
├── Packages/DevLookCore/             # 共有 Swift 6 動的フレームワーク
│   ├── Sources/DevLookCore/
│   │   ├── FileReading/              # SafeFileReader（64 KB ストリーミング、8 KB バイナリ検査、UTF-8 境界保護）
│   │   ├── Detection/                # LanguageCatalog と反復外殻除去 LanguageDetector
│   │   ├── Highlighting/             # SwiftTreeSitter AST エンジン + 高速 LexicalHighlighter
│   │   ├── Rendering/                # GFM MarkdownHTMLRenderer、ThemePalette、PreviewDocumentBuilder
│   │   ├── Settings/                 # App Group 共有 SettingsStore
│   │   └── UI/                       # 共有 WKWebView コンテナ PreviewWebContainerView
│   └── Tests/DevLookCoreTests/       # コアおよび WebKit DOM レンダリング単体テスト
├── App/                              # DevLook.app SwiftUI ホストアプリ + 8 言語 .xcstrings
└── Extensions/
    ├── CodePreviewExtension/         # コード、Dotfiles、外殻拡張子、.ts デュアルモード拡張
    └── MarkdownPreviewExtension/     # GFM Markdown プレビュー拡張（プレビュー <-> ソース切り替え）
```

---

## 🔧 トラブルシューティング

- **インストール後も Finder で白紙アイコンが表示される場合：**
  ターミナルで `make reset-ql`（または `qlmanage -r`）を実行し、**システム設定 → 一般 → ログイン項目と機能拡張 → クイックルック** で **`DevLook — コードと設定ファイル`** と **`DevLook — Markdown プレビュー`** の両方がオンになっているか確認してください。
- **`.md` のプレビューを他のアプリ（Typora / iA Writer など）に任せたい場合：**
  **システム設定 → 一般 → ログイン項目と機能拡張 → クイックルック** で **`DevLook — Markdown プレビュー`** だけをオフにしてください。コードやドットファイルのプレビューはそのまま動作します。
- **特定の拡張子（`.csv` や `.log` など）を macOS 標準のクイックルックに戻したい場合：**
  **DevLook → ルール → 除外する拡張子** を開き、`csv` や `log` を追加してください。

---

## 📄 ライセンス

[MIT License](./LICENSE) のもとで公開されています。
