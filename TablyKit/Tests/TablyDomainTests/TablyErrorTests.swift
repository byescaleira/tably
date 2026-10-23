import Foundation
import TablyDomain
import Testing

struct TablyErrorTests {
    @Test(arguments: [
        TablyError.offline, .sessionExpired, .invalidCredentials, .accountNotActivated, .notAllowed,
        .tooManyRequests, .serverUnavailable, .missingRecord, .onFetch, .onSave, .onRemove,
        .usernameUnavailable, .linkExpired, .emailUnavailable, .pairingDeclined,
        .pairingSignedOut, .pairingFailed, .voteLimit, .notEnoughTabcoins, .ownContent,
    ])
    func everyKnownErrorHasAMessage(error: TablyError) {
        #expect(error.errorDescription?.isEmpty == false)
    }

    @Test func aRejectionShowsTheServerMessage() {
        let message = "O conteúdo enviado parece ser duplicado."
        #expect(TablyError.rejected(message).errorDescription == message)
    }
}
