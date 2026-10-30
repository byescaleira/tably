# Site do Tably

O site público em `https://tably.byescaleira.com`: a página que vende o app, a documentação, as páginas legais e o suporte. Segue `launch-site-and-support.md` do byescaleira-sdd, com o site do Cashly como referência. Fonte em `site/`, sem build: HTML, CSS e JS escritos à mão.

## Páginas

| URL | Arquivo | Conteúdo |
| --- | --- | --- |
| `/` | `index.html` | Landing que vende o app (abaixo) |
| `/docs` e `/docs/<slug>` | `docs/index.html` e `docs/<slug>.html` | Documentação em estilo GitBook, 19 páginas |
| `/privacy` | `privacy.html` | "Data Not Collected" e todas as saídas de rede do app |
| `/terms` | `terms.html` | EULA padrão da Apple mais as notas do Tably (cliente não oficial, conteúdo do TabNews, assinatura) |
| `/support` | `support.html` | `support@byescaleira.com` e as dúvidas mais comuns |

O Tably não tem companheiro na Web: as páginas `/app` e `/link`, os `web-*.js`, `web.css`, `web-crypto*` e o `vendor/qrcode` do template saíram.

## Landing (`index.html`)

Na ordem da referência:

1. Navegação fixa com Features, Devices, Tips, Pricing, Docs e "Get Tably".
2. Herói: "TabNews, native on every Apple screen.", a linha de apoio (não oficial e transparente), App Store e "See how it works", a nota de preço e os chips das 5 plataformas, todas na 1.0. O iPhone em CSS mostra o Feed real (título com o menu TabNews/Sources, linhas com autor, título, fonte, ▲ tabcoins e comentários, a barra de abas Home, Feed, Library, Settings e a Busca separada).
3. Faixa de números: 0 servidores nossos, grátis para ler, qualificar, comentar e publicar, 5 plataformas, 10 idiomas.
4. "Every screen" (`#devices`): Mac com o Feed e o post na coluna larga, iPad com a Biblioteca (Lidos, com progresso) e um post traduzido, e a Apple TV lendo em duas páginas ("Pages 1–2 of 6").
5. Explorador em abas (`#features`, `role="tab"`, setas, Home e End): Feed e leitura, Participar com TabCoins, Biblioteca e Início, Fontes (RSS), Em alta e Traduzir, cada um com a animação Lottie do app e um pedaço de tela real.
6. Comparação com o site no Safari, um leitor de RSS e os outros apps do TabNews (a tabela de concorrentes do `brief.md`, só com o que já existe; widgets e Atalhos ficam de fora até a fase 12).
7. Dicas tiradas dos guias do app, filtráveis (Reading, Joining in, Your feed).
8. Grátis × Pro (`#pricing`): os dois cartões, com R$ 14,90 por mês ou R$ 99,90 por ano e 7 dias grátis, e a tabela com as mesmas linhas do paywall (`PaywallComparison`). O Ouvir fica fora da tabela enquanto a flag `voices` estiver desligada; nas docs aparece como "Coming soon".
9. Perguntas frequentes (não oficial, conta, privacidade, cancelar, Apple TV, offline, idiomas).
10. Chamada final e rodapé com "© 2026 Rafael Escaleira", Docs, Support, Privacy, Terms e o seletor de idioma. Sem vídeo, sem crédito de música, sem avaliações.

O conteúdo dos posts nos mockups fica em português, como no TabNews; só os textos da interface são traduzidos.

## Documentação (`docs/`)

- **Layout:** barra superior com a marca, "Docs", a busca e "Get Tably"; barra lateral com as seções; o artigo; "On this page" à direita a partir de 1200 px; anterior e próximo no fim. Abaixo de 960 px a barra lateral vira gaveta (botão de menu, Esc fecha, foco volta ao botão).
- **Busca:** filtra a barra lateral no navegador pelo título da página e pelos títulos das seções (guardados escondidos em cada item, já traduzidos), sem acento nem maiúscula. `/` foca a busca, Enter abre o primeiro resultado, ↓ vai para a lista.
- **Seções e páginas:** Get started (Getting started), Reading (feed, posts), Joining in (account, tabcoins, publishing), Your Tably (library, sources, trending, translation, safety), Tably Pro (pro, offline, filters, appearance), Devices (apple-tv, mac-ipad), Help (privacy, troubleshooting).
- **Estático:** cada página é um HTML completo. Ao mudar a barra lateral, mude as 19 páginas juntas (o texto de cada item é a mesma chave em todas). `docs.css` e `docs.js` só servem às docs.

