import Foundation

public enum AccountRules {
    public static let emailLength = 7...254
    public static let passwordLength = 8...72

    public static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public static func isEmail(_ text: String) -> Bool {
        let email = trimmed(text)
        guard emailLength.contains(email.count), !email.contains(where: \.isWhitespace) else {
            return false
        }
        let parts = email.split(separator: "@", omittingEmptySubsequences: false)
        return parts.count == 2 && !parts[0].isEmpty && parts[1].contains(".")
            && !parts[1].hasPrefix(".") && !parts[1].hasSuffix(".")
    }

    public static func isPassword(_ text: String) -> Bool {
        passwordLength.contains(trimmed(text).count)
    }
}
