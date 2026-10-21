import Foundation

public struct AnalyticsPayload: Decodable, Equatable, Sendable {
    public let date: String?
    public let respostas: Int?
    public let conteudos: Int?
    public let cadastros: Int?

    public var count: Int? { respostas ?? conteudos ?? cadastros }
}
