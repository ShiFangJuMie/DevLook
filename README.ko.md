<div align="center">
  <img src="./App/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="96" height="96" alt="DevLook Icon" />
  <h1>DevLook</h1>
  <p><strong>개발자를 위한 macOS 15+ 네이티브 훑어보기(Quick Look) 확장 프로그램</strong></p>
  <p>
    <a href="./README.md">English</a> · <a href="./README.zh-CN.md">简体中文</a> · <a href="./README.zh-TW.md">繁體中文</a> · <a href="./README.ja.md">日本語</a> · <strong>한국어</strong> · <a href="./README.de.md">Deutsch</a> · <a href="./README.fr.md">Français</a> · <a href="./README.es.md">Español</a>
  </p>
  <p>
    <img src="https://img.shields.io/badge/Platform-macOS%2015.0%2B-000000?logo=apple&logoColor=white" alt="macOS 15.0+" />
    <img src="https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white" alt="Swift 6.0" />
    <img src="https://img.shields.io/badge/Syntax-Tree--sitter-10B981" alt="Tree-sitter" />
    <img src="https://img.shields.io/badge/i18n-8%20Languages-6366F1" alt="8 Languages i18n" />
    <img src="https://img.shields.io/badge/License-MIT-F43F5E" alt="MIT License" />
  </p>
</div>

Finder에서 **스페이스바(Space)** 만 누르면 **소스 코드**, **숨김 설정 파일(Dotfiles)**(`.env`, `.zshrc`, `.cursorrules`), **확장자 없는 개발 파일**(`Dockerfile`, `Makefile`, `Justfile`), **다중 점 외피 설정 파일**(`config.json.example`, `.env.local`, `abc.txt.bak`) 및 **GitHub Flavored Markdown**을 즉시 미리볼 수 있습니다. 최신 macOS 훑어보기 App Extension(`.appex`), Tree-sitter AST 구문 강조 엔진, 메모리 안전 스트리밍 리더로 구축되었습니다.

---

## 📸 스크린샷

<p align="center">
  <img src="./docs/assets/screenshot-code-en.png" width="100%" alt="DevLook 코드 및 다중 점 외피 확장자 미리보기" />
  <br />
  <sub><strong>다중 점 외피 확장자 자동 제거 및 Tree-sitter 구문 강조</strong> — 바깥쪽 접미사(<code>.example → config.json</code>)를 자동 제거하고 줄바꿈 / 복사 버튼 및 macOS UTI 진단을 표시</sub>
</p>

<p align="center">
  <img src="./docs/assets/screenshot-markdown-en.png" width="100%" alt="DevLook GFM Markdown 이중 모드 미리보기" />
  <br />
  <sub><strong>GitHub Flavored Markdown 이중 모드 미리보기</strong> — 작업 목록, 표, 구문 강조 코드 블록 및 상단 바의 <strong>렌더링 / 소스</strong> 즉시 전환</sub>
</p>

<table>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/assets/screenshot-appearance-en.png" width="100%" alt="DevLook 모양 설정" />
      <br />
      <sub><strong>모양 설정</strong> — 6가지 색상 테마, 고정폭 글꼴 스택, 타이포그래피 및 대용량 파일 메모리 한도</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/assets/screenshot-rules-en.png" width="100%" alt="DevLook 규칙 설정" />
      <br />
      <sub><strong>규칙 설정</strong> — 독립된 이중 확장 바로가기, 21종 외피 접미사 토글, 사용자 규칙 및 제외 확장자</sub>
    </td>
  </tr>
</table>

---

## ✨ 왜 DevLook인가요?

macOS Sequoia(15.0)에서 레거시 `.qlgenerator` 플러그인이 완전히 제거된 이후, Finder에서 일상적인 개발 파일에 스페이스바를 누르면 빈 아이콘만 표시되는 경우가 많습니다.

- **Dotfiles 및 확장자 없는 파일**(`Dockerfile`, `Makefile`, `.env`, `.gitignore`, `.zshrc`)에 시스템 텍스트 UTI가 지정되어 있지 않습니다.
- **다중 점 설정 템플릿 및 백업 파일**(`config.json.example`, `docker-compose.yml.bak`, `.env.production.local`)은 macOS가 가장 바깥쪽 확장자만 인식하여 실제 내부 구문 유형을 잃어버립니다.
- **TypeScript `.ts` / `.mts` 파일**이 MPEG-2 비디오 스트림(`public.mpeg-2-transport-stream`)으로 잘못 분류됩니다.
- **수백 MB 크기의 `.log` / `.jsonl` 대용량 파일**이 macOS 훑어보기 확장 프로그램의 약 100 MB 메모리 제한을 초과해 충돌합니다.

**DevLook**은 Apple의 샌드박스 App Extension 아키텍처 안에서 이 모든 문제를 네이티브로 해결합니다.

