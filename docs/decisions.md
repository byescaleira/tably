# Decisões

Histórico congelado em 29/10/2026; decisões novas vão para [docs/adr/](adr/README.md).

Registro das decisões que moldam o código, em ordem. Cada entrada diz o que foi decidido e por quê; o detalhe de implementação está no código e no histórico do git.

## 20/10/2026: criação do Tably

- **Estrutura do template `apple-sdd`.** Projeto Xcode fino com pasta sincronizada, pacote `TablyKit` com um target por feature (`FeatureHome`, `FeatureGuides`, `FeatureSettings`), `FeatureCore` para o compartilhado e `AppShell` como único ponto que conhece todas. É a forma do Cashly, para que cada app novo saia igual.
- **iOS, iPadOS, macOS e visionOS 27** com o mesmo código, Swift 6 e `ENABLE_DEBUG_DYLIB = NO` (App Intents registram em Debug).
- **Dados em SwiftData com CloudKit** no container `iCloud.tably`, desligado no simulador; App Group `group.com.byescaleira`.
- **Design system completo** copiado do Cashly, com tokens obrigatórios pelo lint; nada de anéis circulares, toolbar sem `.fill`, `.fontDesign(.rounded)`.
- **Dez idiomas** (en, pt-BR, es, de, fr, it, ja, ko, zh-Hans, ru) num catálogo único, todos traduzidos.
- **`Item` como exemplo vertical** (domínio, dados, Início, editor e testes) para mostrar o caminho completo; é substituído pela primeira entidade real.
- **Sem widget, assinatura ou onboarding no início.** Entram quando o produto pedir, seguindo as referências da skill (`platform-integrations.md`, `monetization.md`, `onboarding-and-guides.md`).
- **Pronto para a loja desde o início.** Atualização obrigatória (`AppRelease` no banco público do CloudKit, `AppUpdateModel`, `UpdateHoldModel`, tela de bloqueio com Atualizar e Exportar dados, cache `app-release.json`; ver `force-update.md`), novidades em Ajustes › Sobre (`ReleaseNote`, `WhatsNewScreen`), modo vitrine `-tably.developer.showcase YES` só em Debug, inicializador do schema do CloudKit (`-TablyInitializeCloudSchema`, só no aparelho) e o atalho "New Item" com as frases em `AppShortcuts.xcstrings`.
- **Loja preparada, sem código de assinatura.** `Tably.storekit` com o grupo "Tably Pro" (mensal e anual, anual no nível 1, 7 dias grátis) ligado ao scheme `Production`; scheme `Sandbox` sem ele; alvo `TablyStoreTests` hospedado pelo app, com o plano `StoreKit`, conferindo o catálogo (`scripts/store-test.sh`). O `FeatureStore` entra seguindo `monetization.md`.
- **Testes de interface em XCTest** no alvo `TablyUITests` (isolamento `nonisolated`, o único lugar sem Swift Testing), com um teste de abertura; `scripts/ui-test.sh`.
- **`scripts/audit.sh` pula** enquanto o pacote não tiver o executável `TablyAudit` (receita em `tooling-and-ci.md`).
- **Exceções da auditoria (`.apple-sdd.json › allow`).** `literal-color` vale no `TablyDesignSystem`, onde as cores são definidas, e no `TablyDesignSystemTests`, que testa o `Color(hex:)` com textos de cor; `foreign-localization` vale em `TablyDomain/Localization`, que implementa o `String(appLocalized:)`.

## 20/10/2026: recomeço do Tably no apple-sdd

- **O código anterior foi arquivado na branch `legacy/v0` (tag `legacy-v0`), e o app recomeçou do template na mesma pasta**, por decisão do usuário. A versão anterior era um cliente em camadas sobre Nebula e Cosmos. As ilustrações, os ícones Development/Production e a `SignupScreen` ficaram nesse commit e podem voltar quando houver tela para eles. O sistema de ilustrações continua no worktree `worktree-doodle-illustrations`.
- **apple-sdd puro, sem Nebula nem Cosmos**, por decisão do usuário. Rede, Keychain e design ficam no `TablyKit`, no padrão do Cashly, para o `bin/audit` e o `design-reviewer` valerem sem exceções.
- **A 1.0 sai em iPhone, iPad, Mac, Apple TV e Apple Vision Pro**, por decisão do usuário. O template cobre iOS, macOS e visionOS, então o tvOS entra como plataforma nova no `TablyKit` e no projeto. Isso fica registrado aqui porque nenhum app do Cashly tem tvOS ainda.
- **Freemium com Tably Pro**, por decisão do usuário. Tudo o que a conta faz no site fica grátis; o Pro só leva o que o app acrescenta (ver `brief.md`).
- **Não há ambiente local do TabNews; o código oficial é o contrato**, por decisão do usuário. O mapa `docs/research/tabnews-api.md` foi conferido rota por rota contra `filipedeschamps/tabnews.com.br` no commit `11aa57b` (19/10/2026): são 26 handlers e 34 combinações de método e caminho. Os testes da camada de rede usam respostas gravadas a partir desse contrato, não um servidor.
- **Exigências da revisão para conteúdo de terceiros desde a spec.** Denunciar, bloquear e ocultar ficam locais, e a exclusão de conta vira um pedido por e-mail, porque a API não tem rota para isso (`DELETE /users/[username]` é banimento de moderador).

## 20/10/2026: brief aprovado

- **Brief aprovado pelo usuário, sem mudanças de público nem de posicionamento.**
- **Nome na loja "Tably: Reader for TabNews" (en-US) e "Tably: Leitor do TabNews" (pt-BR)**, por decisão do usuário. Se a revisão recusar a marca "TabNews", a alternativa é "Tably: Tech News Community".
- **Tably Pro**, por decisão do usuário: temas e ícones, widgets, leitura offline e salvos sincronizados pelo iCloud, filtros e alertas de respostas, inteligência no aparelho com Foundation Models e App Intents com a Siri e a Apple Intelligence. Tudo o que o site faz continua grátis. Os preços ficam para a fase da loja.

## 20/10/2026: Apple TV como quinta plataforma (fase 1)

- **tvOS 27 entra no mesmo pacote e no mesmo target do app**, sem target separado, como o Mac e o visionOS. O template não tinha tvOS; ele foi acrescentado ao `Package.swift`, aos quatro blocos de configuração do projeto e ao `scripts/build.sh`, que agora compila iOS, macOS, tvOS e visionOS por padrão.
- **Os desvios do tvOS seguem o ramo do visionOS sempre que a falta é a mesma** (fundo do sistema, sem inspector, sem teclado na rolagem), para não abrir um terceiro caminho. A tabela fica em `architecture.md › Plataformas`.
- **Sem deslizar na Apple TV.** O controle remoto não tem gesto de deslizar em linha, e toda linha com ação já tem as mesmas ações no menu de contexto (pressionar e segurar), então o deslizar some sem perder nada. Um segundo `contextMenu` empilhado esconderia o primeiro.
- **Sem "Export Data" na tela de atualização obrigatória da Apple TV**, por decisão do usuário ("pode remover o exportar data da Apple TV"). O tvOS não tem `fileExporter` nem onde salvar arquivo. Os dados do Tably ficam na conta do TabNews e no iCloud da pessoa e continuam exportáveis pelo iPhone, iPad ou Mac. É a única exceção à regra de `force-update.md`, e a sincronização pelo iCloud na Apple TV depende dos entitlements que ainda serão conferidos (backlog, P2).
- **Sem compartilhar na Apple TV.** O sistema não tem `ShareLink` lá, então a seção do Sobre que convida a compartilhar some.
- **O ícone da Apple TV é gerado das camadas do `TablyIcon.icon`.** O `ictool` do Icon Composer não exporta para tvOS, então `scripts/tv-icons.swift` desenha o fundo e cada grupo do `.icon` como camadas separadas (que dão a profundidade ao focar) e as imagens de Top Shelf. Trocar o ícone continua sendo um passo só: `scripts/icons.sh`.
- **`AppPlatform` ganhou `tvos`.** A Apple TV tem versão própria no App Store Connect, então a atualização obrigatória precisa de uma política própria; o admin lista a Apple TV junto das outras.

## 20/10/2026: leitor de markdown próprio

- **O Tably terá o próprio leitor de markdown, `TablyMarkdown`, sem dependência externa**, por decisão do usuário ("vamos ter que construir nosso leitor de markdown mais moderno"). O `AttributedString(markdown:)` da Apple não desenha tabelas, blocos de código nem imagens, e o Markly da versão anterior ficou de fora para manter a Lottie como a única dependência.
- **Parser num motor sem UI e renderização no design system.** O parser de GFM vira uma árvore de blocos testada em Swift Testing com os posts reais do TabNews como casos. A renderização em SwiftUI recebe essa árvore e não sabe nada de markdown, como as análises do Cashly separam motor e tela.
- **Fase própria no roadmap (fase 4), antes de "Ler".** As fases seguintes foram renumeradas.

## 20/10/2026: ícone do app

- **Pasta de vidro laranja com a aba no alto e um T serifado creme no centro**, versão escolhida pelo usuário "por enquanto" entre duas propostas (a outra tinha um bolso de vidro na frente cobrindo a base do T). Substitui a estrela do template, que o usuário achou ruim. A aba remete às abas do TabNews; o T vem da New York, a serifada do sistema, convertida em contorno, então o ícone não depende de fonte instalada.
- **Mesma linguagem do Cashly:** fundo creme (noturno no escuro), peça de vidro na cor do app e símbolo creme, com as cores do template. A Apple TV recebe as mesmas camadas pelo `scripts/tv-icons.swift`.

## 20/10/2026: widgets e Siri no grátis

- **Widgets, App Intents, Siri e Atalhos ficam inteiros no grátis**, por decisão do usuário ("Widget e Siri estão tudo no free"). Isso revê o escopo do Pro registrado em "20/10/2026: brief aprovado" e volta a seguir a regra do apple-sdd de que o uso do dia a dia nunca é pago. O Tably Pro fica com temas e ícones, leitura offline e salvos pelo iCloud, filtros e alertas de respostas, e Foundation Models.

## 20/10/2026: transporte do cliente da API (etapa 2.1)

- **`TablyAPI` é um alvo sem dependências, e o `TabNewsTransport` é o único protocolo**, porque é o que injeta a rede nos testes. Nada de servidor de teste: o `StubTransport` dos testes devolve respostas montadas das fixtures gravadas do contrato.
- **O cliente não guarda sessão.** `send(_:session:)` recebe o token e devolve a mudança de cookie (`SessionCookie.set` ou `.cleared`); os cookies automáticos da `URLSession` ficam desligados. O Keychain será da camada de dados, para o login ter um dono só.
- **"Sessão expirada" é o 401 que apaga o cookie.** O TabNews devolve 401 também para senha errada no login; só o 401 de sessão inválida manda `Set-Cookie: session_id=invalid`, então é esse sinal que separa os dois (`TabNewsError.sessionExpired`), não a mensagem.
- **Cancelamento continua sendo cancelamento.** `URLError.cancelled` vira `CancellationError`, para os models seguirem o padrão `catch is CancellationError {}` sem tratar cancelamento como erro de rede.
- **Datas com e sem milissegundos.** O TabNews manda `toJSON()` com milissegundos e `Z`, mas o `/status` usa `formatISO` sem fração e com fuso; o decodificador aceita os dois.
- **Os testes do motor rodam no simulador, como o resto.** `swift test` no Mac não carrega a suíte (o `TablyDataTests` pede um símbolo do CloudKit que o host não tem), então vale a regra do manual.

## 21/10/2026: rotas de conteúdo (etapa 2.2)

- **As rotas são funções de `TabNewsRoutes` que devolvem `Endpoint` tipado**, uma por combinação de método e caminho, para cada uma ser testada sem rede (caminho, método, query e corpo exatos) e a camada de dados só escolher a função.
- **Excluir é editar.** `deleteContent` manda `PATCH` com `{"status":"deleted"}`, porque o TabNews não tem `DELETE` de conteúdo; e `updateContent` recusa o corpo vazio antes de sair do aparelho, já que o servidor responderia 400.
- **Enums de resposta caem em `.unknown`** pelo protocolo `FallbackDecodable`, e o banco do TabNews já tem um tipo que a API não mostra (`pitch`); um valor novo não pode derrubar o feed.
- **Rotas brutas pedem o tipo exato** (`image/png` na miniatura, XML no RSS). O `*/*` genérico também esbarrava na auditoria, que lê `/*` como comentário.

## 21/10/2026: sessão e usuários (etapa 2.3)

- **As permissões viram o enum `UserFeature`, com as 28 de `models/user-features.js`** e `.unknown` para qualquer nova, porque as telas vão decidir pelo que a conta pode fazer (publicar, comentar, moderar), e o contrato dizia 31 por engano (corrigido).
- **Editar perfil não manda senha.** O TabNews descarta a senha no `PATCH /users` ("TEMPORARY" no código); trocar senha é pela recuperação. O corpo só tem nome, e-mail, descrição e notificações, e o vazio é recusado antes de sair.
- **A recuperação recebe `.email` ou `.username`, nunca os dois**, porque o servidor faz o nome vencer quando chegam juntos e o nome exige permissão de moderador.

## 21/10/2026: o resto da API (etapa 2.4) e fim da fase 2

- **As 34 rotas do TabNews estão no `TablyAPI`, inclusive as de moderação e administração** (grafo de votos, lista de usuários, banimento, migrações e firewall), porque o roadmap pede o cliente completo; as telas que as usam ficam para quando houver pedido, e nada no app as chama sem a permissão certa (`UserFeature`).
- **Campos sem forma fixa ficam tolerantes.** O `metadata` dos eventos vira `JSONValue` e os ids do grafo de votos viram `FlexibleValue` (texto ou número), em vez de tipos que quebrariam com a próxima mudança do TabNews.
- **O `/swr` é o relógio do servidor (`ClockPayload`).** Ele só devolve `{ timestamp }` em milissegundos e serve para medir a diferença de relógio, não tem relação com cache.
- **O status 503 do `/status` não traz o corpo**, porque o cliente trata todo não 2xx como erro; para saber se o TabNews está fora, basta o código.
- **Revisão de código da fase 2: um tipo público por arquivo.** Os arquivos que juntavam respostas e pedidos (`SystemPayloads`, `ContentRequests` e outros) foram separados, um tipo por arquivo, como manda o apple-sdd; os corpos internos ficam junto da rota ou do tipo que os usa.
- **Apagar o link de origem é explícito.** `ContentUpdateBody(removesSourceUrl: true)` manda `"source_url": null`, porque `nil` nos outros campos quer dizer "não mudar" e some do corpo. Criar conteúdo também aceita `slug` e `type` (anúncio).

## 21/10/2026: plano da fase 3

- **O `Item` do template sai na fase 5, não na 3.** Ele é usado pela tela Início e pelo editor de exemplo; tirá-lo agora exigiria uma tela provisória só para ser jogada fora quando o feed substituir o Início.
- **Cache em banco local separado do banco sincronizado.** O que vem do TabNews é público e recuperável, então não vai para o iCloud da pessoa; o banco sincronizado fica para o que é dela (salvos e bloqueios, nas fases 8 e 11).
- **Validação do servidor aparece com a mensagem dele.** Os casos conhecidos (sem rede, sessão expirada, senha errada, conta não ativada, sem permissão, não encontrado, muitas tentativas, servidor fora) têm texto próprio nos 10 idiomas; o resto das validações de 400 e 422 mostra o texto do TabNews, em português, porque não há como prever cada regra.
- **Sessão só neste aparelho.** O token fica no Keychain sem iCloud Keychain, como uma sessão do site em cada navegador; sair num aparelho não derruba os outros.
- **A entidade é `Publication`, não `Content`.** Um tipo `Content` no domínio sombreia o `Content` do SwiftUI (o parâmetro de `ViewModifier.body(content:)` e das views genéricas) em toda tela que importa o `TablyDomain`; a `WhatsNewScreen` deixou de compilar. "Publicação" é como o TabNews chama post e comentário; os nomes da API (`ContentPayload`) continuam como no servidor.

## 21/10/2026: domínio do TabNews (etapa 3.1)

- **Entidades com propriedades `var` e um `init` curto** (`Publication(id:reference:status:kind:)`), porque a publicação tem 14 campos e o lint limita funções a 7 parâmetros; a conversão da fase 3.2 preenche o resto.
- **`Account.can(_:)` responde "não" para tudo quando a conta está banida (`nuked`)**, mesmo que sobre alguma permissão, para nenhuma tela oferecer ação que o servidor vai recusar.
- **`PublicationDraft` repete as regras do TabNews** (título obrigatório no post e até 255, corpo até 20.000, link só `http` ou `https` até 2.000), para o editor avisar antes de enviar; o servidor continua sendo quem decide.
- **Sete erros novos com texto nos 10 idiomas** (sem internet, sessão encerrada, e-mail ou senha errados, conta não ativada, sem permissão, tentativas demais, TabNews fora do ar) e `.rejected` para a mensagem de validação do servidor.

## 21/10/2026: conversão, erros e repositórios (etapa 3.2)

- **Um gateway concentra o envio.** `TabNewsGateway` pega o token, manda pelo `TabNewsClient`, guarda o cookie renovado, esquece a sessão quando ela expira e traduz o erro; os repositórios só escolhem a rota e convertem. A sessão entra por um protocolo interno (`SessionAccess`), que o `SessionStore` da etapa 3.3 implementa.
- **Rascunho inválido não sai do aparelho.** `publish` e `edit` conferem `PublicationDraft.isValid` antes de montar o pedido e devolvem `TablyError.onSave`.
- **Escopo do feed explícito.** Posts, comentários ou tudo viram `with_root` e `with_children` sempre preenchidos, porque o feed geral e o de uma pessoa têm padrões diferentes no TabNews.
- **Testes do `TablyData` usam `@testable import`** para testar conversão, erros e repositórios, que são internos ao alvo; o resto do app só vê os protocolos.

