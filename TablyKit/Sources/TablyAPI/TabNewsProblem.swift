import Foundation

public struct TabNewsProblem: Decodable, Equatable, Sendable {
    public let name: String?
    public let message: String?
    public let action: String?
    public let statusCode: Int?
    public let errorId: String?
    public let requestId: String?
    public let errorLocationCode: String?
    public let key: String?
    public let type: String?

}
