# Painel e cinco abas (fase 7b) (histórico)

Congelada em 29/10/2026; a verdade atual está em [`spdd/prompt/TBL-007-202610291901-[Codify]-home-and-library-dashboard.md`](../spdd/prompt/TBL-007-202610291901-[Codify]-home-and-library-dashboard.md).

A fase 7b do [roadmap.md](roadmap.md): o Início vira um painel pessoal, o feed ganha aba própria, e as abas passam a ser **Início · Feed · Publicar · Biblioteca · Você**, com Você em destaque e os Ajustes dentro dela. Em 24/10/2026, a pedido do usuário, as abas viraram **Início · Feed · Biblioteca · Ajustes · Busca**: Publicar saiu da barra para um botão nas barras do Início e do Feed, Você passou a se chamar Ajustes e a Busca entrou no papel de busca do sistema (seção "Abas"). O app passa a lembrar o que a pessoa leu, curtiu e qualificou, tudo no aparelho. Os extras Pro (perfil de gosto, iCloud e resumos) entram na última etapa, atrás de flag. Usa o feed da [feed.md](feed.md), a conta da [account.md](account.md) e a participação da [participate.md](participate.md). As decisões estão em [decisions.md](decisions.md); o que falta fazer, em [backlog.md](backlog.md).

## Princípios

- **O histórico é da pessoa e fica no aparelho.** Lidos, curtidos, qualificados e o saldo de cada dia ficam num banco local. Nada vai para servidor nosso. A sincronização entre aparelhos é pelo iCloud privado da pessoa, e só no Pro.
- **Curtir é grátis e não é qualificar.** Curtir guarda o post na Biblioteca e não conta para o TabNews. Qualificar continua sendo a ação do site, com tabcoins.
- **O painel mostra só o que existe.** Cada cartão do Início aparece quando tem dado. Sem conta ou sem histórico, o painel começa pelos destaques do dia, nunca por um cartão vazio.
- **O app só sabe o que ele viu.** A API do TabNews não lista leituras, qualificações nem o histórico do saldo. O app registra o que acontece nele, desde a instalação, e diz isso onde a pessoa poderia esperar mais.
- **A Apple TV só lê.** Na TV há Início, Feed, Biblioteca, Ajustes e Busca. Não há o botão de escrever, e curtir fica no menu do post, porque é uma marca local, não participação.

## Abas

| Aba | `AppSection` | Ícone | O que mostra |
| --- | --- | --- | --- |
| Início | `.home` | `house` | O painel (abaixo), com o botão de escrever na barra |
| Feed | `.feed` | `newspaper` | O feed de hoje: lista plain com a linha nova (autor e tempo em cima, título, fonte, ▲ tabcoins e comentários), Relevantes/Recentes num menu da barra e o botão de escrever ao lado |
| Biblioteca | `.library` | `books.vertical` | Curtidos, Lidos e Qualificados |
| Ajustes | `.settings` | `gearshape` | O que era Você: cartão da conta (com a inicial do nome), Ajustes e Conta |
| Busca | `.search` | `magnifyingglass` | Por enquanto, um estado vazio com a animação `search` dizendo que a busca está chegando, sem campo e sem resultado de mentira. Usa `TabRole.search`; no iPhone 17 com iOS 27 ela aparece como a última aba da mesma cápsula |

- **Escrever:** o botão `square.and.pencil` (`WriteMenu`, no `FeatureCore`) fica na barra do Início e do Feed. Tocar abre Novo post pelo caminho de sempre (termos, depois conta, `navigation.present(.compose(.newPost), isSignedIn:)`); tocar e segurar abre o menu com Novo post e **Rascunhos**, que empilha a mesa de escrita (`Route.drafts`, a `PublishScreen` de antes) na aba atual, ou ao lado no iPad e no Mac. O VoiceOver tem a ação "Drafts" no mesmo botão.
- **Ajustes sem destaque** (decisão de 24/10/2026): a Busca tem o papel de busca do sistema, e um segundo papel especial dividiria a barra em grupos; Ajustes fica como as outras abas, com `gearshape`, e a inicial da conta continua no cartão do topo.
- **iPad e Mac:** barra lateral adaptável (`.sidebarAdaptable`), na mesma ordem. No Mac, a janela Ajustes (⌘,) continua existindo, além da aba.
- **Apple TV:** as mesmas cinco abas, sem o botão de escrever.
- **Deep links:** `tably://home`, `tably://feed`, `tably://library`, `tably://settings` (e `tably://account`, que continua valendo) e `tably://search`. `tably://publish` abre Rascunhos sobre o Início (na Apple TV, o Início).

