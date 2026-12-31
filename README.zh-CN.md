<div align="center">
  <img src="./App/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="96" height="96" alt="DevLook Icon" />
  <h1>DevLook</h1>
  <p><strong>专为开发者打造的 macOS 15+ 原生「快速查看（Quick Look）」扩展</strong></p>
  <p>
    <a href="./README.md">English</a> · <strong>简体中文</strong> · <a href="./README.zh-TW.md">繁體中文</a> · <a href="./README.ja.md">日本語</a> · <a href="./README.ko.md">한국어</a> · <a href="./README.de.md">Deutsch</a> · <a href="./README.fr.md">Français</a> · <a href="./README.es.md">Español</a>
  </p>
  <p>
    <img src="https://img.shields.io/badge/Platform-macOS%2015.0%2B-000000?logo=apple&logoColor=white" alt="macOS 15.0+" />
    <img src="https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white" alt="Swift 6.0" />
    <img src="https://img.shields.io/badge/Syntax-Tree--sitter-10B981" alt="Tree-sitter" />
    <img src="https://img.shields.io/badge/i18n-8%20%E8%AF%AD%E7%A7%8D%E5%9B%BD%E9%99%85%E5%8C%96-6366F1" alt="8 语种国际化" />
    <img src="https://img.shields.io/badge/License-MIT-F43F5E" alt="MIT License" />
  </p>
</div>

在访达（Finder）中按下 **空格键（Space）**，即可秒开预览 **各类编程语言源码**、**隐藏配置文件（Dotfiles）**（`.env`、`.zshrc`、`.cursorrules`）、**无后缀工程文件**（`Dockerfile`、`Makefile`、`Justfile`）、**多段外壳后缀配置**（`config.json.example`、`.env.local`、`abc.txt.bak`）、**结构化 JSON / JSONC / JSONL 折叠树**、**Jupyter Notebook**（`.ipynb`）、**二进制 Plist**（`bplist00`）以及 **GitHub 风格 Markdown 文档**（含 YAML/TOML Front Matter 与 `.mdc`）——基于 macOS 现代沙盒应用扩展（`.appex`）、Tree-sitter 语法树高亮引擎与内存安全的流式分块读取器构建。

---

## 📸 界面预览

<p align="center">
  <img src="./docs/assets/screenshot-code-zh.png" width="100%" alt="DevLook 代码与多段外壳后缀高亮预览" />
  <br />
  <sub><strong>多段外壳后缀剥离与 Tree-sitter 语法高亮</strong> — 自动剥离外层模板/备份后缀（<code>.example → config.json</code>），内联一键折行 / 复制与系统 UTI 实时诊断</sub>
</p>

<p align="center">
  <img src="./docs/assets/screenshot-markdown-zh.png" width="100%" alt="DevLook GFM Markdown 双模渲染预览" />
  <br />
  <sub><strong>GitHub 风格 Markdown 双模预览</strong> — 原生支持任务列表、表格、Tree-sitter 高亮代码块，以及顶栏 <strong>渲染 / 源码</strong> 即时切换</sub>
</p>

<table>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/assets/screenshot-appearance-zh.png" width="100%" alt="DevLook 外观设置" />
      <br />
      <sub><strong>外观设置</strong> — 6 套精选配色主题、等宽字体栈、排版参数与大文件流式截断保护</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/assets/screenshot-rules-zh.png" width="100%" alt="DevLook 规则设置" />
      <br />
      <sub><strong>规则设置</strong> — 双独立扩展快捷跳转、21 种多段外壳后缀勾选、自定义映射与忽略后缀</sub>
    </td>
  </tr>
</table>

---

## ✨ 为什么需要 DevLook？

自 macOS Sequoia (15.0) 彻底移除旧版 `.qlgenerator` 插件机制后，开发者在访达里按空格查看日常工程文件时，常常只能看到一个空白图标：

