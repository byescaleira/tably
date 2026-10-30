# Leitor de markdown (`TablyMarkdown`) (histórico)

Congelada em 29/10/2026; a verdade atual está em [`spdd/prompt/TBL-003-202610291859-[Codify]-markdown-reader-and-editor.md`](../spdd/prompt/TBL-003-202610291859-[Codify]-markdown-reader-and-editor.md).

O leitor de markdown próprio do Tably: transforma o texto de um post ou comentário do TabNews em uma árvore de blocos e trechos, e desenha essa árvore em SwiftUI. É decisão do usuário não ter dependência externa ([decisions.md](decisions.md), 20/10/2026); o resto do plano está em [roadmap.md](roadmap.md).

## Princípios

- **O markdown é o do TabNews, não um dialeto próprio.** O site (`@tabnews/ui`, conferido no código oficial) mostra os posts com o ByteMD e seis plugins: `gfm` (tabelas, tarefas, tachado, links automáticos, notas de rodapé), `breaks` (toda quebra de linha vale como quebra), `gemoji` (`:rocket:` vira 🚀), `math` com a regra própria de fórmula em linha (`strictInlineMathPlugin`), `highlight` (destaque de sintaxe) e `mermaid` (diagramas), e passa o HTML pelo sanitizador padrão, que deixa algumas tags simples. O leitor segue o CommonMark com essas mesmas extensões.
- **Parser sem interface, desenho sem parser.** O `TablyMarkdown` só produz a árvore e não importa SwiftUI; a tela recebe a árvore e não sabe nada de sintaxe. Cada lado é testado sozinho.
- **Nunca quebra, nunca some texto.** Markdown malformado vira texto comum. Das tags HTML, só as simples que o sanitizador do site aceita são interpretadas; as outras somem e o texto de dentro fica. Nada é executado.
- **Segue o design system do app.** Tipografia, espaçamentos, raios, opacidades e cores vêm dos tokens do `TablyDesignSystem` (com a `.fontDesign(.rounded)` das telas), e blocos como código, citação e tabela reaproveitam as superfícies e componentes que já existem; nenhum número solto (pedido do usuário em 21/10/2026).
- **Ler é o principal.** Dynamic Type do menor ao maior tamanho de acessibilidade, texto selecionável onde o sistema permite, e código e tabela com rolagem horizontal própria em vez de quebrar a linha.
- **Desempenho de post longo.** O corpo do TabNews chega a 20.000 caracteres; o parse roda fora da main actor e a lista de blocos é preguiçosa.
- **Entrada hostil termina rápido.** Aninhamento (citações, listas, `<details>`, tags e ênfase) para em 32 níveis e o resto vira texto; sequências de mais de 32 marcadores (`*`, `_`) ou de mais de 2 `~` são texto, como no cmark-gfm; rótulos de link e de nota têm no máximo 999 caracteres e parênteses no destino, 32 níveis, como no CommonMark; os padrões são compilados uma vez por documento; e o conteúdo de `<script>`, `<style>`, `<iframe>`, `<textarea>`, `<noscript>` e `<template>` nunca aparece. Qualquer entrada de 20.000 caracteres termina em menos de 2 segundos (testes em `RobustnessTests`).

## Onde fica

| Target | O que fica nele |
| --- | --- |
| `TablyMarkdown` | `MarkdownDocument`, `MarkdownBlock`, `MarkdownInline`, `MarkdownList`, `MarkdownTable`, `MarkdownParser` (blocos e trechos), definições de link e notas de rodapé, o destaque de sintaxe (`CodeHighlighter`) e, para o editor, `MarkdownHighlighter`/`MarkdownSpan` e `MarkdownShortcut` |
| `TablyMarkdownTests` | Um arquivo por construção (títulos, listas, citações, código, tabelas, trechos, links, notas), com casos no formato dos posts do TabNews |
| `FeatureCore/Markdown` | `MarkdownView` e uma view por bloco, a conversão de trechos em `AttributedString`, a abertura de links e `MarkdownSource` (os atributos do texto-fonte no editor) |
| `FeatureSettings` | Uma prévia do leitor no menu Desenvolvedor (só Debug), para conferir no aparelho antes de existir a tela do post |

`TablyMarkdown` não depende de nada; `FeatureCore` passa a depender dele.

## Mecânicas e regras

### Blocos

