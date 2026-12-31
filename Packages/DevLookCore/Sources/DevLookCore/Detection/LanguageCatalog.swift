import Foundation

public enum LexicalFamily: String, Codable, Equatable, Sendable {
    case dotenv
    case makefile
    case sql
    case diff
    case sshKey
    case cfamily
}

public enum SyntaxEngineKind: Equatable, Sendable {
    case treeSitter(grammarID: String)
    case lexical(family: LexicalFamily)
    case plainText
}

public struct LanguageDefinition: Equatable, Identifiable, Sendable {
    public let id: String
    public let displayName: String
    public let engine: SyntaxEngineKind
    public let extensions: [String]
    public let exactFilenames: [String]

    public init(
        id: String,
        displayName: String,
        engine: SyntaxEngineKind,
        extensions: [String] = [],
        exactFilenames: [String] = []
    ) {
        self.id = id
        self.displayName = displayName
        self.engine = engine
        self.extensions = extensions.map { $0.lowercased() }
        self.exactFilenames = exactFilenames.map { $0.lowercased() }
    }

    public var isMarkdown: Bool {
        id == "markdown"
    }
}

public enum LanguageCatalog {
    public static let plainText = LanguageDefinition(
        id: "plaintext",
        displayName: "Plain Text",
        engine: .plainText,
        extensions: [
            "txt", "text", "log", "out", "err",
            "gitignore", "gitignore_global", "gitattributes", "gitmessage", "gitblame-ignore-revs",
            "dockerignore", "containerignore", "helmignore", "gcloudignore", "vercelignore",
            "vscodeignore", "cfignore", "npmignore", "eslintignore", "prettierignore",
            "stylelintignore", "slugignore", "cursorignore", "claudeignore", "aiderignore",
            "browserslistrc", "mailmap", "nvmrc", "python-version", "ruby-version",
            "ruby-gemset", "node-version", "go-version", "tool-versions",
            "adoc", "asciidoc", "rst", "org", "tex", "latex", "bib",
        ],
        exactFilenames: [
            "license", "licence", "notice", "authors", "contributors",
            "copying", "changelog", "codeowners", "readme", "version",
            ".gitignore", ".gitignore_global", ".gitattributes", ".gitmessage", ".gitblame-ignore-revs",
            ".dockerignore", ".containerignore", ".helmignore", ".gcloudignore", ".vercelignore",
            ".vscodeignore", ".cfignore", ".npmignore", ".eslintignore", ".prettierignore",
            ".stylelintignore", ".slugignore", ".cursorignore", ".claudeignore", ".aiderignore",
            ".cursorrules", ".windsurfrules",
            ".browserslistrc", ".mailmap", ".nvmrc", ".python-version", ".ruby-version",
            ".ruby-gemset", ".node-version", ".go-version", ".tool-versions",
        ]
    )

