# Brief do Tably

Uma página com o problema, o público, a promessa, o nome na loja e as alternativas. As decisões que vierem daqui ficam em [decisions.md](decisions.md); o contrato da API do TabNews está em [research/tabnews-api.md](research/tabnews-api.md).

## Problema

"Quero ler e participar do TabNews sem abrir o navegador." No celular, o TabNews é um site: sem notificação de resposta, sem leitura offline, sem widget, e votar ou comentar exige login no navegador a cada vez.

## Público

Quem já lê o TabNews (devs e pessoas de tecnologia que falam português) e quer acompanhar, qualificar com TabCoins, comentar e publicar com a fluidez de um app nativo, em qualquer aparelho Apple. Fica de fora quem quer um agregador de várias fontes (Hacker News, Reddit, RSS genérico) e quem quer moderar o site: o painel de moderação continua na web.

## Posicionamento

"O TabNews com a fluidez de um app nativo, em todos os seus aparelhos Apple."
- Tudo o que a conta faz no site funciona no app: ler, qualificar, comentar, publicar, editar e excluir conteúdo, e editar o perfil. Nada disso fica atrás do Pro.
- Cliente não oficial e transparente: fala só com a API pública do TabNews, diz isso no app e na loja, e não manda nada do que a pessoa faz para outro servidor.
- Nativo em iPhone, iPad, Mac, Apple TV e Apple Vision Pro.

## Nome na loja

Aprovado pelo usuário em 20/10/2026. Continua sujeito ao registro no App Store Connect, porque o nome precisa estar livre; como "TabNews" é marca de terceiros, a alternativa sem a marca é "Tably: Tech News Community" (26), caso a revisão recuse:

| Idioma | Nome (≤ 30) | Subtítulo (≤ 30) |
| --- | --- | --- |
| en-US | Tably: Reader for TabNews (25) | Read, vote and post on TabNews (30) |
| pt-BR | Tably: Leitor do TabNews (24) | Leia e comente no TabNews (25) |

## Concorrentes

| Alternativa | O que faz bem | Onde o Tably ganha |
| --- | --- | --- |
| Site tabnews.com.br no Safari | Completo, oficial, sempre atualizado | Login guardado no Keychain, leitura offline, widgets, Atalhos, Mac, Apple TV e Vision Pro nativos |
| Leitor de RSS (feed `/api/v1/contents/rss`) | Simples, junto das outras fontes | Comentários em árvore, TabCoins, publicação e perfil |
| TabNews Reader (App Store) | App nativo de leitura | Participação completa (votar, comentar, publicar) e todas as plataformas Apple |
| Axolote (cliente da comunidade) | Nativo, já passou pela revisão da Apple | Mac, Apple TV e Vision Pro, além do padrão de design e acessibilidade do byescaleira-sdd |

## Negócio e plataformas

Freemium com Tably Pro, por decisão do usuário (20/10/2026). O grátis inclui tudo o que o site faz. O Pro fica com o que só o app oferece:

- temas e ícones;
- leitura offline e conteúdos salvos, sincronizados pelo iCloud;
- filtros e alertas de respostas;
- inteligência no aparelho com Foundation Models (resumo de posts e de discussões, por exemplo), sem mandar o texto para nenhum servidor.

Widgets, App Intents, Siri e Atalhos ficam inteiros no grátis (decisão do usuário em 20/10/2026), como manda a regra do byescaleira-sdd.

Os preços e planos ficam para a fase da loja. A 1.0 sai em iPhone, iPad, Mac, Apple TV e Apple Vision Pro, também por decisão do usuário.

## Exigências da App Store para conteúdo de terceiros

O TabNews é conteúdo gerado por usuários, então a revisão (diretriz 1.2) exige denunciar conteúdo, bloquear usuários e ter um caminho para excluir a conta. A API não tem rota para excluir conta (a confirmar em `tabnews-api.md`), então o app oferece bloqueio e ocultação locais e um pedido de exclusão por e-mail ao TabNews, como fez o Axolote.
