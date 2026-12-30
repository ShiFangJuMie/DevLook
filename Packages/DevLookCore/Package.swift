// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DevLookCore",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v15),
    ],
    products: [
        .library(
            name: "DevLookCore",
            type: .dynamic,
            targets: ["DevLookCore"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/tree-sitter/swift-tree-sitter.git", from: "0.9.0"),
        .package(url: "https://github.com/swiftlang/swift-markdown.git", from: "0.9.0"),
        .package(url: "https://github.com/tree-sitter/tree-sitter-json.git", from: "0.24.8"),
        .package(url: "https://github.com/tree-sitter-grammars/tree-sitter-yaml.git", exact: "0.7.0"),
        .package(url: "https://github.com/tree-sitter-grammars/tree-sitter-toml.git", from: "0.7.0"),
        .package(url: "https://github.com/tree-sitter/tree-sitter-javascript.git", exact: "0.23.1"),
        .package(url: "https://github.com/tree-sitter/tree-sitter-typescript.git", from: "0.23.2"),
        .package(url: "https://github.com/tree-sitter/tree-sitter-python.git", exact: "0.23.6"),
        .package(url: "https://github.com/tree-sitter/tree-sitter-bash.git", exact: "0.23.3"),
        .package(url: "https://github.com/tree-sitter/tree-sitter-go.git", exact: "0.23.4"),
        .package(url: "https://github.com/tree-sitter/tree-sitter-rust.git", from: "0.24.2"),
        .package(url: "https://github.com/alex-pinkus/tree-sitter-swift.git", exact: "0.7.6-with-generated-files"),
        .package(url: "https://github.com/tree-sitter/tree-sitter-html.git", from: "0.23.2"),
        .package(url: "https://github.com/tree-sitter/tree-sitter-css.git", exact: "0.23.2"),
        .package(url: "https://github.com/tree-sitter/tree-sitter-c.git", from: "0.24.2"),
        .package(url: "https://github.com/tree-sitter/tree-sitter-cpp.git", from: "0.23.4"),
        .package(url: "https://github.com/tree-sitter/tree-sitter-ruby.git", from: "0.23.1"),
        .package(url: "https://github.com/camdencheek/tree-sitter-dockerfile.git", from: "0.2.0"),
        .package(url: "https://github.com/tree-sitter-grammars/tree-sitter-markdown.git", from: "0.5.3"),
    ],
    targets: [
        .target(
            name: "DevLookCore",
            dependencies: [
                .product(name: "SwiftTreeSitter", package: "swift-tree-sitter"),
                .product(name: "Markdown", package: "swift-markdown"),
                .product(name: "TreeSitterJSON", package: "tree-sitter-json"),
                .product(name: "TreeSitterYAML", package: "tree-sitter-yaml"),
                .product(name: "TreeSitterTOML", package: "tree-sitter-toml"),
                .product(name: "TreeSitterJavaScript", package: "tree-sitter-javascript"),
                .product(name: "TreeSitterTypeScript", package: "tree-sitter-typescript"),
                .product(name: "TreeSitterPython", package: "tree-sitter-python"),
                .product(name: "TreeSitterBash", package: "tree-sitter-bash"),
                .product(name: "TreeSitterGo", package: "tree-sitter-go"),
                .product(name: "TreeSitterRust", package: "tree-sitter-rust"),
                .product(name: "TreeSitterSwift", package: "tree-sitter-swift"),
                .product(name: "TreeSitterHTML", package: "tree-sitter-html"),
                .product(name: "TreeSitterCSS", package: "tree-sitter-css"),
                .product(name: "TreeSitterC", package: "tree-sitter-c"),
                .product(name: "TreeSitterCPP", package: "tree-sitter-cpp"),
                .product(name: "TreeSitterRuby", package: "tree-sitter-ruby"),
                .product(name: "TreeSitterDockerfile", package: "tree-sitter-dockerfile"),
                .product(name: "TreeSitterMarkdown", package: "tree-sitter-markdown"),
            ]
        ),
        .testTarget(
            name: "DevLookCoreTests",
            dependencies: ["DevLookCore"]
        ),
    ]
)
