# ADR-0004: Dinheiro, quantidade e alíquotas como inteiros; arredondamento e rateio

- **Situação:** Aceita pelo arquiteto, pendente de teste (modo de arredondamento a confirmar na homologação)
- **Data:** 17/12/2026 · **Revisada na v0.2:** 17/12/2026 (revisão R14)

## Contexto

O SQLite não tem tipo decimal exato. O legado usa decimais com 2 casas para valores e 3 para quantidade **[FATO]**. Erros de centavo em totais e no rateio de desconto geram rejeição fiscal e diferença no fechamento. A revisão mostrou um defeito real na regra de rateio da v0.1 (sobra inteira no item de maior valor podia passar do valor do item).

## Decisão

- Dinheiro: `long` em centavos (`Money`). Quantidade: `long` em milésimos (`Quantity`). Preço unitário: centavos.
- Nos dois bancos, colunas inteiras (`bigint`) com sufixo `_cents` / `_milli`. **Alíquotas com 4 casas decimais de percentual** (`_pct4`, 1% = 10.000), em vez dos pontos-base da v0.1.
- Valor do item = arredondar(qtd × preço ÷ 1000), metade afastando do zero. **A confirmar na homologação da SEFAZ.**
- **Rateio do desconto por maiores restos:** cada item recebe o piso da sua cota; os centavos restantes vão aos maiores restos; desempate estável por maior resto, maior valor e menor número de linha. Invariantes: `0 ≤ cota ≤ valor do item` e soma exata.
- Intermediários em `decimal` do C#; operações com `long` em contexto `checked`; limites de valor documentados.
- **Etiqueta com preço embutido:** o total da etiqueta é a verdade; quantidade derivada com 3 casas; `vProd` = total; tolerância de `|q × vUnCom − vProd|` vem da matriz normativa (HML-4); leitura original guardada.
- A escala de cada campo do XML vem do XSD fixado na matriz normativa [ADR-0021].
- Um único ponto do código define o arredondamento (`Kernel`), coberto por testes de propriedade e por teste de mutação.
- Durabilidade: SQLite do caixa em WAL com `synchronous=FULL`.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| `decimal` do C# guardado como texto no SQLite | Conversões e comparações frágeis; ordenação errada |
| `double` | Erro de ponto flutuante |
| `numeric` no PostgreSQL e inteiro no SQLite | Dois formatos para a mesma mensagem |
| Sobra de centavos inteira no item de maior valor (v0.1) | Pode ultrapassar o valor do item quando há muitos itens pequenos |
| Alíquota em pontos-base | Só 2 casas de percentual; o XML admite mais |

## Consequências

Formatação para tela em um só lugar (`Ui.Shared`). Quantidade com mais de 3 casas exige novo ADR (o `qCom` admite 4, a balança dá 3). Aceite: AC-R14.
