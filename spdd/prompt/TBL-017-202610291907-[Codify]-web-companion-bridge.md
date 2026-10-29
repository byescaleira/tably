# Ponte do Tably na Web (como está hoje)

## Requirements

O guia `docs/web.md` descreve o Tably na Web: uma versão somente leitura do app num computador, pareada com o iPhone por QR code, em que o iPhone monta um resumo, cifra para aquele navegador e o entrega por uma ponte mínima na VPS que guarda um pacote que ela não consegue abrir. O valor para quem usa seria ver os dados do app no computador sem enviar nada em claro para servidor nenhum.

**Hoje só existe a ponte.** O código registrado neste canvas é o serviço `bridge/` (Node 22, sem dependências, com 17 testes), o cliente dela no painel `admin/` (as telas Visão geral e Ponte) e o vetor de teste `docs/web-test-vector-v2.json`. **O app não tem cliente da ponte** (não há alvo `TablyWeb`, nem tela, nem flag `web`; a chave `TablyWebBridgeURL` do `Info.plist` está vazia), e **o site não tem** as páginas `/app` e `/link`, nem os scripts e estilos do painel web. `docs/site.md` diz que o Tably não tem companheiro na Web e que o bloco do Caddy não tem `/bridge/*`; a tela "Ponte" do admin é herança do template. O que a VPS tem no ar não foi verificado por este canvas.

O pareamento da Apple TV com o iPhone (`SessionTransfer`, `NetworkSessionTransfer`, serviço `tably-session`) é outra coisa: conexão local cifrada do sistema, sem servidor nosso; está no canvas TBL-005.

Definição de pronto (da ponte e do que o admin faz com ela; nada aqui é exercido pelo app):

