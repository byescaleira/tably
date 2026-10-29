# Fontes (histórico)

Congelada em 29/10/2026; a verdade atual está em [`spdd/prompt/TBL-011-202610291901-[Codify]-sources-rss-and-atom.md`](../spdd/prompt/TBL-011-202610291901-[Codify]-sources-rss-and-atom.md).

As outras fontes de informação do Tably: feeds RSS e Atom que a pessoa adiciona, separados do TabNews e complementares a ele. O TabNews continua sendo a parte principal; as fontes são a base de apoio. As decisões ficam em [decisions.md](decisions.md); o que sobrar, em [backlog.md](backlog.md).

## Decisões do usuário (24/10/2026)

- **Lugar:** a aba Feed troca entre **TabNews** e **Fontes** pelo menu do título (o controle segmentado foi recusado pelo usuário em 24/10/2026). O TabNews é o padrão. O Início ganha uma seção pequena, "From Your Sources". Não há aba nova, porque a barra já tem 4 abas e a Busca.
- **Leitura:** o artigo abre no leitor do Tably, com o mesmo visual dos posts, e tem um botão para abrir o site. Quando o feed só traz um resumo, a tela mostra o resumo e o botão.
- **Plano:** é grátis até 3 fontes, sem limite no Tably Pro. Enquanto a loja da fase 11 não existe, o Pro é a flag `pro`. No Pro, a lista de fontes também sincroniza pelo iCloud, como a Biblioteca.
- **Adicionar:**
  - colar o endereço do site ou do feed (o app acha o RSS do site sozinho);
  - escolher numa lista curta de sugestões de tecnologia, em português e em inglês;
  - importar um arquivo OPML de outro leitor.
- **Busca:** a aba Busca passa a ser a aba de destaque, separada à direita da barra, no lugar onde ficava a aba Você.

## O que a pessoa vê

| Lugar | Conteúdo |
| --- | --- |
| Feed › Fontes | Os artigos de todas as fontes, do mais novo ao mais antigo. Cada linha mostra o nome da fonte, o tempo, o título e o resumo em duas linhas. Na barra ficam o `+` para adicionar fonte e "Manage Sources". Puxar para baixo atualiza (⌘R no Mac). Sem fontes, um estado vazio com exemplo e "Add Source" |
| Adicionar fonte (folha) | Campo "Website or feed address" e o botão "Add". Embaixo, "Suggestions" com as fontes sugeridas, cada uma adicionada com um toque, e "Import OPML". No limite grátis, o rodapé diz "Free includes 3 sources. Tably Pro has no limit." e o botão fica desligado |
| Gerenciar fontes | A lista de fontes (nome, endereço, quantidade de artigos), com remover por deslizar e menu. Também "Add Source" e "Import OPML" |
| Artigo | Título, fonte, autor e data; o conteúdo em markdown (o HTML do feed é convertido); "Open Website". Sem conteúdo, o resumo e "Open Website" |
| Início | "From Your Sources" com os 3 artigos mais novos e "See All", que abre Feed › Fontes. A seção só aparece quando há fontes |
| Apple TV | Lê as fontes e os artigos (sincronizados pelo iCloud no Pro), sem adicionar nem remover |

## Arquitetura

- **Domínio (`TablyDomain/Sources`):**
  - `Source`: `id`, `title`, `feedURL`, `siteURL`, `addedAt`;
  - `SourceArticle`: `id`, `sourceID`, `title`, `link`, `author`, `publishedAt`, `summary`, `content` (markdown);
  - `SourceStore`, para listar, adicionar e remover fontes;
  - `SourceReader`, para buscar um feed e descobrir o feed de um site;
  - `MemorySourceStore` e `MemorySourceReader`, para os testes.
- **Dados (`TablyData/Sources`):**
  - `FeedParser`: RSS 2.0 e Atom com `XMLParser`, aceitando `content:encoded`, `dc:creator` e as várias formas de data;
  - `FeedDiscovery`: lê o `<link rel="alternate" type="application/rss+xml|atom+xml">` do HTML;
  - `HTMLMarkdown`: converte o HTML do conteúdo para o markdown do Tably (parágrafos, títulos, ênfase, links, listas, citações, código e imagens), descarta scripts e estilos e decodifica as entidades;
  - `NetworkSourceReader`, com `URLSession`;
  - `SourceEntity` na Biblioteca (sincronizada no Pro);
  - os artigos ficam em cache no `CacheStore`, para ler sem rede.
- **Feature (`FeatureSources`):** `SourcesModel` (artigos juntos, atualizar, remover, limite), `AddSourceModel` (endereço, descoberta, sugestões, OPML) e as telas. A rota `.article(SourceArticle)` leva o artigo inteiro (o feed não tem endereço para buscar um artigo sozinho) e abre o leitor, inclusive na coluna larga do iPad e do Mac.
- **Feed:** o `AppShell` monta o menu do título (`FeedKind`, `toolbarTitleMenu`; na TV, um botão de menu no topo) da aba Feed e alterna entre a tela do TabNews e a de Fontes. A escolha fica lembrada.

## Sugestões

| Fonte | Idioma | Feed |
| --- | --- | --- |
| Tecnoblog | pt-BR | https://tecnoblog.net/feed/ |
| Canaltech | pt-BR | https://canaltech.com.br/rss/ |
| Diolinux | pt-BR | https://diolinux.com.br/feed |
| InfoQ Brasil | pt-BR | https://www.infoq.com/br/feed |
| Swift.org Blog | en | https://www.swift.org/atom.xml |
| Apple Developer News | en | https://developer.apple.com/news/rss/news.rss |
| GitHub Blog | en | https://github.blog/feed/ |
| Hacker News | en | https://hnrss.org/frontpage |

As sugestões são endereços públicos verificados em 24/10/2026. Os nomes são os títulos dos próprios feeds, e o Tably não diz que tem parceria com nenhum deles.

## Testes

- **Swift Testing:**
  - `FeedParserTests` (RSS, Atom, datas, `content:encoded`, feed malformado);
  - `FeedDiscoveryTests`;
  - `HTMLMarkdownTests`;
  - `SourcesModelTests` (juntar e ordenar, limite grátis, Pro sem limite, remover, offline com cache);
  - `AddSourceModelTests` (endereço inválido, site sem feed, duplicada, OPML);
  - `NavigationTests` (a rota do artigo abre ao lado).
- **Interface:** `SourcesTests` (adicionar uma sugestão, ver os artigos, abrir um artigo e voltar), com capturas no claro e no escuro AX3.