## 21/10/2026: sessão e conta (etapa 3.3)

- **`SessionStore` é o dono do login.** Um `actor` que lê e grava o token por um `CredentialStore`: no app, o Keychain (`KeychainCredentialStore`, só neste aparelho); nos testes e no banco em memória, um cofre em memória. O banco em memória nunca toca o Keychain.
- **Sair sempre sai.** Mesmo sem internet ou com erro do servidor, o login local é apagado; só o cancelamento interrompe, e ainda assim limpa antes.
- **O estado do login é um fluxo** (`sessionStates()`), que começa pelo estado atual e só avisa quando muda, para a fase 6 reagir a entrar, sair e sessão expirada sem consultar o Keychain a cada tela.
- **Os repositórios do TabNews entram no pacote `Repositories`**, montados pelo `TablyDatabase` com o mesmo gateway e a mesma sessão para todos. Os campos de `Repositories` viraram `var` para um teste trocar um repositório só.

## 21/10/2026: cache offline (etapa 3.4) e fim da fase 3

- **O cache é um banco próprio, não uma configuração do banco do app.** Revê o "banco local separado" do plano: um `ModelContainer` à parte ("TablyCache", sem CloudKit) mantém as entidades do cache fora do schema que o `-TablyInitializeCloudSchema` envia ao CloudKit, fora do plano de migração e fora do export de dados da pessoa.
- **Só a falta de internet cai para o cache.** Um 404 ou um erro do servidor sobem mesmo com cópia guardada, para a tela não mostrar como atual algo que o TabNews tirou do ar.
- **A lista do cache diz de quando é** (`Page.source = .cache(data)`); publicação e comentários voltam sem marca, e a tela da fase 5 mostra o aviso de sem internet pelo próprio estado da rede.
- **`Publication` e `CommentNode` ficaram `Codable`** para o cache guardar o domínio direto em JSON, sem um segundo modelo.
- **Revisão de código da fase 3.** O vencimento do token pela data passou a avisar a saída no fluxo de estado; a expiração só apaga o token que foi enviado no pedido (sem derrubar um login mais novo); falhar ao ler a conta logo depois de entrar desfaz o login; o Keychain usa `kSecUseDataProtectionKeychain` para o "só neste aparelho" valer no Mac; o cache corrompido é recriado em vez de impedir o app de abrir; editar grava a versão nova no cache; e as árvores de comentários têm limite próprio (100), separado das páginas do feed (50).

## 21/10/2026: plano da fase 4, o leitor de markdown

- **O leitor segue o markdown que o TabNews mostra, conferido no código oficial (`@tabnews/ui`).** ByteMD com `gfm`, `breaks`, `gemoji`, `math` (com a regra própria do TabNews para fórmula em linha), `highlight` e `mermaid`, e HTML pelo sanitizador padrão. O mais importante para o leitor é o `breaks`: toda quebra de linha vale como quebra, ao contrário do CommonMark puro; sem isso, os posts escritos linha a linha virariam um parágrafo corrido.
- **Fórmula e diagrama aparecem como o código-fonte, por enquanto.** Desenhar TeX e mermaid nativamente é um projeto à parte; até lá, a fórmula aparece em fonte monoespaçada e o diagrama como código com o rótulo "Diagrama", sem esconder nada do que a pessoa escreveu.
- **A renderização mora no `FeatureCore`, não no design system.** O design system não depende de nenhum alvo, e o leitor será usado pela leitura do post e pela prévia do editor (duas features).
- **Corpo do post na fonte padrão do sistema.** A arredondada fica nas telas e títulos do app; texto longo de leitura cansa nela.

## 21/10/2026: blocos do markdown (etapa 4.1)

- **Parser de blocos linha a linha, com contêineres recursivos.** Citação, item de lista e nota de rodapé recortam as próprias linhas (tirando `>` ou o recuo) e chamam o parser de novo; blocos-folha (código, título, tabela, fórmula, HTML) leem direto. É mais simples que o algoritmo de contêineres abertos do CommonMark e cobre o que os posts do TabNews usam.
- **Os trechos ficam brutos até a etapa 4.2.** Cada parágrafo, título e célula guarda um único `.text` com o texto original; a 4.2 resolve os trechos numa segunda passada, depois de todas as definições de link do documento serem conhecidas (elas podem vir depois do uso).
- **Tabela começa na última linha do parágrafo.** Como no GFM, a linha de cabeçalho é a última do parágrafo em andamento quando aparece a linha de alinhamento com o mesmo número de colunas; o resto do parágrafo fica antes da tabela.
- **HTML só abre bloco com tag de bloco ou com uma tag sozinha na linha.** `<details>` vira bloco; `<kbd>Ctrl</kbd> + C` no começo da linha continua parágrafo, para o HTML em linha da 4.2.

## 21/10/2026: o leitor segue o design system

- **A renderização do markdown segue o design system do app**, por pedido do usuário ("o markdown tem que seguir nosso design system"): tokens de tipografia, espaçamento, raio, opacidade e cor do `TablyDesignSystem`, `.fontDesign(.rounded)` como nas outras telas e as superfícies e componentes existentes nos blocos. Revê "Corpo do post na fonte padrão do sistema" de "21/10/2026: plano da fase 4".

## 21/10/2026: trechos do markdown (etapa 4.2)

- **Tabela de emoji do gemoji como recurso, com a licença ao lado.** Com o ok do usuário, o `db/emoji.json` do `github/gemoji` (licença MIT) foi baixado uma vez e reduzido por `scripts/gemoji.py` a um mapa `{nome: emoji}` de 1.913 nomes (42 KB, sem os emojis próprios do GitHub). Não é dependência: é um arquivo de dados versionado, carregado uma vez.
- **Ênfase pelas regras de delimitadores do CommonMark** (lados que abrem e fecham, `_` que não abre no meio de palavra, regra dos múltiplos de 3), para `snake_case` e `2 * 3` não virarem itálico.
- **Tags HTML pareadas antes da ênfase.** `<b>` até o `</b>` correspondente vira negrito com a ênfase resolvida dentro; tag desconhecida e comentário somem e o texto fica, como o sanitizador do site faz.
- **Endereço solto vira link só fora de link e de código**, com a pontuação final e o parêntese sem par cortados, como no GFM.

## 21/10/2026: desenho do markdown (etapa 4.3)

- **Cada trecho declara a própria fonte, e o texto do leitor não herda o desenho da tela.** O `.fontDesign(.rounded)` da tela troca o desenho de qualquer fonte por arredondado, e a SF arredondada não tem itálico: na primeira versão, itálico e código em linha saíram iguais ao texto comum (visto no simulador). Agora o texto comum é arredondado explícito, o itálico usa a SF padrão e código, tecla e fórmula usam monoespaçada.
- **Célula de tabela até um terço da coluna de leitura.** Sem limite, uma célula comprida empurrava as outras colunas para fora da tela do iPhone sem nenhum sinal de que existiam; com metade da coluna, a terceira coluna ainda ficava de fora.
- **Link de verificação só em Debug: `tably://developer/markdown`.** Navegar tocando no simulador perdia toques durante a splash; o link, junto do argumento `-tably.developer.openURL`, abre a prévia direto, como o apple-sdd pede para verificar telas no aparelho.
- **Bloco HTML aparece como texto monoespaçado por enquanto.** O `<details>` recolhível e as tags do bloco ficam para a etapa 4.4.

## 21/10/2026: acabamento do leitor (etapa 4.4) e fim da fase 4

- **Destaque de sintaxe próprio, simples e por família de linguagem.** Um leitor de caracteres separa palavra-chave, tipo (nome com inicial maiúscula), texto, número e comentário, com tabelas de palavras por linguagem; sem gramática completa, porque o objetivo é ler código num post, não editar. As cores são da paleta do design system, nunca cores novas.
- **`<details>` vira bloco próprio (`MarkdownBlock.details`).** O parser lê até o `</details>` correspondente, mesmo com linhas em branco no meio (o conteúdo de dentro é markdown), e os outros blocos HTML passam pelo leitor de trechos, como o sanitizador do site faz.
- **Na Apple TV, código e tabela quebram linha e as rotas entram na pilha.** A rolagem horizontal não tem como receber foco com o controle remoto, e a tela é larga o bastante; e a rota abria numa folha estreita, porque a TV larga tentava abrir "ao lado" sem ter inspector.
- **Sem marcadores de comentário no código-fonte.** A auditoria do apple-sdd lê `//` e `/*` em qualquer texto como comentário, então o destaque monta esses marcadores caractere a caractere e a amostra da prévia não usa `//`.
- **Limites contra entrada hostil, achados na revisão de código.** O conteúdo de um post vem de qualquer pessoa, então o leitor não pode travar: aninhamento para em 32 níveis (o resto vira texto, nada some), marcadores repetidos demais são texto, a ênfase segue o algoritmo do CommonMark com limite inferior de busca e com o comprimento original da sequência na regra do 3 (sem custo quadrático), os colchetes usam pilha de aberturas e rótulo de até 999 caracteres, as tags HTML são lidas uma vez e pareadas com pilha, e o e-mail solto só é procurado quando há `@`. Os regex do Swift são recompilados toda vez que o literal é avaliado e `Regex` não é `Sendable`, então os padrões ficam numa estrutura criada uma vez por documento no `ParseContext`, em vez de `static let`.
- **O conteúdo de `<script>`, `<style>`, `<iframe>`, `<textarea>`, `<noscript>` e `<template>` some junto com a tag.** O sanitizador do site remove esses elementos inteiros; mostrar o texto de dentro exibiria código ou CSS no meio do post. O bloco HTML dessas tags vai até a tag de fechamento, mesmo com linhas em branco, e um `</details>` dentro de bloco de código não fecha o cartão.
- **Cores do código só da paleta, escolhidas pelo contraste.** Cores semânticas (`.positive`, `.warning`) dariam sentido de "certo" ou "atenção" a texto e número; mostarda e oliva ficavam abaixo de 4:1 no modo claro sobre a superfície do código (achado da revisão de design). Ficaram jeans (palavra-chave), ameixa (tipo), azul-petróleo (texto), marrom (número) e o secundário (comentário), em `CodeToken.Kind.color`.
- **Chevron do `<details>` terciário e linha de toque de 44 pt**, como as linhas que se abrem nas outras telas; na Apple TV o cartão não recebe o foco do bloco, porque o botão dele já recebe.
- **Coluna de leitura de 1100 pt na Apple TV (560 pt nas outras plataformas).** Com 560 pt, o corpo da TV cabia em umas 35 letras por linha numa tela de 1920 pt (pedido do usuário em 21/10/2026); 1100 pt dá cerca de 70. O token `.readableColumn` muda por plataforma, então valem também as outras telas com `readableWidth()`. Atenção ao build incremental: o valor padrão do argumento de `readableWidth()` é avaliado no módulo que chama, e mudar só o token não recompila quem chama; foi preciso tocar nesses arquivos.
- **Na Apple TV, o post vai virar duas páginas lado a lado, e não duas colunas roladas.** O usuário sugeriu duas colunas como nas telas do app; o `AdaptiveList` alterna seções independentes entre colunas, o que num post vira leitura em zigue-zague, e colunas de jornal roladas obrigam a descer a primeira e voltar ao topo para ler a segunda. O usuário escolheu páginas lado a lado viradas pelo controle, que mantêm a ordem de leitura; entra na fase 10.

## 21/10/2026: plano da fase 5 (ler o TabNews)

- **Fase 5 em cinco etapas, spec em `docs/feed.md`.** Feed, post, comentários, perfil e a saída do template, cada uma testável sozinha e com parada para o ok do usuário.
- **Feed e perfil no `FeatureFeed`, post e comentários no `FeatureContent`.** O perfil é uma lista de publicações com a mesma linha do feed; o post e a árvore dividem o mesmo model e a mesma rolagem.
- **A ordem e os números são os do site, sem filtro próprio.** Relevantes é `strategy=relevant` e Recentes é `strategy=new`; filtros e alertas ficam no Pro (fase 11).
- **Trabalho num worktree (`.claude/worktrees/feed`).** Outra sessão do usuário estava no `feature/app-icon` com mudanças sem commit no checkout principal; a fase 5 sai da `development` num worktree para não mexer nelas.

## 21/10/2026: feed (etapa 5.1)

- **Crítica da tela anterior:** o Início era o exemplo do template (lista de "itens" com herói de contagem e botão +), sem nenhuma relação com o TabNews; quem abria o app não lia nada.
- **O feed é uma `List` com `readableWidth()`, não `AdaptiveList` (decisão do usuário, a partir da revisão de design).** O feed é uma lista contínua de uma seção só; nas colunas do `AdaptiveList` (iPad, paisagem) ele ocuparia só a primeira coluna e deixaria a outra vazia. Vira regra: aba de lista contínua usa `List` + `readableWidth()` (registrada no `design-system.md`).
- **A linha repete o site: "5 tabcoins · 12 comentários · autor · há 3 h".** Quem usa o site reconhece na hora; o domínio da fonte fica numa linha própria com o símbolo de link, como nos leitores de Hacker News (Hack, Octal), porque diz de onde vem o link antes de abrir. O resumo mora no `FeatureCore` (`PublicationSummary`) para o perfil e o post reaproveitarem.
- **Relevantes e Recentes num seletor segmentado no topo da lista**, guardado entre aberturas; o título continua "Início". O fim de Relevantes (pool finito de 7 dias) oferece "Ver recentes" em vez de parecer vazio.
- **Plural com variação `zero` em português.** No CLDR, o 0 é singular em português e saía "0 comentário"; a variação `zero` corrige para "0 comentários". Em francês o 0 no singular está certo ("0 commentaire") e fica sem `zero`.
- **Título sem limite de linhas nos tamanhos de acessibilidade.** Com 3 linhas, o título de um post virava reticências no maior Dynamic Type.
- **Na etapa 5.1 a linha ainda não abre o post.** A rota do post chega na 5.2; não há tela provisória.
- **Revisão de design da 5.1.** Trocar a ordem limpa a lista e mostra as linhas de exemplo (antes ficavam os posts da ordem anterior sob o segmento novo); atualizar com a lista na tela e falhar mostra o motivo e "Tentar de novo" no rodapé, sem apagar a lista nem travar a paginação; feed vazio e falha da primeira página usam o `EmptyStateView` com exemplo e o seletor continua acima, para nunca ficar preso numa ordem sem saída ("Ver recentes" quando Relevantes está vazio); o seletor vibra (`sensoryFeedback(.selection)`); o VoiceOver lê a linha em partes separadas por vírgula e "Carregando publicações" durante a carga. O `EmptyStateView` ganhou o init com texto pronto (`StringProtocol`) para os textos que vêm do model.
- **O exemplo do estado vazio é preenchido** ("Como aprendi Swift em 30 dias", com `github.com`, "12 tabcoins · 4 comentários"), não o esqueleto cinza da carga, que fazia a falha parecer carregamento (segunda revisão de design).

## 21/10/2026: post (etapa 5.2)

- **Sem "abrir no navegador" (decisão do usuário).** O TabNews já é um site e o app existe para não depender dele; o post tem só "Compartilhar" com o endereço do TabNews. A fonte do post (`source_url`), que é de outro site, abre no navegador.
- **O post é uma página (`ScrollView` + `readableWidth()`), com o título grande no cabeçalho e o título da barra só depois de rolar.** Com o título na barra desde o início, o mesmo texto aparecia duas vezes no topo; a barra passa a mostrá-lo quando o cabeçalho sai da tela, como no Apple News.
- **Cabeçalho: título, autor, data absoluta e relativa, "12 tabcoins · 4 comentários" e o chip "Editado" quando a edição veio mais de 1 minuto depois da publicação**; a fonte é um link na cor de destaque com o domínio.
- **Corpo com o `MarkdownView` da fase 4, com o parse fora da main actor.** Enquanto carrega, cabeçalho e linhas de exemplo com `.redacted`; post excluído, não publicado ou 404 mostra "Esta publicação não está disponível", sem "Tentar de novo" (não adianta); erro de rede mostra o motivo e "Tentar de novo".
- **Deep link `tably://<usuário>/<slug>`, com `items`, `settings` e `developer` reservados** para não confundir com um usuário desses nomes.
- **As linhas do feed abrem o post com `open(.publication)`**: na pilha no iPhone e na Apple TV, ao lado do feed no iPad e no Mac quando cabe.
- **Revisão de design da 5.2.** O título do post volta à fonte arredondada (o `.fontDesign(nil)` só faz sentido no corpo, por causa do itálico e do código); a fonte é um elemento próprio para o VoiceOver, com alvo de 44 pt e a seta `arrow.up.right` de link externo (na Apple TV, sem seta e em secundário, porque não abre); "12 tabcoins · 4 comentários" e o chip "Editado" empilham em Dynamic Type grande (`AdaptiveStack`); a carga usa o `.loading` do design system; Compartilhar fica num grupo separado do Fechar do painel lateral (`FixedToolbarSpacer`); post indisponível oferece "Voltar"; e textos, compartilhar e a ação do estado vazio vêm do model. O título da barra só espera a rolagem no iPhone e no iPad; no Mac, no Vision Pro e na Apple TV ele aparece sempre, porque lá é também o título da janela.
- **Verificação da 5.2 por teste de interface (`ContentTests`).** No iPhone, o VoiceOver lê o cabeçalho num foco só ("título, autor, data, há quanto tempo, tabcoins, comentários") e a fonte no foco seguinte, como link ("Fonte: domínio", com 44 pt de altura); o post fica bom deitado; um post inexistente mostra "Esta publicação não está disponível" e "Voltar" leva de volta ao feed. Durante a carga, o cabeçalho é um único elemento "Carregando publicação" (`children: .ignore`), porque com `.combine` as linhas de exemplo apareciam soltas. Usuários reservados do TabNews (como `tabnews`) respondem 400 em vez de 404 e caem em "Não foi possível carregar".