- **无后缀文件与隐藏配置**（`Dockerfile`、`Makefile`、`.env`、`.gitignore`、`.zshrc`）没有被系统映射为纯文本 UTI，无法直接预览；
- **多段后缀配置模板与备份文件**（`config.json.example`、`docker-compose.yml.bak`、`.env.production.local`）因系统只认最外层后缀而丢失真实语法高亮；
- **TypeScript `.ts` / `.mts` 源码** 被 macOS 默认识别为 MPEG-2 视频传输流（`public.mpeg-2-transport-stream`），导致空格预览失效；
- **动辄数百 MB 的 `.log` / `.jsonl` 大日志** 极易触碰 macOS 快速查看扩展约 100 MB 的内存红线而直接闪退。

**DevLook** 基于 Apple 官方现代 App Extension 架构，从底层一次性补齐上述全部开发者预览痛点。

---

## 🚀 核心特性

### 1. 独立双扩展架构（代码与 Markdown 互不干扰）
DevLook 内置两个相互独立的快速查看应用扩展（`.appex`），可在 **系统设置 → 通用 → 登录项与扩展 → 快速查看** 中分别开关：
- **`DevLook — 代码与配置文件`（`Code & Dotfiles`）**：支持 150+ 种源码后缀、JSON/JSONC/JSON5/JSONL 结构化折叠树（支持点击复制 JSONPath）、Jupyter Notebook（`.ipynb`）、二进制 Plist（`bplist00`）自动解码、Dotfiles、无后缀构建文件及多段外壳后缀文件预览。（`.svg`、`.csv`、`.tsv` 自动让位给 macOS 系统原生快速查看。）
- **`DevLook — Markdown 预览`**：支持 GitHub Flavored Markdown（YAML/TOML Front Matter 卡片、表格、任务列表、引用块、`.mdc` Cursor 规则及基于 Tree-sitter 高亮的围栏代码块），并在快速查看弹窗顶部提供即时的 **「渲染 / 源码」** 一键切换栏。
  > 如果你的 Mac 已安装 Typora、iA Writer 等自带 Markdown 预览的软件，只需在系统设置中单独关闭 **`DevLook — Markdown 预览`**，即可将 `.md` 无缝让位给其他软件，同时保留代码与配置文件高亮。

### 2. 多段外壳后缀自动剥离 + 8 KB 二进制文件头防乱码保护
- 在 `UTImportedTypeDeclarations` 中预置注册 **21 种常见工程外壳后缀**（`.example`、`.sample`、`.template`、`.tmpl`、`.tpl`、`.bak`、`.backup`、`.dist`、`.orig`、`.old`、`.local`、`.default`、`.save`、`.disabled`、`.in`、`.dev`、`.development`、`.prod`、`.production`、`.staging`、`.test`）。
- 支持多层嵌套迭代剥离，自动还原内层真实语法格式：
  - `config.json.example` → **JSON**
  - `Dockerfile.sample` → **Dockerfile**
  - `.env.production.local` → **Dotenv / Config**
  - `notes.txt.bak` → **纯文本（Plain Text）**
- 内置 **8 KB 文件头嗅探守卫**（常见二进制魔数签名 + `NUL` 字节与控制字符比例检测），遇到 `photo.png.bak`、`archive.zip.old` 等二进制备份文件时自动安全拦截，绝不渲染乱码。

### 3. 智能 `.ts` / `.mts` 双模识别（TypeScript 代码 + MPEG-TS 视频）
macOS 默认将 `.ts` 和 `.mts` 归类为 `public.mpeg-2-transport-stream` 与 `public.avchd-mpeg-2-transport-stream`。DevLook 接管这两个 UTI 后会在预览前嗅探文件头部（含 188 字节周期的 `0x47` MPEG-TS 同步包特征）：
- **UTF-8 TypeScript 源码文件** → 使用 Tree-sitter TypeScript 语法树精准高亮；
- **真实 MPEG-TS 视频流文件** → 自动挂载 macOS 原生 `AVPlayerView` 直接内联播放视频，绝不破坏系统原有的视频预览体验。

