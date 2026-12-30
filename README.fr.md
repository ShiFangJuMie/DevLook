<div align="center">
  <img src="./App/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="96" height="96" alt="DevLook Icon" />
  <h1>DevLook</h1>
  <p><strong>Aperçu Coup d’œil (Quick Look) natif pour les développeurs sur macOS 15+</strong></p>
  <p>
    <a href="./README.md">English</a> · <a href="./README.zh-CN.md">简体中文</a> · <a href="./README.zh-TW.md">繁體中文</a> · <a href="./README.ja.md">日本語</a> · <a href="./README.ko.md">한국어</a> · <a href="./README.de.md">Deutsch</a> · <strong>Français</strong> · <a href="./README.es.md">Español</a>
  </p>
  <p>
    <img src="https://img.shields.io/badge/Platform-macOS%2015.0%2B-000000?logo=apple&logoColor=white" alt="macOS 15.0+" />
    <img src="https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white" alt="Swift 6.0" />
    <img src="https://img.shields.io/badge/Syntax-Tree--sitter-10B981" alt="Tree-sitter" />
    <img src="https://img.shields.io/badge/i18n-8%20Languages-6366F1" alt="8 Languages i18n" />
    <img src="https://img.shields.io/badge/License-MIT-F43F5E" alt="MIT License" />
  </p>
</div>

Appuyez sur la **barre d’espace (Space)** dans le Finder pour prévisualiser instantanément du **code source**, des **dotfiles** (`.env`, `.zshrc`, `.cursorrules`), des **fichiers sans extension** (`Dockerfile`, `Makefile`, `Justfile`), des **fichiers à suffixes multiples** (`config.json.example`, `.env.local`, `abc.txt.bak`) et du **Markdown GitHub (GFM)** — propulsé par les extensions modernes Coup d’œil de macOS (`.appex`), la coloration syntaxique AST Tree-sitter et un lecteur en flux continu économe en mémoire.

---

## 📸 Captures d’écran

<p align="center">
  <img src="./docs/assets/screenshot-code-en.png" width="100%" alt="Aperçu du code et des suffixes enveloppants dans DevLook" />
  <br />
  <sub><strong>Suppression des suffixes enveloppants &amp; coloration Tree-sitter</strong> — Retire automatiquement les suffixes externes (<code>.example → config.json</code>) avec retour à la ligne / copie et diagnostic UTI macOS</sub>
</p>

<p align="center">
  <img src="./docs/assets/screenshot-markdown-en.png" width="100%" alt="Aperçu Markdown GFM double mode dans DevLook" />
  <br />
  <sub><strong>Aperçu Markdown GFM double mode</strong> — Listes de tâches, tableaux, blocs de code colorés et bascule instantanée <strong>Rendu / Source</strong></sub>
</p>

<table>
  <tr>
    <td width="50%" align="center">
      <img src="./docs/assets/screenshot-appearance-en.png" width="100%" alt="Réglages d’apparence DevLook" />
      <br />
      <sub><strong>Apparence</strong> — 6 thèmes de couleur, polices à chasse fixe, typographie et limite mémoire des gros fichiers</sub>
    </td>
    <td width="50%" align="center">
      <img src="./docs/assets/screenshot-rules-en.png" width="100%" alt="Réglages des règles DevLook" />
      <br />
      <sub><strong>Règles</strong> — Accès rapide aux deux extensions, 21 suffixes enveloppants, règles personnalisées et extensions ignorées</sub>
    </td>
  </tr>
</table>

---

## ✨ Pourquoi DevLook ?

Depuis que macOS Sequoia (15.0) a définitivement supprimé les anciens modules `.qlgenerator`, appuyer sur **Espace** sur des fichiers de développement courants dans le Finder n’affiche souvent qu’une icône vide :

- **Les dotfiles et fichiers sans extension** (`Dockerfile`, `Makefile`, `.env`, `.gitignore`, `.zshrc`) n’ont aucun UTI texte reconnu par le système.
- **Les modèles de configuration et sauvegardes à points multiples** (`config.json.example`, `docker-compose.yml.bak`, `.env.production.local`) perdent leur syntaxe réelle car macOS n’examine que le dernier suffixe.
- **Les fichiers TypeScript `.ts` / `.mts`** sont classés à tort par macOS comme des flux vidéo MPEG-2 (`public.mpeg-2-transport-stream`).
- **Les fichiers `.log` / `.jsonl` de plusieurs centaines de mégaoctets** font planter les extensions classiques à cause du plafond mémoire strict (~100 Mo) de Coup d’œil.