## 21/10/2026: comentários (etapa 5.3)

- **A árvore vira uma lista achatada no model (`commentRows`), desenhada de forma preguiçosa na mesma rolagem do post.** O post e os comentários dividem um `LazyVStack`; cada comentário tem autor, há quanto tempo, tabcoins e o corpo em markdown (parse de todos os corpos fora da main actor, de uma vez).
- **Recuo de um nível por resposta até 4 (2 nos tamanhos de acessibilidade); mais fundo, fica no último recuo com "Respondendo a @autor".** É o que o Reddit e o Apollo fazem no iPhone: além de 4 níveis o texto vira uma coluna estreita demais para ler.
- **Linhas de conversa desenhadas como fundo da linha, não com `fixedSize`.** Com `fixedSize` e listas preguiçosas aninhadas, recolher um comentário apagava o corpo do comentário seguinte (visto no simulador).
- **Tocar no cabeçalho recolhe o comentário e as respostas**, com a seta girando e "N respostas ocultas"; o VoiceOver diz "Recolhido" ou "Expandido". Comentário removido com respostas vira a linha "Comentário removido" e mantém as respostas.
- **Os comentários carregam depois do corpo e uma falha não derruba o post**: o motivo e "Tentar de novo" aparecem no lugar da lista. Sem comentários, "Nenhum comentário ainda".
- **Comentário aberto direto tem o título "Comentário de autor" e o botão "Ver a discussão inteira"**, que abre o post raiz (`root(of:)`); o autor não se repete na linha de baixo.
- **Revisão de design da 5.3.** O título da seção é "Comentários", sem número (a contagem já está no cabeçalho do post, e a regra é não repetir número na tela), em `sectionTitle()`, com o rodapé "Toque no autor para recolher ou abrir a conversa"; "Nenhum comentário ainda" só aparece depois de carregar e sem comentários; a carga mostra três comentários de exemplo com `.loading` e um único "Carregando comentários" para o VoiceOver; o VoiceOver também lê "Respondendo a @autor" e "N respostas ocultas"; a seta segue a receita (`chevron.forward` girando 90° quando aberto); "Tentar de novo" e "Ver a discussão inteira" têm 44 pt, e esse último mostra progresso e o motivo quando a raiz não carrega. A seção vazia fica sem animação Lottie: é uma linha de texto numa tela de leitura, não um estado vazio que ensina a criar algo (decisão minha, a confirmar com o usuário). O contraste da linha de conversa (`.quaternary`) no escuro não foi conferido; o recuo sozinho já marca a hierarquia.

## 21/10/2026: perfil e links do TabNews (etapa 5.4)

- **O perfil é uma lista contínua (`List` + `readableWidth()`, a exceção do feed)**: cabeçalho com "Membro desde", tabcoins e tabcash, a bio em markdown, e o seletor "Publicações" e "Comentários" com a mesma linha e paginação do feed. As linhas do perfil não repetem o nome da pessoa.
- **Um comentário na lista do perfil usa o começo do texto como título** (até 140 caracteres, numa linha só), porque comentário não tem título e "Sem título" não dizia nada.
- **O autor do post é um botão que abre o perfil.** Nos comentários, o toque no cabeçalho já recolhe a conversa, então o perfil fica no menu de contexto ("Ver perfil de autor") e numa ação do VoiceOver; nas linhas do feed também há esse menu.
- **Links do TabNews dentro do app abrem no app.** `TabNewsLink` reconhece `tabnews.com.br/<usuário>` (perfil, inclusive `/conteudos` e `/comentarios`) e `tabnews.com.br/<usuário>/<slug>` (post), ignora as páginas do site (`recentes`, `publicar`, `login` e outras); um `OpenURLAction` na raiz do app manda esses endereços para a navegação e o resto para o sistema. O deep link `tably://<usuário>` abre o perfil.
- **Usuário inexistente mostra "Perfil não encontrado" com "Voltar"; falha de rede mostra o motivo e "Tentar de novo"**; falha só na lista mantém o cabeçalho e a bio.
- **Decisões do usuário na revisão da 5.4.** (1) O perfil tem herói: chip "MEMBRO DESDE 2022" na cor de destaque, "9 tabcoins" em `.amountHero` e "11.388 tabcash" na legenda; o chip mostra só o ano para não cortar nos tamanhos de acessibilidade, e o número inclui a palavra porque o catálogo não aceita plural sem o número. (2) A exceção de lista vale para toda tela de lista contínua, aba ou rota (`design-system.md`). (3) Seções vazias ganham animação: `conversation` (balões, comentários) e `posts` (página, perfil sem publicações), geradas por `scripts/animations.py` e mostradas pelo componente `EmptySectionView` do `FeatureCore` com o token `.emptyAnimationWidth` (260). (4) Japonês e chinês usam プロフィール e 个人资料 para perfil de pessoa.
- **Revisão de design da 5.4.** O "Tentar de novo" do perfil volta a mostrar a carga; textos e ações (rótulo de carga por escopo, ação do estado vazio, puxar para atualizar, `start()` e `reload()`) ficaram no model; o `RetryButton` subiu para o `FeatureCore` (44 pt) e é usado no feed, no perfil e nos comentários; o menu "Ver perfil" do feed ganhou a mesma ação do VoiceOver; o cabeçalho do post é lido como título, botão do autor e detalhes, sem repetir o título; o começo de um comentário vem do markdown já interpretado (`MarkdownDocument.plainText`), calculado uma vez por página; "Este perfil não existe" segue a terminologia; o rodapé dos comentários explica o toque longo.
- **Seletores segmentados com `.controlSize(.large)` (pedido do usuário em 21/10/2026).** O controle padrão ficava fino demais no topo do feed e do perfil.
- **`Chip` quebra em até duas linhas nos tamanhos de acessibilidade (confirmado pelo usuário).** Com uma linha só, "MEMBRO DESDE 2026" virava "MEMBRO DE…" no maior Dynamic Type.
- **Verificação das animações novas.** `conversation` vista no app (aba Comentários de um perfil sem comentários) no claro, no escuro, com outra cor de destaque (o balão segue a cor) e com Reduzir movimento (abre direto no último quadro, completo); `posts` vista na prévia do gerador e também no app, ligada por um instante à aba Comentários do mesmo perfil (troca desfeita antes do commit, porque não achamos no TabNews um perfil sem publicações): no claro, no escuro com a cor ameixa e com Reduzir movimento, completa. O herói do perfil só mostra o que a API traz (sem data, sem chip; sem números, sem número), com valores de exemplo só durante a carga.

## 21/10/2026: saída do template (etapa 5.5) e fim da fase 5

- **O exemplo `Item` saiu inteiro:** `FeatureHome`, o editor de item, `ItemRepository`, `SwiftDataItemRepository`, a entidade e o schema do SwiftData, o `TablyStore`, o inicializador do schema do CloudKit, o modo vitrine que semeava itens, o atalho "New Item" e as chaves de texto que só eles usavam.
- **Sem banco SwiftData sincronizado até a fase 11.** Sem o `Item`, o banco do iCloud ficaria vazio; o `TablyDatabase` agora só tem a sessão no Keychain, o cache offline (que continua num SwiftData local próprio) e o acesso ao TabNews. Os salvos do Pro trazem de volta o banco sincronizado, com schema novo, sem migração do `Item`.
- **"Exportar dados" sai até existir dado da pessoa no aparelho (decisão do usuário).** Posts, comentários e perfil ficam na conta do TabNews; a tela de atualização obrigatória fica só com "Atualizar". É exceção à regra do `force-update.md` do apple-sdd, registrada no backlog para voltar na fase 11.
- **Textos que prometiam iCloud e exportação foram reescritos (revisão de design da 5.5).** A tela de atualização obrigatória só pede para atualizar; o guia de privacidade diz que o app lê o TabNews direto, sem servidor próprio, anúncios nem rastreamento, e que os posts abertos ficam para ler sem rede (o login no Keychain entra no texto junto com a conta, na fase 6); a linha "Seu iCloud" saiu do Sobre; a nota da primeira versão fala do que o app faz; a prévia de tema dos Ajustes mostra posts no lugar dos itens do template.
- **Revisão de código da fase 5.** A paginação não fica mais presa quando a lista recarrega ou o escopo muda no meio de uma página; voltar para o feed, o perfil ou o post não recarrega nada (só puxar para atualizar ou 10 minutos parado no feed); uma recarga que falha mantém o que está na tela e mostra o erro no rodapé; todas as cargas têm contador de pedido e conferem o cancelamento depois do parse; `home` e `items` voltaram a ser reservados no deep link; e links do TabNews só viram perfil com nome válido (letras e números, 3 a 30), como o servidor exige.
- **Ficaram para depois (backlog):** um paginador comum ao feed e ao perfil, o formatador de datas em cache, testes de interface com dados gravados em vez do TabNews real, o site público ainda com o texto do template e o `CloudDocuments` sem uso nos entitlements.

## 21/10/2026: ícone da banca de jornal

- **A pasta virou uma banca de jornal**, por decisão do usuário. A pasta de vidro com a aba continua representando as abas do TabNews; dentro dela, um toldo de vidro com listras claras, o fundo escuro da banca, duas folhas de jornal e uma prateleira de vidro representam as notícias. Isso substitui o T serifado de 20/10/2026. A imagem foi gerada no ChatGPT a partir de um prompt aberto e redesenhada fielmente em formas lisas, num laranja mais vivo que o `AccentColor` (`DC5E1A`, `E5702A` no escuro), por decisão do usuário, que pediu fidelidade à imagem e aprovou o resultado, para que o vidro, a versão escura e a versão tingida fiquem a cargo do Icon Composer. A pasta tem a mesma margem do cartão do Cashly, por decisão do usuário: 824 pt num canvas de 1024 (100 pt de cada lado), com os cantos tirados do contorno do cartão do Cashly, que é a máscara do ícone recuada. O canto superior direito do corpo é o mesmo canto do cartão, descido junto com a aba, e por isso não é concêntrico com a máscara; é uma exceção aceita, porque a aba é o próprio conceito, como já era na pasta de 20/10/2026.
- **As camadas saem de um gerador**, o `scripts/app-icon.py <saída.icon> <cor clara> <cor escura>`. Ele grava os SVG e o `icon.json` em quatro grupos (toldo, jornal, banca e pasta). O toldo e a pasta usam a cor da variação, e o fundo da banca e a prateleira usam tons derivados dela; as folhas são creme, com a impressão em bege. Assim, uma variação de cor é só uma chamada. Depois de gerar, rode `scripts/icons.sh`.
- **Na Apple TV, um plano por grupo.** A pilha do tvOS aceita no máximo cinco camadas, então o `tv-icons.swift` junta as camadas de cada grupo num plano só: fundo, pasta, banca, jornal e toldo.

## 21/10/2026: plano da fase 6 (conta)

- **Fase 6 em cinco etapas, spec em `docs/account.md`.** Entrar e sair, criar conta e ativar, recuperar a senha, perfil próprio e edição, e a Apple TV, cada uma com parada para o ok do usuário.
- **A conta mora numa aba própria, "Você", entre Início e Ajustes (decisão do usuário).** Sem conta, um convite com Entrar e Criar conta; com conta, o perfil próprio com Editar e Sair. É a casa natural de publicar e das respostas nas fases 7 a 9.
- **Os links do e-mail terminam no app colando o link (decisão do usuário).** O domínio `tabnews.com.br` não é nosso, então o app não captura os links de ativação, nova senha e troca de e-mail; o `PasteButton` cola sem alerta de permissão e o app conclui pela API. Abrir o link no navegador continua funcionando pelo site.
- **Na Apple TV, entrar pelo app do iPhone, como os apps de TV fazem (decisão do usuário).** O DeviceDiscoveryUI pareia a TV com o Tably do iPhone por uma conexão local cifrada, sem servidor nosso, e o iPhone manda a sessão. A TV usa a mesma sessão do iPhone, então sair na TV só apaga o token dela. Criar conta e recuperar a senha ficam no iPhone, iPad ou Mac.
- **Excluir conta é um pedido por e-mail ao TabNews**, como já estava no brief: a API não tem rota para a pessoa excluir a própria conta.
- **A fase 6 sai da `feature/feed`**, porque a fase 5 ainda não entrou na `development` (o checkout principal está nela e o merge fica com o usuário). Quando a fase 5 entrar, a `feature/account` continua encaixando sem conflito.

## 21/10/2026: entrar e sair (etapa 6.1)

- **O `SessionModel` passa a ser a fonte única da conta.** Ele acompanha `sessionStates()` do `SessionStore`, carrega a conta ao entrar, recarrega o feed só quando o estado muda (não na abertura com sessão guardada) e marca a sessão expirada quando ela some sem a pessoa ter pedido para sair.
- **Entrar abre numa folha global (`TablyNavigation.present(.signIn)`), não na pilha da aba.** A fase 7 vai pedir para entrar a partir do feed e do post; a folha fica na raiz do app e serve qualquer aba. No iPad e no Mac ela abre centralizada, com a largura de formulário.
- **Sair e sessão expirada são guias (`GuideSheet`), não alertas**, como pede o apple-sdd para confirmações. "Entrar" no aviso de sessão expirada abre a folha de entrar só depois que o aviso fecha, para não empilhar folhas.
- **O erro fica embaixo dos campos, em vermelho, e é anunciado ao VoiceOver**; o e-mail e a senha digitados ficam. Durante o envio os campos travam e o botão vira progresso.
- **A aba Você fica escondida na Apple TV até a etapa 6.5**, quando a TV ganha o entrar pelo iPhone; mostrar um formulário com o controle remoto agora seria descartado depois.
- **Animação nova `account`** (pessoa, seta de qualificar, balão de comentário e lápis), gerada por `scripts/animations.py`, usada no convite, no cabeçalho de entrar e nos guias de sair e de sessão expirada.
- **O `scripts/strings.sh` não serve neste worktree.** Ele leu `stringsdata` de builds antigos (com o `FeatureHome`) e marcou chaves em uso como obsoletas; as chaves novas entram pelo script de traduções, como na fase 5.
- **O convite da aba Você usa a animação, como exceção registrada (decisão do usuário, revisão de design da 6.1).** A receita do apple-sdd pede exemplo preenchido em estado vazio de tela inteira; o usuário manteve a animação do preview que escolheu. Virou o componente `AnimatedEmptyStateView` no `FeatureCore` (exceção em `design-system.md`), para servir também aos pedidos de entrar da fase 7.
- **Revisão de design da 6.1.** Enquanto a conta carrega, a aba mostra o esqueleto do perfil próprio (o `PersonScreen` com um `PersonModel` de exemplo que não busca nada) em vez de um indicador solto; a falha usa o `EmptyStateView` com o exemplo do herói ("MEMBRO DESDE 2022", "128 tabcoins") e "Tentar de novo"; o botão de entrar troca só o rótulo pelo progresso e é lido como "Entrando" (`ProgressButton`, promovido ao `FeatureCore` para as etapas 6.2 e 6.3); a folha usa `.presentationSizing(.form)`; o formulário fecha o teclado ao rolar e trava o Cancel durante o envio; o título "Entrar" saiu da barra, porque o cabeçalho "Sua conta do TabNews" já faz o papel de título e o botão repetia a palavra; o título do cabeçalho quebra em várias linhas nos tamanhos de acessibilidade (cortava no AX3).
- **Verificação:** login com senha errada contra o TabNews real no iPhone 17 e no iPad Air 11" (teste de interface `AccountTests`; a senha continua no campo, mesmo que as capturas do XCTest escondam os pontos). No iPad a folha abre centralizada com a largura de formulário. A animação `account` foi vista no claro, no escuro com a cor ameixa (a pessoa segue a cor de destaque), com Reduzir movimento (abre no último quadro, completa) e, com o formulário, no maior tamanho de acessibilidade. Não vistos: o iPhone deitado e o Mac (só build). O caminho com conta (perfil próprio, sair, sessão expirada de verdade) depende de uma conta do TabNews, que fica com o usuário (`account.md`).

## 22/10/2026: criar conta e ativar (etapa 6.2)