### 4. Tree-sitter 语法树 + 零延迟词法高亮双引擎
- **18 种 Tree-sitter AST 语法**：Swift、Rust、Go、Python、JavaScript（含 JSX）、TypeScript、TSX、JSON（含 `jsonc`、`json5`、`jsonl`、`xcstrings`）、YAML、TOML、Markdown、Shell（`bash`、`zsh`）、HTML / XML（含 `plist`、`vue`、`svelte`、`astro`）、CSS（`scss`、`less`）、C、C++ / 着色器（`metal`、`glsl`、`hlsl`、`cu`）、Ruby（`Gemfile`、`Podfile`、`Brewfile`）及 Dockerfile（`Containerfile`）。
- **轻量高速词法高亮器**：覆盖 Dotenv / INI / Config（`.env`、`.gitconfig`、`.editorconfig`、`.xcconfig`）、Makefile（`Makefile`、`Justfile`、`CMakeLists.txt`、`meson.build`）、SQL / GraphQL / Prisma、Diff / Patch，以及 50+ 种 C 系 / JVM / .NET / 基础设施语言（`Java`、`Kotlin`、`C#`、`Dart`、`Zig`、`Terraform/HCL`、`Nix`、`Protobuf`、`Elixir`、`Lua` 等）。
- **压缩单行产物保护**：单次预览的语法高亮 `<span>` 节点上限控制在 `25,000` 个以内，预览 `.min.js` 或 `.js.map` 等超长单行压缩产物时依然瞬时响应、不卡顿。

### 5. 内存安全的流式文件读取器（`SafeFileReader`）
- 通过 `FileHandle` 以 64 KB 分块仅流式读取大文件头部（支持 **256 KB / 默认 512 KB / 1 MB / 2 MB** 可调截断阈值），从根源上避免超大日志撑爆 Quick Look 约 100 MB 的进程内存上限。
- 自动识别 **UTF-8**（含 BOM / 无 BOM）、**UTF-16 LE/BE**、**Windows-1252** 与 **ISO-8859-1** 编码，并在截断边界自动修剪不完整的多字节 UTF-8 序列，确保中文与 Emoji 在截断处绝不出现半个乱码字符。

### 6. 克制清爽的 SwiftUI 主程序 + 原生全球 8 语种界面
秉持「做减法」设计理念，通过 Xcode String Catalogs（`.xcstrings`）原生支持 **全球 8 语种**（`简体中文`、`繁體中文`、`English`、`日本語`、`한국어`、`Deutsch`、`Français`、`Español`）：
- **外观（Appearance）**：内置 6 款配色主题（`跟随系统`、`GitHub Light`、`GitHub Dark`、`Nord`、`Dracula`、`Solarized Light`）、4 套等宽字体栈（`SF Mono`、`Menlo`、`JetBrains Mono`、`Fira Code`）、字号调节（`11–20 pt`）、行号显示、自动折行、Tab 缩进宽度（`2 / 4 / 8`）、Markdown 默认视图以及大文件截断阈值。
- **规则（Rules）**：一键跳转系统「快速查看」扩展设置与复制 `qlmanage -r` 缓存刷新命令；按需勾选或新增多段外壳后缀；自定义后缀/文件名到目标语言的映射（如 `.myconf → YAML`、`Jenkinsfile → Code`）；配置忽略后缀列表（如将 `.csv` 退回 macOS 系统原生表格预览）。
- **测试预览（Preview）**：内置多种典型样例预设，并支持从访达直接拖入任意文件，实时诊断语法高亮效果、外壳剥离链路、系统 UTI 识别结果、文件大小与字符编码。

---

## 📦 支持格式速览

