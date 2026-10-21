import Foundation

public protocol PersonRepository: Sendable {
    func person(username: String) async throws -> Person
}
