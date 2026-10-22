# Roadmap

O plano do Tably em fases numeradas, a partir do [brief.md](brief.md). Cada fase termina com build das cinco plataformas sem warnings, lint e testes verdes, e um commit próprio (`Phase N.M: ...`). O contrato da API está em [research/tabnews-api.md](research/tabnews-api.md), as decisões em [decisions.md](decisions.md) e as pendências em [backlog.md](backlog.md).

## Onde o app está

- **Já faz:** iPhone, iPad, Mac, Apple TV e Vision Pro com o mesmo código, e a base do template apple-sdd: estrutura por feature, design system, Ajustes (Aparência, Idioma, Guias, Sobre), guias com Lottie, flags, deep links, dez idiomas, atualização obrigatória, catálogo da loja preparado, lint, scripts e CI.
- **Já lê o TabNews (fase 5, 21/10/2026):** feed Relevantes e Recentes, post com o leitor de markdown próprio, comentários em árvore, perfil público e links do TabNews abrindo no app, com cache para ler sem rede. O exemplo `Item` do template saiu.
- **Ainda não tem:** conta (entrar, publicar, qualificar) e o desenho próprio de iPad, Mac, Apple TV e Vision Pro.
- **Restrição:** não há servidor do TabNews para teste. O contrato vem do código oficial (commit `11aa57b`), e os testes de rede usam respostas gravadas a partir dele.

## Fases

