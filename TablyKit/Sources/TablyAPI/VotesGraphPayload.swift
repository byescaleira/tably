import Foundation

public struct VotesGraphPayload: Decodable, Equatable, Sendable {
    public let updatedAt: Date?
    public let votesGraph: Graph?

    public struct Graph: Decodable, Equatable, Sendable {
        public let nodes: [Node]?
        public let edges: [Edge]?
    }

    public struct Node: Decodable, Equatable, Sendable {
        public let id: FlexibleValue?
        public let group: String?
        public let username: String?
        public let votes: Int?
    }

    public struct Edge: Decodable, Equatable, Sendable {
        public let id: FlexibleValue?
        public let from: FlexibleValue?
        public let to: FlexibleValue?
        public let type: String?
        public let value: Int?
    }
}
