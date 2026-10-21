import Foundation

enum EmojiShortcodes {
    static let table: [String: String] = {
        guard
            let url = Bundle.module.url(
                forResource: "gemoji", withExtension: "json", subdirectory: "Resources"),
            let data = try? Data(contentsOf: url),
            let table = try? JSONDecoder().decode([String: String].self, from: data)
        else { return [:] }
        return table
    }()
}