## Marca e design

- **Cor do Tably: azul-céu.** `--sky` é `#2477B8` no claro e `#5AB0EA` no escuro, e `--tint` aponta para ele. Botões, links, aba selecionada, destaques do herói, a coluna "Tably" e as camadas `tint` das Lottie usam `--tint`. O laranja (`--orange`) é só uma cor da paleta retrô, compartilhada com os outros apps do portfólio.
- **Pro em mostarda** (`--pro: var(--mustard)`), como no app.
- **Contraste AA:** texto branco sobre o botão azul claro (4,8:1); no escuro, o botão `#5AB0EA` leva texto quase preto (`--on-tint`). Texto em cor de destaque usa `--tint-text` ou mistura a cor da paleta com `--label` (72%), para passar de 4,5:1 nos dois modos.
- **Tokens** em `style.css` (`:root` e `prefers-color-scheme: dark`), Bricolage Grotesque na ênfase (`--font-emphasis`, `site/fonts/`, a mesma do template do byescaleira-workspace) e fonte do sistema no corpo (`--font-body`), foco visível, `prefers-reduced-motion` respeitado e layout que funciona a partir de 360 px.
- **Aparelhos em CSS** com `container-type` e `cqw`; nada de imagem de tela.
- **Lottie** do app (`site/animations`, cópia de `scripts/animations` mais a `pro.json` da `feature/pro`), recoloridas pelo nome da camada (`tint`, `ink`, `paper`, `mustard`, `olive`, `denim`…) e paradas no último quadro com "Reduzir movimento". O `lottie_light` 5.12.2 fica em `site/vendor/lottie_light-5.12.2.min.js` e é servido pelo próprio site (sha512 `Pe5arL9TnWlLgXT1VY0d50tfo6J9bh0qM7irYJuACQcGz7mbIahBXZmNeav+46mTQBtPY170Vi89KDa4kd4QVg==`). O site não faz nenhuma requisição a terceiros.
- **`llms.txt`:** o resumo do Tably e das páginas para assistentes de IA, só com fatos da loja, da privacidade e da documentação.
- **Ícones** em `site/assets` (`icon.png`, `icon-dark.png`, `favicon.png`), trocados por esquema de cor.

## Idiomas

- Os 10 do app: `en`, `pt-BR`, `es`, `de`, `fr`, `it`, `ja`, `ko`, `zh-Hans`, `ru`, um JSON por idioma em `site/i18n/` com as mesmas chaves (`home.*`, `mock.*`, `common.*`, `privacy.*`, `terms.*`, `support.*`, `docs.*`).
- `?locale=` vence, depois o navegador, depois inglês (`i18n.js`). O HTML continua em inglês e funciona sem JS. `i18n.js` também traduz `placeholder`.
- `python3 scripts/site-i18n.py extract` gera o `en.json` a partir de todas as páginas, inclusive `docs/*.html`; `python3 scripts/site-i18n.py check` confere os outros nove: chaves, `{placeholders}` e as tags inteiras com atributos, recusando `script`, `img`, `style`, `on*=` e `javascript:` nas traduções.
- `<html lang>`, números e datas ficam em inglês até a tradução chegar; se o JSON falhar, a página continua inteira em `en-US` (depois de 800 ms ela aparece em inglês e troca quando a tradução chega).
- Termos fixos: TabNews, TabCoins, TabCash, Tably Pro. Os nomes de abas e botões seguem o `Localizable.xcstrings` de cada idioma. As páginas legais traduzidas mostram que a versão em inglês prevalece.

