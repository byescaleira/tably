import Foundation

public enum EventKind: String, FallbackDecodable, Sendable {
    case createUser = "create:user"
    case updateUser = "update:user"
    case banUser = "ban:user"
    case createRootContent = "create:content:text_root"
    case createChildContent = "create:content:text_child"
    case updateRootContent = "update:content:text_root"
    case updateChildContent = "update:content:text_child"
    case updateContentTabcoins = "update:content:tabcoins"
    case firewallBlockUsers = "firewall:block_users"
    case firewallBlockRootContents = "firewall:block_contents:text_root"
    case firewallBlockChildContents = "firewall:block_contents:text_child"
    case moderationBlockUsers = "moderation:block_users"
    case moderationBlockRootContents = "moderation:block_contents:text_root"
    case moderationBlockChildContents = "moderation:block_contents:text_child"
    case moderationUnblockUsers = "moderation:unblock_users"
    case moderationUnblockRootContents = "moderation:unblock_contents:text_root"
    case moderationUnblockChildContents = "moderation:unblock_contents:text_child"
    case rewardUserTabcoins = "reward:user:tabcoins"
    case systemUpdateTabcoins = "system:update:tabcoins"
    case unknown

    public static let fallback = EventKind.unknown
}
