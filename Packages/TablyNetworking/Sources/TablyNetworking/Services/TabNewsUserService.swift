import Foundation
import Nebula
import TablyDomain

/// `UserService` backed by `/users` and `/user`.
public struct TabNewsUserService: UserService {
    public let client: any NebulaHTTPClient

    public init(client: any NebulaHTTPClient) {
        self.client = client
    }

    public func createUser(email: String, password: String, username: String) async throws(NebulaError) -> User {
        try await request(client, .createUser(email: email, password: password, username: username), as: User.self)
    }

    public func currentUser() async throws(NebulaError) -> User {
        try await request(client, .currentUser, as: User.self)
    }

    public func getUser(username: String) async throws(NebulaError) -> User {
        try await request(client, .getUser(username: username), as: User.self)
    }

    public func updateUser(_ body: UpdateUserBody, username: String) async throws(NebulaError) -> User {
        try await request(client, .updateUser(username: username, body: body), as: User.self)
    }

    public func banUser(username: String, banType: BanType) async throws(NebulaError) -> User {
        try await request(client, .banUser(username: username, banType: banType), as: User.self)
    }
}