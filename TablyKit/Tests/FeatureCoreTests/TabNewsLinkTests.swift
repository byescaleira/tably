import FeatureCore
import Foundation
import TablyDomain
import Testing

struct TabNewsLinkTests {
    @Test(arguments: [
        (
            "https://www.tabnews.com.br/filipe/como-aprendi-swift",
            Route.publication(PublicationReference(username: "filipe", slug: "como-aprendi-swift"))
        ),
        ("https://tabnews.com.br/filipe", Route.person(username: "filipe")),
        ("https://www.tabnews.com.br/filipe/conteudos/2", Route.person(username: "filipe")),
        ("https://www.tabnews.com.br/filipe/comentarios", Route.person(username: "filipe")),
    ])
    func opensTabNewsAddressesInTheApp(link: String, route: Route) throws {
        #expect(TabNewsLink.route(for: try #require(URL(string: link))) == route)
    }

    @Test(arguments: [
        "https://www.tabnews.com.br/", "https://www.tabnews.com.br/recentes",
        "https://www.tabnews.com.br/recentes/pagina/2", "https://www.tabnews.com.br/publicar",
        "https://github.com/filipe/repo", "mailto:contato@tabnews.com.br",
        "https://www.tabnews.com.br/rss", "https://www.tabnews.com.br/rss.xml",
        "https://www.tabnews.com.br/favicon.ico", "https://www.tabnews.com.br/ab",
    ])
    func leavesTheRestToTheSystem(link: String) throws {
        #expect(TabNewsLink.route(for: try #require(URL(string: link))) == nil)
    }
}
