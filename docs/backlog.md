# Backlog

O que falta, por prioridade. Itens concluídos saem daqui; o motivo das decisões fica nos [ADRs](adr/README.md) (histórico em [decisions.md](decisions.md)).

## Antes de distribuir

- **[P1] App Store Connect, o que falta.** O app existe desde 24/10/2026 (Apple ID 6826722117, SKU `tably`, iOS, macOS, tvOS e visionOS).
  - **Feito em 24/10/2026:**
    - nome e subtítulo nos 10 idiomas;
    - categorias News e Social Networking;
    - grátis em 174 países, sem a China continental, onde app de notícias exige licença;
    - textos da versão 1.0 nos 10 idiomas, copyright, contato e notas da revisão;
    - grupo de assinatura "Tably Pro" (22511723) com `tably.pro.yearly` (nível 1, R$ 99,90) e `tably.pro.monthly` (nível 2, R$ 14,90), os dois com 7 dias grátis e nome e descrição nos 10 idiomas.
  - **Feito em 25/10/2026 (a pedido do usuário):**
    - direitos de conteúdo: o app acessa conteúdo de terceiros e pode usá-lo. Os autores têm os direitos (termos do TabNews), e o Tably mostra o conteúdo público pela API oficial, com autor e link;
    - classificação etária 13+ (16+ no Brasil, 15+ na Coreia): conteúdo de usuários e feed social sim, palavrão raro, o resto não;
    - privacidade publicada como "Data Not Collected", com a URL e o texto da Apple TV nos 10 idiomas;
    - capturas do iPhone (6) e do iPad 13" (4) e a captura de revisão das duas assinaturas, de `docs/app-store/media/`.
  - **Falta:**
    1. a senha da conta de teste da revisão (iOS, macOS, visionOS), que é o usuário quem digita;
    2. capturas de Mac, Apple TV e Vision Pro; sem elas, essas plataformas ficam em preparação e a 1.0 sai em iPhone e iPad;
    3. os selos opcionais de acessibilidade, depois de conferir VoiceOver e texto grande no aparelho;
    4. escolher o build do Xcode Cloud e "Add for Review" com as assinaturas, com o "sim" do usuário na hora.
- **Nomes na loja.** "Tably" sozinho estava ocupado. Como no Cashly, o nome é `Tably` + benefício por idioma, em `docs/app-store/metadata.json`; o nome no ícone continua "Tably". Sem "TabNews" no nome, para não usar a marca de terceiro.
  - "Tably : Actualités Tech" (fr) e "Tably: Tech-News lesen" (de) deram "já usado" e viraram "Tably : Lecteur d'actus tech" e "Tably: Tech-Nachrichten".
  - Ao adicionar um idioma, o App Store Connect preenche o nome em inglês, que já é deste app, e acusa "já usado" no salvamento seguinte. Adicionar um idioma por vez e recarregar a página depois de cada um.

- **[P2] Post ao lado do feed no iPad.** No iPad o post abre no painel lateral (cerca de 390 pt) e o feed fica com o resto da tela, o contrário do que a leitura pede; na fase 10 o post deve ficar com a coluna larga (ou o feed como barra lateral).
- **[P2] Post no Mac, no Vision Pro e na Apple TV.** Na etapa 5.2 o post foi visto no iPhone (em pé, deitado, claro, escuro e Dynamic Type grande) e no iPad; no Mac, no Vision Pro (onde a rota abre como folha, com Fechar e Compartilhar) e na Apple TV (fonte sem seta, em secundário) só compila, assim como o título da barra sempre visível nessas plataformas. Os comentários (5.3) e o perfil (5.4) também só foram vistos no iPhone; um link do TabNews dentro de um post abrindo no app foi coberto por teste de unidade (`TabNewsLinkTests`), mas não tocado no simulador, porque nenhum post à mão tinha esse link; na Apple TV o cabeçalho de cada comentário é um botão e recebe foco, mas o corpo não, então falta conferir a rolagem por comentários longos. Fase 10.
- **[P2] Feed no Mac, no Vision Pro e na Apple TV.** Na etapa 5.1 o feed foi visto no iPhone (em pé e deitado) e no iPad; no Mac e no Vision Pro só compila. No Mac e na Apple TV não existe puxar para atualizar, então uma lista já carregada só se renova ao voltar ao app depois de 10 minutos; falta um "Atualizar" (botão ou ⌘R) nessas plataformas. Fase 10.
- **[P2] Leitor em páginas lado a lado na Apple TV.** O usuário escolheu em 21/10/2026: na TV o post vira duas páginas como um livro aberto, com o controle virando a página (esquerda/direita), para usar a largura sem quebrar a ordem de leitura. Precisa medir e paginar os blocos (um bloco maior que a página, como código longo ou imagem, precisa de regra própria). Fase 10; até lá, coluna única de 1100 pt.
- **[P2] Ajustes na Apple TV.** A lista dos Ajustes quebra palavras ("Ap-pear-ance") nas colunas de 320 pt com as fontes da TV; entra na fase 10 (layout por plataforma). No leitor, os blocos de texto recebem o foco do controle remoto sem destaque visível (só a página rola) e o título grande da navegação fica por cima do texto ao rolar; o cartão `<details>`, a rolagem até o fim e a abertura pelo botão central foram verificados em 21/10/2026 (`MarkdownRemoteTests`).

