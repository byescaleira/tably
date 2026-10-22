import Testing

@testable import TablyDomain

struct EmailLinkTests {
    private let token = "8f14e45f-ceea-4672-9b4e-2f1c3a5d6b7e"

    @Test func readsEachKindOfLink() throws {
        let activation = try #require(
            EmailLink("https://www.tabnews.com.br/cadastro/ativar/\(token)"))
        #expect(activation.kind == .activation)
        #expect(activation.token == token)
        let recovery = try #require(EmailLink("https://tabnews.com.br/cadastro/recuperar/\(token)"))
        #expect(recovery.kind == .recovery)
        let email = try #require(
            EmailLink("https://www.tabnews.com.br/perfil/confirmar-email/\(token)"))
        #expect(email.kind == .emailConfirmation)
    }

    @Test func acceptsTheBareCodeAndExtraSpaces() throws {
        let bare = try #require(EmailLink("  \(token.uppercased())\n"))
        #expect(bare.kind == nil)
        #expect(bare.token == token)
        #expect(bare.matches(.activation))
        #expect(bare.matches(.recovery))
        let wrapped = try #require(
            EmailLink("<https://www.tabnews.com.br/cadastro/ativar/\(token)>"))
        #expect(wrapped.matches(.activation))
        #expect(!wrapped.matches(.recovery))
    }

    @Test(arguments: [
        "", "hello", "https://example.com/cadastro/ativar/8f14e45f-ceea-4672-9b4e-2f1c3a5d6b7e",
        "https://www.tabnews.com.br/cadastro/ativar/not-a-token",
        "https://www.tabnews.com.br/filipe/8f14e45f-ceea-4672-9b4e-2f1c3a5d6b7e",
        "ftp://www.tabnews.com.br/cadastro/ativar/8f14e45f-ceea-4672-9b4e-2f1c3a5d6b7e",
    ])
    func rejectsAnythingElse(text: String) {
        #expect(EmailLink(text) == nil)
    }
}
