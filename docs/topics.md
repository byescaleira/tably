# Em alta: nuvem de temas (histórico)

Congelada em 29/10/2026; a verdade atual está em [`spdd/prompt/TBL-012-202610291903-[Codify]-topics-and-search-trending.md`](../spdd/prompt/TBL-012-202610291903-[Codify]-topics-and-search-trending.md).

Pedido do usuário em 24/10/2026: "um pool de palavras sobre os temas mais relevantes com tamanhos proporcionais à relevância".

## Decisões do usuário (24/10/2026)

- **Lugar:** a aba Busca, que hoje é um aviso de "em breve". A nuvem vira a tela dela, com o título "Trending".
- **Base:** posts do TabNews e artigos das Fontes que a pessoa segue.
- **Toque:** abre a lista dos posts e artigos do tema, ordenada por relevância. A Busca empilha as telas, como o Início e os Ajustes, inclusive no iPad e no Mac.
- **Período:** um menu na barra com 24 horas, 7 dias (padrão) e 30 dias. A escolha fica lembrada.

## Como os temas saem

O TabNews não tem tags, e a API não tem busca. Então o app monta os temas no aparelho:

1. **Coleta:**
   - **Posts do TabNews:** busca os posts raiz por `strategy=new`, 100 por página, até passar do começo do período. O limite é de 3 páginas para 24 horas, 10 para 7 dias e 20 para 30 dias. Essas páginas não entram no cache de páginas do Feed (`FeedQuery.isCached = false`), para não expulsar o que a pessoa leu. Os posts de cada período ficam numa entrada própria do `CacheStore` (`topics`, até 3), lida sem rede.
   - **Artigos das Fontes:** usa os do período que o `SourceLibrary` já tem.
2. **Termos:**
   - **De onde:** do título de cada post ou artigo, mais o resumo dos artigos.
   - **O que vira termo:** o `NLTagger` (NaturalLanguage, pt e en) separa as palavras, e ficam os substantivos, os nomes próprios e as siglas.
   - **O que sai:** stopwords em pt e en, números, palavras com uma letra só, verbos comuns de título ("como", "fiz", "criei"…) e gerúndios e formas verbais comuns em português, porque o `NLTagger` nem sempre classifica o português.
   - **Expressões:** uma lista curta de expressões conhecidas ("open source", "Claude Code", "banco de dados"…) vira um termo só, em qualquer grafia.
   - **Agrupamento:** as formas são juntadas sem maiúsculas nem acentos. A forma exibida é a mais frequente ("IA", "Swift", "PHP").
3. **Relevância de um termo:**
   - **Peso de cada post:** `1 + ln(1 + tabcoins positivos) + 0,5 · ln(1 + comentários)`, para que um post muito votado pese mais sem engolir os outros.
   - **Peso de cada artigo:** 1.
   - **Termo:** soma os pesos dos posts e artigos em que aparece. Cada termo conta uma vez por post.
   - **Corte:** ficam os 40 termos mais relevantes, desde que apareçam em pelo menos 2 itens.
4. **Tamanho:**
   - **Escala:** proporcional à relevância normalizada elevada a 0,75, entre 1× e 2,8× do tamanho base, e o tamanho base acompanha o Dynamic Type. A raiz quadrada deixava os tamanhos parecidos demais.
   - **Tamanhos de acessibilidade:** a escala vai de 1× a 1,6×, para não estourar a largura.

## Telas

- **Trending** (aba Busca):
  - **Nuvem:** os termos em fluxo centralizado (o `FlowLayout` do design system, que ganhou alinhamento ao centro), cada um um botão. Os maiores ficam no meio e os menores nas bordas, alternando antes e depois. O VoiceOver lê pela relevância (`accessibilitySortPriority`).
  - **Cores:** os 5 primeiros na cor do app, o resto em primário e secundário. A ordem de leitura é a da relevância, e a cor nunca é o único sinal.
  - **Rodapé:** explica de onde vêm os temas ("From N posts and M articles in the last 7 days").
  - **Barra:** o menu de período (`calendar`).
  - **Carregando:** uma nuvem de exemplo com `.loading`.
  - **Sem rede:** usa o cache. Sem cache, mostra o `FailureStateView`.
- **Tema** (rota `.topic(Topic)`):
  - **Lista:** posts (`PublicationLink`) e artigos (`SourceArticleLink`) juntos, por peso e depois por data.
  - **Título e cabeçalho:** o título é o termo; o cabeçalho diz quantos itens e o período.
- **Ícones dos temas (29/10/2026):** os temas conhecidos ganham um SF Symbol antes da palavra, na mesma cor e no mesmo tamanho dela, na nuvem e no cabeçalho da lista do tema. Um dicionário curado agrupa as chaves por categoria:
  - IA (`sparkles`), aprendizado de máquina (`brain`);
  - empresas (`building.2`), com a Apple em `apple.logo` (o único logotipo que os SF Symbols oferecem);
  - git (`arrow.triangle.branch`);
  - linguagens, código e open source (`chevron.left.forwardslash.chevron.right`), com o Swift em `swift`;
  - web (`globe`);
  - bancos de dados (`cylinder.split.1x2`);
  - segurança (`lock.shield`);
  - nuvem (`cloud`), containers (`shippingbox`), servidores (`server.rack`), Linux e terminal (`terminal`);
  - mobile (`iphone`).

  Um tema fora do dicionário fica sem ícone. Palavras ambíguas ficam de fora para não errar, como "meta" (que em português é objetivo) e "app" (que pode ser web ou celular). O ícone é decorativo: o VoiceOver continua lendo "IA, 23 posts".
- **Apple TV:** lê a nuvem e o tema, com foco nos botões.
- **VoiceOver:** cada termo é um botão "IA, 23 posts", na ordem da relevância. Existe também o rotor de cabeçalho.
- **Reduzir movimento:** sem cascata na entrada da nuvem.

## Arquitetura

- **`TablyDomain/Topics`:**
  - `Topic` (termo, chave, relevância, contagem);
  - `TopicPeriod` (`day`, `week`, `month`);
  - `TopicExtractor` (NaturalLanguage, puro e testável);
  - `TopicRanking` (pesos e corte).
- **`FeatureSearch`:**
  - `TrendingModel`: coleta, extrai, ordena e guarda por período durante a sessão, com atualização após 15 minutos;
  - `TopicModel` e as telas.
- **`FeatureCore/Topics/TopicSymbol`:** o dicionário de chave para SF Symbol, que normaliza a chave (sem maiúsculas, acentos, espaços, hífens e pontos) antes de procurar.
- **`Route.topic(Topic)`:** abre ao lado na coluna larga, como os posts.
- **Coleta do TabNews:** usa `PublicationRepository.feed(FeedQuery)`, que já existe, sem rota nova.

## Testes

- `TopicTests` (extração e ranking): stopwords, siglas, acentos, expressões só em palavra inteira, plural simples, pesos, corte de 2 itens, top 40, escala de tamanho.
- `TopicSymbolTests`: categorias, normalização da chave, tema sem ícone e todos os símbolos existentes no sistema.
- `TrendingTests` (estado e modelo):
  - coleta até o começo do período e o limite de páginas;
  - junta as Fontes;
  - período lembrado;
  - falha com e sem cache.
- **Teste de interface:** abrir Busca, ver a nuvem, trocar o período, tocar num termo e abrir um post.