## Mecânicas e regras

### Banco da Biblioteca (etapa 7b.2)

O banco é um SwiftData local próprio, `TablyLibrary`, separado do cache (`TablyCache`), porque limpar o cache não pode apagar o histórico. Desde o início, o desenho é compatível com CloudKit: todo atributo é opcional ou tem valor padrão, não há `@Attribute(.unique)` e as relações são opcionais. Assim, a etapa 7b.5 só liga a sincronização.

| Modelo | Campos | Regra |
| --- | --- | --- |
| `ReadEntity` | `key` (`usuario/slug`), `payload` (a `Publication` em JSON), `openedAt`, `progress` (0 a 1) | Um por post: abrir de novo atualiza `openedAt`. Guarda até 500 registros e poda os mais antigos |
| `LikeEntity` | `key`, `payload`, `likedAt` | Um por post: curtir de novo não duplica, descurtir apaga |
| `VoteEntity` | `key`, `owner` (id da conta), `direction`, `payload`, `votedAt` | Uma linha por qualificação aceita pelo TabNews. Uma qualificação recusada não entra |
| `BalanceEntity` (7b.4) | `owner`, `day` (início do dia), `tabcoins`, `tabcash` | Uma por conta por dia: a leitura mais recente do dia substitui a anterior. Guarda os 90 registros mais recentes (90 dias em que o app abriu) |

- **Lido:** o post conta como aberto quando a carga dá certo (`ContentModel.start`); comentários abertos sozinhos não entram. O `progress` é a fração do corpo que já passou pelo pé da tela (o que aparece ao abrir já conta), gravada no máximo a cada 2 s e ao sair, e nunca volta para trás. A partir de 0,9 o post conta como lido até o fim.
- **Continuar lendo:** posts abertos nos últimos 7 dias com `progress` entre 0,1 e 0,9, do mais recente para o mais antigo. Ao abrir de novo, o post rola até o ponto em que o pé da tela estava.
- **Saldo:** o `SessionModel` grava o saldo do dia toda vez que a conta carrega: ao abrir o app, quando o Início volta depois de 10 min (que recarrega a conta junto com o feed) e depois de uma qualificação aceita.
- **Por conta:** `VoteEntry` e `BalanceEntry` levam o id da conta (`person.id`), porque cada conta tem o seu. `ReadEntry` e `LikeEntry` são do aparelho.
- **Apagar:** a Biblioteca tem **Limpar histórico** em Lidos, com guia de confirmação, e **Remover** em cada linha (deslizar, menu de contexto e VoiceOver), sem guia, porque tirar um post da lista é local e se refaz abrindo ou curtindo de novo. Sair da conta não apaga nada.

### Curtir (etapa 7b.2)

- **Onde:**
  - **no post:** botão de coração na barra (`heart`), num grupo próprio antes de Compartilhar;
  - **no feed e na Biblioteca:** no menu de contexto da linha, e na Biblioteca também deslizando.
- **Resposta:** o coração usa `symbolEffect(.bounce)` (o sistema respeita Reduzir movimento) e um háptico leve; na barra o símbolo é sempre `heart` (barra sem `.fill`), e curtido ele fica na cor `.negative`. No menu de contexto, descurtir usa `heart.slash`.
- **Sem conta:** funciona, porque é local.
- **Na TV:** só no menu do post.
- **Acessibilidade:** os rótulos são "Like" e "Unlike"; curtido, o valor é "In Your Library" ("Liked" já é o nome do escopo, e em português seriam palavras diferentes).

### Biblioteca (etapa 7b.2)

