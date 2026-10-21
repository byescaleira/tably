import Foundation

public protocol TabNewsTransport: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}
