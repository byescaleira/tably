# Segurança da comunidade (fase 8) (histórico)

Congelada em 29/10/2026; a verdade atual está em [`spdd/prompt/TBL-009-202610291908-[Codify]-safety-hide-block-terms.md`](../spdd/prompt/TBL-009-202610291908-[Codify]-safety-hide-block-terms.md).

A fase 8 do [roadmap.md](roadmap.md) dá à pessoa controle sobre o que vê do TabNews: ocultar um post, bloquear uma pessoa e aceitar os termos antes de participar. Também corrige o Sobre, que ainda tem textos do template e falta o aviso de cliente não oficial. As decisões estão em [decisions.md](decisions.md).

## Princípios

- **Tudo no aparelho e grátis.** Ocultar e bloquear não mudam nada no TabNews: só o que o Tably mostra. Com o Pro, sincronizam pelo iCloud junto da Biblioteca.
- **Sem denúncia** (decisão do usuário em 23/10/2026): a API do TabNews não tem rota de denúncia para quem não modera, e o Tably não cria um canal próprio. O risco na revisão da Apple (diretriz 1.2 pede denúncia) fica registrado; se a revisão cobrar, a resposta é acrescentar o canal depois.
- **Desfazer é sempre possível:** os Ajustes listam os posts ocultos e as pessoas bloqueadas, com "Show Again" e "Unblock".
- **Apple TV só consome:** lá não há ocultar nem bloquear, mas os bloqueios e ocultos sincronizados no Pro valem também na TV.

## Ocultar um post

- **Onde:** no menu de toque longo de qualquer linha de post (`PublicationLink`) e no menu "More" do post, que passa a existir também para posts de outras pessoas.
- **Efeito:** o post some do Feed, do Início, da Biblioteca e do perfil da pessoa. Aberto por link, ele aparece com um aviso "You hid this post" e o botão "Show Again".
- **Sem confirmação:** ocultar é imediato e se desfaz nos Ajustes ou no próprio aviso.

## Bloquear uma pessoa

- **Onde:** no menu da linha de post ("Block @pessoa"), no menu do post, no menu de cada comentário e na barra do perfil da pessoa.
- **Confirmação:** um guia (`GuideSheet`) diz o que acontece, com "Block" e "Cancel".
- **Efeito:**
  - os posts dela somem de todas as listas;
  - os comentários dela viram uma linha recolhida "Comment from a blocked person", sem texto, e as respostas de outras pessoas continuam na árvore;
  - o perfil dela mostra um aviso com "Unblock" no lugar das publicações;
  - o Ouvir pula os comentários dela.
- Bloquear a própria conta não existe.

## Termos antes de participar

- **Quando:** na primeira vez que a pessoa qualifica, comenta, responde ou publica, um guia aparece antes da ação.
- **Conteúdo:** título "Before You Join In"; o texto diz que o TabNews não tolera conteúdo abusivo e que, ao participar, a pessoa segue os termos de uso do TabNews; um link para os termos; botões "Agree" e "Cancel".
- **Gravado:** o aceite fica nos ajustes do aparelho e não aparece de novo. Cancelar desfaz a ação pendente.

## Sobre

- **Aviso de cliente não oficial:** "Tably is an independent app. It isn't made by or affiliated with TabNews.", no herói do Sobre e no rodapé da aba Ajustes.
- **Textos corrigidos:** saem "Private by design" e "No servers of its own and no account to create", que vieram do template. Entram valores verdadeiros: leitura sem conta, dados no aparelho e no iCloud da pessoa, vozes geradas no aparelho.
- **Créditos:** Pocket TTS, da Kyutai (pesos CC-BY-4.0), e FluidAudio (Apache-2.0).
- **Links:** os endereços do `Info.plist` (suporte, ajuda, privacidade, termos, site) continuam com você; sem eles, as linhas não aparecem.

## Construção

1. **Domínio e dados:** `HiddenRecord` e `BlockRecord` no `LibraryStore`, com entidades novas no banco da Biblioteca (sincronizadas no Pro) e a versão em memória para testes. O `LibraryState` guarda as chaves ocultas e os nomes bloqueados para filtrar sem consultar o banco.
2. **Filtros:** `FeedModel`, `PersonModel`, `HomeModel` e `LibraryModel` recebem o `LibraryState` e filtram; o `ContentModel` marca comentários de pessoas bloqueadas e o roteiro do Ouvir os pula.
3. **Interface:** menus e o guia de bloqueio; a seção "Content" nos Ajustes com "Hidden Posts" e "Blocked People".
4. **Termos:** `ParticipationTerms` no `FeatureCore`, consultado pelo voto, pela resposta e pela publicação.
5. **Textos:** chaves em inglês com as 9 traduções.

## Etapas

| Etapa | Entrega |
| --- | --- |
| 8.1 | Ocultar posts e bloquear pessoas: dados sincronizados no Pro, filtros em todas as listas e nos comentários, menus, guia de bloqueio e as listas nos Ajustes |
| 8.2 | Termos antes de participar: guia na primeira qualificação, comentário, resposta ou publicação |
| 8.3 | Sobre: aviso de cliente não oficial, textos verdadeiros e créditos da Kyutai e do FluidAudio |

## O que fica com você

- Os endereços de suporte, ajuda, privacidade, termos e site no `Info.plist`.
- Decidir, se a revisão da Apple pedir, como acrescentar a denúncia.
