import Foundation
import TablyMarkdown

#if DEBUG
    enum MarkdownSample {
        static let document = MarkdownParser.parse(text)

        static let text = #"""
            # Como aprendi Swift em 30 dias

            Este post mostra **tudo** que o leitor do Tably desenha, com *ênfase*, ***os dois***, ~~tachado~~, `código em linha` e <kbd>⌘</kbd> + <kbd>C</kbd>.
            Cada quebra de linha vale como quebra, como no TabNews :rocket:

            ## Links e notas

            Veja o [TabNews](https://www.tabnews.com.br "Site"), o endereço solto https://developer.apple.com e uma nota de rodapé[^1].
            H<sub>2</sub>O, x<sup>2</sup> e um <mark>trecho marcado</mark>.

            ### Lista com tarefas

            - [x] Instalar o Xcode
            - [ ] Ler a documentação
            - Estudar:
              1. Tipos
              2. Concorrência

            > Dica: leia até o fim.
            >> Citação dentro de citação.

            #### Código

            ```swift
            struct Publication: Identifiable {
                let id: String
                var title: String?
            }
            ```

            ```javascript
            const posts = await fetch("https://www.tabnews.com.br/api/v1/contents")
            console.log(posts.length, 42)
            ```

            ```python
            def soma(n: int) -> int:
                # Fórmula de Gauss
                return int(n * (n + 1) / 2)
            ```

            <details>
            <summary>Clique para ver a <b>resposta</b></summary>

            A soma de 1 a 100 é **5050**.

            - Funciona para qualquer `n`
            </details>

            <div align="center">
            <img src="https://developer.apple.com/swift/images/swift-og.png" alt="Logo do Swift centralizado">
            </div>

            #### Fórmula e diagrama

            Em linha: $E = mc^2$, mas R$ 3 e R$ 5 continuam preço.

            $$
            \sum_{i=1}^{n} i = \frac{n(n+1)}{2}
            $$

            ```mermaid
            graph TD; Leitor-->Tela
            ```

            ##### Tabela

            | Linguagem | Ano | Nota |
            | :-- | :-: | --: |
            | Swift | 2014 | 10 |
            | Go | 2009 | 9 |
            | Uma linguagem com nome bem comprido | 2026 | 8 |

            ---

            ###### Imagem

            ![Logo do Swift](https://developer.apple.com/swift/images/swift-og.png)

            [^1]: As notas aparecem no fim do post, numeradas.
            """#
    }
#endif
