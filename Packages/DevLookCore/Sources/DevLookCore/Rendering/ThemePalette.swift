import Foundation

public struct ThemePalette: Equatable, Sendable {
    public let background: String
    public let surface: String
    public let border: String
    public let foreground: String
    public let muted: String
    public let gutterText: String
    public let selectionBackground: String
    public let accent: String
    public let warningBackground: String
    public let warningBorder: String
    public let warningText: String

    // Syntax token colors
    public let keyword: String
    public let type: String
    public let function: String
    public let string: String
    public let number: String
    public let constant: String
    public let property: String
    public let builtin: String
    public let tag: String
    public let attribute: String
    public let operatorPunct: String
    public let comment: String
    public let heading: String
    public let additionText: String
    public let additionBackground: String
    public let deletionText: String
    public let deletionBackground: String

    public static let githubLight = ThemePalette(
        background: "#FFFFFF",
        surface: "#F6F8FA",
        border: "#D0D7DE",
        foreground: "#1F2328",
        muted: "#59636E",
        gutterText: "#818B98",
        selectionBackground: "rgba(9, 105, 218, 0.18)",
        accent: "#0969DA",
        warningBackground: "#FFF8C5",
        warningBorder: "#D4A72C",
        warningText: "#633C01",
        keyword: "#CF222E",
        type: "#953800",
        function: "#8250DF",
        string: "#0A3069",
        number: "#0550AE",
        constant: "#0550AE",
        property: "#116329",
        builtin: "#953800",
        tag: "#116329",
        attribute: "#0550AE",
        operatorPunct: "#CF222E",
        comment: "#59636E",
        heading: "#0550AE",
        additionText: "#116329",
        additionBackground: "#DAFBE1",
        deletionText: "#82071E",
        deletionBackground: "#FFEBE9"
    )

    public static let githubDark = ThemePalette(
        background: "#0D1117",
        surface: "#161B22",
        border: "#30363D",
        foreground: "#E6EDF3",
        muted: "#9198A1",
        gutterText: "#6E7681",
        selectionBackground: "rgba(56, 139, 253, 0.28)",
        accent: "#58A6FF",
        warningBackground: "#272115",
        warningBorder: "#9E6A03",
        warningText: "#F2CC60",
        keyword: "#FF7B72",
        type: "#FFA657",
        function: "#D2A8FF",
        string: "#A5D6FF",
        number: "#79C0FF",
        constant: "#79C0FF",
        property: "#7EE787",
        builtin: "#FFA657",
        tag: "#7EE787",
        attribute: "#79C0FF",
        operatorPunct: "#FF7B72",
        comment: "#8B949E",
        heading: "#79C0FF",
        additionText: "#AFF5B4",
        additionBackground: "rgba(46, 160, 67, 0.18)",
        deletionText: "#FFDCD7",
        deletionBackground: "rgba(248, 81, 73, 0.18)"
    )

    public static let nord = ThemePalette(
        background: "#2E3440",
        surface: "#3B4252",
        border: "#4C566A",
        foreground: "#ECEFF4",
        muted: "#D8DEE9",
        gutterText: "#818C9E",
        selectionBackground: "rgba(136, 192, 208, 0.25)",
        accent: "#88C0D0",
        warningBackground: "#433E34",
        warningBorder: "#EBCB8B",
        warningText: "#EBCB8B",
        keyword: "#81A1C1",
        type: "#8FBCBB",
        function: "#88C0D0",
        string: "#A3BE8C",
        number: "#B48EAD",
        constant: "#B48EAD",
        property: "#88C0D0",
        builtin: "#EBCB8B",
        tag: "#81A1C1",
        attribute: "#8FBCBB",
        operatorPunct: "#81A1C1",
        comment: "#9AA5B8",
        heading: "#88C0D0",
        additionText: "#A3BE8C",
        additionBackground: "rgba(163, 190, 140, 0.16)",
        deletionText: "#BF616A",
        deletionBackground: "rgba(191, 97, 106, 0.18)"
    )