---

## 🚀 주요 기능

### 1. 독립된 이중 훑어보기 확장 프로그램(`.appex`)
**시스템 설정 → 일반 → 로그인 항목 및 확장 프로그램 → 훑어보기**에서 각각 독립적으로 켜고 끌 수 있는 두 개의 확장 프로그램을 제공합니다.
- **`DevLook — 코드 및 설정 파일`(`Code & Dotfiles`)**: 150개 이상의 소스 코드 확장자, JSON/YAML/TOML 설정, Dotfiles, 확장자 없는 빌드 파일 및 다중 점 외피 파일 구문 강조.
- **`DevLook — Markdown 미리보기`**: GitHub Flavored Markdown(표, 작업 목록, 인용문, Tree-sitter 구문 강조 코드 블록) 렌더링과 미리보기 창 상단의 실시간 **렌더링 / 소스** 전환 바 제공.
  > Typora나 iA Writer 등 다른 Markdown 미리보기 앱을 선호한다면 시스템 설정에서 **`DevLook — Markdown 미리보기`** 만 끄고 코드 강조 기능은 그대로 유지할 수 있습니다.

### 2. 다중 점 외피 확장자 자동 제거 + 8 KB 바이너리 헤더 보호
- `UTImportedTypeDeclarations`에 **21종의 주요 외피 접미사**(`.example`, `.sample`, `.template`, `.tmpl`, `.tpl`, `.bak`, `.backup`, `.dist`, `.orig`, `.old`, `.local`, `.default`, `.save`, `.disabled`, `.in`, `.dev`, `.development`, `.prod`, `.production`, `.staging`, `.test`)를 사전 선언.
- 바깥쪽 외피 확장자를 반복 제거하여 실제 내부 형식에 맞춰 구문 강조:
  - `config.json.example` → **JSON**
  - `Dockerfile.sample` → **Dockerfile**
  - `.env.production.local` → **Dotenv / Config**
  - `notes.txt.bak` → **일반 텍스트(Plain Text)**
- **8 KB 바이너리 헤더 검사기**(매직 시그니처 + NUL/제어 바이트 비율 확인)로 `photo.png.bak`, `archive.zip.old` 같은 바이너리 백업 파일이 깨진 문자로 렌더링되지 않도록 안전하게 건너뜁니다.

### 3. 스마트 `.ts` / `.mts` 이중 모드 지원(TypeScript + MPEG-TS 비디오)
macOS가 `public.mpeg-2-transport-stream` 및 `public.avchd-mpeg-2-transport-stream`에 할당하는 `.ts`, `.mts` 파일의 첫 8 KB(188바이트 주기의 `0x47` 동기 패킷 포함)를 검사합니다.
- **UTF-8 TypeScript 소스 파일** → Tree-sitter TypeScript로 구문 강조.
- **실제 바이너리 MPEG-TS 비디오 스트림** → macOS 네이티브 `AVPlayerView`로 즉시 인라인 재생.

### 4. 하이브리드 Tree-sitter AST + 무지연 어휘 강조 엔진
- **18종 Tree-sitter AST 문법**: Swift, Rust, Go, Python, JavaScript(+ JSX), TypeScript, TSX, JSON(`jsonc`, `json5`, `jsonl`, `xcstrings`), YAML, TOML, Markdown, Shell(`bash`, `zsh`), HTML / XML(`plist`, `vue`, `svelte`, `astro`), CSS(`scss`, `less`), C, C++ / 셰이더(`metal`, `glsl`, `hlsl`, `cu`), Ruby(`Gemfile`, `Podfile`, `Brewfile`), Dockerfile(`Containerfile`).
- **고속 어휘 강조기**: Dotenv / INI / Config(`.env`, `.gitconfig`, `.editorconfig`, `.xcconfig`), Makefile(`Makefile`, `Justfile`, `CMakeLists.txt`, `meson.build`), SQL / GraphQL / Prisma, Diff / Patch 및 50개 이상의 언어(`Java`, `Kotlin`, `C#`, `Dart`, `Zig`, `Terraform/HCL`, `Nix`, `Protobuf`, `Elixir`, `Lua` 등).
- **압축 단일 행 파일 보호**: 미리보기당 구문 `<span>` 출력을 최대 `25,000`개로 제한하여 단일 행 `.min.js`나 `.js.map` 파일도 지연 없이 렌더링합니다.

### 5. 메모리 안전 스트리밍 파일 리더(`SafeFileReader`)
- `FileHandle`을 통해 64 KB 청크 단위로 파일 앞부분만 스트리밍으로 읽어 설정 가능한 한도(**256 KB / 권장 기본값 512 KB / 1 MB / 2 MB**) 내에서 약 100 MB 메모리 제한을 안전하게 지킵니다.
- **UTF-8**(BOM 포함/미포함), **UTF-16 LE/BE**, **Windows-1252**, **ISO-8859-1** 인코딩을 자동 감지하며, 멀티바이트 UTF-8 경계 정리로 한글이나 이모지가 잘린 위치에서 깨지지 않습니다.