**DevLook** résout nativement chacun de ces cas au sein de l’architecture App Extension sandboxée d’Apple.

---

## 🚀 Fonctionnalités clés

### 1. Deux extensions Coup d’œil indépendantes (`.appex`)
DevLook embarque deux extensions distinctes activables séparément dans **Réglages Système → Général → Ouverture et extensions → Coup d’œil** :
- **`DevLook — Code et fichiers de configuration` (`Code & Dotfiles`)** : coloration syntaxique pour plus de 150 extensions de code, fichiers JSON/YAML/TOML, dotfiles, fichiers de build sans extension et fichiers à suffixes multiples.
- **`DevLook — Aperçu Markdown`** : rendu GitHub Flavored Markdown soigné (tableaux, listes de tâches, citations et blocs de code colorés par Tree-sitter) avec une barre de bascule **Rendu / Source** directement dans la fenêtre d’aperçu.
  > Vous utilisez déjà Typora, iA Writer ou une autre extension Markdown ? Décochez simplement **`DevLook — Aperçu Markdown`** dans les Réglages Système tout en gardant **`DevLook — Code et fichiers de configuration`** actif.

### 2. Suppression des suffixes enveloppants + garde binaire 8 Ko
- Pré-déclare **21 suffixes enveloppants courants** dans `UTImportedTypeDeclarations` (`.example`, `.sample`, `.template`, `.tmpl`, `.tpl`, `.bak`, `.backup`, `.dist`, `.orig`, `.old`, `.local`, `.default`, `.save`, `.disabled`, `.in`, `.dev`, `.development`, `.prod`, `.production`, `.staging`, `.test`).
- Retire de manière itérative les suffixes externes pour colorer selon le véritable format interne :
  - `config.json.example` → **JSON**
  - `Dockerfile.sample` → **Dockerfile**
  - `.env.production.local` → **Dotenv / Config**
  - `notes.txt.bak` → **Texte brut (Plain Text)**
- Protégé par un **détecteur d’en-tête binaire sur 8 Ko** (signatures magiques + taux d’octets NUL/contrôle) afin d’ignorer proprement les sauvegardes binaires telles que `photo.png.bak` ou `archive.zip.old`.

### 3. Prise en charge intelligente double mode `.ts` / `.mts` (TypeScript + vidéo MPEG-TS)
macOS associe `.ts` et `.mts` à `public.mpeg-2-transport-stream` et `public.avchd-mpeg-2-transport-stream`. DevLook inspecte les 8 premiers Ko (y compris les paquets de synchronisation `0x47` de 188 octets) avant le rendu :
- **Code source TypeScript UTF-8** → coloré avec Tree-sitter TypeScript.
- **Flux vidéo binaire MPEG-TS réel** → lu directement en ligne via le lecteur natif `AVPlayerView` de macOS.

### 4. Moteur hybride Tree-sitter AST + coloration lexicale instantanée
- **18 grammaires AST Tree-sitter** : Swift, Rust, Go, Python, JavaScript (+ JSX), TypeScript, TSX, JSON (`jsonc`, `json5`, `jsonl`, `xcstrings`), YAML, TOML, Markdown, Shell (`bash`, `zsh`), HTML / XML (`plist`, `vue`, `svelte`, `astro`), CSS (`scss`, `less`), C, C++ / Shaders (`metal`, `glsl`, `hlsl`, `cu`), Ruby (`Gemfile`, `Podfile`, `Brewfile`) et Dockerfile (`Containerfile`).
- **Colorateurs lexicaux ultra-rapides** : conçus pour Dotenv / INI / Config (`.env`, `.gitconfig`, `.editorconfig`, `.xcconfig`), Makefiles (`Makefile`, `Justfile`, `CMakeLists.txt`, `meson.build`), SQL / GraphQL / Prisma, Diff / Patch et plus de 50 langages (`Java`, `Kotlin`, `C#`, `Dart`, `Zig`, `Terraform/HCL`, `Nix`, `Protobuf`, `Elixir`, `Lua`, etc.).
- **Protection contre les fichiers minifiés** : plafonne la sortie syntaxique à `25 000` balises `<span>` par aperçu pour afficher instantanément les `.min.js` ou `.js.map` sur une seule ligne.

