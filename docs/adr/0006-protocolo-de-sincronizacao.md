# ADR-0006: Protocolo de sincronização

- **Situação:** Aceita pelo arquiteto, pendente de teste. A revisão dos limites de mensagem da v0.2.6 (PI-05) foi aprovada pelo usuário em 17/12/2026 (`REQUIREMENTS.md`, REG-05), como exige `AGENTS.md` §3, item 6
- **Data:** 17/12/2026 · **Revisada na v0.2:** 17/12/2026 (revisões R01, R10, R11, R12 e réplica R3 §3.1 e §3.4)

## Contexto

O caixa vende sem rede e envia depois **[REV54]**. O legado mandou a mesma venda duas vezes **[FATO]**. A revisão técnica apontou como crítico recuperar vendas já confirmadas pelo servidor, mas posteriores ao último backup dele. A revisão mostrou também que um cursor pela ordem de numeração perde alterações quando os commits terminam fora de ordem, e que um ACK cumulativo pela marca d'água confirmaria conteúdo conflitante.

## Decisão

**Para cima (caixa → servidor):**

- Fila de saída transacional no caixa, com sequência contígua por caixa; fato e mensagem na mesma transação; **bytes do envelope gravados uma vez**, com resumo.
- Entrada idempotente: chave única (caixa, `seq`) e `message_id`; push do mesmo caixa serializado por `SELECT … FOR UPDATE` na linha da marca d'água; aplicação em ordem, uma mensagem por transação; buraco recusado.
- **ACK por mensagem**, só para `applied` ou `duplicate`. A marca d'água é informativa e nunca confirma sozinha.
- **Conflito de identidade** (mesmo `seq` ou `message_id` com conteúdo diferente): os dois envelopes guardados, nada confirmado, encarnação suspeita, caixa bloqueia venda e emissão, resolução administrativa.
- **Sessão por aperto de mão:** respostas de sessão ou época antigas são descartadas.
- Classes de falha (transitória, incompatível, conflito, corrompida, inaplicável); quarentena gravada em transação própria; reprocessamento e exportação de emergência pelo administrador; **sem "pular mensagem"**.
- Limites: mensagens de até 256 KB em lote, pedido de até 2 MB; mensagem maior vai sozinha, até o teto de 8 MB (confirmado pela prova E0-P5); só acima do teto é `incompatible`. (Revisado na v0.2.6, PI-05: antes, toda mensagem acima de 256 KB era incompatível e parava a fila do caixa.)
- **Sem assinatura por envelope:** o resumo é associado ao terminal e à encarnação autenticados no pedido (credencial + TLS fixado). Uma chave de assinatura no caixa ficaria no mesmo armazenamento da credencial e não acrescentaria proteção real.
- O caixa não apaga nada no v1.

**Para baixo (servidor → caixa):**

- **Contador transacional** (`sync.change_counter`) travado pela unidade de trabalho antes de qualquer escrita replicável; gatilhos `AFTER ROW` gravam o conteúdo da linha (`to_jsonb(NEW)`) e a versão; um valor por transação, guardado em variável local da transação; `ordinal` por linha; `tx_end` na última.
- **Fluxo único** com todos os escopos, em ordem de `(change_seq, ordinal)`; o caixa ativa só transações completas; o servidor devolve `scannedThrough` com `txComplete`, que resolve o fim de transação cuja última linha é de outro caixa.
- Snapshot numa transação `REPEATABLE READ`, com o cursor lido na mesma foto; montado em espera e trocado de uma vez.

**Restauração do servidor:**

- Época, `system_identifier` e **marca externa** fora do PostgreSQL; detecção também pelos caixas (marca d'água atrás, cursor à frente).
- Ordem: relatório da réplica → rebobinar e reenviar → snapshot. Fatos sem dependência de cadastro vivo [ADR-0022].

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Replicação nativa de banco | SQLite e PostgreSQL não replicam entre si; acoplaria os esquemas |
| Sincronização por "alterado = S" (como o legado) | Sem ordem nem idempotência; causou duplicidades |
| Cursor por `bigserial` da linha (v0.1) | Commit fora de ordem faz o caixa pular alterações |
| CDC por replicação lógica ou fila externa | Mais peças; o contador resolve no volume da loja |
| ACK cumulativo pela marca d'água (v0.1 e resposta R1) | Confirmaria conteúdo conflitante e apagaria a evidência no caixa |
| Escopos com cursores separados | Produto e regra poderiam chegar em ordem inversa |
| PITR do PostgreSQL para reduzir a perda | Mais peças; o reenvio dos caixas já zera a perda de vendas |

## Consequências

As escritas de cadastro ficam em fila durante a transação (custo aceito). Uma mensagem inaplicável para a fila daquele caixa até a correção, com alerta. Restauração conjunta do banco e da marca externa fora da ferramenta só é percebida quando um caixa conecta (limite documentado). Aceite: AC-R01, AC-R03, AC-R10, AC-R11, AC-R12.
