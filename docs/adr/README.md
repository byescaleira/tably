# Decisões de arquitetura (ADRs)

Cada decisão que molda o Tably além de uma única mudança ganha um registro curto aqui: o contexto, o que foi decidido, as consequências e as alternativas. As decisões de antes dos ADRs estão em [decisions.md](../decisions.md), como histórico.

## Quando escrever

- Arquitetura, targets e dependências entre eles; dependência externa nova.
- Dados: schema, migração, CloudKit, backup, o que sai do aparelho.
- Plataforma, versão mínima, integração com o sistema, monetização.
- Exceção do lint ou da auditoria (`.byescaleira-sdd.json › allow`).
- Qualquer regra que contrarie a [constituição](../constitution.md) ou a skill `byescaleira-sdd` (a constituição muda no mesmo commit).

## Como escrever

1. Copie [0000-template.md](0000-template.md) para `NNNN-<titulo-em-kebab-case>.md`, com o próximo número livre de quatro dígitos e o título em inglês.
2. Preencha em pt-BR, curto: uma decisão por ADR.
3. Estado: **Proposto** enquanto espera o usuário; **Aceito** com o ok; **Substituído por NNNN** quando outro ADR o troca.
4. Acrescente a linha no índice abaixo, no mesmo commit.

## Índice

| ADR | Título | Estado |
| --- | --- | --- |
| [0001](0001-record-architecture-decisions.md) | Registrar decisões em ADRs | Aceito |
| [0002](0002-own-markdown-reader.md) | Leitor de markdown próprio, sem dependência | Aceito |
| [0003](0003-tabnews-api-contract.md) | Contrato da API do TabNews pelo código oficial | Aceito |
| [0004](0004-five-platforms-tv-reads-only.md) | Cinco plataformas, com a Apple TV só lendo | Aceito |
| [0005](0005-freemium-tably-pro.md) | Freemium com o Tably Pro | Aceito |
| [0006](0006-listen-on-device-voices.md) | Ouvir com voz gerada no aparelho | Aceito |
| [0007](0007-translation-framework.md) | Tradução pelo framework Translation da Apple | Aceito |
| [0008](0008-sign-up-on-tabnews-site.md) | Criar conta pelo site do TabNews | Aceito |
| [0009](0009-sky-blue-identity.md) | Azul céu como cor do Tably | Aceito |
| [0010](0010-audit-exceptions.md) | Exceções da auditoria | Substituído por 0014 |
| [0011](0011-byescaleira-kit.md) | Design, componentes e idioma vêm do byescaleira-kit | Aceito |
| [0012](0012-bricolage-emphasis-font.md) | Bricolage Grotesque na ênfase, SF Pro no corpo | Aceito |
| [0013](0013-os-26-minimum.md) | Sistema mínimo 26 com o que é do 27 atrás de `#available` | Aceito |
| [0014](0014-audit-exceptions-after-the-kit.md) | Exceções da auditoria depois do kit | Aceito |
