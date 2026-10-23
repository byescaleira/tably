import Foundation
import TablyDomain
import TablyMarkdown
import Testing

@testable import FeatureCore

struct SpeechScriptTests {
    private let reference = PublicationReference(username: "ana", slug: "post")

    private func script(_ markdown: String, title: String = "Como aprendi Swift em 30 dias")
        -> SpeechScript
    {
        SpeechScript(
            reference: reference, title: title, author: "ana",
            document: MarkdownParser.parse(markdown))
    }

    @Test func readsTitleAuthorAndEachSentence() {
        let lines = script(
            "Hoje eu quero contar como foi. Comecei com o básico e fui longe.\n\n# Primeiros passos\n\nInstalei o Xcode."
        ).lines
        #expect(
            lines.map(\.text) == [
                "Como aprendi Swift em 30 dias", "Por ana.", "Hoje eu quero contar como foi.",
                "Comecei com o básico e fui longe.", "Primeiros passos", "Instalei o Xcode.",
            ])
        #expect(lines.map(\.kind) == [.title, .byline, .text, .text, .heading, .text])
        #expect(lines.map(\.id) == Array(0..<6))
        #expect(lines.allSatisfy { $0.language == .portuguese })
    }

    @Test func skipsCodeTablesAndFormulasWithANotice() {
        let lines = script(
            "Veja o exemplo abaixo, que é bem simples de entender.\n\n```swift\nprint(1)\n```\n\n| a | b |\n|---|---|\n| 1 | 2 |"
        ).lines
        #expect(lines.suffix(2).map(\.text) == ["Bloco de código pulado.", "Tabela pulada."])
        #expect(lines.suffix(2).allSatisfy { $0.kind == .notice })
        #expect(!lines.contains { $0.text.contains("print") })
    }

    @Test func readsLinksByTheirTextAndListsItemByItem() {
        let lines = script(
            "Leia a [documentação oficial da Apple](https://developer.apple.com) antes de começar.\n\n- Primeiro item da lista\n- Segundo item da lista"
        ).lines
        #expect(
            lines.contains { $0.text == "Leia a documentação oficial da Apple antes de começar." })
        #expect(!lines.contains { $0.text.contains("https") })
        #expect(lines.suffix(2).map(\.text) == ["Primeiro item da lista", "Segundo item da lista"])
    }

    @Test func eachBlockKeepsItsOwnLanguage() {
        let lines = script(
            "Este post explica como eu organizo meus projetos pessoais no dia a dia.\n\nThis paragraph is written entirely in English to test the detector properly.",
            title: "Organização de projetos pessoais"
        ).lines
        #expect(lines.first { $0.text.hasPrefix("Este") }?.language == .portuguese)
        #expect(lines.first { $0.text.hasPrefix("This") }?.language == .english)
        #expect(Set(lines.map(\.language)) == [.portuguese, .english])
    }

    @Test func englishPostsUseEnglishPhrases() {
        let lines = script(
            "This post explains how I organize my side projects every single day.\n\n```\ncode\n```",
            title: "How I organize my side projects"
        ).lines
        #expect(lines[1].text == "By ana.")
        #expect(lines.last?.text == "Code block skipped.")
    }
}