- **Criar conta abre na mesma folha global de entrar** (`Route.signUp`), com nome de usuário (contador de 30, letras e números conferidos enquanto digita), e-mail e senha nova (`.newPassword`, que deixa o sistema sugerir uma senha forte) e o aviso com o link dos termos de uso do TabNews. O convite da aba Você e a tela de entrar ganharam "Criar conta".
- **O passo de colar o link é uma tela empilhada na folha** (`ActivationScreen`), aberta depois de criar a conta, quando entrar responde "conta não ativada" e pelo botão "Tenho um link de ativação". Empilhar deixa voltar para corrigir um e-mail digitado errado. O `PasteButton` cola sem o alerta de permissão e já ativa; o campo também aceita digitar.
- **`EmailLink` (domínio) reconhece os três links do e-mail do TabNews** (`/cadastro/ativar/`, `/cadastro/recuperar/`, `/perfil/confirmar-email/`, com ou sem `www`) e o código sozinho; a tela de ativação recusa os outros tipos antes de chamar o TabNews. O caminho de troca de e-mail foi conferido no código do TabNews (`models/email-confirmation.js`).
- **Ativou, entrou.** Com o e-mail e a senha da tela anterior em memória, o app ativa e entra sozinho; sem eles (link colado depois), mostra "Conta ativada. Entre para continuar." e volta para entrar. "Ativei no navegador" só entra, para quem abriu o link no Safari. Link vencido oferece "Enviar outro link", que pede para entrar de novo: o TabNews reenvia a ativação quando a conta ainda não está ativa.
- **Dois erros novos no domínio, lidos da resposta do TabNews pela chave do campo:** `usernameUnavailable` (400 com `key: username`, que cobre nome em uso e nome reservado) fica embaixo do nome de usuário; `linkExpired` (400 ou 404 com `key: token_id`) fica embaixo do link. As respostas foram conferidas no código do TabNews (`models/user.js`, `models/activation.js`) e viraram fixtures.
- **`AccountRules.isUsername` passou a ser a regra única do nome**, usada também pelo `TabNewsLink`.
- **Revisão de design da 6.2.** Link vencido sem e-mail e senha na tela (quem abriu por "Tenho um link de ativação") diz "Entre de novo e enviaremos outro por e-mail" e oferece "Entrar", que volta para a tela de entrar, em vez de pedir outro link sem dar o caminho; o contador do nome de usuário é lido pelo VoiceOver ("Caracteres usados: 5 de 30"); o campo do link ficou numa linha só, para o Return enviar (no maior tamanho de texto ele mostra o começo do código, o que basta para um link colado); a instrução sob o título usa `Color.secondary`, porque o secundário somado ao estilo do cabeçalho da seção saía claro demais.
- **Verificação:** testes de interface no iPhone contra o TabNews real, no claro e também no escuro com a cor ameixa no maior tamanho de acessibilidade (a cor de destaque entra no teste por `TEST_RUNNER_TABLY_TINT`, e os testes rolam até o campo antes de tocar): criar conta confere o nome e liga o botão, sem enviar, para não criar conta de verdade; o link de ativação recusa texto qualquer, mostra "vencido" para um código inventado e "Entrar" volta para a tela de entrar. No AX3, títulos, instruções e erros quebram em várias linhas e o contador desce para baixo do campo. Não vistos: iPad e Mac (só build). Criar conta e ativar de verdade dependem de um e-mail do usuário.

## 22/10/2026: recuperar a senha (etapa 6.3)

- **Três telas empilhadas na folha de recuperar** (`Route.recovery(email:)`): o e-mail (já preenchido com o que a pessoa digitou em Entrar, por "Esqueceu a senha?"), o link colado (`EmailLink`, só o tipo de nova senha ou o código) e a senha nova (`.newPassword`). "Já tenho um link" pula o pedido.
- **Ao trocar, entra sozinho.** O TabNews encerra todas as sessões quando a senha muda; o app entra de novo com o e-mail e a senha nova. Sem e-mail (link colado direto) ou se a entrada falhar, mostra "Senha trocada. Entre com a nova senha." e o botão Entrar.
- **A resposta do pedido é sempre a mesma**, por causa da proteção contra enumeração do TabNews: "Se houver uma conta com esse e-mail, o link chega em instantes e vale por 15 minutos".
- **Link vencido volta para a tela do link** com o motivo e "Enviar outro link", e o Continuar fica desativado até colar um link diferente, para não levar de novo à senha nova só para falhar.
- **"Enviar outro link" aparece sempre que o link venceu (revisão de design da 6.3).** Com o e-mail, pede de novo; sem ele ("Já tenho um link", deep link ou e-mail ainda inválido), volta para a tela do e-mail com o foco no campo e o texto "Digite seu e-mail e enviaremos outro", para não terminar num beco sem saída.
- **O campo de colar link virou componente (`LinkPasteField`)**, usado na ativação e na recuperação, junto com o rodapé de aviso (`NoticeFooter`).
- **Telas empilhadas recebem o model explicitamente** (`.environment(model)` no `navigationDestination`): o destino herda o ambiente da pilha, não da tela que o declara, e sem isso o app travava ao abrir o passo do link (visto no teste de interface).
- **Verificação:** teste de interface no iPhone contra o TabNews real, no claro e no escuro com a cor ameixa no maior tamanho de acessibilidade, com um e-mail de exemplo (o TabNews responde igual e não manda nada) e um código inventado (o TabNews recusa como vencido): e-mail, link, senha nova, "vencido" e "Enviar outro link". Nenhuma senha real foi trocada. Trocar a senha de verdade depende de uma conta do usuário. iPad e Mac só por build.

## 22/10/2026: perfil próprio, edição e exclusão (etapa 6.4)

- **Editar perfil abre como rota da aba Você** (`Route.editProfile`), na pilha no iPhone e ao lado no iPad e no Mac, como o post. É um formulário com seções: nome de usuário (contador e o endereço `tabnews.com.br/<nome>` no rodapé), bio em markdown (até 5000 caracteres, contador lido pelo VoiceOver e a prévia com o `MarkdownView` do post, montada fora da main actor 300 ms depois de parar de digitar), e-mail e "Notificações por e-mail".
- **Salvar envia só o que mudou** (`ProfileChanges`), com o e-mail comparado sem diferença de maiúsculas e a bio sem espaços no fim, como o TabNews guarda. Nome em uso fica embaixo do nome; o resto, no rodapé do e-mail.
- **Trocar o e-mail pede o link de confirmação** na tela empilhada "Confirme seu novo e-mail" (`PATCH /email-confirmation`), com o mesmo `LinkPasteField`; as outras mudanças já ficam salvas antes. Link vencido oferece "Enviar outro link", que repete o pedido de troca. E-mail em uso na confirmação vira o erro novo `emailUnavailable` (400 com `key: email`).
- **A senha não muda pelo editor** (o TabNews descarta o campo): "Trocar senha" abre a recuperação com o e-mail da conta.
- **Sair do editor com mudanças pergunta antes** num guia "Descartar as alterações?", com Descartar e Continuar editando; o voltar fica escondido enquanto há mudanças e o Cancelar aparece no lugar.
- **O perfil próprio se refaz quando a conta muda** (`.id` pela pessoa da conta), para mostrar a bio e o nome novos sem puxar para atualizar.
- **Excluir conta é um guia que escreve para o TabNews** (diretriz 5.1.1(v) da loja): explica que o TabNews não deixa apps excluírem contas e abre o Mail para `contato@tabnews.com.br` com assunto e corpo em português (é para a equipe do TabNews) e o nome de usuário; sem Mail configurado, o próprio texto mostra o endereço. O endereço ainda precisa ser confirmado com a equipe do TabNews (`account.md`).
- **Revisão de design da 6.4.** Na barra do perfil próprio, o menu (`ellipsis`) e "Editar perfil" (`pencil`) ficam em grupos separados por `FixedToolbarSpacer`, com a ação principal sozinha no fim; o Salvar do editor é o `checkmark` proeminente da receita (o `ProgressButton` ganhou a opção de símbolo, e o VoiceOver segue lendo "Salvar"); o rodapé do e-mail e o atraso da prévia saíram da view para o model (`emailSectionFooter`, `previewBio()`); o texto do guia de exclusão encurtou para caber em 3 linhas no iPhone, com o endereço no próprio texto.
- **Os guias (`GuideSheet`) rolam nos tamanhos de acessibilidade.** Com o maior Dynamic Type, a altura medida passava da tela e o fim do guia (os botões) ficava cortado; agora, nesses tamanhos, o guia abre na altura cheia (`.large`) dentro de um `ScrollView`. Vale para todos os guias do app (sair, sessão expirada, descartar, exclusão, atualização recomendada). A referência do apple-sdd pede dividir em páginas; o usuário escolheu rolar só nesses tamanhos, e a exceção está em `design-system.md`.
- **Rota de desenvolvimento `tably://developer/profile-editor`** (só em Debug) abre o editor com uma conta de exemplo (`Account.sample`, nome `tablyreader`), para conferir a tela e testar a interface sem conta do TabNews; salvar ali falha, porque não há sessão.
- **Rotas de desenvolvimento `tably://developer/email-confirmation` e `tably://developer/delete-account`** (só em Debug) mostram a confirmação do e-mail novo e o guia de exclusão com a conta de exemplo, para conferir as duas telas sem conta.
- **Verificação visual:** editor, confirmação do e-mail e guia de exclusão vistos no claro e no escuro com a cor ameixa no maior tamanho de acessibilidade (o contador desce para baixo do nome, os rodapés quebram em várias linhas, os guias rolam até os botões); no tamanho normal o guia de exclusão ocupa 3 linhas.
- **Verificação:** testes do editor com o repositório falso (só o que mudou, nome em uso, bio longa, prévia, troca de e-mail com link, link vencido e reenvio, e-mail em uso, descartar, exclusão por e-mail) e teste de interface no iPhone pela rota de desenvolvimento (nome inválido, Salvar só com mudança válida, guia de descartar). Salvar e confirmar e-mail de verdade dependem de uma conta do usuário. iPad e Mac só por build.

## 22/10/2026: Apple TV entra pelo iPhone (etapa 6.5) e fim da fase 6

- **A sessão vai do iPhone para a Apple TV pela conexão local cifrada do DeviceDiscoveryUI, sem servidor nosso** (decisão do usuário). O serviço `tably-session` está no `Info.plist` (`NSApplicationServices`: a TV procura, o iPhone e o iPad anunciam). O contrato fica no domínio (`SessionTransfer`, com o ponto de conexão opaco `SessionTransferEndpoint`, para o domínio não depender do framework Network) e a conexão no `TablyData` (`NetworkSessionTransfer`): a mensagem é um JSON curto (`SessionTransferMessage`, até 4 KB) com o token e a validade, ou a recusa.
- **No iPhone, o app escuta desde a abertura** (a Apple pede o ouvinte pronto antes de a TV conectar) e pergunta num guia "Entrar na Apple TV?" com o nome da conta; sem sessão, responde sozinho que não há conta, e um segundo pedido enquanto o primeiro está aberto é recusado. Nada sai do iPhone sem a pessoa tocar em Entrar.
- **Na TV, a aba Você aparece** com o convite próprio: "Entre com o app Tably no seu iPhone ou iPad", sem Criar conta (o texto diz que isso fica no iPhone, iPad ou Mac) e com o botão "Entrar com o iPhone", que abre o seletor de aparelhos do sistema em tela cheia. A TV guarda o token no Keychain e confere com `GET /user`; se não valer, apaga e mostra o motivo. Recusa, iPhone sem conta e falha de rede têm erros próprios (`pairingDeclined`, `pairingSignedOut`, `pairingFailed`).
- **Antes de abrir o seletor, a TV pergunta ao sistema se faz o pareamento** (`devicePickerSupports`): sem suporte (Apple TV HD, simulador), mostra "Entrar com o iPhone precisa de uma Apple TV 4K" embaixo do botão, em vez de abrir uma tela que cobria o convite.
- **A TV usa a mesma sessão do iPhone, então sair na TV só apaga o token dela** (`signOut` sem `DELETE /sessions` no tvOS), e o guia de sair diz que o iPhone continua conectado. Na TV ficam só o perfil e Sair; editar e excluir a conta ficam no iPhone, iPad e Mac. Vale como regra para as próximas fases: **na Apple TV o foco é consumir conteúdo, não editar** (diretriz do usuário em 22/10/2026), então qualificar, comentar, publicar e editar (fase 7) não entram na TV; ela lê o feed, os posts, os comentários e os perfis.
- **A descrição dos estados vazios com animação quebra em várias linhas** (`fixedSize` vertical no `AnimatedEmptyStateView`): na TV ela cortava quando a linha de erro aparecia.
- **O texto de uso do serviço no `Info.plist` fica em inglês (decisão do usuário, revisão de design da 6.5)**: ele mora dentro de uma lista do `NSApplicationServices`, que o catálogo do `Info.plist` não alcança, então sai num idioma só; entre português (o público do TabNews) e inglês, o usuário escolheu o inglês, e definiu a regra geral: **o inglês é sempre a língua primária, mirando o mercado internacional** (registrada também no apple-sdd, `localization.md`). A exceção está em `design-system.md`.
- **Rota de desenvolvimento `tably://developer/tv-sign-in`** (só em Debug) mostra o guia do iPhone sem precisar de uma TV.
- **Verificação:** testes da mensagem, do pedido no iPhone (um por vez, recusa sem conta) e do pareamento na TV com o repositório falso; teste de interface na Apple TV pelo controle remoto (convite, foco em "Entrar com o iPhone", aviso de Apple TV 4K no simulador) e no iPhone pela rota de desenvolvimento (guia e Cancelar). O pareamento de verdade só acontece numa Apple TV 4K com o iPhone por perto, que fica com o usuário. iPad, Mac e Vision Pro conferidos por build; a aba Você no iPad já foi vista na 6.1.

## 22/10/2026: traduzir posts com o framework Translation (plano da etapa 6.6)

- **Os posts e comentários podem ser lidos no idioma do app, grátis** (decisão do usuário): o framework Translation da Apple traduz no aparelho, sem chave nem servidor. Combina com o inglês como língua primária: quem não lê português usa o Tably desde o começo.
- **Tradução no lugar, no leitor de markdown do app**, com "Ver original"; código, links e nomes ficam intactos. A folha pronta do sistema (`translationPresentation`) foi descartada porque tira o post do layout.
- **Só iPhone, iPad e Mac**: no Xcode 27 o framework está indisponível na Apple TV e no Vision Pro.
- **Entra como etapa 6.6**, logo depois da conta, para não renumerar as fases seguintes; spec em `translation.md`.
- **Correção no roadmap:** a fase 10 dizia "ler e qualificar" na Apple TV; com a diretriz de TV só para consumir, ficou "só leitura".

## 22/10/2026: revisão de código da fase 6

- **Pareamento com prazo de verdade:** a leitura da conexão na TV cancela a `NWConnection` quando a tarefa é cancelada (`withTaskCancellationHandler`), então o tempo limite de 30 s e a falha da conexão encerram a espera; antes, o grupo de tarefas esperava a leitura para sempre.
- **A TV confere antes de anunciar:** o token recebido é gravado sem aviso (`SessionStore.stage`), conferido com `GET /user` e só então anunciado (`publish`). Se a conferência falha, ele sai sem disparar o guia de sessão expirada; sem rede, o erro é "offline".
- **No iPhone, o pedido some quando a TV desiste:** `SessionTransfer.events()` passou a mandar `requested` e `withdrawn`; o pedido sai quando a conexão da TV fecha, depois de 30 s ou quando é respondido (o que também fecha o guia nas outras janelas do iPad). O ouvinte que falha é descartado e recriado na próxima escuta.
- **Sem sessão no iPhone, a TV ouve "entre no iPhone primeiro"** em vez de "cancelado no iPhone": quem decide é o actor, pela sessão guardada.
- **A TV nunca mostra o formulário de senha:** o guia de sessão expirada e os deep links de entrar, criar conta e recuperar só levam à aba Você.
- **"Já está em uso" só quando o TabNews diz isso:** e-mail e nome de usuário tomados exigem `ALREADY_EXISTS` (ou, para o nome reservado, `any.invalid`); outras recusas de formato mostram a mensagem do servidor.
- **O nome do serviço `tably-session` mora em `SessionTransferEndpoint.service`** (o `Info.plist` repete o texto porque não lê código).

## 22/10/2026: etapa 6.6, traduzir posts e comentários

- **Destaques dentro da frase somem na tradução:** negrito, itálico, tachado e marca-texto se juntam ao texto em volta para o tradutor receber a frase inteira; traduzir pedaço por pedaço quebraria a ordem das palavras. Código, links, matemática e quebras de linha continuam separando os trechos. A tradução com `AttributedString` e `skipsTranslation` (iOS 26.4) pode manter os destaques, mas depende de o framework preservar atributos próprios, o que só dá para conferir num aparelho; fica no backlog.
- **O tradutor mora no `FeatureContent`**, não no `FeatureCore` como a spec previa: só o post e os comentários usam, e o `TranslationSession` só existe no iPhone, iPad e Mac.
- **Comentário traduz pelo menu (tocar e segurar) e pelas ações do VoiceOver**, para não pôr um botão em cada comentário; o rodapé dos comentários passou a dizer "ver o perfil ou traduzir" onde a tradução existe.
- **Idioma de origem:** `NLLanguageRecognizer` sobre os primeiros 2.000 caracteres; abaixo de 60% de confiança, português.
- **Uma sessão por vez (revisão de código):** o model só pede uma sessão quando a fila estava parada; a execução esvazia a fila enquanto o par de idiomas for o mesmo e ignora uma segunda execução simultânea. A tradução guarda o texto de origem e só vale se ele não mudou até a resposta chegar.
- **Exceção de estilo: `SessionTranslator` é `@unchecked Sendable` sem trava.** O `TranslationSession` do SDK do Xcode 27 é uma classe sem `Sendable` e o método `translations(from:)` sai do ator de quem chama; com o protocolo `@MainActor` ou com `nonisolated(nonsending)` o compilador recusa ("sending self.session risks causing data races"). A sessão nunca é compartilhada: ela vive só dentro da ação do `.translationTask`, que aguarda o model até o fim, e uma execução por vez é garantida pelo model.
- **Rodapé dos comentários:** fala em traduzir só quando algum comentário pode ser traduzido; no Mac diz "Click" e "Control-click" (revisão de design).


## 22/10/2026: tradução ligada atrás de flag e voz sem as vozes do sistema

