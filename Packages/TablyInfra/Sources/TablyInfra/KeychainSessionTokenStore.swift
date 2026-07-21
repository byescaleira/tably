import Foundation
import Nebula
import TablyDomain

/// Keychain-backed `SessionTokenStore` for the TabNews `session_id` cookie
/// value, built on ``NebulaKeychain`` (Nebula's Security.framework façade over
/// the `SecItem*` C API).
///
/// The token is stored as raw UTF-8 `Data` under a single account
/// (`session-token` by default) scoped to the `tably` Keychain service. The
/// accessibility class is ``NebulaKeychainAccessible/afterFirstUnlockThisDeviceOnly``
/// — the credential-storing best practice (readable after first unlock, never
/// synced to other devices via iCloud Keychain). The store is a value type
/// wrapping a stateless, thread-safe ``NebulaKeychain`` instance, so `Sendable`
/// is derived.
///
/// The `SessionTokenStore` protocol is `throws(NebulaError)`; ``NebulaKeychain``
/// throws ``NebulaKeychainError`` (untyped). Each bridge catches the Keychain
/// error and converts it via ``NebulaKeychainError/toNebulaError(kind:)`` so a
/// single `NebulaError` flows across the Domain/Infra boundary.
public struct KeychainSessionTokenStore: SessionTokenStore {
    /// The Nebula Keychain façade (stateless, `Sendable`).
    public let keychain: NebulaKeychain
    /// The Keychain account holding the `session_id`.
    public let account: String

    /// Creates a Keychain-backed session token store.
    ///
    /// - Parameters:
    ///   - keychain: the Nebula Keychain façade. Defaults to a `tably`-service
    ///     keychain with `afterFirstUnlockThisDeviceOnly` accessibility — the
    ///     credential-storing best practice. Inject a custom façade (e.g. with
    ///     an access group or `useDataProtectionKeychain` toggled) for tests or
    ///     app-group sharing.
    ///   - account: the Keychain account for the token (default `session-token`).
    public init(keychain: NebulaKeychain? = nil, account: String = "session-token") {
        self.keychain = keychain ?? NebulaKeychain(.init(
            service: "tably",
            accessible: .afterFirstUnlockThisDeviceOnly
        ))
        self.account = account
    }

    // MARK: SessionTokenStore

    public func currentToken() async throws(NebulaError) -> String? {
        do {
            guard let data = try keychain.data(forKey: account) else { return nil }
            return String(data: data, encoding: .utf8)
        } catch let error as NebulaKeychainError {
            throw TablyInfraError.wrapKeychain(error)
        } catch {
            throw TablyInfraError.wrap(error, domain: TablyInfraErrorDomain.keychain, kind: .unknown)
        }
    }

    public func store(token: String) async throws(NebulaError) {
        do {
            try keychain.setData(Data(token.utf8), forKey: account)
        } catch let error as NebulaKeychainError {
            throw TablyInfraError.wrapKeychain(error)
        } catch {
            throw TablyInfraError.wrap(error, domain: TablyInfraErrorDomain.keychain, kind: .unknown)
        }
    }

    public func clear() async throws(NebulaError) {
        do {
            try keychain.remove(forKey: account)
        } catch let error as NebulaKeychainError {
            throw TablyInfraError.wrapKeychain(error)
        } catch {
            throw TablyInfraError.wrap(error, domain: TablyInfraErrorDomain.keychain, kind: .unknown)
        }
    }
}