| Fase | Entrega | Por quê |
| --- | --- | --- |
| 0 | Base do template — feita em 20/10/2026 | Ponto de partida igual ao Cashly |
| 1 | **Apple TV como quinta plataforma:** tvOS 27 no `TablyKit` e no projeto, `scripts/build.sh` com tvOS, `#if os(tvOS)` onde a API não existe (inspector, widgets, ícones alternativos, editor), e o template compilando e abrindo no simulador de Apple TV — feita em 20/10/2026 | Mexer em todas as plataformas antes de existir código do produto custa menos |
| 2 | **Cliente da API (`TablyAPI`), sem UI, spec em [api.md](api.md):** transporte por `URLSession`, as 34 rotas como endpoints tipados, envelope de erro → `TabNewsError`, paginação pelos headers `Link`/`X-Pagination-*`, cookie `session_id` e `Content-Type: application/json` nas escritas, respostas tolerantes (atributos opcionais), fixtures gravadas do contrato. Etapas: 2.1 transporte, erros e paginação; 2.2 conteúdos, árvore, TabCoins e RSS; 2.3 sessão, usuários, ativação e recuperação; 2.4 status, analytics, patrocinados e moderação — feita em 21/10/2026 | Isolar a rede num motor testável, como `<App>Analytics` no Cashly |
| 3 | **Domínio e dados, spec em [data.md](data.md):** entidades `Publication`, `CommentNode`, `Person`, `Account`; protocolos de repositório; implementação no `TablyData` com o `TablyAPI`, sessão no Keychain e cache local para ler sem internet. Etapas 3.1 domínio; 3.2 conversão, erros e repositórios de conteúdo e pessoas; 3.3 sessão e conta; 3.4 cache offline — feita em 21/10/2026 | Features falam só com repositórios, nunca com a API |
| 4 | **Leitor de markdown próprio (`TablyMarkdown`), spec em [markdown.md](markdown.md):** parser de GFM (títulos, ênfase, links, listas e tarefas, citações, blocos e trechos de código com destaque de sintaxe, tabelas, imagens, notas de rodapé, autolinks) num motor sem UI e testado, e a renderização nativa em SwiftUI no design system (texto selecionável, Dynamic Type, VoiceOver, rolagem horizontal em código e tabela, foco na Apple TV) | Decisão do usuário: nenhuma dependência externa, e o markdown nativo da Apple não desenha tabela nem bloco de código |
| 5 | **Ler** (`FeatureFeed`, `FeatureContent`), spec em [feed.md](feed.md): feed Relevantes e Recentes com paginação, leitura do post com o `TablyMarkdown`, árvore de comentários, perfil público com publicações; o feed substitui o Início e o `Item` do template sai. Etapas: 5.1 feed; 5.2 post; 5.3 comentários; 5.4 perfil e links; 5.5 saída do template — feita em 21/10/2026 | É o uso de todo dia, e nada dele depende de conta |
| 6 | **Conta** (`FeatureAccount`, spec em [account.md](account.md)): entrar, cadastro, ativação, recuperar senha, sair, sessão expirada. Etapas: 6.1 entrar e sair; 6.2 criar conta e ativar; 6.3 recuperar a senha; 6.4 perfil próprio e editar; 6.5 Apple TV pelo iPhone — feitas em 22/10/2026; 6.6 traduzir posts e comentários com o framework Translation da Apple, grátis, no iPhone, iPad e Mac (decisão do usuário), spec em [translation.md](translation.md), feita em 22/10/2026 | A participação depende dela. Na Apple TV, só leitura: participar e editar ficam fora da TV (diretriz do usuário) |
| 7 | **Participar** (spec em [participate.md](participate.md)): qualificar com TabCoins, comentar, publicar, editar e excluir conteúdo, saldo de TabCoins e TabCash (editar o perfil já entrou na 6.4). Etapas: 7.1 qualificar; 7.2 comentar e responder; 7.3 publicar com rascunhos; 7.4 editar, excluir e saldo | Tudo o que a conta faz no site, sempre grátis |
| 7b | **Ouvir (Pro):** o post e os comentários lidos em voz como um podcast, pulando os blocos de código e podendo ler a versão traduzida; toca em segundo plano, com controles na tela bloqueada, AirPlay e Apple TV. Vozes neurais num modelo leve no aparelho, baixadas sob demanda do CDN na VPS do usuário (catálogo remoto, tamanho, prévia, apagar), atrás da flag remota `voices`. As vozes são gravações próprias autorizadas por escrito e personagens cômicos originais, nunca imitações de pessoas reais; sem as vozes do sistema. Todas no Pro; até a loja da fase 11 existir, o recurso fica atrás da flag | Pedido do usuário (22/10/2026): ler como podcast, com vozes que valem a assinatura |
| 8 | **Segurança da comunidade:** denunciar, bloquear e ocultar usuários e conteúdos no aparelho; pedido de exclusão de conta por e-mail; aviso de cliente não oficial | Exigência da revisão (diretriz 1.2) para conteúdo de terceiros |
| 9 | **Guias e primeira abertura:** onboarding, estados vazios e de erro com Lottie, dicas (TipKit) | Explica TabCoins e TabCash para quem chega |
| 10 | **Layout por plataforma:** iPad e Mac em colunas, Apple TV com foco e leitura de longe, com o post em duas páginas lado a lado viradas pelo controle (só leitura: qualificar, comentar e publicar ficam no iPhone, iPad e Mac), visionOS | As cinco plataformas da 1.0 |
| 11 | **Tably Pro:** `FeatureStore`, paywall, salvos e leitura offline sincronizados pelo iCloud, temas e ícones, filtros e alertas de respostas | Freemium decidido no brief |
| 12 | **Integrações (grátis):** widgets, App Intents com Siri e Apple Intelligence, Atalhos, Spotlight, notificações de respostas por atualização em segundo plano | O que o site não consegue fazer |
| 13 | **Inteligência no aparelho:** Foundation Models para resumir o post e a discussão, atrás da flag `intelligence` até virar função de produto | Pro, sem mandar o texto para fora do aparelho |
| 14 | **Lançamento:** site e suporte, textos da loja nos 10 idiomas, privacidade, capturas, TestFlight | `app-store-release.md` |

Fases grandes viram etapas `N.1`, `N.2`, e o plano de cada uma é commitado antes da execução, na spec da área (`docs/feed.md`, `docs/account.md` e assim por diante).

## O que fica com você

- Registrar o app e o nome "Tably: Reader for TabNews" no App Store Connect, os produtos do Tably Pro e os preços (fase 11).
- App ID `com.byescaleira.tably`, container `iCloud.tably` e App Group no portal da Apple (antes do primeiro build assinado).
- Verificar as telas no iPhone físico e na Apple TV quando eu pedir, porque daqui não consigo tocar no aparelho.
