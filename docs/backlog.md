# Backlog

O que falta, por prioridade. Itens concluídos saem daqui; o motivo das decisões fica em [decisions.md](decisions.md).

## Antes de distribuir

- **[P2] Leitor em páginas lado a lado na Apple TV.** O usuário escolheu em 21/10/2026: na TV o post vira duas páginas como um livro aberto, com o controle virando a página (esquerda/direita), para usar a largura sem quebrar a ordem de leitura. Precisa medir e paginar os blocos (um bloco maior que a página, como código longo ou imagem, precisa de regra própria). Fase 10; até lá, coluna única de 1100 pt.
- **[P2] Ajustes na Apple TV.** A lista dos Ajustes quebra palavras ("Ap-pear-ance") nas colunas de 320 pt com as fontes da TV; entra na fase 10 (layout por plataforma). No leitor, os blocos de texto recebem o foco do controle remoto sem destaque visível (só a página rola) e o título grande da navegação fica por cima do texto ao rolar; o cartão `<details>`, a rolagem até o fim e a abertura pelo botão central foram verificados em 21/10/2026 (`MarkdownRemoteTests`).

- **[P1] Textos do Sobre.** "Private by design" e "No servers of its own and no account to create" vieram do template e são falsos para um cliente do TabNews (há conta e servidor de terceiros). Reescrever junto da fase 8, com o aviso de cliente não oficial.
- **[P2] Entitlements no tvOS.** Conferir no primeiro build assinado para Apple TV se `CloudDocuments` (iCloud Drive) e o `aps-environment` são aceitos; se não, separar o arquivo de entitlements por SDK.

- **[P1] Substituir o exemplo `Item`.** Sai na fase 5 do [roadmap.md](roadmap.md), quando o feed substituir a tela Início que o usa.
- **[P2] Ícones alternativos do Tably Pro.** Hoje a banca de jornal varia só por cor (`scripts/app-icon.py <saída> <clara> <escura>`); variar o conteúdo da prateleira pede um parâmetro novo no gerador. Na fase de temas e ícones, falta escolher as coleções, acrescentar os `case` em `AppIcon` (hoje só `standard`) e ligar a troca pelo `AppIconSwitching`; o `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS = YES` já está no projeto.
- **[P1] Links do Sobre.** Preencher `TablyAppStoreID`, `TablySupportEmail`, `TablyHelpURL`, `TablyPrivacyURL`, `TablyTermsURL` e `TablyWebsiteURL` no `Info.plist`.
- **[P2] Container e App Group.** Criar `iCloud.tably` e conferir `group.com.byescaleira` no portal da Apple antes do primeiro build assinado.
