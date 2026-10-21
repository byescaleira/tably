import Foundation
import TablyDomain

public enum TabNewsLink {
    public static let hosts: Set<String> = ["tabnews.com.br", "www.tabnews.com.br"]
    public static let reservedPaths: Set<String> = [
        "api", "cadastro", "interface", "login", "moderacao", "museu", "pagina", "perfil",
        "publicar", "recentes", "rss", "status", "termos-de-uso",
    ]
    static let profilePages: Set<String> = ["conteudos", "comentarios", "classificados"]
    static let usernameLength = 3...30

    public static func route(for url: URL) -> Route? {
        guard let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http",
            let host = url.host(percentEncoded: false)?.lowercased(), hosts.contains(host)
        else { return nil }
        return route(path: url.pathComponents.filter { $0 != "/" })
    }

    public static func route(path: [String]) -> Route? {
        guard let username = path.first, isUsername(username),
            !reservedPaths.contains(username.lowercased())
        else { return nil }
        guard path.count > 1, !profilePages.contains(path[1].lowercased()) else {
            return .person(username: username)
        }
        return .publication(PublicationReference(username: username, slug: path[1]))
    }

    static func isUsername(_ text: String) -> Bool {
        usernameLength.contains(text.count)
            && text.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) }
    }
}