### 6. 간결한 SwiftUI 호스트 앱 & 글로벌 8개 언어 네이티브 UI
군더더기를 덜어낸 설계와 Xcode String Catalogs(`.xcstrings`)를 통해 **전 세계 8개 언어**(`English`, `简体中文`, `繁體中文`, `日本語`, `한국어`, `Deutsch`, `Français`, `Español`)를 기본 지원합니다.
- **모양(Appearance)**: 6가지 색상 테마(`시스템 (자동)`, `GitHub Light`, `GitHub Dark`, `Nord`, `Dracula`, `Solarized Light`), 4가지 고정폭 글꼴 스택(`SF Mono`, `Menlo`, `JetBrains Mono`, `Fira Code`), 글자 크기(`11–20 pt`), 줄 번호, 자동 줄바꿈, 탭 너비(`2 / 4 / 8`), Markdown 기본 보기 및 미리보기 한도.
- **규칙(Rules)**: macOS 훑어보기 확장 프로그램 설정 바로가기 및 `qlmanage -r` 명령어 복사, 접미사별 외피 제거 토글 및 추가, 사용자 지정 파일 이름/확장자 규칙(예: `.myconf → YAML`, `Jenkinsfile → Code`), 제외할 확장자(예: `.csv`를 macOS 기본 미리보기로 복원).
- **테스트 미리보기(Preview)**: 내장 프리셋과 Finder 드래그 앤 드롭을 통해 실시간 구문 강조, 제거된 외피 체인, 감지된 macOS UTI, 파일 크기 및 인코딩 확인.

---

## 📦 지원 형식 요약

| 분류 | 대표 형식 및 파일 이름 | 엔진 |
| :--- | :--- | :--- |
| **웹 & 프론트엔드** | `.js`, `.mjs`, `.cjs`, `.jsx`, `.ts`, `.mts`, `.cts`, `.tsx`, `.html`, `.css`, `.scss`, `.less`, `.vue`, `.svelte`, `.astro` | Tree-sitter |
| **시스템 & 네이티브** | `.swift`, `Package.swift`, `.rs`, `.go`, `go.mod`, `.c`, `.h`, `.cpp`, `.hpp`, `.m`, `.mm`, `.metal`, `.glsl`, `.hlsl`, `.zig` | Tree-sitter / Lexical |
| **백엔드 & 스크립트** | `.py`, `.pyi`, `BUILD.bazel`, `.rb`, `Gemfile`, `Podfile`, `Brewfile`, `.sh`, `.bash`, `.zsh`, `.fish`, `.java`, `.kt`, `.cs`, `.dart`, `.php`, `.lua`, `.ex` | Tree-sitter / Lexical |
| **데이터 & 설정** | `.json`, `.jsonc`, `.json5`, `.jsonl`, `.xcstrings`, `.yaml`, `.yml`, `.toml`, `Cargo.toml`, `pyproject.toml`, `.plist`, `.xml` | Tree-sitter |
| **Dotfiles & AI 규칙** | `.env`, `.gitignore`, `.gitconfig`, `.editorconfig`, `.npmrc`, `.zshrc`, `.bashrc`, `.vimrc`, `.clang-format`, `.cursorrules`, `.windsurfrules`, `CLAUDE.md`, `AGENTS.md` | Tree-sitter / Lexical |
| **빌드·인프라·스키마** | `Dockerfile`, `Containerfile`, `Makefile`, `Justfile`, `CMakeLists.txt`, `.tf`, `.tfvars`, `.hcl`, `.nix`, `.proto`, `.sql`, `.graphql`, `.prisma`, `.diff`, `.patch` | Tree-sitter / Lexical |
| **Markdown & 문서** | `.md`, `.markdown`, `.mdx`, `.rmd`, `.qmd`, `README.md`, `CHANGELOG.md` | `swift-markdown` + Tree-sitter |
| **다중 점 외피 확장자** | `*.example`, `*.sample`, `*.template`, `*.tmpl`, `*.tpl`, `*.bak`, `*.backup`, `*.dist`, `*.orig`, `*.old`, `*.local`, `*.default`, `*.dev`, `*.prod`, `*.staging`, `*.test` | 반복 제거기 + 8 KB 스니퍼 |

---

## 🛠️ 빌드, 테스트 및 설치

### 요구 사항
- **Apple Silicon(`arm64`)** 기반 **macOS 15.0 (Sequoia)** 이상
- **Xcode 16.0+** 및 Swift 6.0 툴체인

### 빠른 시작 (소스에서 빌드)

