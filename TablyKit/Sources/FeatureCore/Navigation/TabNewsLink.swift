import Foundation
import TablyDomain

public enum TabNewsLink {
    public static let hosts: Set<String> = ["tabnews.com.br", "www.tabnews.com.br"]
    public static let reservedPaths: Set<String> = [
        "api", "cadastro", "interface", "login", "moderacao", "museu", "pagina", "perfil",
        "publicar", "recentes", "rss", "status", "termos-de-uso",
    ]
    static let profilePages: Set<String> = ["conteudos", "comentarios", "classificados"]

    public static func route(for url: URL) -> Route? {
        guard let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http",
            let host = url.host(percentEncoded: false)?.lowercased(), hosts.contains(host)
        else { return nil }
        return route(path: url.pathComponents.filter { $0 != "/" })
    }

    public static func route(path: [String]) -> Route? {
        guard let username = path.first, AccountRules.isUsername(username),
            !reservedPaths.contains(username.lowercased())
        else { return nil }
        guard path.count > 1, !profilePages.contains(path[1].lowercased()) else {
            return .person(username: username)
        }
        return .publication(PublicationReference(username: username, slug: path[1]))
    }
}