- **[P1] Textos do Sobre.** "Private by design" e "No servers of its own and no account to create" vieram do template e são falsos para um cliente do TabNews (há conta e servidor de terceiros). Reescrever junto da fase 8, com o aviso de cliente não oficial.
- **[P2] Entitlements no tvOS.** Conferir no primeiro build assinado para Apple TV se `CloudDocuments` (iCloud Drive) e o `aps-environment` são aceitos; se não, separar o arquivo de entitlements por SDK.

- **[P1] Exportar dados volta com os salvos (fase 11).** Saiu na etapa 5.5 junto com o `Item`, por decisão do usuário, porque não havia dado da pessoa no aparelho. Os posts salvos do Pro voltam a pedir **Export Data** nos Ajustes e na tela de atualização obrigatória (`force-update.md`), e o banco SwiftData sincronizado pelo iCloud volta junto.
- **[P2] Contraste das cores de destaque escuras no modo escuro.** Cores como a ameixa (`85506F`) ficam perto de 2,2:1 sobre as linhas escuras em botões de linha, links de rodapé e botões proeminentes (revisão de design da 6.2). Uma variante clara de cada cor no modo escuro resolveria para todas as telas.
- **[P2] Trocar a senha pelo editor sem piscar o guia de sessão.** Recuperar a senha encerra a sessão (o TabNews encerra todas) e o Tably entra de novo sozinho; nesse meio-tempo o `SessionModel` marca a sessão como expirada e o guia pode tentar abrir sobre a folha da recuperação. Marcar essa saída como pedida antes de chamar `resetPassword` (revisão de código da fase 6).
- **[P2] Prévia do perfil cancelável.** `ProfileEditorModel.renderPreview` usa `Task.detached`, que segue rodando a cada tecla mesmo quando o resultado já não serve; trocar por uma tarefa guardada e cancelada a cada edição.
- **[P1] Tradução num aparelho de verdade.** O simulador não traduz e o Mac daqui não roda macOS 27; conferir no iPhone a primeira tradução (pedido de download do idioma), recusar o download (deve voltar ao original; se o framework devolver outro erro que não cancelamento, hoje aparece "Não foi possível traduzir"), um post longo com código e a qualidade em posts técnicos.
- **[P2] Manter negrito e links na tradução.** Testar `TranslationSession.translate(_: AttributedString)` com `skipsTranslation` no código para traduzir a frase inteira sem perder os destaques (decisão da etapa 6.6).
- **[P2] Parágrafo muito longo no editor em AX3.** Com um parágrafo único de 20.000 caracteres (a amostra `tably://developer/compose-long`) e Dynamic Type AX3, o campo fica em branco no simulador, mesmo rolando e com a CPU parada; no tamanho padrão aparece na hora, e em AX3 um texto comum aparece e se formata normalmente. Aconteceu com o `TextField` antigo e continua com o `TextEditor` de 24/10/2026 (que já tem altura máxima). Conferir no aparelho e com parágrafos normais; se repetir, é do TextKit com um parágrafo gigante.
- **[P2] Dono dos rascunhos enviados pelo id.** A lista de rascunhos no TabNews filtra pelo nome de usuário da referência; trocar o nome no editor de perfil esconde os rascunhos enviados antes. Guardar o id da conta no `SentDraft` (revisão de código da fase 7).
- **[P2] Editor sem conta carregada.** Se a conta não carrega ao abrir a folha, a chave do rascunho local fica sem dono (`/post`), igual para qualquer conta nessa situação; mostrar o erro da conta ou tentar de novo antes de fixar a chave (revisão de código da fase 7).
- **[P2] Texto próprio para a edição sem o original.** A folha usa a mensagem genérica de registro ausente ("Refresh the list"), que não combina com a edição (revisão de design da 7.4).
- **[P1] Pro no aparelho.** Conferir no iPhone com a flag `pro`: sincronização da Biblioteca entre dois aparelhos (publicar o esquema do CloudKit em Production antes de sair da flag, incluindo a `VoiceEntity` das vozes criadas (7c.5c) e a `HiddenEntity` e a `BlockEntity` da fase 8), resumos com Apple Intelligence ligada em posts longos e em português, e "Para você" depois de alguns dias de uso.
- **[P2] Biblioteca no iCloud, antes de sair da flag.** Gravar o dia do saldo como texto do calendário local (`yyyy-MM-dd`), para fusos diferentes não virarem dias diferentes; ouvir `NSPersistentStoreRemoteChange` para recarregar os curtidos e avisar as telas quando chega mudança de outro aparelho (revisão de código da fase 7b).
- **[P2] Paginador comum.** `FeedModel` e `PersonModel` repetem fases, `loadMore`, `loadMoreIfNeeded` e o contador de pedido; um `PublicationPager` `@MainActor @Observable` que recebe a função da página tiraria a repetição (revisão de código da fase 5).
- **[P2] Datas formatadas uma vez.** `PublicationSummary.age` cria um `RelativeDateTimeFormatter` por chamada e as linhas de comentário refazem as datas a cada desenho; guardar o texto na carga ou usar um formatador em cache.
- **[P2] Testes de interface sem o TabNews real.** `ContentTests` depende de posts que existem hoje; um argumento `-tably.developer.fixtures` com respostas gravadas deixaria a suíte estável sem rede (Xcode Cloud).
- **[P1] Site público com o texto do template.** `site/index.html` ainda fala de itens e de iCloud; refazer com o feed, o post e o perfil antes do lançamento.
- **[P2] `CloudDocuments` nos entitlements.** Sem uso desde a 5.5; conferir e tirar junto com a configuração do iCloud da fase 11.
- **[P2] Atalhos e App Intents (fase 12).** O atalho "New Item" do template saiu na 5.5; o `AppShortcuts.xcstrings` está vazio esperando as intents do Tably.
- **[P2] Ícones alternativos do Tably Pro.** Hoje a banca de jornal varia só por cor (`scripts/app-icon.py <saída> <clara> <escura>`); variar o conteúdo da prateleira pede um parâmetro novo no gerador. Na fase de temas e ícones, falta escolher as coleções, acrescentar os `case` em `AppIcon` (hoje só `standard`) e ligar a troca pelo `AppIconSwitching`; o `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS = YES` já está no projeto.
- **[P1] Links do Sobre.** Preencher `TablyAppStoreID`, `TablySupportEmail`, `TablyHelpURL`, `TablyPrivacyURL`, `TablyTermsURL` e `TablyWebsiteURL` no `Info.plist`.
- **[P2] Container e App Group.** Criar `iCloud.tably` e conferir `group.com.byescaleira` no portal da Apple antes do primeiro build assinado.

