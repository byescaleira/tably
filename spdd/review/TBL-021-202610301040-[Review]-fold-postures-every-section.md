# Revisão de spec: TBL-021, todas as seções nos dois lados da dobra

- **Canvas:** [TBL-021](<../prompt/TBL-021-202610300850-[Feat]-shell-fold-postures-every-section.md>)
- **Análise:** [TBL-021](<../analysis/TBL-021-202610300850-[Analysis]-fold-postures-feed-and-post.md>)
- **Escopo:** o diff da branch `feature/fold-postures` contra `origin/development`, ainda sem commit, mais os arquivos novos.
- **Revisor:** `byescaleira-workspace:spec-reviewer`, uma rodada, em 30/10/2026.

**Veredito:** Needs Rework, por um achado crítico de rastreabilidade. O comportamento não tem desvio.

Depois das correções abaixo, os três passaram:

| Achado | Estado depois |
| --- | --- |
| Crítico 1 | sincronizado |
| Importante 1 | parcialmente coberto (Busca capturada) |
| Importante 2 | corrigido no código |

## Resumo por seção

| Seção | Estado | Achados |
| --- | --- | --- |
| Requirements | desvio | 1 crítico, 1 importante |
| Entities | ok, com lacunas de detalhe | 1 informativo |
| Approach | ok | 1 importante |
| Structure | desvio | entra no crítico |
| Operations | ok, com evidência parcial | entra no importante 1 |
| Norms | ok | 0 |
| Safeguards | ok, com 1 risco | 1 importante |
| Desvio de intenção | 1 divergência de rastreabilidade | 0 de comportamento |
| Sincronia | ok | 0 |
| Alucinação | ok | 0 |

## Achados e próximo passo

### Crítico 1 (rastreabilidade)

- **Achado:**
  - Requirements atribuía quatro testes a `NavigationTests`, mas eles estão em `FoldNavigationTests`.
  - Structure não listava o arquivo `FoldNavigationTests`.
  - O teste `foldingFromColumnsKeepsTheFeedReading` não era citado.
- **Próximo passo:** `spdd-sync`.
- **Feito:**
  - os cenários apontam para `FoldNavigationTests`;
  - Structure lista o arquivo, os auxiliares `LayoutContext.flat` e `.folded` e o motivo (o limite de tamanho do lint);
  - o teste de manter o post ao dobrar a partir das colunas entrou no cenário 6.

### Importante 1 (evidência)

- **Achado:** faltavam as capturas da Busca dobrada, do Feed com um post aberto e do Duo aberto e fechado, mostrando que nada mudou.
- **Próximo passo:** capturar e citar no PR.
- **Feito:**
  - Busca dobrada em `horizontal-fold-search-empty.png`.
  - Cabeçalho do post com o contador inteiro em `horizontal-fold-post-header-votes.png`.
- **Fica descrito no PR como não capturado:**
  - Feed com um post aberto, porque o toque no Duo aberto é manual. A mesma lógica aparece em Início com o post.
  - Duo aberto e fechado. Para a tela plana, a prova são os `NavigationTests` de antes, com o `LayoutContext` plano.

### Importante 2 (decisão implícita e risco no Safeguard)

- **Achado:** nos Ajustes dobrados, a página aberta pelo `\.paneDestination` tinha precedência sobre `navigation.reading[.settings]`. Uma rota aberta por deep link ficaria escondida atrás dela.
- **Próximo passo:** corrigir o código.
- **Feito:** a `SectionFold` fecha a página quando o id de `reading[section]` muda, e o canvas registra isso em Operations.

### Informativos

1. Entities não desenha o `init(_:opensRoutesBeside:)`, o `splits(_:)` e o `readingComesFirst` do `ReadingLayout`. Fica para um `spdd-sync` de detalhe; o código e os testes são a referência.
2. Operations atribuía o empilhamento ao `VoteControl`, mas quem empilha é o `ViewThatFits` do `ActionRow`, que já existia. A redação foi corrigida no sync.
3. Structure não listava `docs/backlog.md`, `CHANGELOG.md` e `spdd/README.md`. Foram acrescentados.
4. Em `spdd/README.md`, a mudança muda para **entregue** depois do merge.

## Desvio de intenção

- **Acréscimo:** nenhum.
- **Omissão:** capturas, no importante 1.
- **Divergência:** só o local dos testes, no crítico 1.

## Decisões implícitas da IA

1. A página dos Ajustes tinha precedência sobre a leitura; corrigido no importante 2.
2. Na Apple TV, a dobra cai em `.stack` porque o Tably não abre rotas ao lado na TV. É a regra de hoje, não uma decisão nova.
3. O `ReadingCloseItem` da página dos Ajustes só fecha a página.

## Outras revisões da fase

- **Design:** aprovado, sem bloqueador; pediu as capturas da Busca e do contador (feitas).
- **Acessibilidade:** aprovado, sem bloqueador; a linha aberta sem `.isSelected` está no backlog.
- **Código:** um bloqueador (página dos Ajustes e rota no mesmo painel), corrigido e confirmado na re-revisão sem bloqueador novo.

## Portão de merge

- O crítico deixa de bloquear depois do `spdd-sync`.
- Os importantes ficam como "deveria" e foram tratados.
- Os informativos são detalhes.