### 5. Lecteur de fichiers en flux continu (`SafeFileReader`)
- Lit uniquement le début des gros fichiers par blocs `FileHandle` de 64 Ko jusqu’à un seuil configurable (**256 Ko / 512 Ko par défaut / 1 Mo / 2 Mo**), restant largement sous la limite mémoire (~100 Mo) de Coup d’œil.
- Détecte automatiquement **UTF-8** (avec ou sans BOM), **UTF-16 LE/BE**, **Windows-1252** et **ISO-8859-1**, avec ajustement propre des séquences UTF-8 multi-octets pour ne jamais tronquer un caractère accentué, CJK ou emoji au milieu.

### 6. Application hôte SwiftUI épurée & interface native en 8 langues
Conçue avec sobriété et localisée nativement en **8 langues** (`English`, `简体中文`, `繁體中文`, `日本語`, `한국어`, `Deutsch`, `Français`, `Español`) via Xcode String Catalogs (`.xcstrings`) :
- **Apparence (Appearance)** : 6 thèmes (`Système (Auto)`, `GitHub Light`, `GitHub Dark`, `Nord`, `Dracula`, `Solarized Light`), 4 polices à chasse fixe (`SF Mono`, `Menlo`, `JetBrains Mono`, `Fira Code`), taille (`11–20 pt`), numéros de ligne, retour à la ligne, largeur de tabulation (`2 / 4 / 8`), affichage Markdown par défaut et limite de troncature.
- **Règles (Rules)** : raccourci vers les réglages Coup d’œil de macOS et copie de `qlmanage -r`, activation/ajout de suffixes enveloppants, règles personnalisées de noms/extensions (ex. `.myconf → YAML`, `Jenkinsfile → Code`) et extensions ignorées (retour à l’aperçu natif macOS, ex. `.csv`).
- **Aperçu (Preview)** : exemples intégrés et glisser-déposer depuis le Finder pour vérifier en direct la coloration, les suffixes retirés, l’UTI macOS détecté, la taille et l’encodage.

---

## 📦 Aperçu des formats pris en charge

| Catégorie | Formats et noms de fichiers représentatifs | Moteur |
| :--- | :--- | :--- |
| **Web & Frontend** | `.js`, `.mjs`, `.cjs`, `.jsx`, `.ts`, `.mts`, `.cts`, `.tsx`, `.html`, `.css`, `.scss`, `.less`, `.vue`, `.svelte`, `.astro` | Tree-sitter |
| **Système & Natif** | `.swift`, `Package.swift`, `.rs`, `.go`, `go.mod`, `.c`, `.h`, `.cpp`, `.hpp`, `.m`, `.mm`, `.metal`, `.glsl`, `.hlsl`, `.zig` | Tree-sitter / Lexical |
| **Backend & Scripts** | `.py`, `.pyi`, `BUILD.bazel`, `.rb`, `Gemfile`, `Podfile`, `Brewfile`, `.sh`, `.bash`, `.zsh`, `.fish`, `.java`, `.kt`, `.cs`, `.dart`, `.php`, `.lua`, `.ex` | Tree-sitter / Lexical |
| **Données & Config** | `.json`, `.jsonc`, `.json5`, `.jsonl`, `.xcstrings`, `.yaml`, `.yml`, `.toml`, `Cargo.toml`, `pyproject.toml`, `.plist`, `.xml` | Tree-sitter |
| **Dotfiles & Règles IA** | `.env`, `.gitignore`, `.gitconfig`, `.editorconfig`, `.npmrc`, `.zshrc`, `.bashrc`, `.vimrc`, `.clang-format`, `.cursorrules`, `.windsurfrules`, `CLAUDE.md`, `AGENTS.md` | Tree-sitter / Lexical |
| **Build, Infra & Schémas** | `Dockerfile`, `Containerfile`, `Makefile`, `Justfile`, `CMakeLists.txt`, `.tf`, `.tfvars`, `.hcl`, `.nix`, `.proto`, `.sql`, `.graphql`, `.prisma`, `.diff`, `.patch` | Tree-sitter / Lexical |
| **Markdown & Docs** | `.md`, `.markdown`, `.mdx`, `.rmd`, `.qmd`, `README.md`, `CHANGELOG.md` | `swift-markdown` + Tree-sitter |
| **Suffixes enveloppants** | `*.example`, `*.sample`, `*.template`, `*.tmpl`, `*.tpl`, `*.bak`, `*.backup`, `*.dist`, `*.orig`, `*.old`, `*.local`, `*.default`, `*.dev`, `*.prod`, `*.staging`, `*.test` | Décodeur itératif + sniffer 8 Ko |

---

## 🛠️ Compilation, tests et installation

### Prérequis
- **macOS 15.0 (Sequoia)** ou ultérieur sur **Apple Silicon (`arm64`)**
- **Xcode 16.0+** avec la chaîne d’outils Swift 6.0