- **A tradução fica ligada, atrás da flag `translation`** (decisão do usuário; padrão ligado, dá para desligar pela flag remota do CloudKit se a conferência num iPhone de verdade, ainda no backlog como P1, mostrar problema).
- **A leitura em voz não usa as vozes do sistema** (`AVSpeechSynthesizer`): o usuário achou a qualidade ruim. A fase de voz parte de vozes neurais baixáveis.
- **Vozes de pessoas reais sem autorização ficam fora**, mesmo com outro nome ou em tom cômico (direito de imagem e voz, App Store 5.2); a flag remota da voz é de operação e fica ligada na versão enviada para revisão (App Store 2.3.1).
- **Fase Ouvir depois da fase 7, numerada 7b** (decisão do usuário): o número evita renumerar as fases seguintes, já citadas em outras docs. **Todas as vozes no Pro**; as vozes vêm de gravações próprias com autorização por escrito e de personagens cômicos originais (sem imitar pessoas reais), baixadas do CDN na VPS do usuário.

## 22/10/2026: plano da fase 7 (participar)

- **Quatro etapas** (decisão do usuário): 7.1 qualificar; 7.2 comentar e responder; 7.3 publicar; 7.4 editar, excluir e saldo. Spec em `participate.md`.
- **Qualificar no cabeçalho do post e em cada comentário, sempre visível**, como no site (decisão do usuário); o saldo muda na hora e volta se a API recusar.
- **Comentar numa folha com editor e prévia** no leitor do app (decisão do usuário), a mesma folha de publicar e editar, num target novo `FeatureCompose`.
- **Rascunhos nos dois lugares** (decisão do usuário): autossalvos no aparelho e "Salvar como rascunho" no TabNews. Como o TabNews não devolve rascunhos por nenhuma rota de leitura (contrato `11aa57b`), o app guarda a lista dos rascunhos que ele mesmo enviou; rascunhos criados no site não aparecem no app.
- **Comentário sempre com `status: published`:** o padrão da API para `POST /contents` é rascunho.

## 22/10/2026: etapa 7.1, qualificar

- **Os erros de qualificar vêm dos códigos oficiais** (`OWN_CONTENT`, `RATE_CONTENT:NOT_ENOUGH`, `SERIALIZATION_FAILURE`, lidos no código do TabNews); o limite de 72 h não tem código, e só a rota de qualificar devolve esse 400, então o repositório o traduz em `voteLimit`.
- **O saldo sai do texto de detalhes quando as setas aparecem**, para não ser lido duas vezes; o controle de voto leva o saldo como valor das setas no VoiceOver.
- **Cápsula de vidro no post, compacto no comentário (revisão de design):** no post as setas e o saldo ficam numa cápsula com o vidro do sistema (`surface(in: .capsule, interactive: true)`), que alinha o controle à margem; no comentário o controle fica à direita do autor, sem fundo, e o erro aparece na largura toda embaixo do cabeçalho. Termo único por idioma, alinhado a "qualificar" ("Rate Up"/"Rate Down"), e "tabcoins" minúsculo também nos erros.
- **Sem conta, o voto espera só pelo Entrar que a seta abriu:** se a folha fecha sem conta, o voto pendente é descartado.
- **Sem conta, a seta pede para entrar e a qualificação acontece ao voltar com conta.**

## 22/10/2026: painel e cinco abas (plano, fase 7b)

- **Cinco abas** (decisão do usuário): Início (painel), Feed, Publicar, Biblioteca e Você; os Ajustes saem da barra e vão para Você. A fase entra logo depois da 7, como 7b; Ouvir passa a 7c.
- **Você é a aba em destaque** (decisão do usuário). Na `TabView` do iOS 26 só a aba de busca ganha o lugar separado na barra, então o destaque de Você precisa de desenho próprio (por exemplo a foto ou a inicial da conta como ícone); fica para a spec da fase.
- **Publicar é uma tela, não uma ação**: a HIG desaconselha aba que só dispara uma ação, então a aba mostra a mesa de escrita (post novo e rascunhos) em vez de abrir o editor direto.
- **Curtir é grátis e local; painel com extras no Pro** (decisão do usuário): curtidos, lidos e o painel básico ficam no aparelho; o perfil de gosto, a sincronização pelo iCloud e os resumos com Foundation Models entram no Pro.
- **O que a pessoa qualificou vem do próprio app**: a API do TabNews não lista as qualificações de alguém, então o app registra as que ele faz (desde a 7.1); as feitas no site não aparecem.
- **Sem busca no servidor**: a API não tem rota de busca; se a busca voltar, procura no que o app já tem.

## 22/10/2026: etapa 7.2, comentar e responder

- **Rascunho em arquivo, não no cache:** o `FileDraftStore` grava um JSON protegido por alvo no Application Support; o `TablyCache` pode ser apagado ao limpar o cache e levaria o texto junto.
- **Cancelar não pergunta:** o rascunho já está salvo; quem quer apagar usa **Descartar rascunho**, que confirma num guia.
- **Comentar fica embaixo do título Comentários**, na mesma família de botão de texto do Traduzir; responder a um comentário fica no menu e nas ações do VoiceOver, como Traduzir.
- **O comentário publicado chega à tela pelo `SessionModel.lastPublished`:** a folha e o post não se conhecem (rotas), então o post observa a última publicação da sessão, insere o comentário no pai certo e rola até ele.
- **Link de desenvolvedor `tably://developer/compose-reply`** abre a folha de resposta sem conta, para testar e conferir o desenho.
- **Revisão de design da 7.2:** o rodapé com erro e o contador viraram componentes do `FeatureCore` (`FieldFooter`, que avisa o VoiceOver, e `CharacterCounter`, com `numericText`), usados também no editor de perfil; Traduzir e Comentar usam o mesmo `TextActionLabel`; o botão do post é "Add a Comment" (verbo) e o campo é "Comment" (substantivo); "Descartar" usa o mesmo verbo em todas as chaves de cada idioma (em russo deixou de ser igual a Cancelar).
- **Rolar até o comentário novo usa `.smooth`**, a curva padrão (o caso não está na tabela de curvas do apple-sdd).
- **Cancelar das folhas usa `.tint(Color.primary)`**, como os botões de barra pedem: corrigido na folha de resposta e nas de entrar, criar conta, recuperar senha e editar perfil.

## 22/10/2026: etapa 7.3, publicar

- **Prévia embaixo também no iPad e no Mac:** a spec previa a prévia ao lado no iPad e no Mac, mas a folha tem tamanho de formulário, estreita para duas colunas; ficou embaixo do texto, como na resposta.
- **A mesma folha para comentar, publicar e editar rascunho:** o `ComposeModel` ganhou título e fonte quando o alvo não é resposta, e os botões Publicar e Salvar como rascunho no TabNews.
- **Rascunhos no TabNews ficam no menu da aba Você** até a fase 7b criar a aba Publicar.
- **Entrar e continuar virou da navegação:** `TablyNavigation.present(_:isSignedIn:)` guarda a rota e a abre quando a folha de Entrar fecha com conta (fechar sem conta descarta); o post e os comentários continuam com o seu pedido pendente próprio.
- **O post publicado abre sozinho:** o `SessionSheets` observa a última publicação da sessão e abre os posts (não os comentários) na aba atual.
- **Links de desenvolvedor:** `tably://developer/compose-post` e `tably://developer/drafts`.

## 22/10/2026: etapa 7.4, editar, excluir e saldo

- **Aviso depois de salvar no TabNews é um guia** (decisão do usuário: avisar e dar um atalho): o design system não tem aviso temporário e o apple-sdd diz que confirmações são guias.
- **Editar busca o texto atual no TabNews** antes de abrir os campos (com carregamento), em vez de confiar no que a tela tem, e avisa a tela pelo `SessionModel.lastEdited`, separado de `lastPublished` para não abrir o post de novo.
- **Excluir um comentário o troca por "Comentário removido"**, o mesmo nó que o TabNews devolve para comentários apagados, para as respostas continuarem no lugar.
- **O saldo no perfil próprio é explicado pelo código oficial** (`balance.rateContent`: quem qualifica gasta 2 tabcoins e ganha 1 tabcash; o autor ganha ou perde 1 tabcoin).
- **Caminhos de Debug** para ver o que precisa de conta: `-tably.developer.previewOwner <usuário>` (trata o conteúdo desse autor como seu), `tably://developer/compose-edit`, `tably://developer/draft-saved` e `tably://developer/own-profile`.

## 22/10/2026: revisões da fase 7

- **Rascunhos separados por conta:** a chave do rascunho local leva o id de quem está conectado (fixado ao abrir a folha, esperando a conta carregar), e a lista de rascunhos no TabNews só mostra os da conta atual; num aparelho compartilhado, uma conta não vê o texto da outra.
- **Depois de enviar, o rascunho não volta:** uma marca de "enviado" é posta logo depois da resposta do TabNews, antes de qualquer outra espera, e o autossalvamento a respeita.
- **Responder sem conta usa a navegação**, como o Novo post: a folha de Entrar abre e o editor só aparece quando ela fecha com conta (antes, o editor podia ser fechado junto com a folha de Entrar).
- **Editar sabe se é comentário antes de carregar** (`ComposeTarget.edit(_:isComment:)`); sem conseguir buscar o original, a folha mostra o erro com Tentar de novo e não deixa salvar.
- **Descartar numa edição volta ao texto publicado**, e um texto igual ao publicado apaga o rascunho local.
- **"Limite de 72 horas" só para o 400 sem código e sem campo** (`TablyError.badRequest`), que só a rota de qualificar devolve; outras recusas mostram a mensagem do servidor.
- **Excluir que falha deixa o guia aberto com o motivo**, no post, nos comentários e na lista de rascunhos.
- **O guia de rascunho salvo** segue a receita: Concluído é o botão principal, Ver rascunhos é o secundário, e a lista só abre depois que a folha fecha.
- **Tentar de novo numa edição devolve o rascunho local** por cima do original, como ao abrir a folha; um envio que falha grava o texto no aparelho na hora.

## 22/10/2026: revisão de design para o merge das fases 5 a 7

- **Um merge só da `feature/participate`** (decisão do usuário): ela contém a `feed`, a `account` e a `translation`; o revisor avaliou o diff inteiro contra a `development`.
- **Termos fixos:** "publicação" em português e 帖子 em chinês para post; "tabcoins" sempre minúsculo, nos 10 idiomas; "qualificar" em português e 评价 em chinês para dar tabcoins.
- **Excluir post e excluir comentário têm textos próprios**, para a frase concordar com o gênero de cada palavra em português, francês e russo.
- **O guia "Conheça o Tably" fala das três abas** (Início, Você e Ajustes).
- **A aba Você substitui o menu do usuário** nas abas (exceção em `design-system.md`).

## 22/10/2026: spec da fase 7b ([dashboard.md](dashboard.md))

- **Você usa `TabRole.prominent`** (decisão do usuário): o iOS 27 acrescentou o papel `prominent` ao `TabRole`, que dá à aba o lugar separado na barra; o app já mira o iOS 27, então não há desenho próprio. Com conta, o ícone é a foto ou a inicial.
- **Os três extras Pro na última etapa** (decisão do usuário): perfil de gosto, iCloud e resumos com Foundation Models entram na 7b.5, atrás da flag `pro` até a loja da fase 11.
- **Cinco etapas** (decisão do usuário): cada uma traz a sua aba (Início e Você na 7b.1, Biblioteca na 7b.2, Publicar na 7b.3), para nenhuma aba aparecer vazia.
- **Rodapé do saldo logo abaixo do herói** no perfil próprio (decisão do usuário), junto do número que ele explica.
- **Banco próprio para a Biblioteca:** `TablyLibrary`, separado do `TablyCache`, porque limpar o cache não pode apagar o histórico; desenhado compatível com CloudKit desde o início (atributos opcionais, sem `unique`), para a 7b.5 só ligar a sincronização.
- **Novo post mora na aba Publicar:** sai da barra do feed e do menu de Você; o menu de Você deixa de existir e vira as seções da aba.

## 22/10/2026: etapa 7b.1, abas e Você

- **Três abas por enquanto:** Início, Feed e Você (`TabRole.prominent`); a aba Ajustes saiu, e as seções de Ajustes vivem dentro de Você (`SettingsScreen(title:top:bottom:)`); no Mac a janela Ajustes continua. Biblioteca e Publicar chegam nas etapas delas.
- **Ícone de Você é a inicial:** o TabNews não tem foto de perfil; o símbolo `<letra>.circle.fill` mostra a inicial do nome.
- **Feed em lista plain com linha nova e ordem na barra** (pedido do usuário depois de ver o app no aparelho): autor com a inicial, tempo, título, fonte e métricas com ícone; Relevantes e Recentes num menu da barra.
- **A linha de publicação foi para o `FeatureCore`** (`PublicationRow`, `PublicationLink`), porque o Início e, na 7b.2, a Biblioteca também a usam; features não se importam.
- **Rodapé do saldo logo abaixo do herói** no perfil próprio, junto do número.
- **`tably://settings` abre Você**; `tably://feed` abre o Feed.

## 22/10/2026: etapa 7b.2, Biblioteca

- **O registro guarda a publicação inteira:** cada lido, curtido e qualificado leva a `Publication` em JSON, para a linha da Biblioteca abrir igual à do feed, mesmo sem rede.
- **Estado compartilhado no `FeatureCore`:** o `LibraryState` (criado no `TablyWindow`) sabe o que está curtido e avisa as telas por um contador de revisão; o post, o feed, o Início e a Biblioteca não se conhecem.
- **Progresso pelo pé da tela, sem âncora:** a fração do corpo que passou pelo pé da tela basta para continuar de onde parou; o progresso só sobe.
- **Remover uma linha não pede confirmação;** limpar o histórico inteiro pede.
- **Escopo da Biblioteca num menu da barra**, como a ordem do Feed (pedido do usuário para o Feed, estendido à Biblioteca).

## 22/10/2026: etapa 7b.3, Publicar

- **Rascunho guarda dono e alvo:** a chave (com o id da conta) e o `ComposeTarget` vão no próprio arquivo do rascunho, para a aba Publicar listar e reabrir cada um no editor certo; rascunhos sem chave (anteriores) não aparecem para não vazar entre contas.
- **Novo post só em Publicar:** saiu da barra do Feed (o que também resolve a ordem da barra apontada na revisão da 7b.1) e da seção Atividade de Você, que deixou de existir.
- **Rascunhos no TabNews dentro da aba:** a lista virou a seção "On TabNews"; o guia de rascunho salvo leva à aba Publicar.
- **Apple TV sem Publicar:** a aba some no tvOS (a TV só lê).

## 22/10/2026: etapa 7b.4, painel do Início

- **O saldo de cada dia é gravado ao carregar a conta** (`SessionModel.loadAccount`), um registro por conta por dia, 90 dias; a variação compara com o registro de 7 dias atrás (ou com o primeiro, enquanto não houver uma semana).
- **Evolução em barras com Swift Charts**, só a partir de 3 dias registrados nos últimos 14; nos tamanhos de acessibilidade o eixo mostra uma data por semana e menos marcas de valor.
- **"See All" leva ao escopo certo da Biblioteca:** o Início pede o escopo pelo `LibraryState.requestedScope` e muda de aba; o escopo (`LibraryScope`) foi para o `FeatureCore`.
- **Painel de amostra em Debug** (`tably://developer/home-sample`), para conferir o desenho com conta sem uma conta real.
- **`tably://publish` na Apple TV abre o Início**, já que a aba não existe lá.

## 22/10/2026: etapa 7b.5, Pro atrás da flag

- **Flag `pro` ("Tably Pro Preview")** desligada por padrão, até a loja da fase 11.
- **Perfil de gosto calculado na hora a partir da Biblioteca**, sem guardar nada novo; reiniciar grava só a data a partir da qual os sinais contam.
- **"Para você" só reordena o que o Início já buscou**, sem chamada nova e sem repetir o que a pessoa já curtiu ou leu.
- **iCloud só no aparelho e decidido ao abrir o app:** no simulador o CloudKit sem a capacidade derruba o app; ligar a flag pede reabrir o Tably.
- **Resumos pelo Foundation Models com `@Generable`**, até 3 pontos no idioma do app, sem código; o aviso de que pode errar fica no próprio cartão.

## 23/10/2026: revisão de código da fase 7b

- **Retomar a leitura espera o post de verdade:** o corpo só é medido quando o documento real está na tela (o esqueleto de carga tem altura e disparava a medida cedo), e a rolagem até onde a pessoa parou acontece quando há medida e progresso pendente ao mesmo tempo. O progresso também é salvo ao ir para segundo plano.
- **Progresso gravado de uma vez:** `LibraryStore.recordRead` lê e grava dentro do mesmo ator, mantendo o maior progresso e o `openedAt` da última abertura; a Biblioteca só é avisada quando o post entra ou sai de "continuar lendo".
- **Saldo do dia em todos os gatilhos:** voltar ao Início depois de 10 min recarrega a conta, e uma qualificação aceita também; o painel acompanha o saldo novo.
- **Duplicados de outro aparelho:** a leitura do banco fica com o registro mais novo por post (e por dia, no saldo) e apaga as sobras ao gravar; remover um curtido remove de fato, em vez de alternar.
- **Perfil de gosto:** só substantivos e nomes, com uma lista de palavras vazias em português e inglês ("Como", "Por que"…), calculado fora da thread principal; "Para você" não repete os destaques logo abaixo.
- **Rascunho sem dono:** com sessão aberta e a conta ainda sem carregar, o rascunho vai para uma chave que nenhuma conta lista, em vez da chave de quem está sem conta.

## 23/10/2026: spec da fase 7c ([listen.md](listen.md))

