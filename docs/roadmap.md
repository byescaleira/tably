# Roadmap

O plano do Tably em fases numeradas, a partir do [brief.md](brief.md). Cada fase termina com build das cinco plataformas sem warnings, lint e testes verdes, e um commit próprio (`Phase N.M: ...`). O contrato da API está em [research/tabnews-api.md](research/tabnews-api.md), as decisões em [decisions.md](decisions.md) e as pendências em [backlog.md](backlog.md).

## Onde o app está

- **Já faz:** a base do template apple-sdd: estrutura por feature, design system, Ajustes (Aparência, Idioma, Guias, Sobre), guias com Lottie, flags, deep links, dez idiomas, atualização obrigatória, catálogo da loja preparado, lint, scripts e CI.
- **Ainda não tem:** Apple TV como plataforma, rede, qualquer tela do TabNews. O `Item` do template continua como exemplo até a fase 3.
- **Restrição:** não há servidor do TabNews para teste. O contrato vem do código oficial (commit `11aa57b`), e os testes de rede usam respostas gravadas a partir dele.

## Fases

| Fase | Entrega | Por quê |
| --- | --- | --- |
| 0 | Base do template — feita em 20/10/2026 | Ponto de partida igual ao Cashly |
| 1 | **Apple TV como quinta plataforma:** tvOS 27 no `TablyKit` e no projeto, `scripts/build.sh` com tvOS, `#if os(tvOS)` onde a API não existe (inspector, widgets, ícones alternativos, editor), e o template compilando e abrindo no simulador de Apple TV | Mexer em todas as plataformas antes de existir código do produto custa menos |
| 2 | **Cliente da API (`TablyAPI`), sem UI:** transporte por `URLSession`, as 34 rotas como endpoints tipados, envelope de erro → `TablyError`, paginação pelos headers `Link`/`X-Pagination-*`, cookie `session_id` e `Content-Type: application/json` nas escritas, respostas tolerantes (atributos opcionais), fixtures gravadas do contrato. Etapas: 2.1 transporte, erros e paginação; 2.2 conteúdos, árvore e TabCoins; 2.3 sessão, usuários, ativação e recuperação; 2.4 status, analytics, RSS, patrocinados e moderação | Isolar a rede num motor testável, como `<App>Analytics` no Cashly |
| 3 | **Domínio e dados:** entidades `Content`, `User`, `Session`, `Vote`; protocolos de repositório; implementação no `TablyData` com a API e um cache em SwiftData para leitura offline; sessão guardada no Keychain; o `Item` sai | Features falam só com repositórios, nunca com a API |
| 4 | **Ler** (`FeatureFeed`, `FeatureContent`): feed Relevantes e Recentes com paginação, leitura do post com markdown, árvore de comentários, perfil público com publicações | É o uso de todo dia, e nada dele depende de conta |
| 5 | **Conta** (`FeatureAccount`): entrar, cadastro, ativação, recuperar senha, sair, sessão expirada | A participação depende dela |
| 6 | **Participar:** qualificar com TabCoins, comentar, publicar, editar e excluir conteúdo, editar perfil, saldo de TabCoins e TabCash | Tudo o que a conta faz no site, sempre grátis |
| 7 | **Segurança da comunidade:** denunciar, bloquear e ocultar usuários e conteúdos no aparelho; pedido de exclusão de conta por e-mail; aviso de cliente não oficial | Exigência da revisão (diretriz 1.2) para conteúdo de terceiros |
| 8 | **Guias e primeira abertura:** onboarding, estados vazios e de erro com Lottie, dicas (TipKit) | Explica TabCoins e TabCash para quem chega |
| 9 | **Layout por plataforma:** iPad e Mac em colunas, Apple TV com foco e leitura de longe (ler e qualificar; publicar fica no iPhone, iPad e Mac), visionOS | As cinco plataformas da 1.0 |
| 10 | **Tably Pro:** `FeatureStore`, paywall, salvos e leitura offline sincronizados pelo iCloud, temas e ícones, filtros e alertas de respostas | Freemium decidido no brief |
| 11 | **Integrações:** widgets, App Intents com Siri e Apple Intelligence, Atalhos, Spotlight, notificações de respostas por atualização em segundo plano | O que o site não consegue fazer |
| 12 | **Inteligência no aparelho:** Foundation Models para resumir o post e a discussão, atrás da flag `intelligence` até virar função de produto | Pro, sem mandar o texto para fora do aparelho |
| 13 | **Lançamento:** site e suporte, textos da loja nos 10 idiomas, privacidade, capturas, TestFlight | `app-store-release.md` |

Fases grandes viram etapas `N.1`, `N.2`, e o plano de cada uma é commitado antes da execução, na spec da área (`docs/feed.md`, `docs/account.md` e assim por diante).

## O que fica com você

- Registrar o app e o nome "Tably: Reader for TabNews" no App Store Connect, os produtos do Tably Pro e os preços (fase 10).
- App ID `com.byescaleira.tably`, container `iCloud.tably` e App Group no portal da Apple (antes do primeiro build assinado).
- Verificar as telas no iPhone físico e na Apple TV quando eu pedir, porque daqui não consigo tocar no aparelho.
