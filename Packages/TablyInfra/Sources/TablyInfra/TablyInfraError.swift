import Foundation
import Nebula

/// Stable error domains for the infrastructure layer, carried in
/// `NebulaError.code.domain`. Mirrors the networking layer's
/// `TabNewsErrorDomain` convention.
public enum TablyInfraErrorDomain {
    /// Keychain failures (`NebulaKeychainError` surfaced through the
    /// `SessionTokenStore` seam).
    public static let keychain = "Tably.Keychain"
    /// SwiftData failures (model container creation, fetch/insert/delete).
    public static let storage = "Tably.SwiftData"
}

/// Bridges the infrastructure layer's typed throws into the domain's single
/// `NebulaError` failure type. `NebulaKeychainError` is a `NebulaFailure` with
/// its own `toNebulaError(kind:)`; arbitrary Swift/SwiftData errors are wrapped
/// with their `NSError` domain + code preserved in metadata.
public enum TablyInfraError {
    /// Wraps a `NebulaKeychainError` into a `NebulaError` under its coarse kind.
    public static func wrapKeychain(_ error: NebulaKeychainError) -> NebulaError {
        error.toNebulaError(kind: error.coarseKind)
    }

    /// Wraps an unexpected (non-`NebulaError`) throw into a `NebulaError`.
    public static func wrap(_ error: any Error, domain: String, kind: NebulaError.Kind, message: String? = nil) -> NebulaError {
        if let nebula = error as? NebulaError { return nebula }
        if let keychain = error as? NebulaKeychainError { return wrapKeychain(keychain) }
        let ns = error as NSError
        return NebulaError(
            code: NebulaError.Code(domain: domain, code: ns.code),
            kind: kind,
            message: message ?? error.localizedDescription,
            metadata: ["domain": ns.domain, "code": String(ns.code)],
            underlying: NebulaError.Box(NebulaError(
                code: NebulaError.Code(domain: ns.domain, code: ns.code),
                kind: kind,
                message: error.localizedDescription
            ))
        )
    }
}