- **Given** a ponte no ar **When** alguém pergunta `GET /bridge/health` **Then** a resposta é 200 com `{"ok":true}`, e pausada é 200 com `{"ok":true,"paused":true}` (`bridge/server.test.mjs › health`, `pause answers 503…`).
- **Given** uma sessão de 22 caracteres (`A-Z`, `a-z`, `0-9`, `_`, `-`) e um dono com token de 32 a 128 caracteres no cabeçalho `Authorization: Bearer` **When** o app faz `PUT /bridge/v1/snapshots/<sessão>` com `{"v":2,"appKey","nonce","ciphertext"}` válidos **Then** a resposta é 201 com `expiresAt` e `ETag`; `GET` devolve 200 com o pacote, `updatedAt` e `expiresAt`; um segundo `GET` com `If-None-Match` igual ao `ETag` devolve 304 (`create, read with etag and not modified`).
- **Given** uma sessão já guardada **When** o mesmo dono grava de novo **Then** a resposta é 200 e o `expiresAt` não muda; outro dono recebe 403; sem `Authorization` a escrita recebe 401 (`update needs the same owner and keeps expiry`, `write without owner is rejected`).
- **Given** um pacote com `v` diferente de 2, sem campos, ou com `appKey` de 4 caracteres **When** o app grava **Then** a resposta é 400; um identificador que não tem 22 caracteres válidos recebe 404 (`invalid package and id`).
- **Given** um pacote guardado há mais de 24 horas **When** o navegador lê **Then** a resposta é 404 (`expires after 24 hours`).
- **Given** o dono **When** envia `DELETE` **Then** a resposta é 204 e a leitura seguinte é 404; outro dono recebe 403 (`delete by owner`).
- **Given** o navegador esperando o QR, que lê uma sessão que ainda não existe **When** faz 30 leituras **Then** todas devolvem 404 sem limite; e **When** passa de 120 leituras por minuto pelo mesmo IP **Then** a 121ª devolve 429 (`waiting for the scan stays under the read limit and floods are limited`).
- **Given** a origem `https://tably.byescaleira.com` **When** o navegador lê **Then** a resposta traz `Access-Control-Allow-Origin` com essa origem; outra origem, como `https://evil.example`, não recebe cabeçalho CORS (`cors only for the site origin`).
- **Given** um corpo acima do limite de 1 MiB **When** o app grava **Then** a resposta é 413 (ou 400) e nada é guardado (`body over the limit is rejected`).
- **Given** a ponte pausada pelo painel **When** chega `GET`, `PUT` ou `DELETE` **Then** a resposta é 503 com `{"error":"paused"}` e `Retry-After: 60`, e ao retomar a leitura volta a 200 (`pause answers 503 on reads and writes while health stays up`).
- **Given** os limites mudados ao vivo para `readPerMinute` 2, `writePerMinute` 1, `maxSnapshots` 1 e `ttlHours` 1 **When** chegam pedidos **Then** a segunda escrita recebe 429, uma sessão nova com o limite cheio recebe 503 com `{"error":"full"}`, um pacote maior que o limite recebe 413, a terceira leitura recebe 429 e, uma hora depois, a sessão guardada devolve 404 (`config changes apply live`).
- **Given** valores fora da faixa **When** a configuração é validada **Then** `ttlHours` 25, `readPerMinute` 1,5, `maxBody` 10 e `enabled` "no" dão `invalid_value`, e um campo desconhecido dá `unknown_field` (`invalid config is rejected`).
- **Given** a porta de controle **When** o pedido chega sem `Authorization: Bearer` do administrador, ou com token errado **Then** a resposta é 401; com o token, `GET /internal/config` devolve `{"enabled":true,"maxSnapshots":5000,"readPerMinute":120,"writePerMinute":60,"maxBody":1048576,"ttlHours":24}`; `PUT /internal/config` com `{"enabled":false,"readPerMinute":30}` pausa a ponte pública e `{"ttlHours":48}` devolve 400 com `{"error":"invalid_value","field":"ttlHours"}` (`internal endpoints need the admin token`, `internal config update pauses the public api`).
- **Given** pedidos feitos em dois minutos **When** `GET /internal/stats` roda **Then** devolve 60 minutos de contadores `reads`, `writes`, `deletes`, `notFound`, `rateLimited` e `unavailable`, mais os totais, `snapshots.count` e `snapshots.bytes`, memória e a configuração; 61 minutos depois os totais voltam a zero (`stats count requests per minute`).
- **Given** um arquivo de configuração com `enabled: false` e `readPerMinute: 7` **When** o serviço sobe **Then** imprime "(paused)", responde 503 na rota pública, e uma mudança pela porta de controle é gravada de volta no arquivo (`config is saved to the file and loaded on start`).
- **Given** o painel **When** a pessoa pausa a ponte e grava `maxSnapshots` 2000, `readPerMinute` 90, `writePerMinute` 30, `maxBody` 512 (KiB) e `ttlHours` 12 **Then** a ponte recebe `maxBody` 524288 e os outros valores, a visão geral mostra "Pausada", um `ttlHours` 48 volta `error=invalid_value&field=ttlHours`, e o registro de auditoria mostra "Ponte: enabled false → true" e "ttlHours 24 → 12"; um token errado aparece como `unauthorized` e uma ponte fora do ar como `unreachable` (`admin/test/app.test.mjs › bridge screens proxy…`, `a wrong bridge token…`).

## Entities

```mermaid
classDiagram
  class Snapshot {
    String id 22 caracteres
    Buffer ownerHash SHA-256
    Package payload
    String etag
    Int createdAt
    Int updatedAt
    Int expiresAt
    Int size
  }
  class Package {
    Int v = 2
    String appKey base64 88
    String nonce base64 16
    String ciphertext base64
  }
  class BridgeConfig {
    Bool enabled
    Int maxSnapshots 5000
    Int readPerMinute 120
    Int writePerMinute 60
    Int maxBody 1048576
    Number ttlHours 24
  }
  class RateBucket {
    String kind read|write
    String ip
    Int count
    Int start
  }
  class MinuteCounters {
    reads
    writes
    deletes
    notFound
    rateLimited
    unavailable
  }
  class BridgeClient {
    stats()
    config()
    update(changes)
  }
  class AdminBridgeScreens {
    Visao geral
    Ponte
  }
  Snapshot --> Package
  BridgeConfig ..> Snapshot : limites
  RateBucket ..> BridgeConfig : readPerMinute, writePerMinute
  MinuteCounters ..> BridgeConfig : stats
  BridgeClient ..> BridgeConfig : GET e PUT na porta de controle
  AdminBridgeScreens --> BridgeClient
```