- **Piper com sherpa-onnx no aparelho** (decisão do usuário): vozes leves treinadas a partir do VoiceStudio/OmniVoice, que servem só para criar a voz e gerar o conjunto de treino; o OmniVoice não roda no iPhone e não produz um arquivo de voz próprio (clona na hora a partir de um áudio de referência).
- **Português e inglês desde o lançamento** (decisão do usuário), com a voz escolhida por idioma e a versão traduzida lida quando é a que está na tela.
- **5 vozes ou mais no lançamento** (decisão do usuário), com pelo menos 2 por idioma, entre gravações próprias autorizadas e personagens originais.
- **Gerar o áudio na VPS foi descartado:** pediria GPU no servidor, síntese de cada post e o texto saindo do aparelho.
- **Vozes produzidas num PC Windows** (pedido do usuário: o Mac daqui não tem memória): o VoiceStudio roda no Windows com CUDA e o treino do Piper no WSL2; os scripts são Python puro, e sem placa NVIDIA o treino vai para uma GPU alugada na nuvem.
- **Chatterbox gera o conjunto de treino** (decisão do usuário): o Chatterbox Multilingual é MIT e clona a referência em pt e en. Os pesos do OmniVoice são CC-BY-NC, então ele e o VoiceStudio ficam só para testes. A base do Piper é a `en_US-ljspeech-medium`, em domínio público, porque as bases pt-BR vêm da `lessac`, que tem licença de dados incerta.
- **espeak-ng no app e Tably como GPL** (decisão do usuário): o sherpa-onnx 2.0 (23/10/2026) removeu o espeak-ng por ser GPL. Sem ele, o Piper precisaria de um dicionário de pronúncia, e palavras fora dele (nomes de usuário, termos novos) sairiam mal.
  - O app fica fixado no sherpa-onnx 1.13.8 com o espeak embutido, o que obriga o código do Tably a ser publicado como GPL.
  - Alternativas descartadas:
    - Piper com dicionário: falha em palavras fora dele.
    - Supertonic 3: não permite vozes próprias.
- **O Mac de desenvolvimento não roda modelos de voz** (pedido do usuário: falta espaço): a produção fica no notebook Windows (WSL2) e numa GPU alugada; os scripts são Python puro.

## 23/10/2026: etapa 7c.2 (catálogo, download e tela de vozes)

- **Estado das vozes na janela:** o `VoiceLibrary` (`FeatureCore`) fica na janela, como o `LibraryState`.
  - Guarda o catálogo, as vozes instaladas, os downloads em andamento e a voz escolhida por idioma, esta em `UserDefaults`.
  - Assim, o download segue quando a pessoa sai da tela, e o post (7c.3) vai saber se há voz para o idioma.
- **Download em primeiro plano nesta etapa:** `URLSession` com retomada por `Range` e `sha256`; a sessão em segundo plano, que continua com o app fechado, vai para a 7c.4, junto com a reprodução em segundo plano.
- **Leitor de zip próprio:** o espeak-ng-data vem em zip, e o iOS não abre zip sem biblioteca. O `ZipArchive` lê o diretório central e descompacta com o Compression, recusando caminhos que saem da pasta, sem acrescentar dependência.
- **Apple TV em Caches:** o tvOS não mantém arquivos em Application Support; se o sistema apagar, a voz volta a aparecer para baixar.
- **Linha da voz:** ouvir e a ação ficam sempre nas mesmas colunas, e a voz baixada mostra a marca de escolha no lugar da ação. Nos tamanhos de acessibilidade, a linha empilha e o ícone do tipo sai.
- **Apagar sem papel destrutivo no deslize:** o botão do deslize não usa `role: .destructive`, porque a `List` então espera que a linha suma, e a voz apagada continua na lista como disponível (o app fechava com "Invalid number of items").
- **Animação `voices`** (fone, onda e citação) gerada pelo `scripts/animations.py`, para o guia de apagar e, na 7c.3, para o Ouvir.

## 23/10/2026: a fase 7c muda para o Pocket TTS ([listen.md](listen.md))

- **A pessoa cria a própria voz no app** (pedido do usuário): pode gravar ou usar qualquer áudio para pegar a voz, e as vozes prontas saem da VPS.
- **Pocket TTS no aparelho no lugar do Piper** (decisão do usuário):
  - Clona a partir de 5 a 20 s, sem treino, em tempo real na CPU, em português e inglês.
  - O código é MIT e os pesos são CC-BY-4.0.
  - Some o treino de horas, a GPU, o notebook com Windows e o MCP.
  - O MCP com treino do Piper foi descartado: pedia GPU, horas e instalação em cada sistema.
- **Tudo no app, sem MCP** (decisão do usuário): gravar ou importar, cortar o trecho, confirmar o consentimento, nomear e ouvir.
- **Modelos nos Background Assets da Apple e as 5 vozes no CloudKit público** (decisão do usuário): a Apple hospeda os pacotes por idioma de graça, e as vozes prontas são arquivos pequenos que se publicam sem build novo.
- **Consentimento obrigatório e vozes criadas privadas:** a licença do Pocket TTS proíbe clonar voz sem consentimento. A confirmação é um passo sem atalho, e as vozes não se compartilham.
- **Deixam de valer as decisões do mesmo dia sobre:**
  - o Piper com sherpa-onnx;
  - o Chatterbox como gerador;
  - a base LJSpeech;
  - o espeak embutido com o Tably como GPL (o Pocket TTS não usa espeak);
  - o catálogo na VPS.
- **Plano B:** se o teste técnico da 7c.3 reprovar o português (sotaque de Portugal, velocidade ou memória no iPhone), volta o plano Piper. Por isso as ferramentas da 7c.1 ficam até a 7c.4.

## 23/10/2026: etapa 7c.3 (teste técnico do Pocket TTS)

- **FluidAudio 0.17.7 para rodar o Pocket TTS:** é Apache-2.0, roda em Core ML, tem os pacotes de português e inglês com clonagem e aceita uma pasta própria de modelos. Fica fixado na versão e só no `TablyData`.
- **Português no modelo de 24 camadas, com int8 e sem Neural Engine:** o usuário achou a voz clonada nele boa, e as de 12 camadas pouco naturais.
  - O Neural Engine não compila esse modelo.
  - No caminho padrão, o app passava de 2 GB de memória e era encerrado. Com int8 em CPU e GPU fica em 961 MB e a 1,7 a 1,9× o tempo real no iPhone 17 Pro.
- **A voz padrão é a do Rafael** (decisão do usuário): clonada de 17,5 s gravados por ele. Mandar o próprio áudio vale como consentimento.
- **Só soluções gratuitas** (decisão do usuário): a voz na nuvem (OpenAI, ElevenLabs) foi descartada.
- **Descartados por qualidade:**
  - Supertonic 3: sem naturalidade, mesmo na melhor voz (M3).
  - Chatterbox Multilingual: 2,2 GB e abaixo do tempo real.
- **Neste Mac, o caminho pela GPU falha no Core ML** (erro "E5RT" no macOS 26 com M1 Pro). No iPhone, CPU e GPU funcionaram.
- **O Voice Lab saiu depois das medições:** era uma tela de desenvolvedor fora do padrão de design, e as medições ficaram na spec. A tela de vozes da 7c.4 substitui o uso dela.

## 23/10/2026: etapa 7c.4a (voz padrão e download do modelo)

- **A voz padrão vai dentro do app, e o modelo não:** os dois arquivos da voz somam 1 MB; os modelos, de 433 MB a 1,56 GB por idioma, são baixados quando a pessoa pede (pedido do usuário: o app não pode subir com mais de 2 GB).
- **Download pelo próprio FluidAudio:** em disco, com retomada e progresso, para `Application Support/Voices`, fora do backup. Depois do download, o app apaga as vozes de exemplo do pacote.
- **O estado é por idioma:** a linha de cada voz mostra o estado do modelo do idioma dela. "Remove Download" apaga o modelo; a voz continua na lista e baixa de novo quando a pessoa ouvir.
- **A prévia é gerada no aparelho:** não há arquivo de prévia para hospedar, e a prévia já é a voz que a pessoa vai ouvir.
- **Saíram o catálogo da VPS, o leitor de zip, o transporte de download e as ferramentas Piper:** ficaram sem uso com o Pocket TTS.
- **O app apaga a pasta `fluidaudio` do teste técnico:** os modelos baixados nos builds de desenvolvimento ficavam lá, com uns 2,4 GB.
- **A voz padrão se chama Tabby** (decisão do usuário): um personagem original com a voz do Rafael, sem o nome dele. A ideia de um personagem que lembrasse o Filipe Deschamps ficou de fora porque passaria a impressão de ser a voz dele, ou um endosso.

## 23/10/2026: etapa 7c.4b (ouvir o post)

- **Streaming numa sessão só:** gerar frase a frase repetia o processamento da voz a cada chamada, e frases curtas travavam o áudio (relato do usuário). Agora o post vai numa `PocketTtsSession` e o áudio toca em `AVAudioEngine` conforme chega.
- **CPU em vez de CPU e GPU:** com a tela bloqueada o iOS nega a GPU e a leitura falhava. A velocidade só na CPU ainda precisa ser medida no aparelho.
- **Parar encerra tudo** (pedido do usuário): acessório, sessão de áudio e Now Playing somem juntos.
- **Rodapé do player redesenhado** (crítica do usuário: "tudo mini, mal distribuído"): controles grandes e opções em três colunas, num painel de vidro com a largura toda.
- **Interrupções pela notificação nova do iOS 27** (`didBecomeInactiveNotification`); a antiga ficou obsoleta.

## 23/10/2026: cabeçalho do post e confete

- **Crítica antes do redesenho** (feita a pedido do usuário):
  - tudo ficava empilhado à esquerda e a metade direita, vazia;
  - Traduzir e Resumir gastavam uma linha inteira cada;
  - os tabcoins eram uma cápsula pequena e cinza;
  - o autor era só um texto.
- **O novo cabeçalho** usa a largura em duas linhas de cápsulas, e o autor vira uma linha com avatar.
- **O total de comentários saiu da linha de metadados e virou ação:** leva até a discussão.
- **Confete ao dar um tabcoin** (pedido do usuário; depois, também a pedido dele, passou de chuva pela tela a explosão saindo do botão ▲): aparece no toque, junto com o total otimista, e não espera a resposta do servidor. Só no voto para cima. O háptico é leve e não de sucesso, porque o voto ainda pode ser recusado.

## 23/10/2026: plano da etapa 7c.5 (criar a própria voz)

- **Clonagem no aparelho pelo FluidAudio:** `PocketTtsManager.cloneVoice(from:)` roda o encoder Mimi do pacote do idioma (cerca de 28 MB, baixado na primeira vez). Nada sai do aparelho.
- **Trecho de até 10 s, não 20:** o encoder tem entrada fixa de 10 s; o resto seria cortado. O app sugere os melhores 10 s e aceita a partir de 5 s.
- **Uma voz serve a todos os idiomas baixados:** o trecho fica guardado e cada idioma gera o próprio arquivo de voz. Assim a pessoa ouve posts em inglês com a própria voz, e um idioma baixado depois ganha a voz sem regravar.
- **Sincronizar o trecho, não o arquivo de voz:** o arquivo depende do modelo e do idioma; o trecho é a fonte. Cada aparelho gera o seu.
- **Em três sub-etapas** (motor e lista, criação, sincronização), com parada para o ok entre elas.

## 23/10/2026: etapa 7c.5a (motor e lista das vozes criadas)

- **As vozes criadas ficam dentro de cada idioma, e não numa seção própria:** a escolha é por idioma, então a voz aparece onde é escolhida. Ela tem o ícone de microfone, "Your voice" e só "Ready", sem o tamanho, que é do modelo do idioma.
- **Renomear com um alerta de campo de texto e apagar com um guia:** apagar tira a voz de todos os idiomas e, se ela estava em uso, o idioma volta para a primeira voz da lista.
- **A geração para idiomas novos roda em fila, uma de cada vez,** depois de carregar a tela e ao terminar um download. Se uma tentativa falhar, a fila segue com as outras e tenta de novo na próxima abertura.
- **Criar e falhar não deixa voz pela metade:** se a clonagem de um idioma falha, a voz é apagada e o erro volta para a tela.
- **Teste de interface com a escolha fixa** (`-tably.voices.chosen <dict/>`), para não depender do que ficou salvo no simulador.

## 23/10/2026: perfil e linha de comentário no layout novo

- **Crítica antes do redesenho:**
  - o perfil usava lista `insetGrouped`, com a bio e as publicações em cartões;
  - o herói centralizado (chip "MEMBER SINCE", tabcoins enorme e tabcash pequeno) ocupava uns 400 pt antes de qualquer conteúdo e não tinha avatar;
  - o seletor de escopo ficava no cabeçalho de seção, fora do padrão do Feed e da Biblioteca;
  - no comentário, o autor vinha em `rowTitle`, com os votos à direita do cabeçalho, e responder ficava escondido no menu de contexto.
- **Perfil:**
  - passa para lista plain, com o cabeçalho à esquerda (avatar, tabcoins, tabcash e "Member since");
  - o escopo vai para o menu da barra;
  - as publicações ganham um título de seção com o escopo, para ficar claro o que está na lista.
- **Comentário:**
  - a byline segue a da `PublicationRow`;
  - votos e Reply ficam numa linha abaixo do texto.
  - O texto de ajuda ("Touch and hold to reply…") ficou como estava, porque responder continua também no menu.
- **O `VoteControl` não mudou:** a linha usa o modo compacto como antes, só em outro lugar.

## 23/10/2026: etapa 7c.5b (criar a voz)

- **O fluxo é um guia de seis passos** (`GuideSheet`), como as outras confirmações do app:
  1. origem: gravar, Arquivos ou Fotos;
  2. ler em voz alta, com o medidor de nível em barras e até 15 s;
  3. trecho na forma de onda;
  4. consentimento;
  5. nome;
  6. pronto, com a prévia.
- **A entrada é uma linha "Create Your Voice"** logo abaixo do herói da tela de vozes. Ela fica desligada sem idioma baixado ou com 10 vozes, e o rodapé diz o porquê.
- **O trecho é escolhido sozinho:** os 10 s com mais fala. A pessoa arrasta o destaque e ouve antes de seguir. Os avisos (baixo, estourado, pausas demais) orientam, mas não bloqueiam.
- **O consentimento é um interruptor:** sem marcar, não segue (licença do Pocket TTS).
- **Importar sem APIs obsoletas do SDK 27:** o `AVAudioFile` lê o áudio; um vídeo passa antes pelo `AVAssetExportSession` para M4A. Os dois são convertidos para 24 kHz mono, até 120 s. A gravação usa o `installAudioTap` novo.
- **Nada disso existe na Apple TV:** a TV é só consumo, sem microfone nem seletor de arquivos.
- **Nome com até 30 caracteres,** ao criar e ao renomear.
- **`-tably.developer.sampleRecording`** (só DEBUG): troca o microfone por uma gravação sintética, para o teste de interface percorrer o fluxo no simulador.
- **Ajustes do cabeçalho do post em AX** (achados do fork do perfil e da verificação em AX3):
  - o avatar sai;
  - data e "Edited" empilham;
  - as cápsulas mostram só o texto;
  - as setas de voto compactas encostam no texto sem perder o alvo de 44 pt.

## 23/10/2026: etapa 7c.5c (vozes no iCloud do Pro)

- **As vozes entram no banco da Biblioteca (SwiftData com CloudKit privado), e não num container separado:** dois stores espelhando a mesma zona do CloudKit podem disputar as mudanças. A entidade nova é `VoiceEntity` (id, nome, data e o trecho com `externalStorage`, cerca de 1 MB).
- **Sincroniza só o trecho e o nome:** cada aparelho gera os arquivos de voz dos idiomas que tem, o que também sobrevive a uma troca de versão do modelo.
- **A reconciliação acontece ao carregar as vozes, uma operação de cada vez** (o store é um `actor` com fila), lendo o aparelho antes do iCloud:
  - uma voz que só existe no iCloud é restaurada, até o limite de 10;
  - uma voz que não está no iCloud sobe, nunca é apagada;
  - só uma **marca de remoção** (`VoiceEntity.removed`, gravada ao apagar, com o trecho limpo) apaga a voz nos outros aparelhos.
  - Assim, um save que falhou, uma conta do iCloud trocada ou o espelho limpo pelo CloudKit nunca apagam a voz da pessoa (bloqueador da revisão de código).
  - O nome segue o do iCloud. Ouvir a notificação de mudança remota (`NSPersistentStoreRemoteChange`) fica no backlog, como na Biblioteca.
- **O banco da Biblioteca guarda as vozes também sem o Pro** (sem espelho na nuvem): a marca de remoção fica registrada, e uma voz apagada sem o Pro não volta quando o Pro liga.
- **O arquivo de voz clonado é gerado num temporário e só entra se a voz ainda existir;** pastas sem `voice.json` são limpas ao listar. Apagar uma voz durante a clonagem não deixa sobra.
- **A listagem não carrega os trechos** (`propertiesToFetch`); o trecho só é lido para restaurar.
- **O texto mudou de "nunca sai dos seus aparelhos" para "fica só com você",** no guia, no consentimento e na permissão do microfone: com o Pro, o trecho vai para o iCloud privado da pessoa.
- **Exceção registrada (decisão do usuário):** o rodapé do player e o mini player param de crescer em xxxLarge. São controles de transporte, e o acessório da barra de abas tem altura fixa; o texto lido no player rola e escala sem limite.
- **Chaves por plataforma no catálogo ficam como `manual`:** a extração só lê o build do iOS e marcava como antigas as frases do tvOS e do macOS, que continuam em uso.
- **Na Apple TV, o menu da voz criada não oferece Renomear nem Apagar,** porque a TV é só consumo.

