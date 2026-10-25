# Validação

Como verificar o Tably antes de uma versão, do automático ao que depende de aparelhos e dados reais. O caminho até a loja está em [app-store/README.md](app-store/README.md); as compras no sandbox, em [subscription-sandbox.md](subscription-sandbox.md); a atualização obrigatória, em [force-update.md](force-update.md).

## Automático

Rode antes de cada commit; o Xcode Cloud repete os mesmos passos.

```sh
scripts/format.sh
scripts/lint.sh
scripts/build.sh Debug
scripts/test.sh
scripts/audit.sh
```

- Zero warnings em iOS, macOS, tvOS, visionOS e nos testes do pacote.
- `scripts/test.sh` usa o simulador só pelo sim-monitor (`scripts/simulator.sh acquire`, `TABLY_TEST_DESTINATION="platform=iOS Simulator,id=<udid>"`, `release`).
- `scripts/ui-test.sh` confere o layout em telas grandes (iPad).
- `scripts/store-test.sh` roda o `TablyStoreTests` com o test plan `StoreKit` (ver [subscription-sandbox.md](subscription-sandbox.md#storekit-local)).
- `scripts/audit.sh` só roda quando o pacote tiver o target `TablyAudit` (migração, preview e volume).
- Testes que dependem do modelo de linguagem do sistema falham no simulador; rode-os no aparelho e não conte como regressão.

## Antes de distribuir

Roteiro manual a cada build candidata. Marque cada item na build que vai para a revisão e anote o número da build.

Build: `____` · Data: `__/__/____`

### Aparelhos

- [ ] iPhone físico com a build do TestFlight (Release, ambiente de produção do CloudKit).
- [ ] Segundo aparelho assinado com a mesma conta do iCloud (iPad ou outro iPhone).
- [ ] Mac com o app de macOS, se a versão for para o Mac.
- [ ] Apple TV ou simulador de tvOS, se a versão for para a Apple TV.
- [ ] Apple Vision Pro ou simulador de visionOS, se a versão for para o visionOS.
- [ ] Cada plataforma do envio tem capturas reais dela (ver [app-store/media/README.md](app-store/media/README.md)).

### CloudKit e leitura sem rede

- [ ] Schema do banco público (flags e versões) publicado em Production pelo usuário no CloudKit Console.
- [ ] Modo avião: o feed e os posts já abertos aparecem do cache, com o chip "Sem conexão".
- [ ] Sincronização entre aparelhos, backup e exportação voltam com os salvos da fase 11 (`backlog.md`).

### Interface por plataforma

- [ ] iPhone retrato e paisagem: abrir o feed, um post com comentários e um perfil, e girar com o post aberto.
- [ ] iPad: barra lateral, post ao lado do feed, Split View e Stage Manager; rotação com o post aberto.
- [ ] Mac: janela redimensionada, Ajustes em janela própria, atalhos de teclado e menus.
- [ ] Apple TV: foco pelo controle remoto em todas as telas, ícone em camadas com profundidade ao focar, Top Shelf, menus de contexto no lugar dos gestos de deslizar.
- [ ] visionOS: ornamentos, profundidade e alvos de toque.
- [ ] Tema claro e escuro, cada cor de destaque e os 10 idiomas (textos longos em alemão e russo, sem corte).
- [ ] Estados vazios com exemplo e guia; erros com mensagem e saída.

### Acessibilidade

- [ ] VoiceOver: cada controle tem rótulo, valor e dica; ordem de leitura faz sentido; gráficos e barras têm resumo.
- [ ] Dynamic Type até o maior tamanho de acessibilidade, sem texto cortado nem sobreposto.
- [ ] Reduzir movimento troca as animações Lottie pela pose parada.
- [ ] Contraste aumentado e Diferenciar sem cor: o estado não depende só da cor.

### Integrações no aparelho

- [ ] App Intents e App Shortcuts: frases da Siri em pt-BR e em inglês, e no app Atalhos.
- [ ] Widgets em cada tamanho, com dados reais, e tocando para abrir a tela certa.
- [ ] Controles da Central de Controle e do botão de Ação, se houver.
- [ ] Notificações com ação, deep links (`tably://...`) e links universais.
- [ ] Face ID, câmera e outras permissões: pedido, recusa e caminho para os Ajustes.

### Compras no sandbox

Roteiro completo em [subscription-sandbox.md](subscription-sandbox.md).

- [ ] Assinar com o teste grátis e ver o estado "Free Trial" com a data de término.
- [ ] Renovação acelerada vira assinatura paga sem ação da pessoa.
- [ ] Desligar a renovação mantém o Tably Pro até a data e depois volta o paywall.
- [ ] Restaurar compras num segundo aparelho com o app recém-instalado.
- [ ] Pedir para Comprar (Ask to Buy) fica pendente e libera quando aprovado.

### Atualização obrigatória

Detalhes em [force-update.md](force-update.md#como-testar).

- [ ] Política `AppRelease` com a mínima acima da build instalada bloqueia o app ao abrir.
- [ ] Modo avião e reabrir: continua bloqueado (vale o cache).
- [ ] **Update** abre a página do app na App Store (o **Export Data** volta com os salvos da fase 11).
- [ ] Baixar a mínima no admin e voltar ao primeiro plano depois de 1 minuto: o bloqueio sai.
- [ ] Só a recomendada acima: o aviso aparece uma única vez para aquela versão.
- [ ] Política final em Production deixa a build da revisão em `current`.

No simulador o app usa o banco local com CloudKit desligado; nos aparelhos, o container `iCloud.tably` precisa das capabilities e da assinatura.
