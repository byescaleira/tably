# Traduzir posts e comentários (etapa 6.6)

O TabNews escreve quase tudo em português e o Tably mira o mercado internacional, com o inglês como língua primária. A etapa 6.6 deixa ler um post ou comentário no idioma do app com o framework **Translation** da Apple, sem servidor e sem custo. As decisões estão em [decisions.md](decisions.md); o que falta fazer, em [backlog.md](backlog.md).

## Princípios

- **Grátis e no aparelho** (decisão do usuário em 22/10/2026). O framework traduz no próprio aparelho, sem chave de API, e o texto não sai dele. Os idiomas são baixados pelo sistema, que pede a autorização na primeira vez.
- **Tradução no lugar, não numa folha à parte.** O post continua no leitor de markdown do app; um toque mostra a tradução e outro volta ao original.
- **Só o que é texto de gente.** Parágrafos, títulos, itens de lista, citações e células de tabela são traduzidos; blocos e trechos de código, links (o endereço) e nomes de usuário ficam como estão.
- **Onde existe o framework.** iPhone, iPad e Mac. No Xcode 27 ele está indisponível na Apple TV e no Vision Pro, então lá o botão não aparece.

## Onde fica

| Target | O que fica nele |
| --- | --- |
| `TablyMarkdown` | Extrair os trechos traduzíveis de um `MarkdownDocument` e montar o documento de volta com as traduções, sem tocar em código e links (puro, testado) |
| `FeatureContent` | `ContentModel` com o estado da tradução (original, traduzindo, traduzido, erro), o idioma de origem detectado e o de destino (o idioma do app); botão "Traduzir"/"Ver original" no post e no menu de cada comentário |
| `FeatureCore` | Um adaptador fino do `TranslationSession` atrás de um protocolo, para os testes trocarem por um tradutor falso |

## Mecânicas e regras

| Situação | O que a pessoa vê |
| --- | --- |
| Post num idioma diferente do app | Botão "Traduzir" no cabeçalho do post (e "Traduzir" no menu de contexto de cada comentário) |
| Post no mesmo idioma do app | Nenhum botão |
| Traduzindo | O corpo continua visível com o indicador de carga do design system; o botão mostra o progresso |
| Traduzido | O corpo traduzido, um chip "Traduzido do português" e "Ver original" |
| Idioma ainda não baixado | O sistema pede para baixar (folha da Apple); recusar volta ao original |
| Par de idiomas sem suporte ou falha | "Não foi possível traduzir este post." com "Tentar de novo" |

- **Detecção:** o idioma de origem vem do `NLLanguageRecognizer` sobre o texto do post; abaixo de uma confiança mínima, assume português (a língua do TabNews).
- **Lote:** os trechos de um post vão num `translate(batch:)` só; comentários traduzem um por vez, sob demanda.
- **Cache:** a tradução fica em memória enquanto a tela está aberta; não é gravada.
- **Acessibilidade:** o chip e o botão são lidos pelo VoiceOver; o texto traduzido mantém a estrutura (títulos continuam títulos).

## Construção

1. **`TablyMarkdown`:** `TranslatableSegments` (lista dos trechos com o caminho no documento) e a reconstrução; testes com post de código, tabela, lista e link.
2. **Adaptador:** protocolo `Translator` no domínio/`FeatureCore`, implementação com `TranslationSession` (via `.translationTask` na view, que entrega a sessão ao model), e o tradutor falso nos testes.
3. **Feature:** estados e textos no `ContentModel`, botão e chip na tela, menu dos comentários.
4. **Textos:** chaves novas nos 10 idiomas.
5. **Verificação:** no simulador do iPhone e no Mac (o simulador baixa os idiomas como o aparelho), no escuro e no AX3.

## O que fica com você

- Conferir a qualidade da tradução de posts técnicos reais (código, termos em inglês) no seu aparelho.