## 23/10/2026: etapa 7c.6 (comentários e tradução no Ouvir)

- **Os comentários entram no roteiro depois do post:** "N comentários." e, para cada um, "fulano comentou." ou "fulano respondeu." antes do texto, na ordem da árvore. Os recolhidos e os removidos ficam de fora, até 50 comentários; o idioma de cada um é detectado no próprio texto.
- **A pessoa escolhe:** o botão "Read Comments" no rodapé do player, ligado por padrão e lembrado. Mudar no meio da leitura vale na hora; desligar dentro dos comentários termina a leitura no fim do post.
- **A versão traduzida já era lida:** o roteiro usa o título e o texto exibidos, e os comentários traduzidos também.
- **Apple TV:** continua pelo AirPlay a partir do iPhone; o motor no tvOS segue no backlog.
- **Os controles do player vão ser redesenhados pelo usuário** (pedido em 23/10/2026); o botão de comentários entrou no rodapé atual e acompanha o redesenho.

## 23/10/2026: 7c.7 adiada e plano da fase 8

- **A etapa 7c.7 fica para o lançamento (fase 14)** (decisão do usuário): os pacotes do Background Assets precisam ser gerados numa máquina com disco (o Mac de trabalho não baixa modelos) e enviados ao App Store Connect, e as vozes prontas dependem de gravações autorizadas. O download pelo Hugging Face continua.
- **Sem denúncia** (decisão do usuário): a API do TabNews não tem rota de denúncia para quem não modera, e o Tably não cria canal próprio. A diretriz 1.2 pede denúncia; o risco de a revisão cobrar fica registrado, e a resposta seria acrescentar o canal depois.
- **Termos aceitos uma vez antes de participar** (decisão do usuário): um guia na primeira qualificação, comentário, resposta ou publicação.
- **Ocultar e bloquear moram no banco da Biblioteca:** são grátis, ficam no aparelho e sincronizam no Pro como o resto da Biblioteca.

## 23/10/2026: fase 8 (segurança da comunidade), feita de uma vez

- **Feita inteira de uma vez** (pedido do usuário), com a verificação e a revisão no fim.
- **Ocultar e bloquear têm um protocolo próprio (`SafetyStore`),** implementado pelo banco da Biblioteca (`HiddenEntity`, `BlockEntity`) e sincronizado no Pro. O `LibraryState` guarda as chaves e os nomes em memória para filtrar sem consultar o banco; nomes comparados sem diferenciar maiúsculas.
- **Os filtros moram nos models** (`FeedModel.shownPublications`, `PersonModel`, `HomeModel`, `LibraryModel`, `ContentModel.commentRows`), e a contagem bruta continua para paginação.
- **Os menus de ocultar e bloquear vivem no `PublicationLink`,** a linha usada por todas as listas, e nos menus do post e de cada comentário. A própria conta e a Apple TV não oferecem essas ações.
- **O guia de bloqueio e o dos termos ficam na janela** (`blockGuides()`, `termsGuides()`), porque a ação nasce dentro de uma linha de lista. A ação pendente dos termos só roda quando o guia termina de fechar, para não disputar a apresentação com a folha seguinte.
- **Os termos são verificados no `TablyNavigation.present`** para qualquer `.compose` (comentar, responder, editar, publicar e rascunhos) e no voto do `ContentModel`. Os testes de interface aceitam os termos pelo argumento `-tably.terms.accepted`.
- **O Sobre perdeu os textos do template** ("Private by design", "No servers…", "No ads, no tracking"): o TabNews mostra posts patrocinados e há conta e servidor de terceiros. Entraram valores verdadeiros, o aviso de cliente não oficial e os créditos do TabNews, da Kyutai (CC BY 4.0) e do FluidAudio.
- **Correções da revisão de código da fase 8:**
  - a rolagem infinita do Feed e do perfil mede a distância na lista visível; se uma página nova não traz nada visível, busca até mais 3; se a primeira vier toda filtrada, já busca a próxima; e o estado vazio decide pela lista visível (antes, bloquear quem tinha vários posts no fim da página travava a rolagem);
  - os termos são pedidos antes do login, para não haver duas folhas disputando a tela;
  - "Para você" no Início filtra na hora o que foi ocultado ou bloqueado;
  - um `finish()` atrasado não descarta mais um pedido novo dos termos;
  - a comparação com a própria conta não diferencia maiúsculas;
  - o bloqueio em várias janelas do iPad e do Mac segue o padrão das curtidas: vale na outra janela ao reabrir o app (fica no backlog junto da notificação de mudança remota).

## 24/10/2026: fase 9 (guias e primeira abertura), feita de uma vez

- **Feita inteira de uma vez** (pedido do usuário), com a verificação e as revisões no fim. A spec está em [onboarding.md](onboarding.md).
- **A splash espera as cargas reais:**
  - o banco;
  - a sessão salva (`SessionModel.isRestored`);
  - a Biblioteca (`LibraryState.isReady`).

  A conta da rede e o feed não seguram a abertura, porque o Início já mostra o carregamento de cada seção.
- **O onboarding mora no `FeatureGuides`** (a tela) e no `FeatureCore` (o `OnboardingModel`), sem um target `FeatureOnboarding` próprio. Ele tem quatro passos sem formulário, e a `MainScreen` e o Desenvolvedor precisam do model. Abre uma vez por aparelho, depois da splash, e "Sign In" leva à aba Você.
- **Tabcoins e tabcash explicados pelo código oficial** (`balance.rateContent`): quem qualifica gasta 2 tabcoins e ganha 1 tabcash, e o autor ganha ou perde 1 tabcoin. Nenhum texto promete tabcoins por publicar; eles crescem quando as pessoas qualificam.
- **O progresso dos guias fica no `UserDefaults`** (`GuideProgress`, `tably.guides.done`). O Tably não tem XP, então concluir só alimenta o hub. Guias que dependem de flag (Ouvir) ou de participar (fora da Apple TV) somem do hub e não entram na conta.
- **O tour fala das cinco abas** e saiu o texto do template ("Three Tabs", Ajustes como aba).
- **Erros em tela cheia com Lottie** (`FailureStateView`): a animação `offline` sem conexão e `trouble` nos outros casos. O vazio continua com o exemplo preenchido, e assim os dois estados deixam de se confundir no Feed. Os erros dentro de listas usam um componente só (`FailureRow`).
- **TipKit com três dicas no post** (curtir, qualificar e ouvir), no máximo uma por dia e com estado no iCloud no aparelho. Os testes de interface escondem as dicas (`-tably.tips.hidden`) e pulam o onboarding (`-tably.onboarding.done`).
- **Animações novas:**
  - `tabcoins`, `tabcash`, `offline`, `trouble` e `block`; a `block` também entra no guia de bloquear e nas listas de ocultos e bloqueados;
  - `widgets` e `backup` saíram, porque eram sobras do template sem uso. A `backup` volta pelo histórico do gerador se o backup da fase 11 precisar.
- **Novidades da 1.0 com o que o app faz hoje.** Ouvir fica de fora enquanto a flag não sair.
- **A abertura do tour mudou de "Tably reads TabNews for you"** para "Tably brings TabNews to your Apple devices", porque a frase antiga se confundia com Ouvir.
- **Teste de voto sem corrida:** `theFirstVoteWaitsForTheTerms` passou a esperar o saldo, e não só a chamada à API.
- **Correções das revisões da fase 9:**
  - a folha de guia respeita Reduzir movimento (troca de página só em fade, sem animar as cápsulas) e rola em qualquer tamanho de texto, com a altura medida, para o botão principal do onboarding (que não fecha arrastando) nunca sair da tela;
  - o VoiceOver ouve "Step N of M", o título da página é cabeçalho e o foco volta ao topo a cada página;
  - os guias não usam glifos (▲▼, ···) no texto: "the up or down arrow" e "the More menu";
  - a dica de abertura de post é doada uma vez por post, sem segurar a carga dos comentários;
  - o hub usa só tokens de fonte; a regra do botão principal do onboarding e o texto da Apple TV ("Start reading now…", sem prometer participar) moram no model;
  - a recomendação de atualização também espera a folha de entrada aberta pelo onboarding;
  - a animação `launch` ganhou o jornal dentro do quadrado, que parecia um ícone vazio.

## 24/10/2026: fase 10 (layout por plataforma), feita de uma vez

- **Feita de uma vez** (pedido do usuário, "pode seguir"). A spec está em [platforms.md](platforms.md).
- **Duas colunas só nas abas que são listas (Feed e Biblioteca):** a aba vira um `NavigationSplitView` a partir de 960 pt.
  - A lista fica com 320 a 480 pt (ideal 380).
  - O post fica com a coluna larga, com "Choose a Post" quando vazia.
  - O Início, Publicar e Você continuam empurrando na pilha, porque o painel do Início ficaria espremido.
  - O painel lateral de 400 pt (`.inspector`, folha no visionOS) saiu: o post ficava estreito e o feed largo, o contrário da leitura.
- **A leitura fica presa à aba** (`reading`, `readingPath`): trocar de aba não fecha o post da outra.
  - Abrir da lista troca o post.
  - Abrir de dentro da coluna (perfil, outro post) empilha nela, porque a coluna injeta o próprio `open`.
  - Ao estreitar abaixo de 960 pt, a leitura vai para a pilha da aba.
  - Trocar de estrutura recria a tela da lista (o feed recarrega), e isso fica registrado no backlog.
- **Mac:**
  - janela padrão de 1200 × 800 e mínima de 720 × 560;
  - menus New Post (⌘N), New Window (⇧⌘N), Refresh (⌘R) e as abas (⌘1…), lendo a janela ativa por `focusedSceneValue`;
  - Refresh é um contador por aba no `TablyNavigation`, que o Início e o Feed observam (`refreshCommand`);
  - os atalhos também valem no iPad com teclado.
- **Apple TV:**
  - o post é lido em duas páginas lado a lado (`ContentPages`): ← e → viram, select avança e, na última, abre os comentários (Menu volta às páginas);
  - a página começa com o cabeçalho próprio (título, autor, data, tabcoins, fonte), sem botões;
  - o título grande da barra saiu do leitor;
  - o progresso de leitura é a página atual sobre o total.
- **Regra de paginação mudou durante a implementação:** encolher um bloco grande até 60% deixava um parágrafo longo ilegível na TV, e os posts do TabNews costumam ter parágrafos enormes. Agora nada encolhe:
  - o bloco grande começa no espaço que sobra e segue em fatias de linhas inteiras;
  - a altura da linha é medida na tela, comparando um texto de uma linha com um de duas;
  - os títulos descem junto com o bloco seguinte.
- **Feed na TV** ganhou o botão Refresh ao lado do seletor, e as colunas dos painéis vão a 560 pt (`.groupedColumn`) para não quebrar palavras.
- **Testes de interface do tvOS** voltaram a compilar: o `openSection` usava `tap()`, que não existe no tvOS.
- **Correções das revisões da fase 10:**
  - na TV com VoiceOver, o post volta à leitura contínua (o leitor paginado existe por causa do controle remoto, e um botão único escondia o texto);
  - "Select to read the comments" abre só a lista de comentários, sem gravar progresso de rolagem, e o Menu volta à mesma página (o `PageReader` vive acima das duas telas);
  - alargar a janela leva o post empilhado do Feed ou da Biblioteca para a coluna de leitura, e estreitar faz o caminho inverso;
  - nos tamanhos de acessibilidade, o iPad e o Mac ficam numa coluna só;
  - a linha aberta ganha uma barra na cor de destaque, além do fundo, e o VoiceOver é avisado quando a coluna de leitura muda;
  - Close fica num grupo próprio da barra e responde ao Esc;
  - a paginação saiu da view para o `PageReader` (testado), o leitor mostra uma marca de foco, o rodapé fica oculto para o VoiceOver e a virada respeita Reduzir movimento;
  - blocos de código são fatiados pela altura da linha da fonte monoespaçada (`MarkdownStyle.codeFont`);
  - New Window não aparece no Vision Pro.


## 24/10/2026: abas novas, escrever na barra e editor com markdown ao vivo

Pedido do usuário: Publicar vira um botão da barra no Início e no Feed; as abas passam a ser Início, Feed, Biblioteca, Ajustes e Busca; Você vira Ajustes; o editor de post novo não tem prévia, o texto renderiza enquanto a pessoa digita, e a última seção traz dicas e atalhos de Markdown. Specs em [dashboard.md](dashboard.md) (abas) e [participate.md](participate.md) (editor).

- **`AppSection` muda de casos:** `.publish` sai, `.account` vira `.settings` e entra `.search`. `tably://account` continua abrindo a aba (agora Ajustes) e `tably://publish` abre Rascunhos sobre o Início.
- **Ajustes sem destaque e com `gearshape`:** a Busca usa o papel de busca do sistema (`TabRole.search`), que é a última aba; dois papéis especiais dividiriam a barra em grupos. A inicial da conta continua no cartão do topo da aba. No iPhone 17 com iOS 27 a Busca apareceu dentro da mesma cápsula, como última aba, e não separada; o papel continua certo para quando a busca tiver campo.
- **A Busca é um placeholder honesto:** a animação nova `search` e "Search Is Coming", sem campo nem resultado; o target `FeatureSearch` já existe para receber a busca de verdade.
- **Escrever é um menu com ação principal (`WriteMenu`, no `FeatureCore`):** tocar abre Novo post pelo mesmo caminho de termos e conta; tocar e segurar mostra Novo post e Rascunhos. A mesa de escrita virou a rota `Route.drafts` ("Drafts"), empilhada na aba atual ou ao lado no iPad e no Mac, sem duplicar quando já está no topo (`openDrafts()`). Na Apple TV o botão não existe.
- **Editor: o texto cru é a fonte.** Mostrar o markdown formatado escondendo as marcas faria o cursor pular e tornaria impossível editar um `**` sem ver; as marcas ficam visíveis em secundário e o conteúdo ganha o desenho do leitor. O que vai para o TabNews é o `body` cru, idêntico ao que foi digitado (só `\r\n` vira `\n`).
- **O realce é um scanner próprio, não o `MarkdownParser`:** o parser devolve árvore sem posições no texto, e reestilizar a cada tecla precisa de intervalos. `MarkdownHighlighter` reaproveita as regras de bloco do leitor e varre trechos em bytes, linear mesmo com entrada hostil.
- **O estado do editor fica no `FeatureCore` (`MarkdownEditorState`):** `AttributedTextSelection` e as fontes são tipos do SwiftUI, e os models das features não importam SwiftUI.
- **Atalhos valem para post, resposta e edição:** é a mesma folha. Itálico usa `*` (funciona no meio da palavra); o link deixa `https://` selecionado para colar por cima; sem cursor posto, o atalho vai para o fim do texto.
- **Novos tokens `.editorHeight` (220) e `.editorMaxHeight` (480):** o campo cresce com o texto até 480 pt e depois rola por dentro, para o contador, o aviso de limite e os atalhos continuarem a uma rolagem de distância num post de 20.000 caracteres (sem o teto, o teste do post longo não achava o aviso e a célula desenhava o texto inteiro).
- **Tour e guias reescritos:** "Read Today" (Início, Feed e, fora da TV, o lápis) e "Keep What's Yours" (Biblioteca, Ajustes e Busca); o guia de publicar fala do lápis e do markdown ao vivo, sem a prévia.

## 24/10/2026: fase 10 integrada com as abas novas

- **As duas colunas valem nas abas novas:** Feed e Biblioteca dividem a partir de 960 pt; Início, Ajustes e Busca empilham.
- **Os rascunhos abertos pelo lápis** do Feed entram na coluna de leitura quando a tela divide, e na pilha quando não divide (`openDrafts` sobre `reading`).
- **O helper `openSection` dos testes de interface** passou a aceitar o título dentro de qualquer barra, porque no iPad a aba dividida não tem uma barra com o nome da aba.

## 24/10/2026: Fontes e a Busca em destaque

- **A Busca é a aba de destaque** (pedido do usuário). Ela usa o papel `.prominent`, que a separa à direita da barra, como era a aba Você. O papel `.search` sozinho, criado num `ForEach`, deixava a aba dentro da barra no iOS 27.
- **Fontes ficam no Feed** (decisões do usuário em [sources.md](sources.md)):
  - TabNews e Fontes trocam pelo menu do título da aba (`toolbarTitleMenu`): o título mostra "TabNews" ou "Sources" com a seta, como no Fotos e no Arquivos. A escolha mora no `TablyNavigation.feedKind` e fica lembrada. O controle segmentado da primeira versão saiu (o usuário não gostou, e ele ficava pequeno no Dynamic Type grande). Na Apple TV, que não tem esse menu, um botão de menu fica no topo da aba;
  - "See All" no Início leva direto a Feed › Fontes (`showSources()`).
- **O estado das fontes é da janela** (`SourceLibrary` no `FeatureCore`, como o `LibraryState`), porque o Feed e o Início leem as mesmas fontes. As telas ficam no `FeatureSources`.
- **Rede e cache:**
  - `NetworkSourceReader` baixa RSS e Atom com `URLSession`. Ele descobre o feed pelo `<link rel="alternate">` do site ou pelos caminhos comuns (`/feed`, `/rss`, `/atom.xml`…).
  - O último download de cada fonte fica no `CacheStore` (lista `source`, até 60), para ler sem rede.
  - As fontes ficam na Biblioteca (`SourceEntity`) e sincronizam no Pro.
