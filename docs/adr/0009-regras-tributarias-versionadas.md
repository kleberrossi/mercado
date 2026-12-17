# ADR-0009: Regras tributárias versionadas e tributação congelada no item

- **Situação:** Aceita pelo arquiteto, pendente de teste (comportamento dos casos a/b a validar com o contador, C11 e C12)
- **Data:** 17/12/2026 · **Revisada na v0.2:** 17/12/2026 (revisões R13, R27 e réplica R3 §3.6)

## Contexto

A regra fiscal da NFC-e vem do NCM, e o campo antigo do cadastro discorda dela em 851 produtos **[FATO]**. A reforma tributária muda campos em 2027. O legado varia a regra por finalidade, tipo de nota, NCM, UF, tipo de pessoa e regime **[FATO, R3]**. A revisão mostrou que congelar a tributação no registro do item erra quando a regra vira entre o registro e a emissão, e que "vigência derivada" não pode manter uma regra cujo fim normativo já é conhecido.

## Decisão

- Conjuntos de regras com versão e situação (rascunho, aprovado, publicado, aposentado); **cada conjunto pertence a um regime do emitente** (`issuer_regime`). Publicado é imutável.
- **Sem `valid_to` editável:** o fim é derivado da próxima publicação do mesmo regime; publicação e aposentadoria ficam em tabela separada. Fim fixado pela norma entra no conteúdo imutável (`normative_valid_until`).
- Seleção da regra mais específica; sobreposição de mesma especificidade impede publicar.
- O motor é uma função pura: mesma versão + mesma entrada = mesmo resultado.
- **Preço congelado no registro do item; tributação determinada no registro (para bloquear cedo) e redeterminada na finalização**, com o instante da emissão, depois do rateio. Prevalece a da emissão.
- **(a)** Não saber se há versão mais nova não bloqueia a venda; **(b)** regra, referência ou leiaute sabidamente fora de vigência bloqueia, inclusive em contingência.
- O item vendido guarda o resultado completo, a versão das regras, as versões das tabelas NCM, CEST e IBPT e a versão do motor. Nada histórico é recalculado. Itens do legado ficam `unknown_legacy`, sem preenchimento com regra atual.
- Testes de "foto" por versão publicada.
- A versão 0, importada do legado, nasce em rascunho e **nunca é publicada**: o saneamento cria a partir dela uma versão nova, aprovada pelo contador e publicada; perfis aprovados em lote por regra de NCM aprovada. (Corrigida na v0.2.6, PI-07: a redação anterior, "só é publicada depois da aprovação", contradizia `FISCAL_SPEC.md` §3.5.)

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Tributação como campos do produto | Mistura cadastro comercial e fiscal |
| Recalcular relatórios com a regra atual | Altera o passado |
| Congelar a tributação no registro do item (v0.1) | Erra quando a regra vira antes da emissão ou quando o desconto muda a base |
| Bloquear a venda após N horas sem sincronizar | Para a loja por uma queda de rede; o revisor também não exige |

## Consequências

Mais dados guardados por item (pequeno no volume da loja). Mudança de lei = publicar versão nova com vigência; quando a estrutura da regra não suportar, ADR e versão nova do motor. Aceite: AC-R13, AC-R27.