- **[P1] As 5 vozes prontas do Ouvir.** Gravar de 10 a 20 s limpos de cada pessoa que autorizou, guardar as autorizações e criar os registros `Voice` no CloudKit público na 7c.4.
- **[P1] Português do Pocket TTS.** Confirmar no teste técnico (7c.3) que o modelo português soa brasileiro; se soar de Portugal, avaliar o ajuste fino do Pocket TTS com fala brasileira ou o plano B com o Piper.
- **[P2] Estilo da voz traduzido.** O catálogo traz o estilo em inglês ("Calm") e a tela o mostra como veio. Um mapa de estilos conhecidos para chaves do catálogo de textos, ou nomes por idioma no registro `Voice` do CloudKit, resolveria.
- **[P2] Vozes na janela de Ajustes do Mac.** A linha Voices só aparece na aba Você, onde há navegação por rotas; a janela de Ajustes do Mac (⌘,) não a mostra.

- **[P2] Cápsulas do cabeçalho do post em AX.** No escuro com AX3, a cápsula "1 comment" quebra o número e a palavra em linhas soltas, com o ícone grande à esquerda; vale empilhar ícone e texto ou limitar o tamanho do texto nas cápsulas (visto ao conferir os comentários em 23/10/2026).
- **[P1] Download enxuto do modelo de 24 camadas.** O FluidAudio baixa a pasta inteira (1,9 GB), com as 27 vozes de exemplo (658 MB) e os pesos fp16 que não usamos. Baixar só os arquivos do caminho int8 deixaria o download perto de 700 MB.
- **[P1] Memória em iPhones mais antigos.** 961 MB foi medido num iPhone 17 Pro. Medir num aparelho com 6 GB de RAM e, se não couber, usar o modelo de 12 camadas nesses aparelhos.
- **[P2] Crédito da Kyutai no Sobre.** Os pesos do Pocket TTS são CC-BY-4.0 e pedem atribuição.
- **[P1] Ouvir na Apple TV.** O FluidAudio 0.17.7 não compila para o tvOS: o reconhecimento de fala dele usa APIs do tvOS 18 declarando o tvOS 17. Ficou fora da TV (`condition: .when(platforms:)` e `SilentSpeechEngine`) até uma versão corrigida, ou até a 7c.6 levar o áudio do iPhone para a TV pelo AirPlay.
- **[P2] Bloquear no fim da lista.** Bloquear o autor das últimas linhas do Feed ou do perfil não dispara a próxima página, porque as linhas que sobram já passaram do gatilho; carregar mais quando a lista visível encolher para dentro da distância de prefetch (revisão de código da fase 8).
- **[P2] Mais de 3 páginas filtradas seguidas.** Depois do limite de páginas puladas, a lista pode ficar em branco com mais páginas disponíveis; mostrar o rodapé de carregar mais nesse caso (revisão de código da fase 8).
- **[P2] Ocultar e bloquear entre janelas.** No iPad e no Mac com várias janelas, um bloqueio vale nas outras ao reabrir o app, como as curtidas; ouvir a mudança do banco resolveria as duas coisas.
- **[P2] Dicas no aparelho.** O TipKit não roda nos testes de unidade e os de interface escondem as dicas; conferir no iPhone, com "Show All Tips on Next Launch", o popover do coração e dos fones e a dica de qualificar abaixo das ações do post (fase 9).
- **[P2] Progresso dos guias no iCloud.** Hoje fica no `UserDefaults` de cada aparelho; poderia ir para o `NSUbiquitousKeyValueStore` junto dos Ajustes (fase 9).
- **[P2] Guias na janela de Ajustes do Mac.** A janela (⌘,) não tem sessão nem `showGuide`, então esconde a linha Guides, como já acontece com Voices (fase 9).
- **[P2] Diagramas em código na TV.** No leitor paginado, blocos de código quebram linha (decisão da fase 5 para a TV) e desmontam desenhos em ASCII; reduzir a fonte do bloco até caber na largura da página resolveria (fase 10).
- **[P2] Lista recriada ao mudar de coluna.** Girar o iPad 11" ou redimensionar a janela entre uma e duas colunas recria a tela do Feed ou da Biblioteca e recarrega a lista; subir o model da lista para fora da estrutura manteria a posição (fase 10).
- **[P1] Mac e Vision Pro na tela.** A fase 10 só compilou o Mac (menus, atalhos, janela) e o visionOS (duas colunas); conferir no Mac aberto e num Vision Pro ou runtime do visionOS (fase 10).
- **[P2] Leitor paginado da TV sem VoiceOver.** Para Controle por Voz e por Interruptor, expor as ações "Next page" e "Previous page" no botão do leitor (revisão de acessibilidade da fase 10).
- **[P2] Rodapé dos comentários na TV.** O texto fala em tocar e manter pressionado; na TV, trocar por um texto do controle remoto (revisão de acessibilidade da fase 10).
- **[P2] Contraste do texto secundário na linha selecionada.** Conferir 4,5:1 do domínio e dos contadores sobre o fundo da linha aberta, no claro, no escuro e com Aumentar contraste (revisão de acessibilidade da fase 10).

