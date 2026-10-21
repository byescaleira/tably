import Foundation

public enum Capability: String, CaseIterable, Hashable, Sendable {
    case post, comment, edit, vote, editProfile, moderate, nuked
}
