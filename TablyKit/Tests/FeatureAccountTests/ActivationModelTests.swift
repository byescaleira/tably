import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureAccount

@MainActor
struct ActivationModelTests {
    private let token = "8f14e45f-ceea-4672-9b4e-2f1c3a5d6b7e"

    private func model(_ stub: StubAccount, credentials: Bool = true) throws -> ActivationModel {
        ActivationModel(
            repositories: try stub.repositories(),
            email: credentials ? "filipe@tabnews.com.br" : nil,
            password: credentials ? "12345678" : nil)
    }

    @Test func pastingTheLinkActivatesAndSignsIn() async throws {
        let stub = StubAccount()
        stub.signInResult = .success(StubAccount.account())
        let activation = try model(stub)
        #expect(activation.instructions.contains("filipe@tabnews.com.br"))
        await activation.paste("https://www.tabnews.com.br/cadastro/ativar/\(token)")
        #expect(stub.activated == [token])
        #expect(stub.signInCalls.first?.email == "filipe@tabnews.com.br")
        #expect(activation.isSignedIn)
    }

    @Test func withoutCredentialsItAsksToSignIn() async throws {
        let stub = StubAccount()
        let activation = try model(stub, credentials: false)
        activation.link = token
        await activation.activate()
        #expect(activation.isActivated)
        #expect(activation.offersSignIn)
        #expect(stub.signInCalls.isEmpty)
        #expect(
            activation.noticeMessage
                == String(appLocalized: "Account activated. Sign in to continue."))
    }

    @Test func anotherLinkIsRejectedWithoutCallingTabNews() async throws {
        let stub = StubAccount()
        let activation = try model(stub)
        await activation.paste("https://www.tabnews.com.br/cadastro/recuperar/\(token)")
        #expect(activation.problem == .invalidLink)
        #expect(stub.activated.isEmpty)
        await activation.paste("hello")
        #expect(activation.problem == nil)
        #expect(!activation.canActivate)
        await activation.activate()
        #expect(
            activation.problemMessage
                == String(appLocalized: "This isn't a TabNews activation link."))
    }

    @Test func anExpiredLinkOffersANewOne() async throws {
        let stub = StubAccount()
        stub.activateResult = .failure(.linkExpired)
        stub.signInResult = .failure(.accountNotActivated)
        let activation = try model(stub)
        await activation.paste(token)
        #expect(activation.isLinkExpired)
        #expect(activation.problemMessage == TablyError.linkExpired.errorDescription)
        await activation.signInWithoutLink()
        #expect(activation.notice == .newLinkSent)
        #expect(activation.noticeMessage?.contains("filipe@tabnews.com.br") == true)
        #expect(activation.link.isEmpty)
    }

    @Test func anExpiredLinkWithoutCredentialsSendsBackToSignIn() async throws {
        let stub = StubAccount()
        stub.activateResult = .failure(.linkExpired)
        let activation = try model(stub, credentials: false)
        await activation.paste(token)
        #expect(activation.isLinkExpired)
        #expect(activation.offersSignIn)
        #expect(activation.problemMessage != TablyError.linkExpired.errorDescription)
        #expect(activation.problemMessage?.isEmpty == false)
    }

    @Test func aMissingTokenAlsoCountsAsExpired() async throws {
        let stub = StubAccount()
        stub.activateResult = .failure(.missingRecord)
        let activation = try model(stub)
        await activation.paste(token)
        #expect(activation.isLinkExpired)
    }

    @Test func activatingInTheBrowserJustSignsIn() async throws {
        let stub = StubAccount()
        stub.signInResult = .success(StubAccount.account())
        let activation = try model(stub)
        await activation.signInWithoutLink()
        #expect(activation.isSignedIn)
        #expect(stub.activated.isEmpty)
    }

    @Test func signInOpensTheLinkStepForAnInactiveAccount() async throws {
        let stub = StubAccount()
        stub.signInResult = .failure(.accountNotActivated)
        let signIn = SignInModel(repositories: try stub.repositories())
        signIn.email = "filipe@tabnews.com.br"
        signIn.password = "12345678"
        await signIn.signIn()
        #expect(signIn.isShowingActivation)
        #expect(signIn.activation?.hasCredentials == true)
        signIn.isShowingActivation = false
        signIn.email = ""
        signIn.openActivation()
        #expect(signIn.activation?.hasCredentials == false)
    }
}
