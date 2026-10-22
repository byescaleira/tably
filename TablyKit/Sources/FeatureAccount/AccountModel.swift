import FeatureCore
import Foundation
import Observation
import TablyDomain

@MainActor @Observable
public final class AccountModel {
    public enum Phase: Equatable, Sendable {
        case signedOut, loading
        case failed(TablyError)
        case signedIn(username: String)
    }

    public static let deletionAddress = "contato@tabnews.com.br"
    public static let transferService = "tably-session"

    public var isConfirmingSignOut = false
    public var isConfirmingDeletion = false
    public var isPickingDevice = false
    public private(set) var isPairing = false
    public private(set) var pairingError: TablyError?
    public private(set) var isPairingUnsupported = false
    @ObservationIgnored private let session: SessionModel
    @ObservationIgnored private var sampleUsername: String?

    public init(session: SessionModel) {
        self.session = session
    }

    #if DEBUG
        init(session: SessionModel, sampleUsername: String) {
            self.session = session
            self.sampleUsername = sampleUsername
        }
    #endif

    public var phase: Phase {
        guard session.isSignedIn else { return .signedOut }
        if let username = session.account?.person.username { return .signedIn(username: username) }
        if let error = session.accountError { return .failed(error) }
        return .loading
    }

    public var username: String? {
        if case .signedIn(let username) = phase { username } else { sampleUsername }
    }

    public var profileKey: Person? { session.account?.person }

    public var deletionURL: URL? {
        guard let username else { return nil }
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = Self.deletionAddress
        components.queryItems = [
            URLQueryItem(name: "subject", value: "Excluir minha conta do TabNews"),
            URLQueryItem(
                name: "body",
                value: "Olá, equipe do TabNews. Peço a exclusão da minha conta \(username)."),
        ]
        return components.url
    }

    public func pickDevice(isSupported: Bool = true) {
        pairingError = nil
        isPairingUnsupported = !isSupported
        isPickingDevice = isSupported
    }

    public func pair(with endpoint: SessionTransferEndpoint) async {
        isPickingDevice = false
        isPairing = true
        pairingError = nil
        defer { isPairing = false }
        do {
            try await session.repositories.transfer.receive(from: endpoint)
        } catch is CancellationError {
        } catch {
            pairingError = error as? TablyError ?? .pairingFailed
        }
    }

    public func confirmDeletion() {
        isConfirmingDeletion = true
    }

    public func closeDeletion() {
        isConfirmingDeletion = false
    }

    public func confirmSignOut() {
        isConfirmingSignOut = true
    }

    public func cancelSignOut() {
        isConfirmingSignOut = false
    }

    public func signOut() async {
        isConfirmingSignOut = false
        await session.signOut()
    }

    public func retry() async {
        await session.loadAccount()
    }
}
