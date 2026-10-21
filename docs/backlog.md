# Backlog

O que falta, por prioridade. Itens concluídos saem daqui; o motivo das decisões fica em [decisions.md](decisions.md).

## Antes de distribuir

- **[P1] Textos do Sobre.** "Private by design" e "No servers of its own and no account to create" vieram do template e são falsos para um cliente do TabNews (há conta e servidor de terceiros). Reescrever junto da fase 8, com o aviso de cliente não oficial.
- **[P2] Entitlements no tvOS.** Conferir no primeiro build assinado para Apple TV se `CloudDocuments` (iCloud Drive) e o `aps-environment` são aceitos; se não, separar o arquivo de entitlements por SDK.

- **[P1] Substituir o exemplo `Item`.** Sai na fase 5 do [roadmap.md](roadmap.md), quando o feed substituir a tela Início que o usa.
- **[P2] Ícone definitivo.** O ícone atual (pasta de vidro laranja com T serifado) foi escolhido "por enquanto" pelo usuário em 20/10/2026. Se mudar, editar `TablyIcon.icon` e rodar `scripts/icons.sh`, que refaz as prévias e o ícone da Apple TV.
- **[P1] Links do Sobre.** Preencher `TablyAppStoreID`, `TablySupportEmail`, `TablyHelpURL`, `TablyPrivacyURL`, `TablyTermsURL` e `TablyWebsiteURL` no `Info.plist`.
- **[P2] Container e App Group.** Criar `iCloud.tably` e conferir `group.com.byescaleira` no portal da Apple antes do primeiro build assinado.
