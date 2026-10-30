# Changelog

Todas as mudanças relevantes do Tably. O formato segue o [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/) e o projeto usa [versão semântica](https://semver.org/lang/pt-BR/): o `MARKETING_VERSION` do app (igual em todos os alvos) é a versão deste arquivo, e cada versão enviada à loja ganha a tag `vX.Y.Z`.

## [Unreleased]

## [1.0.0] - 2026-10-30

### Added

- Ajustes dobrados marcam a linha da página aberta do outro lado; o texto que rola some antes do vinco; dobrar ou girar não recarrega a seção ([TBL-021](spdd/README.md)).
- `scripts/store-media.py` envia as capturas da loja ao App Store Connect pela API (`list`, `replace`, `repair`), com `scripts/asc.py` compartilhado com o `sandbox-tester.py`.
- iPhone Duo meio aberto: com a tela dobrada, toda aba põe a lista num lado da dobra e o que se abre no outro. Em pé, a lista fica à esquerda; deitado, o post fica em cima e a lista embaixo. As páginas dos Ajustes abrem do outro lado, o fundo das telas cobre o vinco, e nada atravessa a dobra ([TBL-021](spdd/README.md)).
- Developer completo (só em Debug): flags com padrão, ligado ou desligado e "Restore Defaults", registro de eventos, diagnóstico para copiar e compartilhar e "Delete Preferences", com as peças do byescaleira-kit ([TBL-019](spdd/README.md)).
- Fonte Bricolage Grotesque nos títulos grandes, títulos de seção, botões principais, títulos do markdown e na nuvem do Em alta; SF Pro no resto ([TBL-018](spdd/README.md)).
- `scripts/verify.sh` (`--quick` e `--full`) e `scripts/kit-access.sh`.
- Processo SPDD do byescaleira-workspace: `AGENTS.md`, constituição, ADRs, `spdd/` com um canvas `[Codify]` por capacidade e `.byescaleira-sdd.json` ([TBL-001](spdd/README.md)).

### Changed

- O cabeçalho e a arte da busca da loja mostram o iPhone Duo aberto, com a moldura oficial da Apple, o Feed e o post.
- O site usa a Bricolage Grotesque nos títulos, botões, preços e números e a fonte do sistema no corpo, como o template do byescaleira-workspace; a SF arredondada saiu. Ganhou o `llms.txt`, e a CSP libera `font-src 'self'` no servidor local e no bloco do Caddy.
- O byescaleira-kit entra pela versão `0.7.2` (`from: "0.7.2"`), não mais por commit.
- As legendas da mídia da loja usam a Bricolage Grotesque nos títulos e a SF Pro no subtítulo.
- Na Apple TV, a ordem do Feed e os escopos do Perfil e da Biblioteca aparecem como pílulas, no lugar do seletor segmentado; o modo econômico é lido na raiz; o tour descreve o Em alta; o admin controla as quatro flags do app.
- Design, componentes, guias, idioma e animação vêm do byescaleira-kit; as cópias do template saíram ([ADR 0011](docs/adr/0011-byescaleira-kit.md)).
- Sistema mínimo 26 em iOS, macOS, tvOS e visionOS, com o que é do 27 atrás de `#available` ([ADR 0013](docs/adr/0013-os-26-minimum.md)); versão `1.0.0`.

### Removed

- Fonte arredondada em todo o app ([ADR 0012](docs/adr/0012-bricolage-emphasis-font.md)).