- **Curtidos · Lidos · Qualificados** num menu da barra, como a ordem do Feed (no tvOS, controle segmentado no topo), guardado em `UserDefaults` (`tably.library.scope`); Limpar histórico fica no mesmo menu, em Lidos. A lista é plain, como o Feed.
- Cada linha é a `PublicationRow` do feed, com a data da ação no lugar da data do post ("Liked 2 days ago"). Em Lidos, uma barra fina mostra o `progress`; em Qualificados, ▲ ou ▼.
- **Qualificados** só aparece com conta e diz no rodapé: "Only ratings made in Tably appear here."
- **Offline:** tudo abre pelo cache. Um post que saiu do cache abre pela rede, e sem rede mostra o estado de post indisponível que já existe.
- **Estados vazios:** um por escopo, com exemplo, como a receita pede. Curtidos, por exemplo: "Posts you like stay here", com um exemplo de linha e o coração.

### Publicar (etapa 7b.3), hoje Rascunhos

Desde 24/10/2026 esta tela não é mais uma aba: é a rota `Route.drafts`, chamada "Drafts", aberta pelo menu do botão de escrever (Início e Feed), por `tably://publish` e pelo "See Drafts" do guia de rascunho salvo (que não empilha uma segunda cópia se ela já estiver no topo, `TablyNavigation.openDrafts()`). O conteúdo é o mesmo:

- **Herói:** um cartão "Write for TabNews" com o botão **Novo post** (principal), que abre o editor (`Route.compose(.newPost)`) depois de pedir a conta. Ele sai da barra do Feed e da seção Atividade de Você (que deixa de existir) e passa a morar aqui.
- **No aparelho:** os rascunhos locais da conta (posts novos, respostas e edições), do mais recente para o mais antigo. Cada linha mostra o título ou o começo do texto, o tipo ("Post", "Reply to @fulano", "Edit") e "Saved 5 min ago". Tocar reabre o editor no mesmo alvo; deslizar descarta, com guia.
  - Para listar, o `LocalDraft` passa a guardar a chave e o alvo (`key`, `target: ComposeTarget?`), e o `DraftStore` ganha `localDrafts()`. Só aparecem os rascunhos com chave da conta atual (ou, sem conta, os escritos sem conta); os gravados antes da 7b.3 não têm chave nem dono e ficam de fora até serem abertos pelo próprio post e salvos de novo.
- **No TabNews:** a lista que era a `DraftsScreen` vira a seção "On TabNews" desta tela, com a mesma exclusão por guia. O guia de rascunho salvo leva a esta tela ("See Drafts"); a rota `tabNewsDrafts` continua para o link de desenvolvedor.
- **Sem conta:** o cartão diz que publicar pede conta (o botão abre Entrar e continua para o editor), e os rascunhos escritos sem conta continuam visíveis.
- **Dicas:** o rodapé do cartão lembra que o TabNews usa Markdown e o limite do título (255).

### Você (etapa 7b.1), hoje Ajustes

- **Nome e ícone:** desde 24/10/2026 a aba se chama Ajustes e usa `gearshape`, sem destaque. O cartão da conta continua com a inicial do nome no símbolo `<letra>.circle.fill` (letras e números do ASCII), porque o TabNews não tem foto de perfil; sem conta, `person.crop.circle`.
- **Conteúdo, de cima para baixo:**
  1. **Cartão da conta:** foto, nome, tabcoins e tabcash. Tocar abre o perfil próprio (`PersonScreen` com `isOwnProfile`, já com o rodapé do saldo logo abaixo do herói, por decisão do usuário). Sem conta, o convite para entrar ou criar conta.
  2. ~~Atividade~~: existiu na 7b.1 (Novo post e Rascunhos no TabNews) e saiu na 7b.3, quando os dois foram para a aba Publicar. As publicações e os comentários estão no perfil, que o cartão abre.
  3. **Ajustes:** as mesmas seções de hoje (Geral, Ajuda e, no Debug, Developer), via `SettingsSections`.
  4. **Conta** (com conta): Editar perfil, Sair e Excluir conta, como no menu atual, que deixa de existir.
- **Mac:** a janela Ajustes mostra só os Ajustes, como hoje.

### Painel do Início (etapas 7b.1 e 7b.4)

O painel é uma aba de várias seções independentes, então usa `AdaptiveList` (duas colunas no iPad e no Mac). As seções, em ordem:

