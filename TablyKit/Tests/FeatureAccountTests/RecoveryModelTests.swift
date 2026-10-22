import FeatureCore
import Foundation
import TablyDomain
import Testing

@testable import FeatureAccount

@MainActor
struct RecoveryModelTests {
    private let token = "8f14e45f-ceea-4672-9b4e-2f1c3a5d6b7e"

    private func model(_ stub: StubAccount, email: String? = "filipe@tabnews.com.br") throws
        -> RecoveryModel
    {
        RecoveryModel(repositories: try stub.repositories(), email: email)
    }

    @Test func asksForTheLinkThenTheNewPasswordAndSignsIn() async throws {
        let stub = StubAccount()
        stub.signInResult = .success(StubAccount.account())
        let recovery = try model(stub)
        #expect(recovery.canRequest)
        await recovery.requestLink()
        #expect(stub.requested == ["filipe@tabnews.com.br"])
        #expect(recovery.isShowingLink)
        #expect(recovery.linkInstructions.contains("filipe@tabnews.com.br"))
        recovery.paste("https://www.tabnews.com.br/cadastro/recuperar/\(token)")
        #expect(recovery.isShowingPassword)
        #expect(!recovery.canSave)
        recovery.password = "newpass123"
        await recovery.savePassword()
        #expect(stub.resets.first?.token == token)
        #expect(stub.resets.first?.password == "newpass123")
        #expect(stub.signInCalls.first?.password == "newpass123")
        #expect(recovery.isSignedIn)
    }

    @Test func anotherKindOfLinkIsRejected() throws {
        let recovery = try model(StubAccount())
        recovery.paste("https://www.tabnews.com.br/cadastro/ativar/\(token)")
        #expect(recovery.problem == .invalidLink)
        #expect(!recovery.isShowingPassword)
        #expect(
            recovery.problemMessage == String(appLocalized: "This isn't a TabNews password link."))
        recovery.link = token
        #expect(recovery.problem == nil)
        recovery.continueWithLink()
        #expect(recovery.isShowingPassword)
    }

    @Test func anExpiredLinkGoesBackAndOffersAnotherOne() async throws {
        let stub = StubAccount()
        stub.resetResult = .failure(.linkExpired)
        let recovery = try model(stub)
        recovery.openLink()
        recovery.paste(token)
        recovery.password = "newpass123"
        await recovery.savePassword()
        #expect(!recovery.isShowingPassword)
        #expect(recovery.isLinkExpired)
        #expect(!recovery.canContinue)
        #expect(recovery.problemMessage == TablyError.linkExpired.errorDescription)
        await recovery.sendAnotherLink()
        #expect(stub.requested.count == 1)
        #expect(recovery.problem == nil)
    }

    @Test func anExpiredLinkWithoutAnEmailGoesBackToAskForIt() async throws {
        let stub = StubAccount()
        stub.resetResult = .failure(.linkExpired)
        let recovery = try model(stub, email: nil)
        recovery.openLink()
        recovery.paste(token)
        recovery.password = "newpass123"
        await recovery.savePassword()
        #expect(recovery.isLinkExpired)
        #expect(recovery.problemMessage != TablyError.linkExpired.errorDescription)
        await recovery.sendAnotherLink()
        #expect(!recovery.isShowingLink)
        #expect(recovery.problem == nil)
        #expect(stub.requested.isEmpty)
        recovery.email = "filipe@tabnews.com.br"
        await recovery.requestLink()
        #expect(recovery.isShowingLink)
    }

    @Test func withoutAnEmailItAsksToSignIn() async throws {
        let stub = StubAccount()
        let recovery = try model(stub, email: nil)
        #expect(!recovery.canRequest)
        recovery.openLink()
        #expect(recovery.isShowingLink)
        recovery.paste(token)
        recovery.password = "newpass123"
        await recovery.savePassword()
        #expect(stub.signInCalls.isEmpty)
        #expect(recovery.offersSignIn)
        #expect(recovery.noticeMessage?.isEmpty == false)
    }

    @Test func aFailedSignInAfterTheChangeStillSaysItChanged() async throws {
        let stub = StubAccount()
        stub.signInResult = .failure(.offline)
        let recovery = try model(stub)
        recovery.openLink()
        recovery.paste(token)
        recovery.password = "newpass123"
        await recovery.savePassword()
        #expect(recovery.offersSignIn)
        #expect(!recovery.isSignedIn)
    }

    @Test func aFailedRequestStaysOnTheEmail() async throws {
        let stub = StubAccount()
        stub.requestResult = .failure(.offline)
        let recovery = try model(stub)
        await recovery.requestLink()
        #expect(!recovery.isShowingLink)
        #expect(recovery.problemMessage == TablyError.offline.errorDescription)
        recovery.email = "ana@tabnews.com.br"
        #expect(recovery.problem == nil)
    }

    @Test func signInPassesTheTypedEmailToRecovery() throws {
        let signIn = SignInModel(repositories: try StubAccount().repositories())
        #expect(signIn.recoveryRoute == .recovery(email: nil))
        signIn.email = " filipe@tabnews.com.br "
        #expect(signIn.recoveryRoute == .recovery(email: "filipe@tabnews.com.br"))
    }
}