```bash
# 저장소 복제
git clone https://github.com/ShiFangJuMie/DevLook.git
cd DevLook

# DevLookCore 및 WebKit 렌더링 단위 테스트 실행
make test

# Release DevLook.app 빌드, /Applications/DevLook.app 자동 설치,
# LaunchServices / PlugInKit 등록 및 Quick Look 캐시 새로고침
make build
```

> **참고:** 설치 후 확장 프로그램이 바로 활성화되지 않으면 **`/Applications/DevLook.app`** 을 한 번 실행하거나 **시스템 설정 → 일반 → 로그인 항목 및 확장 프로그램 → 훑어보기**를 확인하세요.

### 주요 `Makefile` 명령어

| 명령어 | 설명 |
| :--- | :--- |
| `make build` | `arm64` Release 증분 빌드, `/Applications/DevLook.app` 원자적 배포 및 훑어보기 확장 활성화 |
| `make build-only` | `/Applications`를 건드리지 않고 `./dist/DevLook.app`에 Release 빌드 생성 |
| `make test` | `DevLookCore` Swift Package 단위 테스트 실행 (외부 `DerivedData` 및 공유 SwiftPM 캐시 사용) |
| `make generate` | `Config/formats.json`으로부터 `Info.plist` UTI 테이블 및 `DevLook.xcodeproj` 재생성 |
| `make reset-ql` | 훑어보기 확장 재시작, `pluginkit` 재활성화 및 `qlmanage -r` 캐시 초기화 |
| `make clean` | 로컬 임시 빌드 산출물(`dist/`, `build/`, `.build/`) 정리 |
| `make clean-derived` | 외부 `~/Library/Developer/Xcode/DerivedData/DevLook-*` 빌드 캐시 회수 |

---

## 🏗️ 프로젝트 구조

```text
DevLook/
├── Config/
│   └── formats.json                  # 외피 접미사 및 UTI 선언의 단일 데이터 원본
├── docs/assets/                      # Retina UI 스크린샷
├── scripts/
│   ├── build.sh                      # Release 앱 빌드, /Applications 설치 및 PlugInKit 활성화
│   ├── generate_project.py           # formats.json 기반 Info.plist 및 DevLook.xcodeproj 생성
│   └── generate_icon.swift           # macOS AppIcon.appiconset PNG 에셋 생성
├── Packages/DevLookCore/             # 공유 Swift 6 동적 프레임워크
│   ├── Sources/DevLookCore/
│   │   ├── FileReading/              # SafeFileReader (64 KB 청크 스트리밍, 8 KB 바이너리 검사, UTF-8 경계 보호)
│   │   ├── Detection/                # LanguageCatalog 및 반복 외피 제거 LanguageDetector
│   │   ├── Highlighting/             # SwiftTreeSitter AST 엔진 + 고속 LexicalHighlighter
│   │   ├── Rendering/                # GFM MarkdownHTMLRenderer, ThemePalette 및 PreviewDocumentBuilder
│   │   ├── Settings/                 # App Group 공유 SettingsStore
│   │   └── UI/                       # 공유 WKWebView 컨테이너 PreviewWebContainerView
│   └── Tests/DevLookCoreTests/       # 코어 및 WebKit DOM 렌더링 테스트
├── App/                              # DevLook.app SwiftUI 호스트 앱 + 8개 언어 .xcstrings
└── Extensions/
    ├── CodePreviewExtension/         # 코드, Dotfiles, 외피 확장자 및 .ts 이중 모드 미리보기 확장
    └── MarkdownPreviewExtension/     # GFM Markdown 미리보기 확장 (렌더링 <-> 소스 전환)
```

---

## 🔧 문제 해결

- **설치 후에도 Finder에서 빈 아이콘만 표시될 때:**
  터미널에서 `make reset-ql`(또는 `qlmanage -r`)을 실행한 뒤, **시스템 설정 → 일반 → 로그인 항목 및 확장 프로그램 → 훑어보기**에서 **`DevLook — 코드 및 설정 파일`** 과 **`DevLook — Markdown 미리보기`** 가 모두 켜져 있는지 확인하세요.
- **`.md` 미리보기를 다른 앱(예: Typora / iA Writer)에 맡기고 싶을 때:**
  **시스템 설정 → 일반 → 로그인 항목 및 확장 프로그램 → 훑어보기**에서 **`DevLook — Markdown 미리보기`** 만 끄면 코드 및 설정 파일 미리보기는 그대로 유지됩니다.
- **특정 확장자(예: `.csv` 또는 `.log`)를 macOS 기본 미리보기로 되돌리고 싶을 때:**
  **DevLook → 규칙 → 제외할 확장자**에서 `csv` 또는 `log`를 추가하세요.

---

## 📄 라이선스

[MIT License](./LICENSE)에 따라 배포됩니다.