| Seção | Aparece quando | Conteúdo | Etapa |
| --- | --- | --- | --- |
| Herói do saldo | Com conta | Tabcoins em `.amountHero`, tabcash embaixo, chip "+12 this week" (verde; vermelho quando cai) com a variação contra o registro de 7 dias atrás, ou contra o primeiro dia quando ainda não há uma semana (só com 2 ou mais registros) | 7b.1 (valor) e 7b.4 (variação) |
| Continuar lendo | Há posts em andamento | Até 3 posts, com a barra de progresso | 7b.2 |
| Destaques do dia | Sempre que o feed carrega | Os 3 primeiros de Relevantes publicados nas últimas 24 h; sem nenhum, os 3 primeiros de Relevantes. "See All" abre a aba Feed | 7b.1 |
| Evolução do saldo | Com conta e 3 ou mais dias registrados nos últimos 14 | Barras de tabcoins por dia nos últimos 14 dias (Swift Charts `BarMark`; nada de anel; nos tamanhos de acessibilidade, uma data por semana no eixo), com o rodapé "Tably records your balance each day you open the app." | 7b.4 |
| Suas qualificações | Com conta e ao menos 1 qualificação registrada | As 3 últimas, com "Rated up/down …" no lugar do tempo, e "See All" para Biblioteca › Qualificados | 7b.4 |
| Curtidos | Ao menos 1 curtido | Os 3 últimos, com "See All" para Biblioteca › Curtidos | 7b.4 |
| Para você (Pro) | Flag `pro` ligada e ao menos 5 sinais de gosto | Até 5 posts do feed atual ordenados pelo perfil de gosto, com chip do motivo | 7b.5 |

- **Sem conta e sem histórico:** só os Destaques do dia e um cartão convidando a entrar ("Sign in to see your tabcoins here").
- **Atualizar:** puxar para atualizar recarrega os destaques e a conta. Voltar à aba depois de 10 min também.
- **Carga:** os cartões usam o `.loading(true)` com o mesmo desenho do conteúdo.

### Pro atrás da flag (etapa 7b.5)

Não há loja até a fase 11, então tudo isto fica atrás da flag local e remota `pro` (`FeatureFlag.pro`, "Tably Pro Preview", desligada por padrão; liga em Ajustes › Developer). Quando a loja chegar, a flag passa a valer junto com a assinatura.

- **Perfil de gosto (`TasteProfile`, no domínio):** pontos por autor e por termo do título.
  - Os pesos de cada sinal são: curtir +3, ler até o fim +2, abrir +1, qualificar ▲ +2 e ▼ −2. O termo recebe metade do peso.
  - Os pontos perdem metade do valor a cada 30 dias.
  - Os termos são os substantivos do título, extraídos com `NLTagger` (`.lexicalClass`), em minúsculas e com 3 letras ou mais; na tela aparecem com a inicial maiúscula.
  - Só sugere com 5 sinais ou mais. "Para você" reordena os posts que o Início já trouxe (os destaques de Relevantes), sem chamada nova, tirando os já curtidos e lidos, e mostra até 5. A linha diz o motivo no lugar do tempo: "An author you like" ou "About Swift".
  - O perfil é calculado na hora a partir da Biblioteca, então fica no aparelho. **Reset Taste Profile** (Ajustes › Tably Pro Preview, com guia) grava a data do reinício, e os sinais anteriores deixam de contar; a Biblioteca não muda.
- **iCloud:** com a flag ligada **ao abrir o app**, o `TablyLibrary` usa `cloudKitDatabase: .private("iCloud.tably")`; se o container não abrir, continua local. No simulador fica sempre local, porque o build de teste não tem a capacidade de iCloud e o CloudKit derruba o app (o mesmo motivo das flags remotas). Os lidos, curtidos, qualificados e o saldo sincronizam entre os aparelhos da pessoa.
- **Resumos:** o botão **Summarize** fica no post, embaixo de Traduzir, com o mesmo `TextActionLabel`.
  - Usa o Foundation Models no aparelho (`LanguageModelSession` com `@Generable`), pedindo até 3 pontos curtos no idioma do app, sem os blocos de código e com no máximo 6.000 caracteres.
  - Só aparece com a flag ligada e `SystemLanguageModel.default.availability` em `.available`; nos outros casos, nada aparece.
  - O resumo vira um cartão com os pontos e o aviso "Made on this device by Apple Intelligence. It can make mistakes."; falha mostra Tentar de novo. Não sai do aparelho e vive só enquanto o post está aberto.
  - Na TV não existe.