- **`Snapshot`:** o que a ponte guarda por sessão, só em memória: o hash SHA-256 do token do dono, o pacote limpo (somente `v`, `appKey`, `nonce`, `ciphertext`), o `ETag` (32 hexadecimais do SHA-256 do pacote), os instantes e o tamanho. O token em si nunca é guardado.
- **`Package`:** o pacote cifrado v2 do guia `docs/web.md`: chave pública efêmera do app em base64 (88 caracteres), nonce de 12 bytes em base64 (16 caracteres) e o texto cifrado. A ponte valida só o formato.
- **`BridgeConfig`:** configuração viva, validada por faixa e persistida em `/data/config.json`.
- **`RateBucket` e `MinuteCounters`:** limitação por IP e contadores por minuto na última hora, em memória.
- **`BridgeClient`:** o cliente do admin (`createBridge`), com tempo limite de 5 s; erros viram `not_configured`, `unreachable` ou o código devolvido.

## Approach

1. **Estratégia da solução:** a ponte é um serviço mínimo e sem estado durável, desenhado para só guardar o que não consegue ler. O app (que não existe) cifraria o resumo para a chave pública do navegador, e a ponte guardaria o pacote até 24 horas, entregaria ao navegador que sabe a sessão e deixaria apagar ao dono. Dois listeners separados: a porta pública (`127.0.0.1:3110`, publicada pelo Caddy em `/bridge/`) e a de controle (`3111`, só na rede Docker `tably-control`, com token de administrador). O admin controla a ponte pela porta de controle; nunca pela pública.
2. **Decisões:**
   - **Tudo em memória, dono por hash, 24 h, limites por IP** (decisão do template; reiniciar apaga as sessões e o app reenviaria).
   - **CORS só para o site, só `GET` e `OPTIONS`**; escrever é do app, que não é navegador.
   - **Pausa que responde 503 com `Retry-After: 60`** como primeira alavanca de carga (a flag `web`, citada nos guias, não existe no app; ver Known divergences).
   - **Sem dependências** (`node:http`, `node:crypto`, `node:fs`) e imagem `node:22.11.0-alpine`, usuário `node`, `read_only`, `cap_drop: ALL`, `no-new-privileges`, `mem_limit` 768 MB com `--max-old-space-size=640`.
   - **Esta área não tem decisão em `docs/decisions.md` nem ADR.** Não há registro do usuário pedindo o Tably na Web; a única menção é a de `docs/site.md` ("O Tably não tem companheiro na Web").
3. **Tratamento de erros:** a ponte responde sempre em JSON `{"error": "<código>"}` com `Cache-Control: no-store`: `not_found` (404), `unauthorized` (401), `forbidden` (403), `rate_limited` (429), `too_large` (413), `invalid_json` e `invalid_package` (400), `method_not_allowed` (405), `paused` e `full` (503). O corpo é lido com limite; o excesso é descartado. Erros de configuração vêm como `invalid_config`, `unknown_field` ou `invalid_value` com o campo. No admin, a ponte fora do ar mostra "A ponte não respondeu (…)".
4. **Riscos:**
   - A ponte e o admin estão no ar ou no repositório sem produto que os use → ver Known divergences.
   - O IP vem de `X-Forwarded-For`: a ponte usa o primeiro valor e o admin o último; atrás do Caddy a limitação por IP depende de qual deles reflete o cliente.
   - Reiniciar o container apaga todas as sessões.
