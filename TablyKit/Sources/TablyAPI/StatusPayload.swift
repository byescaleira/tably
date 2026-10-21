import Foundation

public struct StatusPayload: Decodable, Equatable, Sendable {
    public let updatedAt: Date?
    public let dependencies: Dependencies?

    public struct Dependencies: Decodable, Equatable, Sendable {
        public let database: Database?
        public let webserver: Webserver?
    }

    public struct Database: Decodable, Equatable, Sendable {
        public let status: String?
        public let maxConnections: Int?
        public let openedConnections: Int?
        public let latency: Latency?
        public let version: String?
    }

    public struct Latency: Decodable, Equatable, Sendable {
        public let firstQuery: Double?
        public let secondQuery: Double?
        public let thirdQuery: Double?
    }

    public struct Webserver: Decodable, Equatable, Sendable {
        public let status: String?
        public let provider: String?
        public let environment: String?
        public let awsRegion: String?
        public let vercelRegion: String?
        public let timezone: String?
        public let lastCommitAuthor: String?
        public let lastCommitMessage: String?
        public let lastCommitMessageSha: String?
        public let version: String?
    }
}
