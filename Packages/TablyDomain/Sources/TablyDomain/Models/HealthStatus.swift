import Foundation

/// `GET /api/v1/status` — server health. Modeled from the documented shape;
/// region/commit fields are optional to tolerate local-vs-prod differences.
public struct HealthStatus: Codable, Sendable, Hashable {
    public let updatedAt: Date
    public let dependencies: Dependencies

    public init(updatedAt: Date, dependencies: Dependencies) {
        self.updatedAt = updatedAt
        self.dependencies = dependencies
    }

    public struct Dependencies: Codable, Sendable, Hashable {
        public let database: Database
        public let webserver: Webserver

        public init(database: Database, webserver: Webserver) {
            self.database = database
            self.webserver = webserver
        }
    }

    public struct Database: Codable, Sendable, Hashable {
        public let status: String
        public let maxConnections: Int
        public let openedConnections: Int
        public let latency: Latency
        public let version: String

        public init(status: String, maxConnections: Int, openedConnections: Int, latency: Latency, version: String) {
            self.status = status
            self.maxConnections = maxConnections
            self.openedConnections = openedConnections
            self.latency = latency
            self.version = version
        }
    }

    public struct Latency: Codable, Sendable, Hashable {
        public let firstQuery: Double
        public let secondQuery: Double
        public let thirdQuery: Double

        public init(firstQuery: Double, secondQuery: Double, thirdQuery: Double) {
            self.firstQuery = firstQuery
            self.secondQuery = secondQuery
            self.thirdQuery = thirdQuery
        }
    }

    public struct Webserver: Codable, Sendable, Hashable {
        public let status: String
        public let provider: String
        public let environment: String
        public let awsRegion: String?
        public let vercelRegion: String?
        public let timezone: String?
        public let lastCommitAuthor: String?
        public let lastCommitMessage: String?
        public let lastCommitMessageSha: String?
        public let version: String

        public init(
            status: String,
            provider: String,
            environment: String,
            awsRegion: String? = nil,
            vercelRegion: String? = nil,
            timezone: String? = nil,
            lastCommitAuthor: String? = nil,
            lastCommitMessage: String? = nil,
            lastCommitMessageSha: String? = nil,
            version: String
        ) {
            self.status = status
            self.provider = provider
            self.environment = environment
            self.awsRegion = awsRegion
            self.vercelRegion = vercelRegion
            self.timezone = timezone
            self.lastCommitAuthor = lastCommitAuthor
            self.lastCommitMessage = lastCommitMessage
            self.lastCommitMessageSha = lastCommitMessageSha
            self.version = version
        }
    }
}