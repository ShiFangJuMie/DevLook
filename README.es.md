<div align="center">
  <img src="./App/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="96" height="96" alt="DevLook Icon" />
  <h1>DevLook</h1>
  <p><strong>Vista Rápida (Quick Look) nativa para desarrolladores en macOS 15+</strong></p>
  <p>
    <a href="./README.md">English</a> · <a href="./README.zh-CN.md">简体中文</a> · <a href="./README.zh-TW.md">繁體中文</a> · <a href="./README.ja.md">日本語</a> · <a href="./README.ko.md">한국어</a> · <a href="./README.de.md">Deutsch</a> · <a href="./README.fr.md">Français</a> · <strong>Español</strong>
  </p>
  <p>
    <img src="https://img.shields.io/badge/Platform-macOS%2015.0%2B-000000?logo=apple&logoColor=white" alt="macOS 15.0+" />
    <img src="https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white" alt="Swift 6.0" />
    <img src="https://img.shields.io/badge/Syntax-Tree--sitter-10B981" alt="Tree-sitter" />
    <img src="https://img.shields.io/badge/i18n-8%20Languages-6366F1" alt="8 Languages i18n" />
    <img src="https://img.shields.io/badge/License-MIT-F43F5E" alt="MIT License" />
  </p>
</div>

Pulsa la **barra espaciadora (Space)** en el Finder para previsualizar al instante **código fuente**, **dotfiles** (`.env`, `.zshrc`, `.cursorrules`), **archivos sin extensión** (`Dockerfile`, `Makefile`, `Justfile`), **archivos de configuración con múltiples puntos** (`config.json.example`, `.env.local`, `abc.txt.bak`) y **GitHub Flavored Markdown** — impulsado por las modernas App Extensions de Vista Rápida en macOS (`.appex`), resaltado sintáctico AST con Tree-sitter y un lector en flujo seguro en memoria.

---

## 📸 Capturas de pantalla

<p align="center">
  <img src="./docs/assets/screenshot-code-en.png" width="100%" alt="Vista previa de código y sufijos envolventes en DevLook" />
  <br />
  <sub><strong>Eliminación de sufijos envolventes y resaltado Tree-sitter</strong> — Elimina automáticamente los sufijos externos (<code>.example → config.json</code>) con botones de ajuste de línea / copia y diagnóstico de UTI en macOS</sub>
</p>

<p align="center">
  <img src="./docs/assets/screenshot-markdown-en.png" width="100%" alt="Vista previa dual de Markdown GFM en DevLook" />
  <br />
  <sub><strong>Vista previa dual de GitHub Flavored Markdown</strong> — Listas de tareas, tablas, bloques de código resaltados y cambio instantáneo entre <strong>Vista / Código</strong></sub>
</p>

<table>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/assets/screenshot-appearance-en.png" width="100%" alt="Ajustes de apariencia de DevLook" />
      <br />
      <sub><strong>Apariencia</strong> — 6 temas de color, fuentes monoespaciadas, tipografía y límite seguro de memoria para archivos grandes</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/assets/screenshot-rules-en.png" width="100%" alt="Ajustes de reglas de DevLook" />
      <br />
      <sub><strong>Reglas</strong> — Acceso directo a ambas extensiones, 21 sufijos envolventes, reglas personalizadas y extensiones ignoradas</sub>
    </td>
  </tr>
</table>

---

## ✨ ¿Por qué DevLook?

Desde que macOS Sequoia (15.0) eliminó por completo los antiguos complementos `.qlgenerator`, pulsar **Espacio** sobre archivos cotidianos de desarrollo en el Finder suele mostrar únicamente un icono vacío:

- **Los dotfiles y archivos sin extensión** (`Dockerfile`, `Makefile`, `.env`, `.gitignore`, `.zshrc`) no tienen un UTI de texto reconocido por el sistema.
- **Las plantillas de configuración y copias de seguridad con múltiples puntos** (`config.json.example`, `docker-compose.yml.bak`, `.env.production.local`) pierden su tipo de sintaxis interno porque macOS solo inspecciona el último sufijo.
- **Los archivos TypeScript `.ts` / `.mts`** son clasificados erróneamente por macOS como flujos de vídeo MPEG-2 (`public.mpeg-2-transport-stream`).
- **Los archivos `.log` / `.jsonl` de cientos de megabytes** provocan cierres inesperados en las extensiones tradicionales debido al estricto límite de ~100 MB de memoria de Vista Rápida.

**DevLook** resuelve de forma nativa cada uno de estos casos dentro de la arquitectura App Extension en sandbox de Apple.

---

## 🚀 Características principales

