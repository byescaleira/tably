# Leitor e destaque de markdown (como está hoje)

## Requirements

Posts e comentários do TabNews são escritos em markdown, e quem lê precisa vê-los como no site: títulos, listas, tabelas, código com cor, fórmulas, notas e blocos recolhíveis, sem que um texto malformado ou hostil trave o app ou esconda palavras. Quem escreve precisa ver o markdown colorido enquanto digita e ter atalhos de formatação. O `TablyMarkdown` transforma o texto em uma árvore de blocos e trechos, sem interface e sem dependência. O `FeatureCore/Markdown` desenha a árvore em SwiftUI e estiliza o texto-fonte do editor. A decisão de não usar biblioteca externa é de 20/10/2026 (ADR 0002).

Este canvas registra o código como ele é. Cobre o parser de blocos e de trechos, o destaque de código, o realce do texto-fonte (`MarkdownHighlighter`), os atalhos (`MarkdownShortcut`), a extração de textos para tradução e o texto puro, e o desenho em SwiftUI (`MarkdownView`, `MarkdownPart`, `MarkdownText`, `MarkdownSource` e as views de bloco). Ficam em outros canvases: o estado do editor e a folha de escrever (`MarkdownEditorState`, TBL-006), o uso do leitor nas telas de post, comentário, perfil e artigo (TBL-004, TBL-005, TBL-011) e a tradução em si (TBL-004).

Definição de pronto:

