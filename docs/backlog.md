# Backlog

O que falta, por prioridade. Itens concluídos saem daqui; o motivo das decisões fica em [decisions.md](decisions.md).

## Antes de distribuir

- **[P2] Post ao lado do feed no iPad.** No iPad o post abre no painel lateral (cerca de 390 pt) e o feed fica com o resto da tela, o contrário do que a leitura pede; na fase 10 o post deve ficar com a coluna larga (ou o feed como barra lateral).
- **[P2] Post no Mac, no Vision Pro e na Apple TV.** Na etapa 5.2 o post foi visto no iPhone (em pé, deitado, claro, escuro e Dynamic Type grande) e no iPad; no Mac, no Vision Pro (onde a rota abre como folha, com Fechar e Compartilhar) e na Apple TV (fonte sem seta, em secundário) só compila, assim como o título da barra sempre visível nessas plataformas. Os comentários (5.3) e o perfil (5.4) também só foram vistos no iPhone; um link do TabNews dentro de um post abrindo no app foi coberto por teste de unidade (`TabNewsLinkTests`), mas não tocado no simulador, porque nenhum post à mão tinha esse link; na Apple TV o cabeçalho de cada comentário é um botão e recebe foco, mas o corpo não, então falta conferir a rolagem por comentários longos. Fase 10.
- **[P2] Feed no Mac, no Vision Pro e na Apple TV.** Na etapa 5.1 o feed foi visto no iPhone (em pé e deitado) e no iPad; no Mac e no Vision Pro só compila. No Mac e na Apple TV não existe puxar para atualizar, então uma lista já carregada só se renova ao voltar ao app depois de 10 minutos; falta um "Atualizar" (botão ou ⌘R) nessas plataformas. Fase 10.
- **[P2] Leitor em páginas lado a lado na Apple TV.** O usuário escolheu em 21/10/2026: na TV o post vira duas páginas como um livro aberto, com o controle virando a página (esquerda/direita), para usar a largura sem quebrar a ordem de leitura. Precisa medir e paginar os blocos (um bloco maior que a página, como código longo ou imagem, precisa de regra própria). Fase 10; até lá, coluna única de 1100 pt.
- **[P2] Ajustes na Apple TV.** A lista dos Ajustes quebra palavras ("Ap-pear-ance") nas colunas de 320 pt com as fontes da TV; entra na fase 10 (layout por plataforma). No leitor, os blocos de texto recebem o foco do controle remoto sem destaque visível (só a página rola) e o título grande da navegação fica por cima do texto ao rolar; o cartão `<details>`, a rolagem até o fim e a abertura pelo botão central foram verificados em 21/10/2026 (`MarkdownRemoteTests`).

- **[P1] Textos do Sobre.** "Private by design" e "No servers of its own and no account to create" vieram do template e são falsos para um cliente do TabNews (há conta e servidor de terceiros). Reescrever junto da fase 8, com o aviso de cliente não oficial.
- **[P2] Entitlements no tvOS.** Conferir no primeiro build assinado para Apple TV se `CloudDocuments` (iCloud Drive) e o `aps-environment` são aceitos; se não, separar o arquivo de entitlements por SDK.

- **[P1] Substituir o exemplo `Item`.** Sai na fase 5 do [roadmap.md](roadmap.md), quando o feed substituir a tela Início que o usa.
- **[P2] Ícone definitivo.** O ícone atual (pasta de vidro laranja com T serifado) foi escolhido "por enquanto" pelo usuário em 20/10/2026. Se mudar, editar `TablyIcon.icon` e rodar `scripts/icons.sh`, que refaz as prévias e o ícone da Apple TV.
- **[P1] Links do Sobre.** Preencher `TablyAppStoreID`, `TablySupportEmail`, `TablyHelpURL`, `TablyPrivacyURL`, `TablyTermsURL` e `TablyWebsiteURL` no `Info.plist`.
- **[P2] Container e App Group.** Criar `iCloud.tably` e conferir `group.com.byescaleira` no portal da Apple antes do primeiro build assinado.
