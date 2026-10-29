# Traduzir posts e comentários (etapa 6.6) (histórico)

Congelada em 29/10/2026; a verdade atual está em [`spdd/prompt/TBL-004-202610291903-[Codify]-feed-and-reading-posts-comments-translation.md`](../spdd/prompt/TBL-004-202610291903-[Codify]-feed-and-reading-posts-comments-translation.md).

O TabNews escreve quase tudo em português e o Tably mira o mercado internacional, com o inglês como língua primária. A etapa 6.6 deixa ler um post ou comentário no idioma do app com o framework **Translation** da Apple, sem servidor e sem custo. As decisões estão em [decisions.md](decisions.md); o que falta fazer, em [backlog.md](backlog.md).

## Princípios

- **Grátis e no aparelho** (decisão do usuário em 22/10/2026). O framework traduz no próprio aparelho, sem chave de API, e o texto não sai dele. Os idiomas são baixados pelo sistema, que pede a autorização na primeira vez.
- **Tradução no lugar, não numa folha à parte.** O post continua no leitor de markdown do app; um toque mostra a tradução e outro volta ao original.
- **Só o que é texto de gente.** Parágrafos, títulos, itens de lista, citações e células de tabela são traduzidos; blocos e trechos de código, links (o endereço) e nomes de usuário ficam como estão.
- **Onde existe o framework.** iPhone, iPad e Mac. No Xcode 27 ele está indisponível na Apple TV e no Vision Pro, então lá o botão não aparece.

## Onde fica

| Target | O que fica nele |
| --- | --- |
| `TablyMarkdown` | `MarkdownDocument.translatableTexts` e `translated(_:)`: os trechos traduzíveis e o documento montado de volta com as traduções, sem tocar em código e links (puro, testado) |
| `FeatureContent` | `ContentModel` com o estado da tradução por alvo (post ou comentário: original, traduzindo, traduzido, erro), o idioma detectado e o do app; o protocolo `ContentTranslator` e o `SessionTranslator` sobre o `TranslationSession` (só iPhone, iPad e Mac); `TranslationControl` no cabeçalho do post e embaixo de cada comentário traduzido; Traduzir/Ver original no menu de cada comentário |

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

## Como ficou (22/10/2026)

- **Trechos:** cada parágrafo, título, item, citação e célula vira trechos de texto corrido; código, matemática, teclas, imagens, notas e quebras de linha separam os trechos e ficam como estão; o texto de um link é traduzido e o endereço fica. **Negrito, itálico, tachado e marca-texto dentro de uma frase se juntam à frase** para a tradução sair inteira, então a versão traduzida perde esse destaque (o original continua a um toque).
- **Sessão:** a view guarda a `TranslationSession.Configuration` e chama `.translationTask`; cada pedido do model (`translationRequest`) cria ou invalida a configuração, e a ação entrega a sessão ao model. O model só pede uma sessão quando a fila estava parada, roda uma execução por vez e, na mesma sessão, esvazia a fila enquanto o par de idiomas for o mesmo, cada alvo num lote (`translations(from:)`); a tradução só vale se o texto de origem não mudou até a resposta chegar, e um alvo que ficou sem idioma sai da fila.
- **Falhas:** o sistema avisa quando o aparelho não traduz ou falta o idioma; o app mostra "Não foi possível traduzir" com "Tentar de novo". Cancelar volta ao original sem erro.
- **Recarregar** o post ou os comentários com um texto novo descarta a tradução antiga.
- **Flag:** a flag `translation` (ligada por padrão, remota pelo CloudKit e com chave nos Ajustes de desenvolvimento) esconde o botão, o menu dos comentários e a menção no rodapé quando desligada.
- **Debug:** `-tably.developer.sampleTranslation YES` troca o tradutor por um que põe tudo em maiúsculas, para ver e testar o layout traduzido no simulador; com o valor `fail` ele sempre falha, para o estado de erro.

## O que fica com você

- Conferir a qualidade da tradução de posts técnicos reais (código, termos em inglês) no seu aparelho. **O simulador não traduz** (o framework responde que o aparelho não tem suporte) e o app do Mac exige macOS 27, que este Mac ainda não tem; a tradução real só foi vista pelo caminho de erro.
