import TablyMarkdown
import Testing

struct CodeHighlighterTests {
    private let lineComment = "/" + "/"
    private let blockOpen = "/" + "*"
    private let blockClose = "*" + "/"

    private func kinds(_ code: String, _ language: String?) -> [CodeToken] {
        CodeHighlighter.tokens(code, language: language).filter { $0.kind != .plain }
    }

    @Test func colorsSwiftKeywordsTypesStringsAndNumbers() {
        #expect(
            kinds("let nome: String = \"Tably\" + 42", "swift") == [
                CodeToken(.keyword, "let"), CodeToken(.type, "String"),
                CodeToken(.string, "\"Tably\""),
                CodeToken(.number, "42"),
            ])
    }

    @Test func readsLineAndBlockComments() {
        let code = "x \(lineComment) nota\n\(blockOpen) longo\nbloco \(blockClose) y"
        #expect(
            kinds(code, "js") == [
                CodeToken(.comment, "\(lineComment) nota"),
                CodeToken(.comment, "\(blockOpen) longo\nbloco \(blockClose)"),
            ])
    }

    @Test func usesTheHashForScriptsAndDashesForSQL() {
        #expect(
            kinds("# comentário\nif True:", "python") == [
                CodeToken(.comment, "# comentário"), CodeToken(.keyword, "if"),
                CodeToken(.keyword, "True"),
            ])
        #expect(
            kinds("SELECT * FROM posts -- todos", "sql") == [
                CodeToken(.keyword, "SELECT"), CodeToken(.keyword, "FROM"),
                CodeToken(.comment, "-- todos"),
            ])
    }

    @Test func numbersInsideNamesAreNotNumbers() {
        #expect(
            kinds("var item2 = 0x1F", "swift") == [
                CodeToken(.keyword, "var"), CodeToken(.number, "0x1F"),
            ])
    }

    @Test func anOpenStringEndsAtTheLineAndAnOpenCommentAtTheEnd() {
        #expect(
            kinds("\"sem fim\nlet", "swift") == [
                CodeToken(.string, "\"sem fim\n"), CodeToken(.keyword, "let"),
            ])
        #expect(kinds("\(blockOpen) sem fim", "c") == [CodeToken(.comment, "\(blockOpen) sem fim")])
    }

    @Test func keepsTheWholeTextInOrder() {
        let code = "func soma(_ a: Int) -> Int { a + 1 }"
        #expect(CodeHighlighter.tokens(code, language: "Swift").map(\.text).joined() == code)
    }

    @Test(arguments: [nil, "", "brainfuck", "texto"])
    func leavesUnknownLanguagesPlain(language: String?) {
        #expect(
            CodeHighlighter.tokens("let x = 1", language: language) == [
                CodeToken(.plain, "let x = 1")
            ])
    }
}
