import Foundation

public enum CodeHighlighter {
    public static func tokens(_ code: String, language: String?) -> [CodeToken] {
        guard let syntax = CodeSyntax.named(language) else {
            return code.isEmpty ? [] : [CodeToken(.plain, code)]
        }
        var scanner = CodeScanner(characters: Array(code), syntax: syntax)
        return scanner.scan()
    }
}
