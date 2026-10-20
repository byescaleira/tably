# Modelo de spec por área

Copie este arquivo para `docs/<area>.md` (ex.: `docs/reminders.md`) quando uma área do Tably tiver várias etapas ou regras que precisam ser lembradas entre sessões. Apague as instruções em itálico ao preencher. As decisões que levaram a cada regra vão em [decisions.md](decisions.md); o que fica fora da área vai em [backlog.md](backlog.md). Quando a spec nova substituir uma antiga, apague a antiga.

---

# <Nome da área>

_Uma ou duas frases: o que a área entrega para a pessoa e onde ela aparece no app. Termine linkando os vizinhos, por exemplo: "As decisões estão em [decisions.md](decisions.md); o que falta fazer está em [backlog.md](backlog.md)."_

## Princípios

_De três a seis regras de produto que valem para toda a área e servem de critério quando surgir um caso novo. Cada uma em uma frase, com o porquê._

- **<Regra em negrito, terminada em ponto.>** _Por que ela existe._
- **Os dados nunca ficam presos.** _Exemplo de princípio que vale para todo app: ler e exportar continuam livres em qualquer estado._

## Onde fica

_Os targets e tipos envolvidos. Nada de arquivo que ainda não existe sem dizer que é planejado._

| Target | O que fica nele |
| --- | --- |
| `TablyDomain` | _Entidades, valores e regras puras da área_ |
| `TablyData` | _Modelos `@Model`, repositório, serviços externos_ |
| `Feature<Area>` | _Model `@MainActor @Observable`, telas e `<Area>Model+<Assunto>.swift`_ |
| `AppShell` | _Rotas, deep links (`tably://<area>`) e composição_ |

## Mecânicas e regras

_O comportamento completo, com números exatos: limites, faixas, prazos, preços, intervalos, quantidades, textos fixos. O código lê estes números e os testes os conferem; se um número muda, muda aqui primeiro._

### <Mecânica 1>

- _Quando acontece, o que muda, o que a pessoa vê._
- _Casos de borda: vazio, offline, sem permissão, sem assinatura, dado inválido, outro aparelho._

| <Entrada> | <Resultado> |
| --- | --- |
| _ex.: 0 itens_ | _ex.: estado vazio com exemplo e guia_ |

### <Mecânica 2>

- _..._

## Construção

_Como a área é montada em camadas e como é testada. Cite os tipos e os testes pelo nome._

1. **Domínio:** _tipos e regras puras; testes `<Assunto>Tests` em `TablyDomainTests`._
2. **Dados:** _modelos, migração do schema (se houver) e repositório; testes com banco em memória._
3. **Feature:** _model com a lógica e os textos; a view só desenha. Testes do model com fontes falsas._
4. **Integrações:** _widgets, App Intents, notificações, flags (`FeatureFlag`), assinatura (`ProAccess`)._
5. **Textos:** _chaves em inglês no `Localizable.xcstrings`, com as 9 traduções._

## O que fica com você

_Tarefas que só o usuário pode fazer: App Store Connect, CloudKit Console (Deploy to Production), portal da Apple, contas de teste, preços, aprovações de direção visual. Uma linha por tarefa, com onde fazer._

- _ex.: criar o tipo `<Registro>` no CloudKit Console (banco público, Development) e publicar em Production._

## Etapas

_Uma linha por etapa, na ordem de execução. Ao concluir, acrescente "— feita" ou "— feita em dd/mm/aaaa" na mesma linha, no commit da etapa. Em trabalho "em etapas", pare e espere o ok depois de cada uma._

| Etapa | Entrega |
| --- | --- |
| N.1 | _Domínio e testes da regra_ |
| N.2 | _Dados e repositório_ |
| N.3 | _Telas, textos e verificação no aparelho_ |