- **[P1] Busca de verdade.** A aba Busca é um placeholder; a API do TabNews não tem rota de busca, então falta decidir a fonte (busca local no cache e na Biblioteca, ou um índice próprio) antes de pôr o campo `.searchable`.
- **[P2] Editor com teclados de composição (japonês, chinês, coreano) e texto ainda não confirmado.** O editor reestiliza o texto a cada mudança; conferir no aparelho que a composição (texto marcado) não é interrompida. No simulador só o teclado em inglês foi usado, e uma vez uma palavra digitada apareceu sem estilo (ainda não entregue ao model) e se perdeu quando um atalho reescreveu o texto; não se repetiu nas tentativas seguintes. Se repetir, aplicar o atalho pelo próprio texto do editor em vez do texto do model.
- **[P2] Atalhos de Markdown junto do teclado.** Hoje ficam na última seção da folha; uma barra acima do teclado (`ToolbarItemGroup(placement: .keyboard)`) deixaria os atalhos à mão em textos longos.
- **[P2] Realce de tabelas, notas e HTML no editor.** O `MarkdownHighlighter` cobre títulos, ênfases, código, links, listas e citações; tabelas, notas de rodapé, `<details>` e fórmulas aparecem como texto comum enquanto se escreve.
- **[P1] Esquema do CloudKit com a `SourceEntity`.** Publicar em Production junto das outras entidades da Biblioteca antes de o Pro sair da flag (Fontes).
- **[P2] Fontes no limite grátis levam ao Pro.** Quando a loja da fase 11 existir, o rodapé do limite vira um botão para o paywall (Fontes).
- **[P2] Curtir e ouvir artigos de fontes.** O leitor de artigos ainda não curte, não guarda progresso e não lê em voz; ligar à Biblioteca e ao Ouvir (Fontes).
- **[P2] Atualização das fontes em segundo plano.** Hoje as fontes atualizam ao abrir o Feed ou o Início (a cada 15 minutos); a fase 12 pode buscar em segundo plano e avisar de artigos novos (Fontes).