- **Given** o texto vazio ou só com espaços, quebras e tabulações **When** `MarkdownParser.parse` roda **Then** o documento não tem blocos (`DefinitionTests.anEmptyDocumentHasNoBlocks`).
- **Given** títulos `# Título`, `###### Seis`, `## Fechado ##`, `#` sozinho, `### Termina em C#` e `   # Recuado` **When** o parser lê **Then** são `heading` de nível 1, 6, 2, 1 (vazio), 3 e 1; `#Sem espaço`, `####### Sete` e `    # Código` não são título; `Título` seguido de `===` ou `---` é título nível 1 e 2 (`HeadingTests.readsATXHeadings`, `rejectsWhatIsNotAHeading`, `readsSetextHeadings`).
- **Given** linhas `***`, `---`, `___`, `- - -` ou ` * * * ` **When** o parser lê **Then** cada uma é `.rule`; uma lista `- um` seguida de `* * *` termina a lista e vira regra (`HeadingTests.readsThematicBreaks`, `ListTests.aRuleIsNotAListItem`).
- **Given** quebras `\r\n`, `\r` e tabulação **When** o parser normaliza **Then** `Um\r\nDois\rTrês` vira o parágrafo `Um\nDois\nTrês` e `\tcódigo` vira código (`HeadingTests.normalizesLineEndingsAndTabs`).
- **Given** a lista `3. três` e `4. quatro` **When** o parser lê **Then** a lista é ordenada e começa em 3; itens separados por linha em branco tornam a lista espaçada (`isTight` falso); `- pai` com `  - filho` aninha; `- [ ] fazer`, `- [x] feito` e `- [X] também` viram tarefa aberta, feita e feita; marcadores diferentes começam outra lista; só `1.` interrompe um parágrafo (`Em 2026\n2. não é lista` fica parágrafo) (`ListTests`).
- **Given** cerca de três ou mais `` ` `` ou `~` **When** o parser lê **Then** o bloco guarda a linguagem e o texto cru; uma cerca de quatro só fecha com quatro; cerca aberta vai até o fim; recuo de 4 espaços é código, mas continua um parágrafo em andamento; ` ```mermaid ` guarda a linguagem `mermaid`; `$$` em linha própria abre e fecha `.math("E = mc^2")` (`CodeBlockTests`).
- **Given** a tabela com cabeçalho `Linguagem`, `Ano`, `Nota` e alinhamentos `:--`, `:-:`, `--:` **When** o parser lê **Then** os alinhamentos são `leading`, `center` e `trailing`, as linhas `Swift | 2014 | 10` e `Go | 2009 | 9` ficam como células; linhas curtas são completadas e longas cortadas; `\|` e `|` dentro de código ficam no texto; delimitador de outro tamanho não é tabela (`TableTests`).
- **Given** `> ` no começo da linha **When** o parser lê **Then** vira citação com os blocos dentro, citações aninham, a continuação preguiçosa junta o parágrafo e uma linha em branco encerra (`QuoteTests`).
- **Given** `<details>` com `<summary>Ver <b>mais</b></summary>` e markdown dentro **When** o parser lê **Then** vira `.details` com o título e os blocos de dentro; sem `<summary>` o título é vazio; `</details>` dentro de bloco de código ou de código em linha não fecha o cartão; outros blocos HTML (`<div>`, comentário `<!-- -->`, `<br>` sozinho) viram o próprio conteúdo ou somem (`DetailsTests`, `RobustnessTests.aClosingDetailsInsideCodeDoesNotCloseTheCard`, `DefinitionTests.anHTMLBlockRunsUntilABlankLine`).
- **Given** o texto `Lançou :rocket: hoje :tada: :naoexiste:` **When** o parser lê **Then** vira `Lançou 🚀 hoje 🎉 :naoexiste:`, e `` `:rocket:` `` fica como código; as 1.913 chaves vêm de `Emoji/gemoji.json` (`TextTests.turnsShortcodesIntoEmoji`).
- **Given** `H<sub>2</sub>O e x<sup>2</sup>`, `<b>`, `<i>`, `<del>`, `<mark>`, `<br>`, `<img>` e `<a href>` **When** o parser lê **Then** viram `lowered`, `raised`, `strong`, `emphasis`, `strikethrough`, `highlight`, `lineBreak`, `image` e `link`; `<span class="x">texto</span>` perde a tag e mantém "texto"; `se a < b então` fica texto (`TextTests`).
- **Given** `\*não é ênfase\*` e `&amp; &lt;b&gt; &#169; &#x1F680; &naoexiste;` **When** o parser lê **Then** o escape e as entidades viram `*não é ênfase*` e `& <b> © 🚀 &naoexiste;` (`TextTests.unescapesPunctuation`, `decodesEntities`).
- **Given** `$x^2$` e `$$E=mc^2$$` no meio do texto **When** o parser lê **Then** viram `.math("x^2")` e `.math("E=mc^2")`; "entre R$ 3 e R$ 5", "R$3 e R$5", "custa $ 10 ou $ 20" e "\$5 e \$6" não têm fórmula; `3$2x$` é o texto "3" e a fórmula "2x" (`CodeAndMathTests`).
- **Given** `[TabNews](https://www.tabnews.com.br "Site")`, referências `[Completo][site]`, `[site][]` e `[site]` com definição depois, `<https://...>`, e-mail entre `<>`, `www.tabnews.com.br`, e-mail solto no texto e endereços soltos **When** o parser lê **Then** viram link com o destino certo (`www.` vira `http://www.`, e-mail vira `mailto:`); a pontuação final sai do link; parênteses balanceados ficam; referência desconhecida e `[^x]` sem nota ficam texto; um link não contém outro link; `![logo do *TabNews*](...)` vira imagem com alt "logo do TabNews" (`LinkTests`).
- **Given** `Texto[^1].` com `[^1]: Primeira nota` e `[^b]: Segunda` **When** o parser lê **Then** o documento tem uma nota "1" com a continuação e outra "b", na ordem, e o texto leva `footnoteReference("1")`; os números das notas saem em `footnoteNumbers` (`DefinitionTests.collectsFootnotesInOrder`, `MarkdownTextTests.numbersFootnotesAndListItems`).
- **Given** aninhamento de 500 citações, 200 `<details>`, 500 `<b>` ou 3.300 pares de `*a ` **When** o parser lê **Then** para em 32 níveis, mantém o texto e termina; uma sequência de 100 `*` é texto; `<script>`, `<style>`, `<iframe>` e o que vem dentro nunca aparece, nem a 40 níveis de `<b>` (`RobustnessTests`).
- **Given** 17 entradas hostis (por exemplo 20.000 `[`, 20.000 `` ` ``, 7.000 `<b>`, 3.000 `<details>`) e um post de 20.000 caracteres **When** o parser roda **Then** cada um termina em menos de 2 segundos (`RobustnessTests.pathologicalInputsParseQuickly`, `DetailsTests.parsesALongPostQuickly`).
- **Given** o código `let nome: String = "Tably" + 42` em `swift` **When** `CodeHighlighter.tokens` roda **Then** as fichas coloridas são `keyword` "let", `type` "String", `string` e `number` "42"; comentários de linha e de bloco, `#` no Python e `--` no SQL são `comment`; linguagem `nil`, vazia, `brainfuck` ou `texto` fica sem cor; o texto concatenado das fichas é sempre o código original, inclusive com `@`, `²` e `¹²³` (`CodeHighlighterTests`, `RobustnessTests.highlightingAlwaysEndsAndKeepsEveryCharacter`).
- **Given** o texto cru do editor `Um **forte**, um *leve*, um _outro_ e ~~velho~~.` **When** `MarkdownHighlighter.spans` roda **Then** acha `strong` "forte", `emphasis` "leve" e "outro", `strikethrough` "velho" e 8 marcadores; `snake_case_name` não tem trecho; `**não negrito**` dentro de crases só é `code`; `## Como aprendi Swift` é `heading(2)` com o marcador `## `; a cerca ` ```python ` é um bloco com `codeToken(.keyword)` "import" e `codeToken(.comment)` "# um"; os deslocamentos são em bytes UTF-8 mesmo com acentos e `\r\n` (`SourceHighlightTests`).
- **Given** o texto "Olá mundo" com a seleção 5..<10 **When** `MarkdownShortcut.bold` se aplica **Then** o texto é `Olá **mundo**` com "mundo" ainda selecionado; com seleção vazia, `italic` sobre "Oi " põe o cursor na posição 4 entre as marcas; `heading` sobre a linha 2 de "Um\nDois" dá `Um\n## Dois`; `list` sobre tudo dá `- Um\n- Dois`; `link` sobre "site" dá `[site](https://)` com `https://` selecionado; `code` em "Veja" dá `Veja\n```\n\n```` com o cursor na posição 9; seleção além do fim é recortada (`ShortcutTests`).
- **Given** o documento `# Como eu uso` com um parágrafo, código, tabela e link **When** `translatableTexts` roda **Then** devolve só as palavras escritas por pessoas ("Como eu uso", "Rode", "e veja", "o guia", "Nome", "Uso", "Tably"), nunca código nem endereço; `Isso é **muito** importante.` vira uma frase só; `translated(_:)` mantém a estrutura e, se faltar tradução, mantém o original (`TranslationTests`).
- **Given** `**Olá** [mundo](https://x.com) `código`` **When** `plainText` roda **Then** devolve "Olá mundo código" (`TextTests.plainTextJoinsEverything`, `PlainTextTests`).
- **Given** um link `[site](https://www.tabnews.com.br)` e outro `[clique](javascript:alert(1))` **When** `MarkdownText.attributed` monta o texto **Then** o primeiro leva o endereço e o segundo mostra "clique" sem link; só `http`, `https` e `mailto` abrem; `ftp://exemplo.com`, `tably://home` e "sem esquema" não; imagens só carregam de `http` e `https` (`MarkdownTextTests.linksOnlyOpenableAddresses`, `opensWebAndMailAddresses`, `refusesEverythingElse`, `loadsImagesOnlyFromTheWeb`).
- **Given** o texto `*a* **b** `c` d` **When** `MarkdownText.attributed` monta o texto **Then** são 6 trechos e 4 fontes distintas, só o código tem fundo, e o tachado mantém a fonte normal (`MarkdownTextTests.givesItalicBoldAndCodeTheirOwnFont`, `strikesThroughKeepingTheRegularFont`).
- **Given** o código `let nome = "Tably"` em `swift` **When** `MarkdownText.highlighted` monta **Then** as cores são `retroDenim` e `retroTeal`, `comment` é `secondary` e `plain` não tem cor (`MarkdownTextTests.colorsCodeFromTheDesignSystem`).
- **Given** um bloco `mermaid` **When** a tela escolhe o título **Then** é "Diagram" (`Mermaid` com maiúscula também), um bloco de fórmula é "Formula", uma linguagem qualquer é ela mesma e sem linguagem não há título (`MarkdownTextTests.namesCodeBlocksAndDiagrams`).
- **Given** a tabela com cabeçalho `Linguagem`, `Ano` e uma coluna vazia **When** o VoiceOver lê uma linha **Then** a linha do cabeçalho é "Linguagem, Ano, " e a de dados "Linguagem: Swift, Ano: 2014, x"; alinhamento fora do intervalo cai em `leading` (`MarkdownTextTests.readsTableRowsWithTheirHeaders`, `alignsTableColumns`).
- **Given** um parágrafo só de imagens e quebras **When** a tela decide **Then** desenha as imagens em coluna; com texto junto, mostra o texto alternativo em itálico (`MarkdownTextTests.knowsAParagraphOfImagesOnly`).
- **Given** um bloco `.details` **When** a Apple TV decide o foco **Then** o bloco não recebe foco (o botão já recebe), e os outros blocos recebem (`MarkdownTextTests.colorsCodeFromTheDesignSystem`, `Tably/TablyUITests/MarkdownRemoteTests` no simulador da Apple TV).

## Entities

```mermaid
classDiagram
  class MarkdownParser {
    <<enum>>
    +parse(text) MarkdownDocument
  }
  class MarkdownDocument {
    +MarkdownBlock[] blocks
    +MarkdownFootnote[] footnotes
    +footnoteNumbers
    +plainText
    +translatableTexts
    +translated(translations) MarkdownDocument
  }
  class MarkdownFootnote {
    +String label
    +MarkdownBlock[] blocks
  }
  class MarkdownBlock {
    <<enum>>
    heading(level, content)
    paragraph(content)
    quote(blocks)
    list(MarkdownList)
    code(language, text)
    math(text)
    table(MarkdownTable)
    rule
    html(text)
    details(summary, blocks)
  }
  class MarkdownInline {
    <<enum>>
    text
    emphasis
    strong
    strikethrough
    code
    link(destination, title, content)
    image(source, title, alt)
    lineBreak
    footnoteReference
    math
    raised
    lowered
    highlight
    keyboard
  }
  class MarkdownList {
    +Bool ordered
    +Int start
    +Bool isTight
    +MarkdownListItem[] items
  }
  class MarkdownListItem {
    +Task task
    +MarkdownBlock[] blocks
  }
  class MarkdownTable {
    +Alignment[] alignments
    +header
    +rows
  }
  class CodeHighlighter {
    <<enum>>
    +tokens(code, language) CodeToken[]
  }
  class CodeToken {
    +Kind kind
    +String text
  }
  class MarkdownHighlighter {
    <<enum>>
    +spans(text) MarkdownSpan[]
  }
  class MarkdownSpan {
    +Kind kind
    +Range~Int~ range
  }
  class MarkdownShortcut {
    <<enum>>
    +applied(text, selection) Edit
  }
  class MarkdownView
  class MarkdownPart
  class MarkdownText {
    <<enum>>
    +attributed(inlines) AttributedString
    +highlighted(code, language) AttributedString
    +url(destination) URL
  }
  class MarkdownSource {
    <<enum>>
    +styled(text, tint) AttributedString
    +restyle(text, tint)
  }
  MarkdownParser --> MarkdownDocument
  MarkdownDocument --> MarkdownBlock
  MarkdownDocument --> MarkdownFootnote
  MarkdownBlock --> MarkdownInline
  MarkdownBlock --> MarkdownList
  MarkdownBlock --> MarkdownTable
  MarkdownList --> MarkdownListItem
  CodeHighlighter --> CodeToken
  MarkdownHighlighter --> MarkdownSpan
  MarkdownSpan --> CodeToken
  MarkdownView --> MarkdownDocument
  MarkdownPart --> MarkdownDocument
  MarkdownView ..> MarkdownText
  MarkdownSource --> MarkdownHighlighter
  MarkdownText --> CodeHighlighter
```

- **`MarkdownDocument`, `MarkdownBlock`, `MarkdownInline`, `MarkdownList`, `MarkdownListItem`, `MarkdownTable`, `MarkdownFootnote`:** a árvore. Todos são `Hashable` e `Sendable`, para o model guardar e comparar. `MarkdownBlock.html` só existe antes da resolução dos trechos, e o resolvedor o troca por parágrafo.
- **`CodeHighlighter`, `CodeToken`:** separa `plain`, `keyword`, `type`, `string`, `number` e `comment` para 17 famílias de linguagem (Swift, JavaScript e TypeScript, Python, Java, Kotlin, C#, Go, Rust, C e C++, PHP, Ruby, shell, YAML e Dockerfile, SQL, JSON, CSS e HTML e XML).
- **`MarkdownHighlighter`, `MarkdownSpan`:** realce do texto-fonte do editor, com intervalos em bytes UTF-8.
- **`MarkdownShortcut`:** os 7 atalhos do editor (`heading`, `bold`, `italic`, `link`, `list`, `quote`, `code`) e a `Edit` com o texto novo e a seleção seguinte.
- **`MarkdownView`, `MarkdownPart`:** `MarkdownView` desenha o documento inteiro numa `LazyVStack` com as notas no fim; `MarkdownPart` desenha um bloco por índice (ou as notas, com índice `nil`), para a leitura em páginas.
- **`MarkdownText`:** funções puras que montam `AttributedString`, validam endereços e escolhem rótulos de acessibilidade.
- **`MarkdownSource`:** estiliza o texto-fonte do editor a partir dos trechos do `MarkdownHighlighter`.

## Approach

1. **Estratégia da solução:** o `TablyMarkdown` é um alvo sem dependências que só produz a árvore (`MarkdownParser.parse(_:)`, puro e `Sendable`); o `FeatureCore` a desenha. O parser lê em duas passagens: `BlockParser` (blocos, contêineres, folhas) e `InlineResolver`/`InlineParser` (trechos, ênfase por delimitadores do CommonMark, links, HTML em linha). O destaque do editor é um segundo leitor, mais simples, que varre linha a linha em bytes (`MarkdownHighlighter`, `SourceBlockScanner`, `SourceInlineScanner`) e não gera árvore.
2. **Decisões** (datas em `docs/decisions.md`):
   - **Leitor próprio, sem dependência** (20/10/2026; ADR 0002): o markdown é o do TabNews (ByteMD com `gfm`, `breaks`, `gemoji`, `math`, `highlight` e `mermaid`, sanitizado), não um dialeto.
   - **Parser sem interface, desenho sem parser** (21/10/2026): cada lado é testado sozinho.
   - **Nunca quebra, nunca some texto** (21/10/2026): markdown malformado vira texto; das tags HTML só as simples são interpretadas; `<script>`, `<style>`, `<iframe>`, `<textarea>`, `<noscript>` e `<template>` e o conteúdo deles nunca aparecem.
   - **Entrada hostil termina rápido** (21/10/2026): aninhamento até 32 níveis (`ParseContext.maximumDepth`), rótulos de link e nota até 999 caracteres, sequências de mais de 32 marcadores ou de mais de 2 `~` são texto, padrões compilados uma vez por documento (`Patterns`).
   - **O leitor segue o design system** (21/10/2026): tipografia, espaços, raios e cores por tokens do `TablyDesignSystem`; as cores de código são a paleta retrô (`retroDenim`, `retroPlum`, `retroTeal`, `retroBrown`).
   - **Post longo preguiçoso** (21/10/2026): `LazyVStack` no topo e o parse fora da main actor, feito pelos models com `Task.detached` (por exemplo `ContentModel.load`).
   - **Apple TV** (21/10/2026; ADR 0004): coluna de leitura de 1100 pt, código e tabela quebram linha em vez de rolar, blocos focáveis para o controle remoto, texto não selecionável; links aparecem mas a TV não tem navegador.
   - **Fórmula em linha pela regra do TabNews** (21/10/2026): não é fórmula se o conteúdo começa ou termina com espaço, nem se o `$` está colado numa letra e o conteúdo começa com dígito e tem letra.
   - **Realce do texto-fonte no editor** (24/10/2026): `MarkdownHighlighter` e `MarkdownShortcut` no `TablyMarkdown`, `MarkdownSource` no `FeatureCore`; não é o parser completo (sem definições de link, notas, tabelas nem HTML).
   - **Texto traduzível separado** (22/10/2026; ADR 0007): `translatableTexts` e `translated(_:)` percorrem a árvore em ordem e deixam código e endereços intactos; a tradução em si é do framework Translation (TBL-004).
3. **Tratamento de erros:** o parser não lança erro: toda entrada produz um documento. Construção inválida vira texto comum, referência desconhecida fica como veio, aninhamento acima de 32 vira parágrafo com o texto cru. O pacote de emoji que não carrega deixa a tabela vazia e os `:nome:` ficam como texto. Imagem que não carrega mostra o texto alternativo. Endereço com esquema não permitido mostra o texto sem link.
4. **Riscos:**
   - Entrada de 20.000 caracteres pode ser patológica → profundidade máxima, limites de rótulo, buscas pré-calculadas e 17 entradas hostis nos testes com teto de 2 s.
   - Divergência entre o realce do editor e o leitor → o realce reaproveita as regras de bloco (`BlockSyntax`) e é só visual; o que vai ao TabNews é sempre o texto cru.
   - O leitor difere do site em casos de borda → o contrato é o CommonMark mais as extensões do TabNews, conferido por testes com posts no formato do TabNews.
5. **Known divergences** (do playbook `byescaleira-sdd`; nada foi corrigido):
   - **Fonte arredondada:** `MarkdownText.Run.font` usa `design: .rounded` no texto comum, `MarkdownSource.Style.font` faz o mesmo, `MarkdownPreviewScreen` aplica `.fontDesign(.rounded)`, e os testes `MarkdownTextTests` e `MarkdownEditorStateTests` afirmam `.rounded`; os blocos aplicam `.fontDesign(nil)` para não herdar o da tela. Contraria a regra de ênfase em Bricolage Grotesque; é a exceção `display-font` do ADR 0010, com saída na fase B.
   - **Lógica de apresentação fora do model:** `MarkdownText` (montagem de `AttributedString`, rótulos de acessibilidade, escolha do título do código), `MarkdownBlockView.title` e `MarkdownListView.taskValue` vivem em tipos de view; o leitor não tem model.
   - **Caso morto na view:** `MarkdownBlockView` trata `.html`, mas o `InlineResolver` converte todo `.html` em parágrafo antes de a árvore chegar à tela.
   - **Cópias de peças do design system:** `MarkdownDetails` (cartão recolhível com chevron), `MarkdownCode` e `MarkdownHorizontalScroll` são peças locais do `FeatureCore` com `contentSurface` e `chipLabel`; o `GuideSheet` e peças equivalentes do byescaleira-kit não são usados.
   - **Sem teste de view:** `MarkdownView`, `MarkdownPart`, `MarkdownBlockView`, `MarkdownDetails`, `MarkdownImage`, `MarkdownTableView`, `MarkdownListView` e `MarkdownPreviewScreen` não têm teste unitário; o foco da Apple TV só é provado por `MarkdownRemoteTests` (XCUITest no simulador da Apple TV, fora do `scripts/test.sh --affected`); acessibilidade, Dynamic Type e Reduzir movimento do leitor não têm teste automatizado.
   - **Sem teste:** `EmojiShortcodes` não testa a falha de carga do recurso, e a contagem de 1.913 nomes não é afirmada por nenhum teste.
   - **Mermaid e fórmula não são desenhados:** diagramas aparecem como código com o título "Diagram" e fórmulas como texto monoespaçado, enquanto o site desenha os dois.
   - **Spec congelada defasada:** `docs/markdown.md` cita `TablyMarkdown/Resources/gemoji.json`, mas o arquivo está em `TablyMarkdown/Emoji/gemoji.json`.

## Structure

`TablyMarkdown` não depende de nada (recurso `Emoji/`). `FeatureCore` depende dele. Os consumidores são `FeatureContent`, `FeatureFeed`, `FeatureAccount`, `FeatureCompose`, `FeatureSources` e `FeatureCore/Editor` e `FeatureCore/Publications`, além do `FeatureSettings` (prévia só em `DEBUG`) e do `AppShell` (rota `tably://developer/markdown`).

- `TablyKit/Sources/TablyMarkdown`, árvore e entrada: `MarkdownParser`, `MarkdownDocument`, `MarkdownBlock`, `MarkdownInline`, `MarkdownList`, `MarkdownTable`, `MarkdownReference`, `ParseContext`, `Patterns`.
- Blocos: `BlockParser`, `BlockParser+Containers`, `BlockParser+Leaves`, `BlockSyntax`, `TableSyntax`, `HTMLSyntax`, `SourceLines`.
- Trechos: `InlineResolver`, `InlineParser`, `InlineParser+Brackets`, `InlineParser+Spans`, `InlinePiece`, `InlineText`, `Emphasis`, `HTMLInline`, `HTMLEntities`, `EmojiShortcodes` e o recurso `Emoji/gemoji.json` com a licença.
- Código: `CodeHighlighter`, `CodeToken`, `CodeScanner`, `CodeSyntax`, `CodeKeywords`.
- Texto derivado: `MarkdownDocument+PlainText`, `MarkdownDocument+Translation`.
- Editor: `MarkdownHighlighter`, `MarkdownSpan`, `SourceInlineScanner`, `MarkdownShortcut`.
- `TablyKit/Sources/FeatureCore/Markdown`: `MarkdownView` (com `MarkdownPart`, `MarkdownBlocks` e as notas), `MarkdownBlockView`, `MarkdownText`, `MarkdownStyle`, `MarkdownListView`, `MarkdownTableView`, `MarkdownTable+Alignment`, `MarkdownCode`, `MarkdownDetails`, `MarkdownImage`, `CodeToken+Color`, `MarkdownSource`, `MarkdownSample` e `MarkdownPreviewScreen`.
- Testes: `TablyKit/Tests/TablyMarkdownTests` (18 arquivos, um por construção, mais `RobustnessTests`, `SourceHighlightTests`, `ShortcutTests` e `TranslationTests`), `TablyKit/Tests/FeatureCoreTests/MarkdownTextTests.swift` e `MarkdownEditorStateTests.swift`, e `Tably/TablyUITests/MarkdownRemoteTests.swift` (tvOS).

## Operations

1. **Árvore e contexto:** `MarkdownDocument`, `MarkdownBlock`, `MarkdownInline`, `MarkdownList`, `MarkdownTable`, `ParseContext` (profundidade máxima 32, definições de link, notas). Verificação: `scripts/test.sh --affected`.
2. **Blocos:** `SourceLines.split` normaliza quebras e tabulações; `BlockParser` lê título ATX e Setext, regra, cerca de código, `$$`, citação, lista com tarefa, tabela, HTML, `<details>`, definição de link e nota. Depende de: 1. Verificação: `scripts/test.sh --affected` (`HeadingTests`, `ListTests`, `QuoteTests`, `CodeBlockTests`, `TableTests`, `DetailsTests`, `DefinitionTests`).
3. **Trechos:** `InlineResolver` e `InlineParser` leem ênfase, negrito, tachado, código, links de todos os tipos, imagens, quebras, escapes, entidades, referências a notas, fórmula em linha, emoji e HTML em linha. Depende de: 2. Verificação: `scripts/test.sh --affected` (`EmphasisTests`, `LinkTests`, `TextTests`, `CodeAndMathTests`).
4. **Código com cor:** `CodeHighlighter.tokens(_:language:)` com `CodeScanner` e `CodeSyntax`. Verificação: `scripts/test.sh --affected` (`CodeHighlighterTests`).
5. **Texto derivado:** `plainText`, `translatableTexts` e `translated(_:)`. Depende de: 3. Verificação: `scripts/test.sh --affected` (`PlainTextTests`, `TranslationTests`).
6. **Robustez:** limites de profundidade, de rótulo e de marcadores, e entradas hostis. Depende de: 2 e 3. Verificação: `scripts/test.sh --affected` (`RobustnessTests`).
7. **Realce e atalhos do editor:** `MarkdownHighlighter.spans(in:)` e `MarkdownShortcut.applied(to:selection:)`. Depende de: 4. Verificação: `scripts/test.sh --affected` (`SourceHighlightTests`, `ShortcutTests`).
8. **Texto atribuído:** `MarkdownText` (fontes por trecho, links só `http`, `https` e `mailto`, imagens só da web, rótulos da tabela, `codeTitle`, `highlighted`, `isImageOnly`) e `CodeToken.Kind.color`. Depende de: 3 e 4. Verificação: `scripts/test.sh --affected` (`MarkdownTextTests`).
9. **Views de bloco:** `MarkdownBlockView`, `MarkdownListView`, `MarkdownTableView`, `MarkdownCode`, `MarkdownDetails`, `MarkdownImage`, `MarkdownView` e `MarkdownPart`, com `LazyVStack`, `contentSurface`, seleção de texto fora da Apple TV e foco na Apple TV. Depende de: 8. Verificação: `scripts/build.sh Debug ios` e `scripts/build.sh Debug tvos`; `scripts/ui-test.sh` com `MarkdownRemoteTests` pelo sim-monitor.
10. **Texto-fonte do editor:** `MarkdownSource.styled` e `restyle`, a partir de `MarkdownHighlighter`. Depende de: 7. Verificação: `scripts/test.sh --affected` (`MarkdownEditorStateTests`).
11. **Integração:** `MarkdownPreviewRow` nos Ajustes (só `DEBUG`), a rota `tably://developer/markdown` no `AppShell/DeepLink` e `RouteScreen`, e o argumento `-tably.developer.openURL`. Depende de: 9. Verificação: `scripts/build.sh Debug ios`.

## Norms

- **Regra 1:** nomes de tipos, chaves de texto e commits em inglês; este canvas em pt-BR.
- **Regra 3:** o parser não tem interface e não importa SwiftUI; o desenho não tem sintaxe; um tipo público por arquivo; o model da tela chama o parse fora da main actor.
- **Regra 4:** zero comentários, zero warnings, tokens do design system em vez de números soltos (`.spaceM`, `.radiusM`, `.space2XS`, `.opacityTint`, `.readableColumn`); Swift Testing em todo teste do parser, com a árvore esperada escrita por extenso.
- **Regra 5:** nunca anéis nem progresso circular; o carregamento de imagem usa `ProgressView` sem valor; Reduzir movimento respeitado no cartão recolhível; Dynamic Type do menor ao maior tamanho; texto selecionável fora da Apple TV.
- **Regra 6:** os textos fixos do leitor ("Notes", "Formula", "Diagram", "Details", "Image", "Done", "To Do", "Expanded", "Collapsed") são chaves em inglês do catálogo de 10 idiomas; o texto do post fica como o autor escreveu.
- **Segurança:** nada é executado; HTML de risco some; só `http`, `https` e `mailto` abrem; só `http` e `https` carregam imagem.
- **TV só lendo (Regra 5; ADR 0004):** na Apple TV o leitor não edita nem abre links.
- **Regra 7:** `scripts/test.sh --affected` durante o trabalho; a suíte inteira e o UI test da Apple TV só no fim da fase.

## Safeguards

- **Funcional:**
  - O parser nunca lança erro, nunca apaga o texto de quem escreveu e termina para qualquer entrada.
  - `<script>`, `<style>`, `<iframe>`, `<textarea>`, `<noscript>` e `<template>` e o conteúdo deles nunca aparecem.
  - Aninhamento nunca passa de 32 níveis; sequência de mais de 32 marcadores `*` ou `_`, ou de mais de 2 `~`, é texto; rótulo de link ou nota com mais de 999 caracteres não é referência.
  - O texto concatenado das fichas do `CodeHighlighter` é sempre igual ao código.
  - Link com esquema fora de `http`, `https` e `mailto` nunca abre; imagem fora de `http` e `https` nunca carrega.
  - `translated(_:)` nunca muda a estrutura nem traduz código ou endereço.
- **Desempenho:**
  - Qualquer entrada de 20.000 caracteres, inclusive as 17 hostis, é lida em menos de 2 segundos (`RobustnessTests`, `DetailsTests.parsesALongPostQuickly`).
  - O realce de 20.000 caracteres hostis termina em menos de 2 segundos (`SourceHighlightTests.hostileTextEndsQuickly`) e restilizar um post longo é rápido (`MarkdownEditorStateTests.aLongPostRestylesQuickly`).
  - A lista de blocos do topo é preguiçosa (`LazyVStack`).
- **Segurança e privacidade:**
  - O leitor não faz pedido de rede por conta própria: só `AsyncImage` carrega imagem, e só de `http` ou `https`.
  - O texto do post nunca vai para log nem para fora do aparelho por este código.
  - A licença MIT do gemoji do GitHub fica ao lado da tabela de emoji (`Emoji/gemoji-LICENSE.txt`).
- **Integração e compatibilidade:**
  - O que a versão publicada lê: o deep link `tably://developer/markdown` e o argumento `-tably.developer.openURL` (só `DEBUG`), as chaves de texto "Notes", "Formula", "Diagram", "Details", "Image", "Done", "To Do", "Expanded", "Collapsed" e "Markdown Preview", e `Emoji/gemoji.json`.
  - `MarkdownDocument`, `MarkdownBlock` e `MarkdownInline` são usados pelos models de `FeatureContent`, `FeatureFeed`, `FeatureAccount`, `FeatureCompose` e `FeatureSources`; um caso novo do enum exige tratar todos os `switch`.
  - O cache de leitura offline e a tradução leem o texto cru e `translatableTexts`; a ordem desses textos é contrato com a tradução (TBL-004).
  - Não há **QUEBRA** neste canvas, porque ele descreve o código existente.
- **Fora do escopo:**
  - Corrigir qualquer divergência listada.
  - Desenhar Mermaid ou fórmula (TeX), carregar imagens do cache além do que `savedImageFiles` já entrega, ou executar HTML.
  - O estado da folha de escrever e o rascunho (TBL-006), a tradução em si (TBL-004) e a leitura em voz (TBL-008).
  - Nova dependência externa de markdown.
