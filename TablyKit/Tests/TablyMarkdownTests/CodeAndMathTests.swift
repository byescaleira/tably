import TablyMarkdown
import Testing

struct CodeAndMathTests {
    @Test func readsCodeSpansWithoutParsingInside() {
        #expect(
            inlines("use `let x = 1` e `*não*`") == [
                .text("use "), .code("let x = 1"), .text(" e "), .code("*não*"),
            ])
    }

    @Test func matchesTheBacktickCount() {
        #expect(inlines("``a ` b``") == [.code("a ` b")])
        #expect(inlines("`sem fim") == [.text("`sem fim")])
    }

    @Test func readsInlineMath() {
        #expect(
            inlines("a fórmula $x^2$ aqui") == [.text("a fórmula "), .math("x^2"), .text(" aqui")])
        #expect(inlines("$$E=mc^2$$") == [.math("E=mc^2")])
    }

    @Test(arguments: ["entre R$ 3 e R$ 5", "R$3 e R$5", "custa $ 10 ou $ 20", "\\$5 e \\$6"])
    func pricesAreNotMath(source: String) {
        #expect(inlines(source).allSatisfy { if case .math = $0 { false } else { true } })
    }

    @Test func aDigitBeforeTheDollarIsStillMath() {
        #expect(inlines("3$2x$") == [.text("3"), .math("2x")])
    }
}