## Link da App Store

App "Tably: Tech News Reader", Apple ID `6826722117`: `https://apps.apple.com/app/id6826722117`, sem parâmetros. A constante `appStore` no topo de `site/i18n.js` é aplicada a todo `a[data-app-store]`; os `href` no HTML repetem o mesmo endereço para quem abre sem JS. Toda página tem `<meta name="apple-itunes-app" content="app-id=6826722117">` (o banner do Safari no iPhone e no iPad).

Preços (`data-price`) saem do `Intl.NumberFormat` do idioma com a moeda BRL, como `R$ 14,90` em pt-BR e `R$14.90` em inglês.

No `Info.plist`, `TablyWebsiteURL` = `https://tably.byescaleira.com`, `TablyHelpURL` = `…/docs`, `TablyPrivacyURL` = `…/privacy`, `TablyTermsURL` = `…/terms`, `TablyAppStoreID` = `6826722117` e `TablySupportEmail` = `support@byescaleira.com` (decisão do usuário; hoje estão vazios).

## Onde roda

- Arquivos estáticos em `/opt/tably-site/public` na VPS, servidos pelo Caddy do host.
- Publicação por `rsync` a partir da `development` (nunca de uma `feature/*`), sem testes, `.DS_Store` nem o `site/README.md`:

```sh
rsync -a --delete --exclude '*.test.mjs' --exclude '.DS_Store' --exclude '_upload' --exclude 'README.md' site/ root@<vps>:/opt/tably-site/public/
for u in / /docs /docs/feed /privacy /terms /support; do curl -s -o /dev/null -w "$u %{http_code}\n" https://tably.byescaleira.com$u; done
```

- Sem `.well-known/apple-app-site-association`: o app não tem domínios associados. Se um dia tiver links universais, o arquivo volta junto com o `applinks:` no app.

## Bloco do Caddy

Confira o bloco na VPS antes de editar (`vps-operations.md`). Sem `/bridge/*`, porque o Tably não tem ponte. O site estático fica no próprio `handle`, para os cabeçalhos dele (CSP e companhia) não atingirem o `/admin`. O `handle /admin*` só serve quando o container `tably-admin` estiver no ar (`admin/README.md`: flags remotas e versões no CloudKit público); a tela "Ponte" do admin é herança do template. Mais adiante, o admin pode ir para um subdomínio próprio (por exemplo `admin.tably.byescaleira.com`), separando a origem dele da do site.

```
tably.byescaleira.com {
	encode zstd gzip
	header {
		Strict-Transport-Security "max-age=31536000; includeSubDomains"
		X-Content-Type-Options "nosniff"
		-Server
	}
	handle /admin* {
		reverse_proxy 127.0.0.1:3120
	}
	handle {
		root * /opt/tably-site/public
		try_files {path} {path}.html {path}/index.html
		file_server {
			hide .DS_Store README.md *.test.mjs
		}
		header {
			Content-Security-Policy "default-src 'none'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self'; font-src 'self'; connect-src 'self'; worker-src blob:; base-uri 'none'; form-action 'none'; frame-ancestors 'none'; object-src 'none'"
			Referrer-Policy "strict-origin-when-cross-origin"
			Permissions-Policy "camera=(), microphone=(), geolocation=(), payment=(), usb=()"
			Cross-Origin-Opener-Policy "same-origin"
			X-Frame-Options "DENY"
			?Cache-Control "public, max-age=300"
		}
	}
	log {
		output file /var/log/tably-site-access.log {
			roll_size 50mb
			roll_keep 5
			roll_keep_for 720h
		}
		format json
	}
}
```

- `{path}/index.html` faz `/docs` responder direto com `docs/index.html`, sem o redirecionamento para `/docs/` do `file_server`.
- Os logs ficam no máximo 30 dias (`roll_keep_for 720h`), como diz a política de privacidade.
- O `scripts/site-server.mjs` local manda os mesmos cabeçalhos (CSP inclusive), esconde os mesmos arquivos e segue a mesma regra de URL, então uma violação de CSP aparece no console já no teste local.