## Divergências dos canvases `[Codify]` (29/10/2026)

Achadas na migração para o SPDD ([TBL-001](../spdd/README.md)); cada item está em "Known divergences" do canvas citado. Os de fonte arredondada, cópias do template e sistema mínimo saem na fase B; os de Ajustes, Developer, `LiteMode` e `Picker` segmentado, na fase C.

- **[P1] Ponte do Tably na Web sem produto (TBL-017).** `bridge/`, a tela "Ponte" do admin, o vetor e `docs/web.md` sustentam um Tably na Web que não existe; decidir construir (com ADR e rótulo de privacidade) ou remover.
- **[P1] Widgets e App Intents (TBL-016).** Não existem: o produto `TablyWidgetKit` não tem consumidor, `TablyServices.pendingURL` nada preenche e o catálogo `TablyWidgets` do `.byescaleira-sdd.json` não existe (fase 12).
- **[P2] `FeatureSettings` depende de `FeatureStore` (TBL-013).** Fere a regra 3 da constituição; mover o necessário para o `FeatureCore`.
- **[P2] Pro: textos e Apple TV (TBL-013).** "Included" lista "Listen to posts" com a flag `voices` desligada; "Manage Subscription", "Turn On Renewal" e "Update Payment Method" sem ação na Apple TV; `SubscriptionTests.monthlyUpgradesToAnnualRightAway` só afirma dentro de um `if let`.
- **[P2] Fontes no Início (TBL-011).** "From Your Sources" não aplica os termos silenciados do lugar Fontes.
- **[P2] Em alta (TBL-012).** `TrendingModel.examples` com palavras em português fora do catálogo.
- **[P2] Lógica em views.** `GuidesHubScreen` sem model (TBL-010); `PublicationLink.canModerate` e `canLike` (TBL-004, TBL-009); `TopicWord` (TBL-012); `VoteButtons` (TBL-006); `PlayerLine` (TBL-008); `DeepLinks.handle` e atrasos da splash e da oferta (TBL-016).
- **[P2] Models largos.** `ContentModel` (12 arquivos), `SessionModel` (sessão, conta, saldo, pareamento, publicação), `LibraryState` (histórico, segurança, filtros, navegação), `ListenPlayer` com `NowPlaying` (TBL-004, TBL-005, TBL-007, TBL-008).
- **[P2] Ouvir (TBL-008).** O consentimento da voz própria só vale na sessão (decidir se fica registrado); só `pt-BR` e `en` têm voz.
- **[P2] API (TBL-002).** 12 rotas sem chamador em `TabNewsRoutes`; `SessionStore.currentToken` muda estado dentro de um getter; mensagens do servidor em português sem tradução.
- **[P2] Testes que faltam.** `KeychainCredentialStore`, `URLSessionTransport`, `TablyDatabase.open` (TBL-002); autossalvamento de 0,6 s e o limite de 18.000 (TBL-006); `SourcesModel`, `ManageSourcesModel`, `ArticleModel` (TBL-011); `TopicModel` (TBL-012); `ProAccess` e `ProGate` (TBL-013); Developer inteiro (TBL-014); fontes remotas do CloudKit (TBL-015); `DeepLinks` e `DeepLinkTests` no tvOS (TBL-016); `OPTIONS`, 405 e limite de 16 KiB da ponte (TBL-017).
- **[P2] Salvos (TBL-007).** O `post.json` dos salvos não pede proteção de arquivo explícita (as imagens pedem); o gráfico de saldo usa Swift Charts direto, sem o `ByescaleiraCharts`.
- **[P3] `clientIP` (TBL-015, TBL-017).** A ponte usa o primeiro `X-Forwarded-For` e o admin o último; conferir atrás do Caddy.
- **[P3] Markdown (TBL-003).** Caso `.html` morto no `MarkdownBlockView`; Mermaid e TeX aparecem como código.
- **[P2] Contraste do azul céu (TBL-018).** `#2477B8` dá 4,77:1 sobre branco e 4,27:1 sobre o cinza agrupado claro; onde o destaque vira texto sobre o fundo agrupado (palavra em destaque do Em alta), conferir no aparelho e, se precisar, escurecer o claro no kit.
- **[P2] Caminhos do iOS 26 sem runtime (TBL-018).** Rodar a suíte e gravar uma voz num simulador 26 quando houver o runtime; no 26.0 o mini player pode deixar a cápsula vazia na barra das abas.
- **[P2] Ajustes na ordem do playbook (TBL-014).** Faltam Notifications e iCloud/Dados e Backup, e Content e Voices ficam fora dos grupos do `settings-structure.md` (decisão do usuário); rever quando entrarem as notificações.
- **[P2] Linha aberta nos Ajustes dobrados (TBL-021).** A página aberta do outro lado da dobra não marca a linha de origem como selecionada (`.isSelected`), porque o `DisclosureLink` entrega uma view e não uma rota; resolver quando as páginas dos Ajustes virarem `Route`.
- **[P3] Página dos Ajustes ao desdobrar (TBL-021).** A página aberta do outro lado fecha ao desdobrar a tela (limitação aceita no canvas).
- **[P3] Seção recriada ao dobrar (TBL-021).** Dobrar, desdobrar ou girar dobrado troca a forma da seção e recria o `SectionScreen` e o model dele: a lista recarrega e a rolagem volta ao topo, como já acontecia entre pilha e colunas. No Duo dobrar é frequente; manter a identidade da raiz entre as formas.
- **[P3] Rolagem sob o vinco deitado (kit 0.7.1).** Com a dobra horizontal, o texto que rola passa sob a metade da faixa do lado dele (cerca de 10 pt), como sob uma barra; parado, nada fica na dobra.
- **[P2] Pílulas do kit (TBL-019).** A pílula selecionada do `ChoicePills` se distingue só pela cor; pôr um segundo sinal no kit (símbolo ou peso). Conferir na Apple TV a altura das pílulas na Biblioteca vazia (`maxHeight: .rowHeight * 2`).
- **[P3] Cabeçalhos do Developer (TBL-019).** As seções do kit usam `sectionTitle()` (Bricolage, preto) e as do Tably (Store) o cabeçalho cinza do sistema; alinhar quando o Developer ganhar a próxima mudança.
- **[P1] Mídia da loja com a Bricolage (TBL-020).** As legendas já usam a Bricolage; faltam refazer as capturas do iPhone 6,9" e do iPad 13" e o keyart, que pedem esses simuladores (não existem nesta máquina) e as capturas cruas. Bloqueia o envio da 1.0, que você decidiu fazer depois da adequação.
- **[P2] Site com a SF arredondada (TBL-020).** `site/style.css` usa `ui-rounded`; trocar pela Bricolage nos títulos e SF Pro no corpo, e publicar com o seu ok.
