# Leitor de markdown (`TablyMarkdown`)

O leitor de markdown próprio do Tably: transforma o texto de um post ou comentário do TabNews em uma árvore de blocos e trechos, e desenha essa árvore em SwiftUI. É decisão do usuário não ter dependência externa ([decisions.md](decisions.md), 20/10/2026); o resto do plano está em [roadmap.md](roadmap.md).

## Princípios

- **O markdown é o do TabNews, não um dialeto próprio.** O site (`@tabnews/ui`, conferido no código oficial) mostra os posts com o ByteMD e seis plugins: `gfm` (tabelas, tarefas, tachado, links automáticos, notas de rodapé), `breaks` (toda quebra de linha vale como quebra), `gemoji` (`:rocket:` vira 🚀), `math` com a regra própria de fórmula em linha (`strictInlineMathPlugin`), `highlight` (destaque de sintaxe) e `mermaid` (diagramas), e passa o HTML pelo sanitizador padrão, que deixa algumas tags simples. O leitor segue o CommonMark com essas mesmas extensões.
- **Parser sem interface, desenho sem parser.** O `TablyMarkdown` só produz a árvore e não importa SwiftUI; a tela recebe a árvore e não sabe nada de sintaxe. Cada lado é testado sozinho.
- **Nunca quebra, nunca some texto.** Markdown malformado vira texto comum. Das tags HTML, só as simples que o sanitizador do site aceita são interpretadas; as outras somem e o texto de dentro fica. Nada é executado.
- **Segue o design system do app.** Tipografia, espaçamentos, raios, opacidades e cores vêm dos tokens do `TablyDesignSystem` (com a `.fontDesign(.rounded)` das telas), e blocos como código, citação e tabela reaproveitam as superfícies e componentes que já existem; nenhum número solto (pedido do usuário em 21/10/2026).
- **Ler é o principal.** Dynamic Type do menor ao maior tamanho de acessibilidade, texto selecionável onde o sistema permite, e código e tabela com rolagem horizontal própria em vez de quebrar a linha.
- **Desempenho de post longo.** O corpo do TabNews chega a 20.000 caracteres; o parse roda fora da main actor e a lista de blocos é preguiçosa.

## Onde fica

| Target | O que fica nele |
| --- | --- |
| `TablyMarkdown` | `MarkdownDocument`, `MarkdownBlock`, `MarkdownInline`, `MarkdownList`, `MarkdownTable`, `MarkdownParser` (blocos e trechos), definições de link e notas de rodapé, e o destaque de sintaxe (`CodeHighlighter`) |
| `TablyMarkdownTests` | Um arquivo por construção (títulos, listas, citações, código, tabelas, trechos, links, notas), com casos no formato dos posts do TabNews |
| `FeatureCore/Markdown` | `MarkdownView` e uma view por bloco, a conversão de trechos em `AttributedString` e a abertura de links |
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

- Títulos com a escala do sistema (`title` a `headline`), parágrafos em `body`, fórmulas mostradas como o TeX em fonte monoespaçada (sem desenhar a fórmula, por enquanto), diagramas `mermaid` mostrados como o código com o rótulo "Diagrama", citação com barra lateral na cor de destaque, código em fonte monoespaçada sobre fundo de cartão com rolagem horizontal, tabela em grade com rolagem horizontal e cabeçalho em negrito.
- Lista com marcador, número ou caixa de tarefa (só leitura), com o recuo crescendo por nível.
- Links na cor de destaque, abertos pelo `openURL` do sistema; links para publicações do TabNews (`tabnews.com.br/usuario/slug`) viram rota do app na fase 5.
- Imagens carregadas sob demanda, com largura máxima da coluna de leitura e o texto alternativo como rótulo de acessibilidade.
- Apple TV: blocos de código e tabelas recebem foco para rolar; o resto é texto que o controle remoto percorre.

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
| 4.3 | Desenho em SwiftUI no `FeatureCore`, prévia no menu Desenvolvedor, crítica e revisão de design, verificação visual no simulador |
| 4.4 | Destaque de sintaxe nos blocos de código, `<details>` recolhível, ajustes por plataforma (Apple TV, Mac, Vision Pro), acessibilidade e desempenho com post longo |