| Construção | Regra |
| --- | --- |
| Título | `#` a `######` seguido de espaço (ATX) e o sublinhado com `===` ou `---` (Setext); `#` finais são removidos |
| Parágrafo | Linhas seguidas até uma linha em branco ou o começo de outro bloco |
| Código | Cercas de três ou mais `` ` `` ou `~` com linguagem opcional; recuo de 4 espaços também é código |
| Citação | `>` no começo da linha, com continuação preguiçosa do parágrafo e citações dentro de citações |
| Lista | `-`, `+`, `*` ou número com `.` ou `)`; itens aninhados pelo recuo; `[ ]` e `[x]` no começo do item viram tarefa; lista apertada ou espaçada conforme as linhas em branco |
| Tabela | Linha de cabeçalho com `|` seguida da linha de alinhamento (`---`, `:--`, `:-:`, `--:`) com o mesmo número de colunas |
| Linha | `***`, `---` ou `___` (três ou mais) |
| HTML | Bloco que começa com uma tag ou comentário, até a próxima linha em branco; `<details>`/`<summary>` vira bloco recolhível, as outras tags somem e o texto fica |
| Fórmula | `$$` em linha própria abre e fecha um bloco de fórmula (TeX) |
| Diagrama | Bloco de código com a linguagem `mermaid` |
| Nota de rodapé | `[^rótulo]: texto` define a nota; a referência `[^rótulo]` no texto aponta para ela |
| Definição de link | `[rótulo]: destino "título"` some do texto e serve aos links `[texto][rótulo]` |

### Trechos

| Construção | Regra |
| --- | --- |
| Ênfase e negrito | `*` e `_` pelas regras de delimitadores do CommonMark (`_` não abre no meio de palavra) |
| Tachado | `~~texto~~` |
| Código | Crases em qualquer quantidade, com o mesmo número para fechar |
| Link | `[texto](destino "título")`, `[texto][rótulo]`, `[rótulo]` e `<https://...>`; `www.` e `http(s)://` soltos no texto viram link |
| Imagem | `![alt](origem)`; sem carregar, mostra o texto alternativo |
| Quebra | Toda quebra de linha dentro do parágrafo vale como quebra (plugin `breaks` do site) |
| Fórmula | `$...$` e `$$...$$` dentro do texto, pela regra do TabNews: não é fórmula se o conteúdo começa ou termina com espaço ("R$ 3 e R$ 5"), nem se o `$` está colado numa letra e o conteúdo começa com dígito e tem letra ("R$3 e R$5") |
| Emoji | `:nome:` com um dos 1.913 nomes do gemoji vira o emoji; nome desconhecido fica como texto. A tabela fica em `TablyMarkdown/Resources/gemoji.json`, com a licença MIT do GitHub ao lado, e é gerada por `scripts/gemoji.py` a partir do `db/emoji.json` do repositório `github/gemoji` |
| HTML em linha | `<br>`, `<b>`/`<strong>`, `<i>`/`<em>`, `<s>`/`<del>`, `<code>`/`<kbd>`, `<sub>`, `<sup>`, `<mark>`, `<a href>` e `<img>` são interpretadas (subscrito e sobrescrito viram `.lowered` e `.raised`); as outras somem e o texto fica. Uma tag sozinha na linha é bloco HTML, como no CommonMark |
| Escapes e entidades | `\*` e afins; `&amp;`, `&lt;`, `&gt;`, `&quot;`, `&#39;` e entidades numéricas |

Só `http`, `https` e `mailto` abrem; outros esquemas (como `javascript:`) ficam como texto.

### Desenho

- **Tipografia:** cada trecho declara o próprio desenho de fonte, e o texto do leitor não herda o `.fontDesign` da tela (`.fontDesign(nil)`). Texto comum em SF arredondada (o design system), itálico na SF padrão (a arredondada não tem itálico), código, tecla e fórmula em monoespaçada. Negrito por peso. Tamanhos por estilo de texto: títulos de `.titleLarge` (nível 1) a `.subheadline` semibold (5 e 6, o 6 em secundário), corpo em `.body`, tabela em `.subheadline`.
- **Blocos de conteúdo:** código, fórmula e tabela sobre o `contentSurface` do design system (raio `.radiusM`, margem `.spaceM`), com rolagem horizontal própria; rótulo em `.chipLabel` maiúsculo e secundário com a linguagem, "Formula" ou "Diagram" (`mermaid`).
- **Citação:** texto secundário com barra em cápsula na `appTint` (largura `.space2XS`), recuo `.spaceL`.
- **Listas:** marcador `•` na `appTint`, número em semibold secundário com algarismos tabulares, tarefa como `checkmark.square.fill` na `appTint` ou `square` secundário (só leitura, com rótulo "Done" ou "To Do" para o VoiceOver); espaço `.spaceXS` na lista apertada e `.spaceM` na espaçada.
- **Trechos:** link na `appTint` (só `http`, `https` e `mailto`), código e tecla com fundo `.subtleFill`, marcação em `.warning` a `.opacityTint`, sobrescrito e subscrito em `caption` deslocados `.space2XS`, nota como `[n]` sobrescrito.
- **Tabela:** cada célula até um terço da coluna de leitura (`.readableColumn / 3`) e quebra a linha, para tabelas de três colunas caberem no iPhone; o alinhamento de cada coluna vem da linha de alinhamento.
- **Código com cor:** `CodeHighlighter` (no `TablyMarkdown`) separa palavra-chave, tipo, texto, número e comentário em Swift, JavaScript/TypeScript, Python, Java, Kotlin, C#, Go, Rust, C/C++, PHP, Ruby, shell, YAML/Dockerfile, SQL, JSON, CSS e HTML/XML; as cores vêm da paleta do design system (`CodeToken.Kind.color`: jeans, ameixa, azul-petróleo, marrom e secundário), todas com contraste de pelo menos 4:1 sobre a superfície do código no claro e no escuro. Linguagem desconhecida fica sem cor.
- **`<details>`:** cartão recolhível com chevron terciário que gira ao abrir, linha de toque de 44 pt (sem animação com Reduzir movimento), título do `<summary>` (ou "Details") e o markdown de dentro; o VoiceOver diz "Expanded" ou "Collapsed". Outros blocos HTML viram o próprio conteúdo: tags conhecidas interpretadas, o resto some.
- **Post longo:** a lista de blocos do topo é preguiçosa (`LazyVStack`), e o parse de 20 mil caracteres leva bem menos de 2 s (teste).
- **Imagem:** sozinha no parágrafo vira imagem carregada sob demanda, na largura da coluna, com raio `.radiusM` e o texto alternativo como rótulo; no meio do texto aparece o texto alternativo em itálico.
- **Notas:** no fim, depois de uma linha, com o título "Notes" e o número de cada nota.
- **Seleção:** texto selecionável fora da Apple TV.
- **Apple TV:** coluna de leitura de 1100 pt (cerca de 70 letras por linha no corpo da TV), código e tabela quebram linha em vez de rolar para o lado (a tela é larga), cada bloco do topo e as notas de rodapé (menos o `<details>`, cujo botão já recebe foco) recebem foco para o controle remoto rolar a página (verificado pelo `MarkdownRemoteTests` no simulador da Apple TV), e rotas entram na pilha em vez de abrir ao lado (o tvOS não tem inspector). Links aparecem, mas não abrem, porque a Apple TV não tem navegador.
- **VoiceOver:** títulos com traço de cabeçalho; cada item de lista é um elemento, e a tarefa diz "Done" ou "To Do" como valor; cada linha da tabela é um elemento lido como "cabeçalho: valor", e a linha de cabeçalho tem traço de cabeçalho; a imagem usa o texto alternativo.
- **Prévia:** Ajustes › Desenvolvedor › Markdown Preview (só Debug), ou `tably://developer/markdown`, também pelo argumento `-tably.developer.openURL`.