5. **Known divergences** (do playbook `byescaleira-sdd`, `backend` e dos guias; nada foi corrigido):
   - **Recurso fantasma.** `bridge/`, a tela "Ponte" e os contadores da visão geral do admin, `docs/web.md`, `docs/web-test-vector-v2.json` e `scripts/web-vector.mjs` descrevem e sustentam um Tably na Web que o app e o site não têm. `docs/site.md` diz o contrário ("o Tably não tem ponte"), e a `docs/admin.md` e o `admin/README.md` ainda tratam a ponte como parte do produto. Pede decisão do usuário: construir (com ADR, rótulo de privacidade e cliente no app) ou remover.
   - **Guia `docs/web.md` com texto do template.** Cita `site/app.html`, `site/web*.js`, `site/web-crypto.test.mjs`, `site/link.html`, a `apple-app-site-association`, o alvo `TablyWeb`, o teste Swift do vetor e o preview que serve "site e ponte no mesmo processo"; nenhum desses arquivos existe, e `scripts/site-server.mjs` não serve a ponte. Pede ação.
   - **Alavanca de carga inexistente.** O guia e o README do admin mandam baixar o rollout da flag `web`; não há `FeatureFlag.web` nem entrada `web` no catálogo do admin (ver TBL-015). Pede ação.
   - **Nenhum cliente testa o contrato.** O vetor de teste só é lido pelos testes da ponte (como fonte de um pacote válido); nada no app ou no site cifra, decifra ou gera o QR. Só registro.
   - **Lacunas sem teste na ponte.** `OPTIONS` (204), `405`, o corte por `Content-Length` antes de ler o corpo, `X-Forwarded-For` e a escolha do IP, `loadConfig` ignorando um arquivo inválido ou campos desconhecidos, e o limite do corpo da porta de controle (16 KiB). Pede ação, se a ponte ficar.
   - **`clientIP` diferente entre ponte e admin.** Ver Riscos. Pede conferência.
   - **Sem log estruturado.** A ponte escreve linhas de texto livre (`<data ISO> create|update <6 primeiros caracteres da sessão> <tamanho>B`) e mensagens de configuração; sem nível nem formato fixo. Só registro.
   - **Imagem por tag, não por digest.** `FROM node:22.11.0-alpine`. Só registro.

## Structure

- **`bridge/`:** `server.mjs` (322 linhas: configuração, validação, limitação, contadores, rotas públicas, porta de controle, inicialização), `server.test.mjs` (17 testes, `node --test`), `Dockerfile`, `compose.yaml` (serviço `bridge`, imagem `tably-bridge`, volume `data`, rede `tably-control` com o alias `tably-bridge`, healthcheck a cada 30 s no `/bridge/health`), `README.md`.
- **`admin/` (parte da ponte):** `src/bridge.mjs` (`createBridge`, `BridgeError`, `parseBridgeForm`), as telas `overviewPage` e `bridgePage` em `src/views.mjs`, as rotas `/admin/overview` e `/admin/bridge` em `src/app.mjs`, e o teste `test/app.test.mjs`. A configuração do restante do admin está no canvas TBL-015.
- **Vetor e gerador:** `docs/web-test-vector-v2.json` (chaves fixas só de teste, o pacote, o resumo e o texto em claro) e `scripts/web-vector.mjs`.
- **No app:** `Tably/Tably/Info.plist` com `TablyWebBridgeURL` vazia; nenhum arquivo em `TablyKit/Sources`. O mais parecido é o pareamento da Apple TV (`SessionTransfer`, `NetworkSessionTransfer`, `SessionTransferMessage`), que não usa a ponte (TBL-005).
- **No site:** nada. Em `site/` ficam só a landing, a documentação, privacidade, termos e suporte (a landing não tem canvas).
- **Guias vivos:** `docs/web.md` e `docs/admin.md`.

## Operations

Das folhas para cima:

