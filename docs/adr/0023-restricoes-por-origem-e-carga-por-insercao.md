# ADR-0023: Restrições condicionais por origem e carga de migração só por inserção

- **Situação:** Aceita pelo arquiteto, pendente de teste
- **Data:** 17/12/2026 (v0.2; revisão R09)

## Contexto

O modelo da v0.1 tinha restrições estritas (valor positivo, total = bruto − desconto, venda única por caixa e número) que os dados do legado violam, e gatilhos de imutabilidade que impediam a migração de reexecutar por *upsert*. Abrir exceção nos gatilhos para a migração enfraqueceria a garantia principal do sistema.

## Decisão

- **Restrições condicionais nas mesmas tabelas:** `CHECK (origin = 'legacy' OR …)`; unicidade `(terminal_id, sale_number) WHERE origin = 'native'`. O valor original do legado fica em colunas `legacy_*`, com um status que diz por quê.
- **Nada inventado:** valor ausente ou inválido fica nulo; nenhuma linha criada para preencher lacuna (MIG-01, MIG-03).
- Documento fiscal do legado: `origin = 'legacy'`, estado `Historical`, fora da máquina de estados; modelo 59 aceito; ECF como `historical_kind`.
- **Ensaios e sombra carregam num banco descartável**, recriado a cada rodada. **A produção recebe uma carga, na virada, só por inserção.** Uma nova virada insere só os registros novos e compara os existentes (três vias). Fato nunca recebe `UPDATE`; os gatilhos continuam estritos, sem exceção.
- `origin` é definido pelo servidor ou pelo importador, nunca aceito do payload do caixa.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Tabelas separadas para o legado | Os relatórios precisariam unir duas fontes |
| Exceção nos gatilhos para a migração | Enfraquece a imutabilidade |
| Corrigir os dados do legado para caber nas restrições | Inventa valores |

## Consequências

Disciplina de não usar o caminho legado para dados nativos, coberta por teste. Aceite: AC-R09, AC-R20. Documentos: `DATA_MODEL.md` §1 e §4, `MIGRATION_SPEC.md` §1 e §5.