### Démarrage rapide (depuis les sources)

```bash
# Cloner le dépôt
git clone https://github.com/ShiFangJuMie/DevLook.git
cd DevLook

# Exécuter les tests unitaires DevLookCore et le rendu WebKit
make test

# Compiler DevLook.app en Release, l’installer dans /Applications/DevLook.app,
# l’enregistrer auprès de LaunchServices / PlugInKit et recharger Coup d’œil
make build
```

> **Remarque :** Lancez **`/Applications/DevLook.app`** une première fois après l’installation si macOS n’a pas encore activé les extensions, ou vérifiez **Réglages Système → Général → Ouverture et extensions → Coup d’œil**.

### Commandes `Makefile` utiles

| Commande | Description |
| :--- | :--- |
| `make build` | Compilation Release `arm64` incrémentale, déploiement atomique dans `/Applications/DevLook.app` et activation des extensions |
| `make build-only` | Compile `DevLook.app` dans `./dist/DevLook.app` sans toucher à `/Applications` |
| `make test` | Exécute les tests unitaires Swift Package `DevLookCore` (`DerivedData` externe et cache SwiftPM global) |
| `make generate` | Régénère les tables UTI `Info.plist` et `DevLook.xcodeproj` à partir de `Config/formats.json` |
| `make reset-ql` | Redémarre les extensions Coup d’œil, les réactive via `pluginkit` et vide le cache avec `qlmanage -r` |
| `make clean` | Supprime les artefacts de compilation locaux (`dist/`, `build/`, `.build/`) |
| `make clean-derived` | Libère les caches externes `~/Library/Developer/Xcode/DerivedData/DevLook-*` |

---

## 🏗️ Architecture du projet

```text
DevLook/
├── Config/
│   └── formats.json                  # Source unique des suffixes enveloppants et déclarations UTI
├── docs/assets/                      # Captures d’écran Retina de l’interface
├── scripts/
│   ├── build.sh                      # Compile en Release, installe dans /Applications et active PlugInKit
│   ├── generate_project.py           # Génère les Info.plist et DevLook.xcodeproj depuis formats.json
│   └── generate_icon.swift           # Génère les icônes PNG macOS AppIcon.appiconset
├── Packages/DevLookCore/             # Framework dynamique Swift 6 partagé
│   ├── Sources/DevLookCore/
│   │   ├── FileReading/              # SafeFileReader (flux 64 Ko, sniffer binaire 8 Ko, protection UTF-8)
│   │   ├── Detection/                # LanguageCatalog et LanguageDetector à retrait itératif
│   │   ├── Highlighting/             # Moteur AST SwiftTreeSitter + LexicalHighlighter rapide
│   │   ├── Rendering/                # MarkdownHTMLRenderer GFM, ThemePalette et PreviewDocumentBuilder
│   │   ├── Settings/                 # SettingsStore partagé via App Group
│   │   └── UI/                       # Conteneur WKWebView partagé PreviewWebContainerView
│   └── Tests/DevLookCoreTests/       # Tests unitaires cœur et rendu DOM WebKit
├── App/                              # Application hôte SwiftUI DevLook.app + .xcstrings 8 langues
└── Extensions/
    ├── CodePreviewExtension/         # QLPreviewingController pour code, dotfiles, suffixes et double mode .ts
    └── MarkdownPreviewExtension/     # QLPreviewingController pour Markdown GFM (Rendu <-> Source)
```

---

## 🔧 Dépannage

- **Le Finder affiche toujours une icône vide après l’installation :**
  Exécutez `make reset-ql` (ou `qlmanage -r` dans le Terminal), puis vérifiez que **`DevLook — Code et fichiers de configuration`** et **`DevLook — Aperçu Markdown`** sont activés dans **Réglages Système → Général → Ouverture et extensions → Coup d’œil**.
- **Confier l’aperçu des fichiers `.md` à une autre application (ex. Typora / iA Writer) :**
  Ouvrez **Réglages Système → Général → Ouverture et extensions → Coup d’œil** et désactivez uniquement **`DevLook — Aperçu Markdown`**. Vos aperçus de code et de dotfiles continueront de fonctionner normalement.
- **Renvoyer une extension précise (ex. `.csv` ou `.log`) vers l’aperçu natif de macOS :**
  Ouvrez **DevLook → Règles → Extensions ignorées** et ajoutez `csv` ou `log`.

---

## 📄 Licence

Distribué sous [licence MIT](./LICENSE).
