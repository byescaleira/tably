# Mídia da App Store do Tably

Capturas de marketing, cabeçalho da página do produto, arte da busca e capturas de revisão das compras. Os textos da página estão em [../metadata.json](../metadata.json) e o caminho até o envio, em [../README.md](../README.md). Textos das imagens em inglês, com a mesma mensagem do site e do `metadata.json`. Todas as telas são capturas reais do app, com os posts públicos do TabNews; nenhuma tela é redesenhada. Na 1.0, as do iPhone vêm do iPhone físico e as do iPad do iPhone Duo aberto do simulador (veja "Capturas da 1.0").

**Sem vídeos** (decisão de 19/10/2026): nada de App Preview, com ou sem música, a não ser que o usuário peça.

## Pastas

| Pasta | Conteúdo | No git |
| --- | --- | --- |
| `iphone/` | Capturas finais do iPhone 6,9" (1320×2868) | sim |
| `iphone-6.3/` | As mesmas, reduzidas para o slot "medium display" (1206×2622) | sim |
| `ipad/` | Capturas finais do iPad 13" (2064×2752) | sim |
| `header/` | Cabeçalho da página do produto | sim |
| `search/` | Arte dos resultados de busca | sim |
| `review/` | Capturas de revisão das compras no app, cruas | sim |
| `source/` | `launch.sh`, `compose.py`, `keyart.py`, `render.py` e `style.css` | sim |
| `source/raw/` | Capturas cruas (`iphone/`, `ipad/`, `duo/`), o ícone exportado (`keyart/icon.png`) e a moldura oficial do iPhone Duo (`bezel/`) | não (`.gitignore`) |

As pastas de saída são criadas pelos scripts; `source/raw/` é criada à mão na primeira captura. Acrescente `docs/app-store/media/source/raw/` ao `.gitignore` do app.

## Tamanhos

| Peça | Tamanho | Campo no App Store Connect | Observação |
| --- | --- | --- | --- |
| iPhone 6,9" | 1320×2868 | iPhone 6.9" Display | PNG RGB, até 10 capturas, legendas de benefício |
| iPhone 6,3" | 1206×2622 | iPhone 6.3" Display (medium display) | mesmas capturas, reduzidas pelo `compose.py` |
| iPad 13" | 2064×2752 | iPad 13" Display | PNG RGB |
| Cabeçalho | 5244×2950 e 3840×1646 | Header | conteúdo numa faixa central com margem larga para cortes |
| Busca | 3840×2560 | Search | componente principal destacado de telas reais |
| Captura de revisão | 1320×2868 | Review Screenshot de cada compra | crua, sem moldura nem texto |

Só entra na loja a plataforma que tem capturas reais dela: sem Mac com o macOS do app ou sem simulador de visionOS, a versão sai em iPhone e iPad, e Mac e Vision Pro ficam "em breve".

## Ordem de envio

1. **iPhone 6,9"** (`iphone/01-…png` em diante) e **iPhone 6,3"** (`iphone-6.3/`), na mesma ordem. A primeira captura vende o benefício principal do brief; as três primeiras aparecem na busca sem a arte.
2. **iPad 13"** (`ipad/`).
3. **Cabeçalho** (`header/header-5244x2950.png` e `header/header-3840x1646.png`).
4. **Busca** (`search/search-3840x2560.png`).
5. **Captura de revisão** de cada compra no app e de cada plano (`review/`), com o plano gratuito simulado para os produtos aparecerem à venda.

Envie em en-US; os outros idiomas usam as do inglês até existirem capturas localizadas.

- **Capturas pela API:**
  - `python3 scripts/store-media.py list` mostra os conjuntos da versão em preparação.
  - `replace [--dry-run] [tipos]` troca as capturas de iPhone 6,9" (`APP_IPHONE_67`), 6,3" (`APP_IPHONE_61`) e iPad 13" (`APP_IPAD_PRO_3GEN_129`) pela ordem dos arquivos.
  - `repair` reenvia as que ficarem presas em processamento e recoloca a ordem.
  - A chave fica em `~/.appstoreconnect/private_keys/`, com `ASC_KEY_ID`, `ASC_ISSUER_ID` e `ASC_KEY_PATH` no `~/.zshrc` (`scripts/asc.py`, a mesma do `sandbox-tester.py`).
  - O token é renovado a cada 10 minutos, e os erros 5xx e quedas de conexão são tentados de novo.
- **Cabeçalho e arte da busca:** não há rota na API. O navegador do app bloqueia envio de arquivos a partir do App Store Connect: use o Claude in Chrome (`file_upload`, até 10 MB por arquivo).

## Como refazer