### 1. Dos extensiones independientes de Vista Rápida (`.appex`)
DevLook incluye dos extensiones separadas que pueden activarse o desactivarse de forma independiente en **Ajustes del Sistema → General → Ítems de inicio y extensiones → Vista Rápida**:
- **`DevLook — Código y archivos de configuración` (`Code & Dotfiles`)**: resaltado de sintaxis para más de 150 extensiones de código fuente, configuraciones JSON/YAML/TOML, dotfiles, archivos de compilación sin extensión y archivos con sufijos envolventes.
- **`DevLook — Vista previa de Markdown`**: renderizado limpio de GitHub Flavored Markdown (tablas, listas de tareas, citas y bloques de código resaltados con Tree-sitter) con barra interactiva para alternar al instante entre **Vista / Código**.
  > ¿Ya utilizas Typora, iA Writer u otra extensión de Vista Rápida para Markdown? Simplemente desmarca **`DevLook — Vista previa de Markdown`** en Ajustes del Sistema mientras mantienes activo **`DevLook — Código y archivos de configuración`**.

### 2. Eliminación automática de sufijos envolventes + protección binaria de 8 KB
- Predeclara **21 sufijos envolventes habituales** en `UTImportedTypeDeclarations` (`.example`, `.sample`, `.template`, `.tmpl`, `.tpl`, `.bak`, `.backup`, `.dist`, `.orig`, `.old`, `.local`, `.default`, `.save`, `.disabled`, `.in`, `.dev`, `.development`, `.prod`, `.production`, `.staging`, `.test`).
- Elimina de forma iterativa los sufijos externos para resaltar según el formato interno real:
  - `config.json.example` → **JSON**
  - `Dockerfile.sample` → **Dockerfile**
  - `.env.production.local` → **Dotenv / Config**
  - `notes.txt.bak` → **Texto plano (Plain Text)**
- Protegido por un **inspector de cabecera binaria de 8 KB** (firmas mágicas + proporción de bytes NUL/control) para omitir de forma segura copias binarias como `photo.png.bak` o `archive.zip.old` sin mostrar caracteres corruptos.

### 3. Soporte inteligente de doble modo para `.ts` / `.mts` (TypeScript + vídeo MPEG-TS)
macOS asigna los archivos `.ts` y `.mts` a `public.mpeg-2-transport-stream` y `public.avchd-mpeg-2-transport-stream`. DevLook inspecciona los primeros 8 KB (incluidos los paquetes de sincronización `0x47` de 188 bytes) antes de renderizar:
- **Código fuente TypeScript en UTF-8** → resaltado con Tree-sitter TypeScript.
- **Flujo de vídeo binario MPEG-TS real** → reproducido directamente en línea mediante el reproductor nativo `AVPlayerView` de macOS.

### 4. Motor híbrido Tree-sitter AST + resaltado léxico sin latencia
- **18 gramáticas AST de Tree-sitter**: Swift, Rust, Go, Python, JavaScript (+ JSX), TypeScript, TSX, JSON (`jsonc`, `json5`, `jsonl`, `xcstrings`), YAML, TOML, Markdown, Shell (`bash`, `zsh`), HTML / XML (`plist`, `vue`, `svelte`, `astro`), CSS (`scss`, `less`), C, C++ / Shaders (`metal`, `glsl`, `hlsl`, `cu`), Ruby (`Gemfile`, `Podfile`, `Brewfile`) y Dockerfile (`Containerfile`).
- **Resaltadores léxicos ultrarrápidos**: optimizados para Dotenv / INI / Config (`.env`, `.gitconfig`, `.editorconfig`, `.xcconfig`), Makefiles (`Makefile`, `Justfile`, `CMakeLists.txt`, `meson.build`), SQL / GraphQL / Prisma, Diff / Patch y más de 50 formatos (`Java`, `Kotlin`, `C#`, `Dart`, `Zig`, `Terraform/HCL`, `Nix`, `Protobuf`, `Elixir`, `Lua`, etc.).
- **Protección para archivos minificados**: limita los nodos `<span>` de sintaxis a `25.000` por vista previa para que los archivos `.min.js` o `.js.map` de una sola línea carguen sin bloqueos en WebKit.

### 5. Lector de archivos en flujo seguro en memoria (`SafeFileReader`)
- Lee únicamente el inicio de los archivos grandes en bloques `FileHandle` de 64 KB hasta un umbral configurable (**256 KB / 512 KB predeterminado / 1 MB / 2 MB**), manteniéndose muy por debajo del techo de ~100 MB de Vista Rápida.
- Detecta automáticamente **UTF-8** (con/sin BOM), **UTF-16 LE/BE**, **Windows-1252** e **ISO-8859-1**, recortando limpiamente los límites UTF-8 multibyte para no partir nunca caracteres acentuados, CJK o emojis por la mitad.