1. **Configuração (`DEFAULTS`, `RULES`, `validateConfig`, `configure`, `resetConfig`, `loadConfig`):** padrões `enabled` verdadeiro, `maxSnapshots` 5000, `readPerMinute` 120, `writePerMinute` 60, `maxBody` 1 MiB e `ttlHours` 24, com as faixas 0 a 100.000 sessões, 1 a 100.000 pedidos por minuto, 1 KiB a 4 MiB e (0, 24] horas; gravação atômica em `CONFIG_FILE` quando definido. Verificação: `invalid config is rejected`, `config is saved to the file…`.
2. **Limitação e contadores (`allow`, `count`, `sweep`, `stats`):** balde por IP e tipo (`read` ou `write`) de 60 s; seis contadores em 60 posições de minuto; limpeza de sessões vencidas e baldes velhos a cada segundo no máximo. Depende de: 1. Verificação: `waiting for the scan…`, `stats count requests per minute`.
3. **Validação do pacote e do dono (`validPackage`, `owner`, `isID`):** `v` igual a 2, `appKey` base64 de 88 caracteres, `nonce` base64 de 16 e `ciphertext` base64 de 24 até `maxBody`; dono por `Bearer` de 32 a 128 caracteres, comparado por `timingSafeEqual` sobre o SHA-256. Verificação: `invalid package and id`, `update needs the same owner…`.
4. **Rota pública (`handle`):** `/bridge/health`, `OPTIONS`, `GET`, `PUT` e `DELETE` em `/bridge/v1/snapshots/<id>`; pausa antes de qualquer trabalho; CORS só para `ALLOWED_ORIGIN`; `ETag` e 304; criação com 201 e atualização com 200; `expiresAt` do primeiro envio vale até o fim. Depende de: 1 a 3. Verificação: `bridge/server.test.mjs` (12 dos 17 testes são de rota pública).
5. **Porta de controle (`handleInternal`, `authorized`):** `GET /internal/stats`, `GET` e `PUT /internal/config`, com token comparado por SHA-256; corpo de até 16 KiB; registra no log o que mudou. Depende de: 1 e 2. Verificação: `internal endpoints need the admin token`, `internal config update pauses the public api`.
6. **Inicialização:** abre a porta pública (`HOST`, `PORT`, padrão `127.0.0.1:3110`) e, só se `BRIDGE_ADMIN_TOKEN` tem 32 ou mais caracteres, a de controle (`INTERNAL_HOST`, `INTERNAL_PORT`, padrão `127.0.0.1:3111`; no container, `0.0.0.0`); sem o token, avisa "control server off". Depende de: 4 e 5. Verificação: `config is saved to the file and loaded on start`.
7. **Container (`Dockerfile`, `compose.yaml`):** copia só `server.mjs`, cria `/data` para o usuário `node` e executa com `--max-old-space-size=640`. Verificação: roteiro do `bridge/README.md`.
8. **Cliente no admin (`createBridge`, `parseBridgeForm`):** `GET /internal/stats`, `GET` e `PUT /internal/config` com o token; `maxBody` do formulário vem em KiB e vira bytes; `enabledField` marca que o interruptor veio no envio. Depende de: 5. Verificação: `admin/test/app.test.mjs` (os dois testes de ponte).
9. **Telas e auditoria no admin:** visão geral (estado, sessões, leituras e escritas por minuto, 429 e 503, memória, tempo no ar e o gráfico da última hora), página Ponte (pausa e limites com confirmação) e uma linha de auditoria `bridge_config` com cada mudança. Depende de: 8. Verificação: `admin/test/app.test.mjs`.

## Norms

- **Regra 9 (aprovação humana):** subir, atualizar ou mudar a ponte e o Caddy na VPS é decisão do usuário, pedida a cada vez; o Claude não faz deploy.
- **Regra 4 (código):** zero comentários e nenhuma dependência nova; testes com `node --test`.
- **Skill `backend`:** Node 22 e `node:http`, configuração que falha fechada (porta de controle só com token de 32 ou mais caracteres), resposta JSON de erro com código, `Cache-Control: no-store`, logs sem segredo, container `read_only` sem capacidades, porta de controle fora do host, limites por IP e pausa.
- **Segredos:** `BRIDGE_ADMIN_TOKEN` só em `.env` com modo 600, igual nos dois serviços; nada de token, chave de teste ou conteúdo do vetor em canvas, log ou resposta.
- **Regra 6 (textos) no admin:** a interface do painel é em pt-BR; o painel não é produto para usuários do app e não entra nos 10 idiomas.
- **Versão do contrato:** `v` do pacote sobe se a cifra mudar, e o vetor é regenerado (`docs/web.md`).