- **O HTML do feed vira markdown** (`HTMLMarkdown`), para o artigo usar o mesmo leitor dos posts. Scripts, estilos e iframes são descartados. Quando o feed só traz resumo, o artigo mostra o resumo e "Open Website".
- **Limite grátis de 3 fontes** (decisão do usuário: "grátis até N"; o número 3 é o exemplo dado por ele). O Pro, ainda a flag `pro`, não tem limite. O OPML importa até o limite e diz quantas ficaram de fora.
- **Sugestões** são 8 feeds públicos de tecnologia (4 em português, 4 em inglês), verificados em 24/10/2026, sem sugerir parceria.
- **Apple TV** lê as fontes e os artigos, mas não adiciona nem remove.

## 24/10/2026: revisões de Fontes

- **Refresh cancelado não é falha.** Sair da tela no meio da atualização cancelava os downloads, e o app mostrava "Couldn't load your sources" por 15 minutos. Agora o leitor devolve `CancellationError`, o resultado é descartado e a próxima abertura tenta de novo. A fonte nova já entra no cache ao ser descoberta.
- **Um artigo aparece uma vez**, mesmo quando dois feeds do mesmo site trazem o mesmo link. As listas usam `key` (fonte + id) como identidade, e a lista junta é calculada quando as fontes ou os feeds mudam, e não a cada desenho.
- **Feeds `http://` são lidos por `https://`** (sem exceção de ATS). "Open Website" e Compartilhar só aceitam http e https.
- **Parser:** o `<source>` das entradas de agregadores não substitui o título e o id da entrada; conteúdo Atom `type="xhtml"` é mantido; `<script/>` autofechado não esconde o resto do artigo; o texto do HTML é escapado antes de virar markdown.
- **Descoberta:** quando a página não declara o feed, os caminhos comuns são tentados ao mesmo tempo, e vence o primeiro da lista que responder. O OPML importa em lotes de 4, respeitando o limite, e para quando a folha fecha.
- **A identidade da fonte** só põe o host em minúsculas; caminho e query mantêm as maiúsculas.
- **Acessibilidade:** "Loading articles" durante a carga; o botão Add da sugestão é grande e neutro (contraste), o progresso diz "Adding <fonte>" e o VoiceOver anuncia quando a fonte entra; "See All" do Início diz de qual seção é e tem 44 pt de alvo; o + desabilitado no limite explica o motivo; na TV o vazio diz para adicionar no iPhone, iPad ou Mac.
- **Gerenciar some enquanto não há fontes**, porque o vazio já oferece Add Source. A barra de linha selecionada é a mesma dos posts (`SelectedRow`).

## 24/10/2026: Em alta (nuvem de temas)

- **A Busca vira "Trending"** (decisões do usuário em [topics.md](topics.md)): uma nuvem dos temas mais relevantes, com o tamanho proporcional à relevância, sobre os posts do TabNews e os artigos das Fontes, em 24 horas, 7 dias (padrão) ou 30 dias. Tocar num tema lista os posts e artigos dele. A busca por texto continua no backlog.
- **Os temas saem no aparelho**, porque o TabNews não tem tags nem busca: NaturalLanguage separa substantivos, nomes e siglas dos títulos (e dos resumos dos artigos), e a relevância soma o peso de cada post (`1 + ln(1 + tabcoins) + 0,5 · ln(1 + comentários)`). Um termo precisa de 2 itens, e ficam até 40.
- **A coleta não passa pelo cache de páginas do Feed** (`FeedQuery.isCached = false`): 30 dias chegam a 20 páginas de 100 posts e expulsariam o cache que a pessoa usa sem rede. Cada período guarda os seus posts numa entrada própria (`topics`).
- **Nuvem com os maiores no centro:** em ordem de relevância a nuvem parecia uma lista em faixas. Agora os termos alternam antes e depois do maior, e o VoiceOver continua lendo pela relevância. A escala usa a relevância elevada a 0,75, porque a raiz deixava os tamanhos parecidos.
- **O `FlowLayout` ganhou alinhamento ao centro** e encolhe um item mais largo que a linha.
- **A aba continua "Search", com a lupa** (o usuário pediu a nuvem "na aba Busca"). A tela se chama Trending, e a busca por texto, quando vier do backlog, entra nessa mesma aba. As revisões de design e acessibilidade apontaram a diferença entre o nome e o conteúdo; ela fica registrada como provisória.
- **Revisões da nuvem:**
  - as palavras de menor relevância usam a cor primária, não a secundária, por contraste;
  - cada palavra tem pelo menos 44 × 44 pt;
  - nos tamanhos de acessibilidade a nuvem fica em ordem de relevância, porque, a partir do centro, as mais relevantes caíam fora da primeira tela;
  - o menu de período é lido como "Period, 7 Days".
  - O nível de cor e o peso da fonte ficam no model.
  - As Fontes atualizam junto com a coleta do TabNews, não antes.
  - Um único `NLTagger` atende o ranking inteiro.
  - As expressões só casam em palavra inteira.
  - O intervalo de atualização é de 15 minutos em 24 horas, 30 minutos em 7 dias e 1 hora em 30 dias.

## 24/10/2026: fase 11, Tably Pro

- **Planos (decisão do usuário):** Mensal R$ 14,90 e Anual R$ 99,90, com 7 dias grátis para quem nunca assinou. O Anual fica no nível 1 do grupo, e não há vitalício nem Loja avulsa. Os alertas de respostas são grátis e entram na fase 12.
- **A flag `pro` mudou de sentido:** era "Tably Pro Preview", desligada por padrão; agora é o interruptor do portão, ligado por padrão. Desligada, todo mundo é Pro (testes e emergência na revisão). Os testes de interface que usavam a flag passaram a usar a simulação (`-tably.developer.store.plan pro`).
- **Uma regra só para "é Pro":** `StoreState` junta o estado do grupo (`Product.SubscriptionInfo.status`) e as transações. Vale a referência do byescaleira-sdd:
  - carência é Pro;
  - nova tentativa de cobrança não é Pro ("On Hold");
  - renovação atrasada vale por mais 1 dia;
  - reembolso e upgrade são tratados.
  O `ProRule` usa a mesma regra fora da janela, para decidir na abertura se a Biblioteca sincroniza pelo iCloud.
- **O `FeatureStore` foi escrito a partir da referência, não copiado do Cashly.** O código do Cashly não tinha o estado do grupo, a troca de plano nem o `ProRule`.
- **Portão `ProAccess`** no ambiente:
  - montado na `MainScreen` e na janela de Ajustes do Mac (`StandaloneProAccess`);
  - os models que precisam saber recebem um closure que lê o `StoreModel` e a flag (`ProGate`), para nunca guardar um valor velho.
- **Paywall próprio** com a animação `pro`, a tabela Grátis × Pro (a linha de Ouvir só aparece com a flag `voices`), a linha do tempo do teste, os planos e o rodapé com Restore, Redeem Code, Terms e Privacy.
- **Oferta automática no máximo a cada 7 dias**, depois do onboarding e fora de "On Hold". Os testes de interface desligam a oferta com `-tably.paywall.offers NO`.
- **Ajustes › Tably Pro** mostra as sete situações da assinatura, a troca de plano numa folha (`PlanSwitchScreen`, nunca um `confirmationDialog`), o Gerenciar assinatura, Restaurar e o perfil de gosto do Para você (que saiu da seção "Tably Pro Preview").
- **Salvos e leitura offline:**
  - cada salvo vira uma pasta própria em Application Support (`Saved/<hash>/post.json` e `images/`), gravada numa pasta temporária e movida no fim, para nunca ficar pela metade;
  - o `OfflinePublicationRepository` envolve o repositório de posts e devolve o salvo quando a rede cai;
  - o `MarkdownImage` usa o arquivo baixado quando existe.
  O registro do salvo (`SavedEntity`) sincroniza pelo iCloud no Pro. Ao abrir o app, os salvos que chegaram de outro aparelho ou que esperavam a rede são baixados.
- **Ao perder o Pro nada some:** os salvos continuam legíveis, as Fontes além de 3 continuam lidas, e os filtros ficam guardados, mas param de valer. Ícone, cor e tema de leitura exclusivos voltam ao padrão sem apagar a escolha: o ícone volta de verdade, e a cor e o tema são calculados (`effectiveTint`, `effectiveReadingTheme`). Assim, quem assina de novo encontra tudo como deixou.
- **Ícones Pro:** Midnight, Forest, Wine e Gold, gerados pelo `scripts/app-icon.py` com a mesma ilustração e outra cor. A escolha de ícone só aparece onde o sistema permite (iPhone, iPad e Vision Pro).
- **Temas de leitura** (Sépia, Papel e Noite) valem no post e no artigo das Fontes. Cada um fixa o esquema de cores da leitura (claro ou escuro), sem mudar o resto do app.
- **Filtros:**
  - termos silenciados (`MutedEntity`, sincronizado no Pro) em palavra inteira, ignorando maiúsculas e acentos;
  - um interruptor por lugar: Feed, Início (destaques e sugestões, não a Biblioteca da pessoa), Em alta e Fontes;
  - o Feed diz quantos posts os filtros esconderam;
  - tocar e segurar um tema do Em alta oferece "Mute".
- **Revisões da fase 11:**
  - **Flag:** ganhou a chave `proGate`, para um registro remoto `pro` antigo não liberar o Pro.
  - **Versão da loja:** o portão fica sempre ligado. As substituições de flag e a simulação da loja só existem em Debug, porque o cache das flags e as preferências podem ser editados no Mac ou num backup, e o banco público aceita registros de qualquer usuário. O interruptor de emergência vale só em desenvolvimento.
  - **Imagens dos salvos:**
    - só `https` e nada de rede local (IP privado, `.local`, host sem ponto);
    - até 50 por post e até 10 MB cada, só `image/*`;
    - sessão efêmera sem rede cara nem Modo de Pouco Dado;
    - se uma falhar por falta de rede, o salvo fica "Waiting for a connection" e tenta de novo.
  - **Arquivos dos salvos:**
    - os nomes usam SHA-256, e a leitura offline confere que o post do arquivo é o mesmo pedido;
    - a pasta `Saved` fica fora do backup, e as pastas temporárias de uma gravação interrompida são apagadas ao abrir;
    - um salvo removido em outro aparelho apaga os arquivos daqui.
  - **`Tably.storekit`:** sai do build Release.
  - **Acessibilidade:**
    - em tamanhos de acessibilidade, a tabela do paywall empilha cada linha, e a barra de compra vai para dentro da rolagem;
    - os links legais quebram linha e têm 44 pt;
    - a troca de plano rola e abre em tela cheia;
    - as cores Pro têm uma versão clara para o escuro;
    - os temas de leitura têm um secundário próprio (contraste);
    - os nomes dos temas quebram linha;
    - um filtro precisa de pelo menos 2 letras.
  - **Ícones na barra:** Salvar e Curtir continuam em contorno, porque a regra da barra é sem `.fill`. O estado vai no rótulo e no valor para o VoiceOver.
  - **Para o lançamento:** preencher `TablyTermsURL` e `TablyPrivacyURL` (exigência da diretriz 3.1.2), citar na privacidade a sincronização de Salvos e Filtros pelo iCloud e o download de imagens de terceiros, e conferir em Production que o papel `_icloud` não pode criar `FeatureFlag` nem `AppRelease`.

## 24/10/2026: identidade azul céu

- **O azul céu é a cor do Tably** (decisão do usuário). Cada produto da byescaleira tem a sua cor da mesma paleta retrô, e o Cashly é laranja. A regra entrou no byescaleira-workspace.
- **Token `tablySky`:** `#2477B8` no claro, onde o texto branco nos botões fica em cerca de 4,8:1, e `#5AB0EA` no escuro. A amostra "Sky" do seletor passou a ser essa cor, e ela é o destaque padrão (`RetroColor.default`), o `AccentColor` do sistema e a cor do ícone Classic (`scripts/app-icon.py Tably/Tably/TablyIcon.icon 2477B8 5AB0EA`).
- **O Pro continua mostarda**, e as cores Pro (Gold, Midnight, Forest, Wine) continuam iguais.

## 24/10/2026: barras de progresso com Gauge

- **Barra de progresso é `Gauge` com `.linearCapacity`**, não `ProgressView` (pedido do usuário). O `ProgressBar` do design system substituiu as barras do exemplo de estado vazio, da `SegmentedBar`, da linha de leitura, da splash, dos Guias, do download de vozes e da prévia de tema. Na Apple TV, que não tem `Gauge`, ele usa `ProgressView`. A barra do player espera o redesenho dos controles. A regra entrou no byescaleira-workspace.
- **Exceção na auditoria:** a regra `circular-progress` do byescaleira-sdd ainda trata todo `Gauge` como anel. O `ProgressBar.swift` usa só `.linearCapacity`, que é uma barra, e por isso entrou em `.apple-sdd.json › allow` até a auditoria do workspace aprender a regra nova.

## 24/10/2026: re-revisão da fase 11

- **Teto de 50 MB por post salvo.** Cada imagem ainda vai até 10 MB, mas a soma de um post para no teto (`SavedImages.maxTotalBytes`), para um post com 50 imagens grandes não levar o app a ficar sem memória (revisão de segurança). As que passam do teto ficam com o endereço original.
- **Imagens só por nome de domínio.** Endereços literais (IPv6, IPv4 em qualquer forma, como `127.1` ou `0x7f.0.0.1`) são recusados de vez; um TLD nunca é número.
- **Órfãos também ao voltar ao app.** `refresh()` apaga os arquivos de um salvo removido em outro aparelho, como o `load()`.
- **Unmute com 44 pt de toque.** O quadro e o `contentShape` foram para dentro do rótulo do botão, onde aumentam a área tocável.

## 24/10/2026: archive no Xcode Cloud

- **Pastas de recursos sem o nome `Resources`.** `TablyMarkdown` e `TablyData` copiavam uma pasta `Resources` para o bundle do pacote. No iOS, tvOS e visionOS o bundle é raso, e uma pasta `Resources` na raiz faz o `codesign` recusar o formato ("bundle format unrecognized"); no macOS o bundle é profundo e passava. As pastas viraram `Emoji` e `Voices`. Os builds locais não assinam (`CODE_SIGNING_ALLOWED=NO`), por isso o erro só apareceu no Xcode Cloud; para conferir, `codesign --sign -` no bundle gerado.
- **`tablyWindow` vira `ViewModifier`.** Como função pública com `some View` e dois `.task {}`, o Release do macOS especializava o tipo no app e pedia o descritor opaco de `View.task(name:priority:file:line:_:)`, que o SwiftUI do SDK 27 beta não exporta; o archive falhava no link. Com `TablyWindowEnvironment`, o tipo opaco fica dentro do pacote.
- **Ícone próprio no visionOS.** O envio do visionOS falhou com ITMS-90970 (falta `CFBundleIcons.CFBundlePrimaryIcon`): o `.icon` do Icon Composer não gera ícone para o visionOS. O `scripts/tv-icons.swift` agora também desenha o `TablyVisionIcon.solidimagestack`, em três camadas de 1024 × 1024: o fundo, os três primeiros grupos juntos e o toldo na frente, com a arte em 85% por causa do recorte circular.

## 24/10/2026: criar conta pelo site do TabNews

- **O TabNews pôs `POST /api/v1/users` atrás do desafio gerenciado do Cloudflare.** A rota responde 403 com a página "Just a moment..." em vez de JSON, e o site mostra a caixa "verifique se você é humano" no cadastro. Entrar (`POST /sessions`) e recuperar a senha (`/recovery`) continuam respondendo JSON. O pedido do app nunca passaria, e criar conta falhava.
- **Criar conta virou um guia que abre `https://www.tabnews.com.br/cadastro` dentro do app.** O Safari em folha (`onOpenURL(prefersInApp: true)`, do SDK 26+) resolve o desafio como um navegador; no Mac abre o navegador padrão. O guia explica os três passos (cadastro no site, link de ativação do e-mail, entrar aqui com o mesmo e-mail e senha), mantém o aviso dos termos de uso, com o link numa linha própria de 44 pt (a revisão de acessibilidade pediu, porque link dentro da frase só aparece no rotor e o teclado do Mac nem sempre chega nele), e tem Entrar como segundo botão. Continua sendo possível criar a conta sem sair do app, como dizem as notas para a revisão da Apple.
- **Sem cadastro na Apple TV:** a TV não tem navegador; o deep link de criar conta leva a Ajustes e a tela de entrar não oferece Criar conta.
- **Saiu o caminho nativo:** `TabNewsRoutes.createUser`, `NewUserBody`, `AccountRepository.signUp`, as fixtures `user-created` e os testes delas. A ativação continua: quem entra com uma conta ainda não ativada cai no passo de colar o link, e o `EmailLink` reconhece `/cadastro/ativar/`.
- **O `GuideStep` ganhou um init `verbatim`** para os passos com texto vindo do model (`String(appLocalized:)`).

## Fonte arredondada até a adequação ao workspace (29/10/2026)

- **Contexto:** a auditoria nova do byescaleira-workspace (`display-font`) pede a Bricolage Grotesque nos destaques e proíbe a SF arredondada. O Tably inteiro usa `.fontDesign(.rounded)` desde a fase 1, e a nuvem do Em alta usa `design: .rounded` no tamanho proporcional.
- **Decisão:** exceção temporária em `.apple-sdd.json › allow › display-font` para `TablyKit/Sources/`. O usuário pediu para adequar o projeto ao workspace novo só depois que terminar o workspace; trocar a fonte numa tela só deixaria o app com dois tipos.
- **Saída:** na adequação ao workspace, a fonte do app troca de uma vez e esta exceção sai.