### 6. Aplicación anfitriona SwiftUI minimalista e interfaz nativa en 8 idiomas
Diseñada bajo la filosofía de simplicidad y localizada de forma nativa en **8 idiomas globales** (`English`, `简体中文`, `繁體中文`, `日本語`, `한국어`, `Deutsch`, `Français`, `Español`) mediante Xcode String Catalogs (`.xcstrings`):
- **Apariencia (Appearance)**: 6 temas de color (`Sistema (Auto)`, `GitHub Light`, `GitHub Dark`, `Nord`, `Dracula`, `Solarized Light`), 4 fuentes monoespaciadas (`SF Mono`, `Menlo`, `JetBrains Mono`, `Fira Code`), tamaño de fuente (`11–20 pt`), números de línea, ajuste automático de línea, ancho de tabulación (`2 / 4 / 8`), vista predeterminada de Markdown y límite de lectura.
- **Reglas (Rules)**: acceso rápido a los ajustes de extensiones de Vista Rápida y copia de `qlmanage -r`, interruptores y adición de sufijos envolventes, reglas personalizadas de nombres/extensiones (ej. `.myconf → YAML`, `Jenkinsfile → Code`) y extensiones ignoradas (volver a la vista previa nativa de macOS, ej. `.csv`).
- **Vista previa (Preview)**: ejemplos integrados y arrastrar y soltar desde el Finder para inspeccionar en vivo el resaltado, la cadena de sufijos eliminados, el UTI detectado por macOS, el tamaño y la codificación.

---

## 📦 Resumen de formatos compatibles

| Categoría | Formatos y nombres de archivo representativos | Motor |
| :--- | :--- | :--- |
| **Web y Frontend** | `.js`, `.mjs`, `.cjs`, `.jsx`, `.ts`, `.mts`, `.cts`, `.tsx`, `.html`, `.css`, `.scss`, `.less`, `.vue`, `.svelte`, `.astro` | Tree-sitter |
| **Sistemas y Nativo** | `.swift`, `Package.swift`, `.rs`, `.go`, `go.mod`, `.c`, `.h`, `.cpp`, `.hpp`, `.m`, `.mm`, `.metal`, `.glsl`, `.hlsl`, `.zig` | Tree-sitter / Léxico |
| **Backend y Scripting** | `.py`, `.pyi`, `BUILD.bazel`, `.rb`, `Gemfile`, `Podfile`, `Brewfile`, `.sh`, `.bash`, `.zsh`, `.fish`, `.java`, `.kt`, `.cs`, `.dart`, `.php`, `.lua`, `.ex` | Tree-sitter / Léxico |
| **Datos y Configuración** | `.json`, `.jsonc`, `.json5`, `.jsonl`, `.xcstrings`, `.yaml`, `.yml`, `.toml`, `Cargo.toml`, `pyproject.toml`, `.plist`, `.xml` | Tree-sitter |
| **Dotfiles y Reglas IA** | `.env`, `.gitignore`, `.gitconfig`, `.editorconfig`, `.npmrc`, `.zshrc`, `.bashrc`, `.vimrc`, `.clang-format`, `.cursorrules`, `.windsurfrules`, `CLAUDE.md`, `AGENTS.md` | Tree-sitter / Léxico |
| **Build, Infra y Esquemas** | `Dockerfile`, `Containerfile`, `Makefile`, `Justfile`, `CMakeLists.txt`, `.tf`, `.tfvars`, `.hcl`, `.nix`, `.proto`, `.sql`, `.graphql`, `.prisma`, `.diff`, `.patch` | Tree-sitter / Léxico |
| **Markdown y Docs** | `.md`, `.markdown`, `.mdx`, `.rmd`, `.qmd`, `README.md`, `CHANGELOG.md` | `swift-markdown` + Tree-sitter |
| **Sufijos envolventes** | `*.example`, `*.sample`, `*.template`, `*.tmpl`, `*.tpl`, `*.bak`, `*.backup`, `*.dist`, `*.orig`, `*.old`, `*.local`, `*.default`, `*.dev`, `*.prod`, `*.staging`, `*.test` | Extractor iterativo + sniffer 8 KB |

---

## 🛠️ Compilación, pruebas e instalación

### Requisitos
- **macOS 15.0 (Sequoia)** o posterior en **Apple Silicon (`arm64`)**
- **Xcode 16.0+** con cadena de herramientas Swift 6.0