    public static let dracula = ThemePalette(
        background: "#282A36",
        surface: "#21222C",
        border: "#44475A",
        foreground: "#F8F8F2",
        muted: "#BFBFCE",
        gutterText: "#7B82A8",
        selectionBackground: "rgba(189, 147, 249, 0.26)",
        accent: "#BD93F9",
        warningBackground: "#3B3728",
        warningBorder: "#F1FA8C",
        warningText: "#F1FA8C",
        keyword: "#FF79C6",
        type: "#8BE9FD",
        function: "#50FA7B",
        string: "#F1FA8C",
        number: "#BD93F9",
        constant: "#BD93F9",
        property: "#8BE9FD",
        builtin: "#FFB86C",
        tag: "#FF79C6",
        attribute: "#50FA7B",
        operatorPunct: "#FF79C6",
        comment: "#8A96C7",
        heading: "#BD93F9",
        additionText: "#50FA7B",
        additionBackground: "rgba(80, 250, 123, 0.14)",
        deletionText: "#FF5555",
        deletionBackground: "rgba(255, 85, 85, 0.16)"
    )

    public static let solarizedLight = ThemePalette(
        background: "#FDF6E3",
        surface: "#EEE8D5",
        border: "#D5CEB8",
        foreground: "#073642",
        muted: "#586E75",
        gutterText: "#839496",
        selectionBackground: "rgba(38, 139, 210, 0.18)",
        accent: "#268BD2",
        warningBackground: "#F7ECC9",
        warningBorder: "#B58900",
        warningText: "#6B5000",
        keyword: "#859900",
        type: "#B58900",
        function: "#268BD2",
        string: "#2AA198",
        number: "#D33682",
        constant: "#CB4B16",
        property: "#268BD2",
        builtin: "#CB4B16",
        tag: "#268BD2",
        attribute: "#93A1A1",
        operatorPunct: "#859900",
        comment: "#657B83",
        heading: "#268BD2",
        additionText: "#3A6600",
        additionBackground: "#E6EED0",
        deletionText: "#9E1B16",
        deletionBackground: "#F7DFDA"
    )

    public func cssVariablesBlock(indent: String = "  ") -> String {
        """
        \(indent)--bg: \(background);
        \(indent)--surface: \(surface);
        \(indent)--border: \(border);
        \(indent)--fg: \(foreground);
        \(indent)--muted: \(muted);
        \(indent)--gutter: \(gutterText);
        \(indent)--selection: \(selectionBackground);
        \(indent)--accent: \(accent);
        \(indent)--warn-bg: \(warningBackground);
        \(indent)--warn-border: \(warningBorder);
        \(indent)--warn-fg: \(warningText);
        \(indent)--hl-kw: \(keyword);
        \(indent)--hl-ty: \(type);
        \(indent)--hl-fn: \(function);
        \(indent)--hl-str: \(string);
        \(indent)--hl-num: \(number);
        \(indent)--hl-con: \(constant);
        \(indent)--hl-prop: \(property);
        \(indent)--hl-bi: \(builtin);
        \(indent)--hl-tag: \(tag);
        \(indent)--hl-attr: \(attribute);
        \(indent)--hl-op: \(operatorPunct);
        \(indent)--hl-cmt: \(comment);
        \(indent)--hl-hd: \(heading);
        \(indent)--hl-add-fg: \(additionText);
        \(indent)--hl-add-bg: \(additionBackground);
        \(indent)--hl-del-fg: \(deletionText);
        \(indent)--hl-del-bg: \(deletionBackground);
        """
    }

    public static func cssThemeRules(for theme: DevLookTheme) -> String {
        switch theme {
        case .system:
            return """
            :root {
              color-scheme: light dark;
            \(Self.githubLight.cssVariablesBlock())
            }
            @media (prefers-color-scheme: dark) {
              :root {
            \(Self.githubDark.cssVariablesBlock(indent: "    "))
              }
            }
            """
        case .githubLight:
            return ":root {\n  color-scheme: light;\n\(Self.githubLight.cssVariablesBlock())\n}"
        case .githubDark:
            return ":root {\n  color-scheme: dark;\n\(Self.githubDark.cssVariablesBlock())\n}"
        case .nord:
            return ":root {\n  color-scheme: dark;\n\(Self.nord.cssVariablesBlock())\n}"
        case .dracula:
            return ":root {\n  color-scheme: dark;\n\(Self.dracula.cssVariablesBlock())\n}"
        case .solarizedLight:
            return ":root {\n  color-scheme: light;\n\(Self.solarizedLight.cssVariablesBlock())\n}"
        }
    }
}
