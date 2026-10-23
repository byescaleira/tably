# Tably

Cliente nativo do TabNews para iOS, iPadOS, macOS, tvOS e visionOS 27: feed, posts em markdown, comentários e perfis, com cache local para ler sem rede. Criado com o template do plugin `apple-sdd`.

- [Arquitetura](docs/architecture.md)
- [Design system](docs/design-system.md)
- [Decisões](docs/decisions.md)
- [Backlog](docs/backlog.md)
- [Roadmap](docs/roadmap.md)
- [Atualização obrigatória](docs/force-update.md)
- [Compras: StoreKit local e sandbox](docs/subscription-sandbox.md)
- [Validação antes de distribuir](docs/validation.md)
- [App Store: textos e mídia](docs/app-store/README.md)

## Começando

Abra `Tably.xcworkspace` no Xcode 27 e use o scheme `Production` para o app (compras locais pelo `Tably.storekit`), `Sandbox` para a sandbox da App Store, `TablyKitTests` para os testes do pacote, `TablyStoreTests` para o StoreKit e `TablyUITests` para a interface.

```sh
scripts/format.sh
scripts/lint.sh
scripts/build.sh Debug
scripts/strings.sh
scripts/test.sh
scripts/store-test.sh
scripts/ui-test.sh
scripts/audit.sh
```

O app lê o TabNews (`tabnews.com.br`) e guarda um cache local em SwiftData. O container `iCloud.tably` só serve o banco público das flags e das versões mínimas.