1. Build de Debug para o simulador, num cache próprio: `TABLY_BUILD_ROOT=~/Library/Developer/TablyBuild-media scripts/build.sh Debug ios`.
2. `scripts/simulator.sh acquire <udid>` (iPhone 17 Pro Max para 1320×2868; iPad Pro 13" para 2064×2752).
3. `docs/app-store/media/source/launch.sh <udid> fresh` instala o app e abre com os dados reais do TabNews (o modo vitrine do template saiu na fase 5; um conjunto fixo para capturas fica para a fase 14), barra de status 9:41 com Wi-Fi e bateria cheia, aparência clara e inglês. Variáveis: `TABLY_APPEARANCE=dark`, `TABLY_LANGUAGE`/`TABLY_LOCALE` para capturas localizadas. Argumentos extras vão no fim (por exemplo, a simulação do plano gratuito para a captura de revisão).
4. Navegar pelos deep links (`xcrun simctl openurl <udid> tably://...`) e capturar com `xcrun simctl io <udid> screenshot docs/app-store/media/source/raw/iphone/<tela>.png` (ou `raw/ipad/`).
5. `python3 docs/app-store/media/source/compose.py [iphone] [ipad]` monta as capturas finais com o Chrome headless: layout e legendas em `IPHONE` e `IPAD` no `compose.py`, estilo em `style.css` (paleta retrô do design system, Bricolage Grotesque de `source/fonts/` nos títulos e SF Pro no subtítulo). Cada slide diz nome, cor de fundo (`var(--orange)` etc.), se o texto é escuro, título, subtítulo, captura e recortes opcionais em cartões. O `iphone` também grava `iphone-6.3/`.
6. Exportar o ícone para `source/raw/keyart/icon.png` com o `ictool` do Icon Composer (`--export-image --platform iOS --rendition Default --width 1024 --height 1024 --scale 1`) a partir de `Tably/Tably/TablyIcon.icon`.
7. `python3 docs/app-store/media/source/keyart.py` gera `header/header-3840x1646.png`, `header/header-5244x2950.png`, `search/search-3840x2560.png` e `search/search-1920x1280.png` (prévia). Desde 30/10/2026 o herói das duas é o **iPhone Duo** aberto em paisagem (pedido do usuário: "vamos usar o iphone duo como principal imagem"), com a moldura oficial da Apple e uma captura real por baixo:
   - **Moldura:** `Bezel-iPhone-Duo.dmg` do [Apple Design Resources](https://developer.apple.com/design/resources/#product-bezels) (453 MB; a licença permite mostrar a moldura em imagens da interface do app). O PNG `iPhone Duo - Night Sky - Inner Open Landscape.png` vai para `source/raw/bezel/`; a tela dele tem 2853×2007 a 120 px da borda, o tamanho exato da captura do Duo aberto.
   - **Captura:** `source/raw/duo/fold-feed-post.png`, o Duo no simulador com a lista do Feed de um lado e o post do outro, barra de status em 9:41 (`xcrun simctl status_bar … override`) e `xcrun simctl io <udid> screenshot`.
   - **Cabeçalho:** o Duo no centro, com o ícone ao lado e raios e confete de semente fixa, sem texto.
   - **Busca:** o mesmo Duo, com três trechos reais ampliados sobre o lugar deles na tela (`SHOWCASE`, em pontos da tela de 951 de largura).
8. `scripts/simulator.sh release <udid>` e `xcrun simctl status_bar <udid> clear`.

Requisitos: Google Chrome em `/Applications` e Python 3 com Pillow.

## Antes de enviar

- [ ] Legendas iguais à mensagem do site e do `metadata.json`, sem prometer o que o app não faz.
- [ ] Nenhum dado pessoal nas capturas; só o modo vitrine.
- [ ] Barra de status 9:41 (simulador) ou coberta pela cor do topo (aparelho); nenhuma dica do TipKit, notificação ou alerta do sistema na frente.
- [ ] Tamanhos conferidos (`sips -g pixelWidth -g pixelHeight <arquivo>`) e PNG sem transparência.
- [ ] Captura de revisão em cada compra e plano no App Store Connect.

## Fonte (29/10/2026)

Os títulos das legendas usam a Bricolage Grotesque (`source/fonts/BricolageGrotesque.ttf`, licença SIL OFL 1.1 em `source/fonts/OFL.txt`, a mesma do byescaleira-kit) e o subtítulo a SF Pro, como o app ([ADR 0012](../../adr/0012-bricolage-emphasis-font.md)). As capturas e o keyart foram refeitos em 30/10/2026 com essa fonte.

## Capturas da 1.0 (30/10/2026)

Esta máquina só tem o runtime do iOS 27.1 com o iPhone Duo, então:

- **iPhone 6,9":** capturas do iPhone 17 Pro Max físico (1320×2868), com `xcrun devicectl device capture screenshot --device <id> --destination source/raw/iphone/<tela>.png`. O app abre por `xcrun devicectl device process launch --terminate-existing --device <id> com.byescaleira.tably -- <argumentos>`, com `-tably.onboarding.done YES -tably.paywall.offers NO -AppleLanguages "(en)" -AppleLocale en_US -tably.settings.language en -tably.feed.kind tabNews -tably.developer.store.plan pro`, mais `-tably.settings.readingTheme sepia` e `-tably.developer.openURL tably://…` conforme a tela. Ative o Não Perturbe antes: nenhuma notificação pode aparecer.
- **Barra de status do aparelho:** não dá para fixar 9:41 num iPhone físico. O `compose.py` e o `keyart.py` cobrem a faixa do topo (6,2% da altura) com a cor da própria tela logo abaixo e desenham a ilha por cima.
- **iPad 13":** o Duo aberto do simulador, em paisagem (2853×2007), capturado pelo controle do simulador; a postura muda só no Device Hub, à mão. O `ipad_slide` ajusta a moldura à orientação da captura.