| 类别 | 代表性后缀与文件名 | 高亮引擎 |
| :--- | :--- | :--- |
| **前端与 Web** | `.js`, `.mjs`, `.cjs`, `.jsx`, `.ts`, `.mts`, `.cts`, `.tsx`, `.html`, `.css`, `.scss`, `.less`, `.vue`, `.svelte`, `.astro` | Tree-sitter |
| **系统与原生开发** | `.swift`, `Package.swift`, `.rs`, `.go`, `go.mod`, `.c`, `.h`, `.cpp`, `.hpp`, `.m`, `.mm`, `.metal`, `.glsl`, `.hlsl`, `.zig` | Tree-sitter / 词法引擎 |
| **后端与脚本语言** | `.py`, `.pyi`, `BUILD.bazel`, `.rb`, `Gemfile`, `Podfile`, `Brewfile`, `.sh`, `.bash`, `.zsh`, `.fish`, `.java`, `.kt`, `.cs`, `.dart`, `.php`, `.lua`, `.ex` | Tree-sitter / 词法引擎 |
| **数据与结构化配置** | `.json`, `.jsonc`, `.json5`, `.jsonl`（树形 ↔ 源码）, `.xcstrings`, `.yaml`, `.yml`, `.toml`, `Cargo.toml`, `pyproject.toml`, `.plist`（XML 与 `bplist00`）, `.xml` | Tree-sitter + JSON 树 |
| **Notebook 与文档** | `.ipynb`（Markdown + 代码 + Base64 图片输出）, `.md`, `.markdown`, `.mdx`, `.mdc`, `.rmd`, `.qmd`, `README.md`, `SKILL.md` | `swift-markdown` + Tree-sitter |
| **Dotfiles 与 AI 规则** | `.env`, `.gitignore`, `.gitconfig`, `.editorconfig`, `.npmrc`, `.zshrc`, `.bashrc`, `.vimrc`, `.clang-format`, `.cursorrules`, `.windsurfrules`, `CLAUDE.md`, `AGENTS.md` | Tree-sitter / 词法引擎 |
| **构建、基础设施与 Schema** | `Dockerfile`, `Containerfile`, `Makefile`, `Justfile`, `CMakeLists.txt`, `.tf`, `.tfvars`, `.hcl`, `.nix`, `.proto`, `.sql`, `.graphql`, `.prisma`, `.diff`, `.patch` | Tree-sitter / 词法引擎 |
| **多段外壳后缀** | `*.example`, `*.sample`, `*.template`, `*.tmpl`, `*.tpl`, `*.bak`, `*.backup`, `*.dist`, `*.orig`, `*.old`, `*.local`, `*.default`, `*.dev`, `*.prod`, `*.staging`, `*.test` | 迭代剥离器 + 8 KB 文件头嗅探 |

---

## 🛠️ 编译、测试与安装

### 环境要求
- **macOS 15.0 (Sequoia)** 及以上版本（**Apple Silicon `arm64`**）
- **Xcode 16.0+**（含 Swift 6.0 工具链）

### 下载预编译安装包（DMG / Homebrew）

