import Foundation

public struct EmailLink: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        case activation, recovery, emailConfirmation
    }

    public static let hosts: Set<String> = ["tabnews.com.br", "www.tabnews.com.br"]
    static let paths: [[String]: Kind] = [
        ["cadastro", "ativar"]: .activation,
        ["cadastro", "recuperar"]: .recovery,
        ["perfil", "confirmar-email"]: .emailConfirmation,
    ]

    public let kind: Kind?
    public let token: String

    public init?(_ text: String) {
        let trimmed = text.trimmingCharacters(
            in: CharacterSet(charactersIn: "<>\"' ").union(.whitespacesAndNewlines))
        if let token = Self.token(trimmed) {
            kind = nil
            self.token = token
            return
        }
        guard let url = URL(string: trimmed), let scheme = url.scheme?.lowercased(),
            scheme == "https" || scheme == "http",
            let host = url.host(percentEncoded: false)?.lowercased(), Self.hosts.contains(host)
        else { return nil }
        let parts = url.pathComponents.filter { $0 != "/" }
        guard parts.count == 3, let kind = Self.paths[parts.prefix(2).map { $0.lowercased() }],
            let token = Self.token(parts[2])
        else { return nil }
        self.kind = kind
        self.token = token
    }

    public func matches(_ expected: Kind) -> Bool {
        kind == nil || kind == expected
    }

    private static func token(_ text: String) -> String? {
        UUID(uuidString: text).map { _ in text.lowercased() }
    }
}
