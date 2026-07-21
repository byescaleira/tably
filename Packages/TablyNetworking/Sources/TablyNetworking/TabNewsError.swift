import Foundation
import Nebula

/// Stable error domain for TabNews HTTP/status errors carried in `NebulaError.code.domain`.
public enum TabNewsErrorDomain {
    public static let http = "TabNews.HTTP"
    public static let transport = "TabNews.Transport"
    public static let decoding = "TabNews.Decoding"
    public static let unexpected = "TabNews.Unexpected"
}

/// TabNews error envelope: `{ name, message, action, type, statusCode, errorLocationCode?, key? }`.
/// All fields optional — the server omits fields depending on the error.
struct TabNewsErrorEnvelope: Decodable {
    let name: String?
    let message: String?
    let action: String?
    let type: String?
    let statusCode: Int?
    let errorLocationCode: String?
    let key: String?
}

/// Maps a non-2xx `NebulaHTTPResponse` to a `NebulaError`, preserving the
/// pt-BR `message` and the structured `key` / `errorLocationCode` / `name` /
/// `action` in `metadata` (features switch on those for control flow).
func mapTabNewsError(response: NebulaHTTPResponse) -> NebulaError {
    let envelope: TabNewsErrorEnvelope? = response.body.isEmpty
        ? nil
        : try? TablyJSONCodec.decoder.decode(TabNewsErrorEnvelope.self, from: response.body)

    var metadata: [String: String] = ["statusCode": String(response.statusCode)]
    if let envelope {
        if let v = envelope.name { metadata["name"] = v }
        if let v = envelope.action { metadata["action"] = v }
        if let v = envelope.type { metadata["type"] = v }
        if let v = envelope.errorLocationCode { metadata["errorLocationCode"] = v }
        if let v = envelope.key { metadata["key"] = v }
    }

    let message = envelope?.message ?? TabNewsError.defaultMessage(for: response.statusCode)
    return NebulaError(
        code: NebulaError.Code(domain: TabNewsErrorDomain.http, code: response.statusCode),
        kind: .network,
        message: message,
        failureReason: envelope?.name,
        metadata: metadata
    )
}

/// A retriable HTTP error (5xx / 408) thrown from the transport so
/// `NebulaRetry.withPolicy` can re-run the fetch. The body is intentionally
/// not parsed here — these statuses carry no useful TabNews envelope.
func retriableHTTPError(statusCode: Int) -> NebulaError {
    NebulaError(
        code: NebulaError.Code(domain: TabNewsErrorDomain.http, code: statusCode),
        kind: .network,
        message: TabNewsError.defaultMessage(for: statusCode),
        metadata: ["statusCode": String(statusCode), "retriable": "true"]
    )
}

enum TabNewsError {
    /// Fallback pt-BR message when the envelope carries no `message`.
    static func defaultMessage(for statusCode: Int) -> String {
        switch statusCode {
        case 401: return "Não autorizado."
        case 403: return "Ação não permitida."
        case 404: return "Recurso não encontrado."
        case 409: return "Conflito."
        case 422: return "Dados inválidos."
        case 429: return "Muitas requisições."
        case 500...599: return "Erro do servidor."
        default: return "Erro HTTP \(statusCode)."
        }
    }

    /// Wraps an unexpected (non-`NebulaError`) throw into a `NebulaError`.
    static func wrap(_ error: any Error, domain: String, kind: NebulaError.Kind) -> NebulaError {
        if let nebula = error as? NebulaError { return nebula }
        let ns = error as NSError
        return NebulaError(
            code: NebulaError.Code(domain: domain, code: ns.code),
            kind: kind,
            message: error.localizedDescription,
            metadata: ["domain": ns.domain],
            underlying: NebulaError.Box(NebulaError(
                code: NebulaError.Code(domain: ns.domain, code: ns.code),
                kind: kind,
                message: error.localizedDescription
            ))
        )
    }
}