前往 [GitHub Releases](https://github.com/ShiFangJuMie/DevLook/releases) 下载最新的 `DevLook-*-arm64.dmg`，将 **`DevLook.app`** 拖入 `/Applications`。由于本项目为开源自签名应用（未购买 Apple Developer ID 证书），首次拷贝后需在终端清理一次隔离属性：

```bash
xattr -cr /Applications/DevLook.app
```

或使用 Homebrew Cask 安装：

```bash
brew install --cask --no-quarantine https://raw.githubusercontent.com/ShiFangJuMie/DevLook/main/Casks/devlook.rb
```

### 从源码构建并安装

```bash
# 克隆仓库
git clone https://github.com/ShiFangJuMie/DevLook.git
cd DevLook

# 运行 DevLookCore 核心逻辑与 WebKit DOM 渲染单元测试
make test

# 编译当前芯片架构的 Release 版 DevLook.app，自动安装至 /Applications/DevLook.app，
# 并完成 LaunchServices / PlugInKit 扩展注册与 Quick Look 缓存刷新
make build
```

> **提示：** 安装完成后，如果首次按空格尚未生效，请运行一次 **`/Applications/DevLook.app`**，或前往 **系统设置 → 通用 → 登录项与扩展 → 快速查看** 确认扩展开关已勾选。

### 常用 `Makefile` 命令

| 命令 | 说明 |
| :--- | :--- |
| `make build` | 增量编译 `arm64` Release 版 `DevLook.app`，原子部署至 `/Applications` 并激活快速查看扩展 |
| `make build-only` | 仅编译 `arm64` Release 版至 `./dist/DevLook.app`，不拷贝到 `/Applications` |
| `make dmg` | 编译 `arm64` Release 并打包 `.dmg`、`.zip` 与 `SHA256SUMS.txt` 至 `./dist/` |
| `make test` | 运行 `DevLookCore` 单元测试（复用外部 `DerivedData` 与全局 SwiftPM 缓存，工程目录零污染） |
| `make generate` | 根据 `Config/formats.json` 重新生成各 `Info.plist` 的 UTI 声明表与 `DevLook.xcodeproj` |
| `make reset-ql` | 重启两个快速查看扩展进程、通过 `pluginkit` 重新启用并执行 `qlmanage -r` 刷新缓存 |
| `make clean` | 清理仓库内残留构建目录（`dist/`、`build/`、`.build/`） |
| `make clean-derived` | 长期封版停工时回收外部 `~/Library/Developer/Xcode/DerivedData/DevLook-*` 编译缓存 |

---

## 🏗️ 项目架构

```text
DevLook/
├── Config/
│   └── formats.json                  # 外壳后缀清单与系统/自定义 UTI 声明的唯一数据源
├── docs/assets/                      # Retina 高清界面截图（中 / 英双版本）
├── scripts/
│   ├── build.sh                      # 编译 Release 应用、安装至 /Applications 并通过 PlugInKit 激活扩展
│   ├── generate_project.py           # 由 formats.json 自动生成 Info.plist UTI 表与 DevLook.xcodeproj
│   └── generate_icon.swift           # 生成 macOS AppIcon.appiconset 各尺寸图标资源
├── Packages/DevLookCore/             # 跨主程序与双扩展共享的 Swift 6 动态框架
│   ├── Sources/DevLookCore/
│   │   ├── FileReading/              # SafeFileReader（64 KB 分块流式读取、8 KB 二进制嗅探、UTF-8 边界修剪）
│   │   ├── Detection/                # LanguageCatalog 语言目录与支持迭代剥离外壳的 LanguageDetector
│   │   ├── Highlighting/             # SwiftTreeSitter AST 高亮引擎 + 轻量 LexicalHighlighter
│   │   ├── Rendering/                # GFM MarkdownHTMLRenderer、配色主题与 PreviewDocumentBuilder
│   │   ├── Settings/                 # 基于 App Group 的跨进程共享配置存储 SettingsStore
│   │   └── UI/                       # 共享 WKWebView 容器 PreviewWebContainerView
│   └── Tests/DevLookCoreTests/       # 核心检测、读取、高亮与 WebKit 渲染单元测试
├── App/                              # DevLook.app SwiftUI 主程序（外观 / 规则 / 测试预览）与 8 语种 .xcstrings
└── Extensions/
    ├── CodePreviewExtension/         # 代码、Dotfiles、多段外壳后缀及 .ts 双模预览扩展
    └── MarkdownPreviewExtension/     # GFM Markdown 独立预览扩展（支持渲染 <-> 源码即时切换）
```

---

## 🔧 常见问题排查

- **安装后在访达按空格仍然是空白图标：**
  在终端执行 `make reset-ql`（或 `qlmanage -r`），随后前往 **系统设置 → 通用 → 登录项与扩展 → 快速查看**，确认 **`DevLook — 代码与配置文件`** 与 **`DevLook — Markdown 预览`** 均处于开启状态。
- **希望把 `.md` 预览交给其他软件（如 Typora / iA Writer）：**
  前往 **系统设置 → 通用 → 登录项与扩展 → 快速查看**，仅关闭 **`DevLook — Markdown 预览`** 开关即可，代码与配置文件预览不受任何影响。
- **希望某个特定后缀（如 `.log` 或 `.lock`）退回 macOS 系统自带预览：**
  打开 **DevLook 主程序 → 规则 → 忽略后缀**，添加 `log` 或 `lock` 即可。（注：`.svg`、`.csv`、`.tsv` 已默认自动让回给 macOS 原生预览。）

---

## 📄 开源协议

本项目基于 [MIT License](./LICENSE) 开源发布。
