import Foundation

struct CodeSyntax: Sendable {
    let keywords: Set<String>
    let lineComments: [String]
    let blockComment: (open: String, close: String)?
    let quotes: Set<Character>
    let caseSensitive: Bool
    let capitalizedTypes: Bool

    private static let slash = "/"
    private static let star = "*"
    static let lineSlashes = slash + slash
    static let blockOpen = slash + star
    static let blockClose = star + slash

    static func named(_ language: String?) -> CodeSyntax? {
        guard let name = language?.lowercased(), let family = families[name] else { return nil }
        return family
    }

    private static func cLike(
        _ words: String, quotes: Set<Character> = ["\"", "'"], types: Bool = true
    )
        -> CodeSyntax
    {
        CodeSyntax(
            keywords: Set(words.split(separator: " ").map(String.init)),
            lineComments: [lineSlashes],
            blockComment: (blockOpen, blockClose), quotes: quotes, caseSensitive: true,
            capitalizedTypes: types)
    }

    private static func hashed(_ words: String, quotes: Set<Character> = ["\"", "'"]) -> CodeSyntax
    {
        CodeSyntax(
            keywords: Set(words.split(separator: " ").map(String.init)), lineComments: ["#"],
            blockComment: nil, quotes: quotes, caseSensitive: true, capitalizedTypes: false)
    }

    private static let families: [String: CodeSyntax] = {
        let swift = cLike(CodeKeywords.swift)
        let script = cLike(CodeKeywords.script, quotes: ["\"", "'", "`"])
        let java = cLike(CodeKeywords.java)
        let kotlin = cLike(CodeKeywords.kotlin)
        let csharp = cLike(CodeKeywords.csharp)
        let go = cLike(CodeKeywords.go, quotes: ["\"", "'", "`"])
        let rust = cLike(CodeKeywords.rust)
        let c = cLike(CodeKeywords.c)
        let php = cLike(CodeKeywords.php, types: false)
        let css = CodeSyntax(
            keywords: [], lineComments: [], blockComment: (blockOpen, blockClose),
            quotes: ["\"", "'"],
            caseSensitive: true, capitalizedTypes: false)
        let markup = CodeSyntax(
            keywords: [], lineComments: [], blockComment: ("<!--", "-->"), quotes: ["\"", "'"],
            caseSensitive: true, capitalizedTypes: false)
        let sql = CodeSyntax(
            keywords: Set(CodeKeywords.sql.split(separator: " ").map(String.init)),
            lineComments: ["--"],
            blockComment: (blockOpen, blockClose), quotes: ["'", "\""], caseSensitive: false,
            capitalizedTypes: false)
        let json = CodeSyntax(
            keywords: ["true", "false", "null"], lineComments: [], blockComment: nil,
            quotes: ["\""],
            caseSensitive: true, capitalizedTypes: false)
        let entries: [([String], CodeSyntax)] = [
            (["swift"], swift),
            (["javascript", "js", "jsx", "typescript", "ts", "tsx", "node", "mjs"], script),
            (["java"], java), (["kotlin", "kt"], kotlin), (["csharp", "cs", "c#"], csharp),
            (["go", "golang"], go), (["rust", "rs"], rust),
            (["c", "cpp", "c++", "h", "hpp", "objc", "objective-c"], c), (["php"], php),
            (["python", "py"], hashed(CodeKeywords.python)),
            (["ruby", "rb"], hashed(CodeKeywords.ruby)),
            (["bash", "sh", "shell", "zsh", "console", "shellscript"], hashed(CodeKeywords.shell)),
            (["yaml", "yml", "toml", "dockerfile", "docker"], hashed(CodeKeywords.yaml)),
            (["sql", "postgres", "postgresql", "mysql"], sql), (["json", "jsonc"], json),
            (["css", "scss", "less"], css), (["html", "xml", "svg", "vue"], markup),
        ]
        var families: [String: CodeSyntax] = [:]
        for (names, syntax) in entries {
            for name in names { families[name] = syntax }
        }
        return families
    }()
}