    public static let allLanguages: [LanguageDefinition] = [
        LanguageDefinition(
            id: "json",
            displayName: "JSON",
            engine: .treeSitter(grammarID: "json"),
            extensions: [
                "json", "jsonc", "json5", "jsonl", "ndjson", "geojson", "har",
                "code-workspace", "tfstate", "webmanifest", "map", "tsbuildinfo",
                "lottie", "gltf",
                "babelrc", "prettierrc", "eslintrc", "stylelintrc", "swcrc",
                "commitlintrc", "lintstagedrc", "huskyrc", "markdownlintrc",
                "releaserc", "nycrc", "firebaserc", "watchmanconfig",
                "xcstrings", "podspec",
            ],
            exactFilenames: [
                ".babelrc", ".prettierrc", ".eslintrc", ".stylelintrc", ".swcrc",
                ".commitlintrc", ".lintstagedrc", ".huskyrc", ".markdownlintrc",
                ".releaserc", ".nycrc", ".firebaserc", ".watchmanconfig",
                "devcontainer.json", "tsconfig.json", "jsconfig.json", "package.json",
                "composer.json",
            ]
        ),
        LanguageDefinition(
            id: "ipynb",
            displayName: "Jupyter Notebook",
            engine: .treeSitter(grammarID: "json"),
            extensions: ["ipynb"]
        ),
        LanguageDefinition(
            id: "yaml",
            displayName: "YAML",
            engine: .treeSitter(grammarID: "yaml"),
            extensions: ["yml", "yaml", "raml", "neon", "clang-format", "clang-tidy", "clangd", "swiftlint", "yamllint"],
            exactFilenames: [
                ".clang-format", ".clang-tidy", ".clangd", ".yamllint", ".swiftlint.yml",
                ".prettierrc.yml", ".eslintrc.yml", "docker-compose.yml", "docker-compose.yaml",
                "compose.yml", "compose.yaml",
            ]
        ),
        LanguageDefinition(
            id: "toml",
            displayName: "TOML",
            engine: .treeSitter(grammarID: "toml"),
            extensions: ["toml", "cargo"],
            exactFilenames: [
                "cargo.toml", "cargo.lock", "pyproject.toml", "poetry.lock",
                "uv.lock", "pipfile", ".cargo/config",
            ]
        ),
        LanguageDefinition(
            id: "dockerfile",
            displayName: "Dockerfile",
            engine: .treeSitter(grammarID: "dockerfile"),
            extensions: ["dockerfile", "containerfile"],
            exactFilenames: ["dockerfile", "containerfile"]
        ),
        LanguageDefinition(
            id: "markdown",
            displayName: "Markdown",
            engine: .treeSitter(grammarID: "markdown"),
            extensions: [
                "md", "markdown", "mdown", "mkd", "mkdn", "mdwn", "mdx",
                "mmd", "mdtxt", "mdtext", "rmd", "rmarkdown", "qmd", "mdc",
                "cursorrules", "windsurfrules",
            ],
            exactFilenames: [
                "readme.md", "changelog.md", "contributing.md",
                ".cursorrules", ".windsurfrules", "claude.md", "agents.md", "skill.md",
            ]
        ),
        LanguageDefinition(
            id: "swift",
            displayName: "Swift",
            engine: .treeSitter(grammarID: "swift"),
            extensions: ["swift"],
            exactFilenames: ["package.swift"]
        ),
        LanguageDefinition(
            id: "rust",
            displayName: "Rust",
            engine: .treeSitter(grammarID: "rust"),
            extensions: ["rs"]
        ),
        LanguageDefinition(
            id: "go",
            displayName: "Go",
            engine: .treeSitter(grammarID: "go"),
            extensions: ["go", "mod", "sum", "work"],
            exactFilenames: ["go.mod", "go.sum", "go.work"]
        ),
        LanguageDefinition(
            id: "python",
            displayName: "Python",
            engine: .treeSitter(grammarID: "python"),
            extensions: ["py", "pyi", "pyw", "pyx", "pxd", "bzl", "bazel"],
            exactFilenames: ["sconstruct", "sconscript", "build", "build.bazel", "workspace", "workspace.bazel", "buck", "snakefile"]
        ),
        LanguageDefinition(
            id: "javascript",
            displayName: "JavaScript",
            engine: .treeSitter(grammarID: "javascript"),
            extensions: ["js", "mjs", "cjs", "jsx", "jsm"]
        ),
        LanguageDefinition(
            id: "typescript",
            displayName: "TypeScript",
            engine: .treeSitter(grammarID: "typescript"),
            extensions: ["ts", "mts", "cts"]
        ),
        LanguageDefinition(
            id: "tsx",
            displayName: "TSX",
            engine: .treeSitter(grammarID: "tsx"),
            extensions: ["tsx"]
        ),
        LanguageDefinition(
            id: "bash",
            displayName: "Shell",
            engine: .treeSitter(grammarID: "bash"),
            extensions: [
                "sh", "bash", "zsh", "fish", "ksh", "nu", "elv",
                "zshrc", "zshenv", "zprofile", "zsh-theme",
                "bashrc", "bash_profile", "bash_login", "bash_logout", "bash_aliases", "profile",
            ],
            exactFilenames: [
                ".zshrc", ".zshenv", ".zprofile", ".bashrc", ".bash_profile",
                ".bash_login", ".bash_logout", ".bash_aliases", ".profile",
                "pkgbuild", "procfile",
            ]
        ),
        LanguageDefinition(
            id: "html",
            displayName: "HTML / XML",
            engine: .treeSitter(grammarID: "html"),
            extensions: [
                "html", "htm", "xhtml", "xml", "plist", "entitlements",
                "xcscheme", "stringsdict", "csproj", "vue", "svelte", "astro",
                "xsd", "xsl", "xslt", "wsdl", "dtd", "kml", "gpx", "opml", "xaml", "resx", "iml",
                "jsp", "cshtml", "razor", "aspx", "erb", "ejs", "hbs", "mustache", "twig", "liquid", "jinja", "j2",
            ],
            exactFilenames: ["pom.xml", "web.config", "app.config"]
        ),
        LanguageDefinition(
            id: "css",
            displayName: "CSS",
            engine: .treeSitter(grammarID: "css"),
            extensions: ["css", "scss", "sass", "less", "styl", "pcss"]
        ),
        LanguageDefinition(
            id: "c",
            displayName: "C",
            engine: .treeSitter(grammarID: "c"),
            extensions: ["c", "h"]
        ),
        LanguageDefinition(
            id: "cpp",
            displayName: "C++ / Shader",
            engine: .treeSitter(grammarID: "cpp"),
            extensions: [
                "cc", "cpp", "cxx", "hpp", "hh", "hxx", "ino", "m", "mm", "metal", "cu",
                "glsl", "vert", "frag", "geom", "comp", "hlsl", "shader", "cginc",
            ]
        ),
        LanguageDefinition(
            id: "ruby",
            displayName: "Ruby",
            engine: .treeSitter(grammarID: "ruby"),
            extensions: ["rb", "rake", "gemspec", "ru", "thor", "jbuilder", "irbrc", "pryrc", "gemrc"],
            exactFilenames: [
                "gemfile", "podfile", "rakefile", "brewfile", "fastfile",
                "appfile", "matchfile", "deliverfile", "scanfile", "snapfile",
                "vagrantfile", "berksfile", "guardfile", "capfile", "thorfile", "cheffile",
                ".irbrc", ".pryrc", ".gemrc",
            ]
        ),
        LanguageDefinition(
            id: "dotenv",
            displayName: "Dotenv / Config",
            engine: .lexical(family: .dotenv),
            extensions: [
                "env", "ini", "inf", "cfg", "conf", "config", "ovpn", "properties", "prop", "prefs",
                "gitconfig", "gitmodules", "editorconfig", "npmrc", "yarnrc",
                "curlrc", "wgetrc", "netrc", "screenrc", "shellcheckrc",
                "flake8", "pep8", "pylintrc", "coveragerc", "bandit", "flowconfig",
                "xcconfig", "swiftformat", "htaccess", "htpasswd", "strings",
            ],
            exactFilenames: [
                ".env", ".gitconfig", ".gitmodules", ".editorconfig",
                ".npmrc", ".yarnrc", ".curlrc", ".wgetrc", ".netrc", ".screenrc",
                ".shellcheckrc", ".flake8", ".pep8", ".pylintrc", ".coveragerc", ".bandit", ".flowconfig",
                ".swiftformat", ".htaccess", ".htpasswd",
            ]
        ),
        LanguageDefinition(
            id: "sshkey",
            displayName: "SSH / Public Key",
            engine: .lexical(family: .sshKey),
            extensions: ["pub", "asc", "csr"],
            exactFilenames: ["authorized_keys", "authorized_keys2", "known_hosts"]
        ),
        LanguageDefinition(
            id: "makefile",
            displayName: "Makefile",
            engine: .lexical(family: .makefile),
            extensions: ["mk", "mak", "cmake", "meson", "just"],
            exactFilenames: ["makefile", "gnumakefile", "bsdmakefile", "justfile", "cmakelists.txt", "meson.build"]
        ),
        LanguageDefinition(
            id: "sql",
            displayName: "SQL / Schema",
            engine: .lexical(family: .sql),
            extensions: ["sql", "tsql", "prisma", "graphql", "gql"]
        ),
        LanguageDefinition(
            id: "diff",
            displayName: "Diff / Patch",
            engine: .lexical(family: .diff),
            extensions: ["diff", "patch"]
        ),
        LanguageDefinition(
            id: "cfamily",
            displayName: "Code",
            engine: .lexical(family: .cfamily),
            extensions: [
                "java", "kt", "kts", "groovy", "gradle", "scala", "sc", "sbt", "mill", "smali",
                "clj", "cljs", "cljc", "edn", "scm", "rkt", "el", "lisp", "lsp",
                "cs", "fs", "fsi", "fsx", "vb", "vbs", "sln",
                "dart", "php", "lua", "gd", "hx", "sol", "wgsl", "wat",
                "zig", "nim", "odin", "gleam", "mojo", "vala", "cr", "d", "v",
                "tf", "tfvars", "hcl", "cue", "rego", "nix", "proto",
                "ex", "exs", "erl", "hrl", "hs", "lhs", "purs", "elm", "ml", "mli", "sml",
                "jl", "r", "pl", "pm", "tcl", "awk", "vim", "applescript",
                "ps1", "psd1", "psm1", "bat", "cmd", "coffee", "cson", "haml", "slim",
                "asm", "s", "ld",
            ],
            exactFilenames: ["jenkinsfile", "build.gradle", "settings.gradle", "build.gradle.kts", "settings.gradle.kts", ".vimrc", ".gvimrc"]
        ),
        plainText,
    ]

    private static let byID: [String: LanguageDefinition] = {
        Dictionary(uniqueKeysWithValues: allLanguages.map { ($0.id, $0) })
    }()

    private static let byExactFilename: [String: LanguageDefinition] = {
        var map: [String: LanguageDefinition] = [:]
        for lang in allLanguages {
            for name in lang.exactFilenames where map[name] == nil {
                map[name] = lang
            }
        }
        return map
    }()

    private static let byExtension: [String: LanguageDefinition] = {
        var map: [String: LanguageDefinition] = [:]
        for lang in allLanguages {
            for ext in lang.extensions where map[ext] == nil {
                map[ext] = lang
            }
        }
        return map
    }()

    public static func language(forID id: String) -> LanguageDefinition? {
        byID[id.lowercased()]
    }

    public static func language(forExactFilename lowerName: String) -> LanguageDefinition? {
        byExactFilename[lowerName]
    }

    public static func language(forExtension lowerExt: String) -> LanguageDefinition? {
        byExtension[lowerExt]
    }

    /// Selectable languages for custom rule dropdowns in the Host App UI.
    public static var selectableLanguages: [LanguageDefinition] {
        allLanguages
    }
}