### Texto-fonte no editor (24/10/2026)

O editor da folha de escrever não usa a árvore: ele precisa saber **onde** cada construção está no texto que a pessoa digita. `MarkdownHighlighter.spans(in:)` devolve uma lista de `MarkdownSpan` (tipo e intervalo em posições UTF-8), linha a linha:

- **Blocos:** cercas de código (com as cores do `CodeHighlighter` por linguagem, até a cerca fechar ou o texto acabar), títulos ATX, linhas (`---`, `***`, `___` e o sublinhado `===`), citações (com o que vem dentro, inclusive listas e títulos, até 32 níveis), itens de lista e tarefas. Usa as mesmas regras de bloco do leitor (`BlockSyntax`).
- **Trechos, nesta ordem:** código entre crases (o que está dentro não é lido), links e imagens (`[texto](destino)`, `![alt](origem)`), endereços soltos `http(s)://`, negrito (`**`, `__`), tachado (`~~`), itálico (`*`, `_`, que não abre nem fecha no meio de palavra).
- **Não é o parser completo:** não há definições de link, notas, tabelas, HTML nem regras finas de delimitadores. Serve para desenhar enquanto a pessoa escreve; o que vai para o TabNews é sempre o texto cru.
- **Rápido e seguro:** cada linha é varrida em bytes, com busca do próximo `]`/`)` pré-calculada e sem repetir buscas que já falharam; 20.000 caracteres hostis terminam em milissegundos (testes em `SourceHighlightTests`).
- `MarkdownShortcut` guarda os atalhos do editor (título, negrito, itálico, link, lista, citação e bloco de código) e aplica cada um a um texto e a uma seleção, devolvendo o texto novo e a seleção seguinte (`ShortcutTests`).

## Construção

- `MarkdownParser.parse(_:)` é puro e `Sendable`; o model da tela chama fora da main actor e guarda o `MarkdownDocument`.
- Testes em Swift Testing, com a árvore esperada escrita por extenso para cada caso.
- Verificação visual pela prévia do menu Desenvolvedor, no simulador e no aparelho.

## O que fica com você

- Conferir a prévia do leitor no iPhone quando eu pedir (roteiro no relatório da etapa 4.3).

## Etapas

| Etapa | Entrega |
| --- | --- |
| 4.1 | Blocos: a árvore, o parser de blocos (títulos, parágrafos, código, citações, listas, tarefas, tabelas, linhas, HTML, fórmulas, definições de link e notas) e testes — feita em 21/10/2026 |
| 4.2 | Trechos: ênfase, negrito, tachado, código, links (todos os tipos), imagens, quebras, escapes, entidades, referências a notas, fórmulas em linha pela regra do TabNews, emoji e HTML em linha, e testes — feita em 21/10/2026 |
| 4.3 | Desenho em SwiftUI no `FeatureCore`, prévia no menu Desenvolvedor, crítica e revisão de design, verificação visual no simulador — feita em 21/10/2026 |
| 4.4 | Destaque de sintaxe nos blocos de código, `<details>` recolhível, ajustes por plataforma (Apple TV, Mac, Vision Pro), acessibilidade e desempenho com post longo — feita em 21/10/2026 |