### Inicio rápido (desde el código fuente)

```bash
# Clonar el repositorio
git clone https://github.com/ShiFangJuMie/DevLook.git
cd DevLook

# Ejecutar pruebas unitarias de DevLookCore y renderizado WebKit
make test

# Compilar DevLook.app en Release, instalar en /Applications/DevLook.app,
# registrar en LaunchServices / PlugInKit y recargar Vista Rápida
make build
```

> **Nota:** Abre **`/Applications/DevLook.app`** una vez tras la instalación si macOS aún no ha activado las extensiones, o comprueba **Ajustes del Sistema → General → Ítems de inicio y extensiones → Vista Rápida**.

### Comandos útiles del `Makefile`

| Comando | Descripción |
| :--- | :--- |
| `make build` | Compilación incremental Release `arm64`, despliegue atómico en `/Applications/DevLook.app` y activación de extensiones |
| `make build-only` | Compila `DevLook.app` en `./dist/DevLook.app` sin modificar `/Applications` |
| `make test` | Ejecuta las pruebas unitarias de `DevLookCore` (usa `DerivedData` externo y caché global de SwiftPM) |
| `make generate` | Regenera las tablas UTI de `Info.plist` y `DevLook.xcodeproj` desde `Config/formats.json` |
| `make reset-ql` | Reinicia las extensiones de Vista Rápida, las reactiva con `pluginkit` y limpia la caché con `qlmanage -r` |
| `make clean` | Elimina artefactos locales de compilación (`dist/`, `build/`, `.build/`) |
| `make clean-derived` | Libera las cachés externas en `~/Library/Developer/Xcode/DerivedData/DevLook-*` |

---

## 🏗️ Arquitectura del proyecto

```text
DevLook/
├── Config/
│   └── formats.json                  # Fuente única de verdad para sufijos envolventes y declaraciones UTI
├── docs/assets/                      # Capturas de pantalla Retina de la interfaz
├── scripts/
│   ├── build.sh                      # Compila en Release, instala en /Applications y activa PlugInKit
│   ├── generate_project.py           # Genera tablas UTI en Info.plist y DevLook.xcodeproj desde formats.json
│   └── generate_icon.swift           # Genera los iconos PNG de macOS AppIcon.appiconset
├── Packages/DevLookCore/             # Framework dinámico compartido en Swift 6
│   ├── Sources/DevLookCore/
│   │   ├── FileReading/              # SafeFileReader (flujo de 64 KB, sniffer binario de 8 KB, ajuste UTF-8)
│   │   ├── Detection/                # LanguageCatalog y LanguageDetector con extracción iterativa
│   │   ├── Highlighting/             # Motor AST SwiftTreeSitter + LexicalHighlighter rápido
│   │   ├── Rendering/                # MarkdownHTMLRenderer GFM, ThemePalette y PreviewDocumentBuilder
│   │   ├── Settings/                 # SettingsStore compartido mediante App Group
│   │   └── UI/                       # Contenedor WKWebView compartido PreviewWebContainerView
│   └── Tests/DevLookCoreTests/       # Pruebas unitarias del núcleo y renderizado DOM WebKit
├── App/                              # Aplicación anfitriona SwiftUI DevLook.app + .xcstrings en 8 idiomas
└── Extensions/
    ├── CodePreviewExtension/         # QLPreviewingController para código, dotfiles, sufijos y modo dual .ts
    └── MarkdownPreviewExtension/     # QLPreviewingController para Markdown GFM (Vista <-> Código)
```

---

## 🔧 Solución de problemas

- **El Finder sigue mostrando un icono vacío tras la instalación:**
  Ejecuta `make reset-ql` (o `qlmanage -r` en Terminal) y verifica que tanto **`DevLook — Código y archivos de configuración`** como **`DevLook — Vista previa de Markdown`** estén activados en **Ajustes del Sistema → General → Ítems de inicio y extensiones → Vista Rápida**.
- **Ceder la vista previa de `.md` a otra aplicación (ej. Typora / iA Writer):**
  Abre **Ajustes del Sistema → General → Ítems de inicio y extensiones → Vista Rápida** y desactiva únicamente **`DevLook — Vista previa de Markdown`**. Las vistas previas de código y dotfiles seguirán funcionando sin cambios.
- **Omitir una extensión concreta (ej. `.csv` o `.log`) para usar la vista previa nativa de macOS:**
  Abre **DevLook → Reglas → Extensiones ignoradas** y añade `csv` o `log`.

---

## 📄 Licencia

Publicado bajo la [Licencia MIT](./LICENSE).
