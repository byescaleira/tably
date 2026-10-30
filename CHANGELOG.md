# Changelog

Todas as mudanças relevantes do Tably. O formato segue o [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/) e o projeto usa [versão semântica](https://semver.org/lang/pt-BR/): o `MARKETING_VERSION` do app (igual em todos os alvos) é a versão deste arquivo, e cada versão enviada à loja ganha a tag `vX.Y.Z`.

## [Unreleased]

### Added

- Fonte Bricolage Grotesque nos títulos grandes, títulos de seção, botões principais, títulos do markdown e na nuvem do Em alta; SF Pro no resto ([TBL-018](spdd/README.md)).
- `scripts/verify.sh` (`--quick` e `--full`) e `scripts/kit-access.sh`.
- Processo SPDD do byescaleira-workspace: `AGENTS.md`, constituição, ADRs, `spdd/` com um canvas `[Codify]` por capacidade e `.byescaleira-sdd.json` ([TBL-001](spdd/README.md)).

### Changed

- Design, componentes, guias, idioma e animação vêm do byescaleira-kit; as cópias do template saíram ([ADR 0011](docs/adr/0011-byescaleira-kit.md)).
- Sistema mínimo 26 em iOS, macOS, tvOS e visionOS, com o que é do 27 atrás de `#available` ([ADR 0013](docs/adr/0013-os-26-minimum.md)); versão `1.0.0`.

### Removed

- Fonte arredondada em todo o app ([ADR 0012](docs/adr/0012-bricolage-emphasis-font.md)).