- **Debug:** o painel de amostra (`tably://developer/home-sample`) liga "Para você" com um feed de amostra, e `-tably.developer.sampleSummary YES` troca o modelo por um resumo de amostra, para conferir o desenho no simulador.

## Construção

1. **Domínio** (`TablyDomain`):
   - `LibraryStore` (protocolo) com ler, curtir, qualificar e saldo, mais `MemoryLibraryStore` para testes;
   - `ReadingProgress` (as regras de 0,1 a 0,9 e de 7 dias);
   - `BalanceTrend` (a variação de 7 dias e as barras de 14 dias);
   - `TasteProfile` (pesos e meia-vida).

   Testes: `ReadingProgressTests`, `BalanceTrendTests` e `TasteProfileTests`.
2. **Dados** (`TablyData`): o `LibraryDatabase` com SwiftData (`TablyLibrary`) e os quatro modelos. Testes com banco em memória: poda, um registro por post e por dia, e por conta.
3. **Navegação** (`FeatureCore`):
   - `AppSection` com cinco casos e `role` (`.search` na Busca; até 24/10/2026, `.prominent` em Você);
   - `LibraryScope` e `LibraryState.requestedScope` para o "See All" abrir a Biblioteca no escopo certo;
   - `navigation.selectedSection` para trocar de aba.

   Testes: `AppSectionTests`, `DeepLinkTests`.
4. **Features:**
   - `FeatureHome` (novo): `HomeModel`/`HomeScreen`, com o painel;
   - `FeatureLibrary` (novo): `LibraryModel`/`LibraryScreen`;
   - `FeatureCompose`: `PublishModel`/`PublishScreen`, a mesa de escrita;
   - `FeatureAccount`: Você;
   - `FeatureContent`: curtir, progresso e resumo;
   - `FeatureFeed`: curtir no menu da linha.

   Os textos ficam nos `+Text.swift`; os testes de cada model usam fontes falsas.
5. **Integrações:** `FeatureFlag.pro` e a captura do saldo no `SessionModel`. Swift Charts e Foundation Models são importados só nos targets que usam.
6. **Textos:** chaves em inglês no catálogo, com as 9 traduções. Os termos fixos são "Library" (Biblioteca), "Like" (Curtir), "Publish" (Publicar) e "You" (Você); desde 24/10/2026 a aba é "Settings" (Ajustes), e "You" ficou só como nome do cartão da conta quando ainda não há nome de usuário.
7. **Testes de interface** (iPhone, claro e escuro+AX3):
   - as cinco abas e Você em destaque;
   - curtir e achar na Biblioteca;
   - continuar lendo;
   - a mesa de escrita;
   - o painel com e sem conta.

   Para ter histórico e saldo sem conta real, há o link de desenvolvedor `tably://developer/home-sample` (painel com conta, saldo de 11 dias, qualificações e curtidos de amostra). A Biblioteca é testada pelo fluxo de verdade (abrir, curtir, ler).

## Etapas

| Etapa | Entrega |
| --- | --- |
| 7b.1 | Abas novas (Início, Feed e Você em destaque; a aba Ajustes sai), Você com conta, atividade e Ajustes, o rodapé do saldo abaixo do herói e o Início com o herói do saldo e os Destaques do dia |
| 7b.2 | O banco `TablyLibrary`, lido e progresso, continuar lendo, curtir e a aba Biblioteca |
| 7b.3 | A aba Publicar: Novo post, rascunhos do aparelho com alvo e rascunhos no TabNews |
| 7b.4 | O painel completo: saldo de cada dia, variação, evolução em barras, suas qualificações e curtidos |
| 7b.5 | Pro atrás da flag `pro`: perfil de gosto e "Para você", sincronização pelo iCloud e resumos com Foundation Models |

## O que fica com você

- **CloudKit Console (antes da 7b.5 sair da flag):** conferir o container `iCloud.tably` (criado pelo Xcode em 22/10/2026) e publicar em Production o esquema que o SwiftData cria em Development.
- **Aparelho:** conferir os resumos no iPhone com Apple Intelligence ligada; o simulador e o Mac daqui não rodam o modelo.