## Safeguards

- **Funcional:**
  - Uma sessão nunca vive mais de `ttlHours` (máximo 24) desde a criação; atualizar não estende a validade.
  - Só o dono (mesmo hash do token) atualiza ou apaga; outro dono recebe 403 e nada muda.
  - Pausada, a ponte responde 503 em qualquer método de sessão, mas o `/bridge/health` continua 200.
  - Com `maxSnapshots` sessões guardadas, uma sessão nova recebe 503 `full`; atualizar uma existente continua valendo.
  - O pacote guardado é sempre o limpo, com 4 campos; nada além disso é copiado do pedido.
- **Desempenho:**
  - 120 leituras e 60 escritas por IP e por minuto (padrões); corpo de até 1 MiB (máximo configurável de 4 MiB); 5.000 sessões; contêiner com 768 MB e heap de 640 MB; pacote médio de 20 a 80 KB (estimativa do guia, não medida).
  - O cliente do admin desiste da ponte em 5 s; o restante do admin está em TBL-015.
- **Segurança e privacidade:**
  - A ponte nunca vê o conteúdo: guarda `ciphertext` com `appKey` e `nonce` e só o hash do dono; a cifra planejada (ECDH P-256, HKDF-SHA256 com `info` "tably-web:v2", AES-256-GCM com a sessão como dado associado) é do app e do navegador, não da ponte.
  - O log tem só a data, a operação, os 6 primeiros caracteres da sessão e o tamanho; nunca o token do dono, o pacote ou o IP.
  - A porta de controle nunca é publicada no host nem no Caddy; só responde com `Bearer` correto, comparado em tempo constante por SHA-256.
  - A porta pública só aceita CORS do site e só `GET`; toda resposta tem `Cache-Control: no-store`.
  - Enquanto não houver cliente, o rótulo da App Store continua "dados não coletados": nenhum dado do app chega a esta ponte. Se um cliente for construído, a privacidade do site e o rótulo mudam antes do envio.
- **Integração e compatibilidade:**
  - Rotas e códigos que um cliente futuro consumiria e que não mudam sem subir `v`: `GET`, `PUT` e `DELETE /bridge/v1/snapshots/<id>`, `GET /bridge/health`, os códigos de erro acima, o cabeçalho `ETag` e `If-None-Match`, e o corpo `{"v":2,"appKey","nonce","ciphertext"}`.
  - Porta de controle usada pelo admin: `GET /internal/stats`, `GET` e `PUT /internal/config`; campos de configuração `enabled`, `maxSnapshots`, `readPerMinute`, `writePerMinute`, `maxBody`, `ttlHours`. Renomear campo é **QUEBRA** do admin.
  - Rede Docker `tably-control` (nome fixo, criada pela ponte, externa no admin) e o alias `tably-bridge`.
  - Variáveis de ambiente: `PORT`, `HOST`, `INTERNAL_PORT`, `INTERNAL_HOST`, `BRIDGE_ADMIN_TOKEN`, `CONFIG_FILE`, `ALLOWED_ORIGIN`, `MAX_SNAPSHOTS`, `MAX_BODY`, `TTL_MS`.
  - O `Info.plist` mantém `TablyWebBridgeURL` (vazia); nenhum `associated-domains` e nenhuma chave de texto do app dependem desta área.
- **Fora do escopo:** corrigir as divergências acima; construir o cliente no app, a flag `web`, as páginas `/app` e `/link`, o QR e a cifra; publicar ou desligar a ponte na VPS; mexer no Caddy; incluir a ponte no rótulo de privacidade; escolher entre construir e remover o recurso.
