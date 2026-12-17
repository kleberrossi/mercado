# ADR-0019: Encarnação do banco do caixa e diário de provisionamento

- **Situação:** Aceita pelo arquiteto, pendente de teste
- **Data:** 17/12/2026 (v0.2; revisões R02, R03 e réplica R3 §3.2) · **Ajustada na v0.2.1 e na v0.2.2:** coerência documental R4 e ajustes finais do CD04 (`CHANGELOG.md`)

## Contexto

Um SQLite de caixa restaurado de uma cópia "volta no tempo": o contador da série e a sequência da fila voltam a números que já foram usados em documentos autorizados e em mensagens confirmadas. Continuar emitindo com ele gera chave de acesso repetida e conflito de sincronização. O legado mostra que a identidade de um banco de caixa muda com o tempo sem que o próprio banco saiba: o `TMercado` do PC do servidor foi o Terminal 1 até 11/2020 e é o Terminal 2 desde 12/2020, com o campo local sempre 1 **[FATO, R3]**. Do lado do servidor, uma restauração pode apagar o registro de que uma série já foi entregue a um caixa, e o servidor restaurado poderia entregá-la a outro.

## Decisão

**Encarnação:**

- Cada banco de caixa provisionado tem um `incarnation_id`, gravado no banco e no servidor, com o vínculo com a máquina (MachineGuid no Windows, `machine-id` no Linux).
- **Um SQLite restaurado nunca volta a emitir.** Restaurar = **reprovisionar**: terminal novo, encarnação nova, série nova. O arquivo antigo (depois de `sqlite3 .recover`, se preciso) é só **fonte de importação** dos fatos que o servidor não tem, com a identidade antiga, pela **importação administrativa de fatos tardios** (`SYNC_PROTOCOL.md` §2.9), porque a identidade antiga está aposentada ou suspeita. Só quando a identidade antiga está íntegra e os envelopes continuam o `watermark` dela o pacote entra pelo caminho normal, como **recuperação contígua** (`SYNC_PROTOCOL.md` §2.8).
- Toda cópia local é marcada `db_role = 'backup_copy'`; o app recusa vender com ela.
- **Detecção no aperto de mão:** banco em outra máquina, contadores locais atrás do que o servidor já recebeu, ou mesmo `seq` com conteúdo diferente → o caixa bloqueia venda e emissão e pede o administrador (`incarnation_conflict`).
- Off-line, a detecção não é possível: a imagem de disco inteira restaurada e ligada sem rede é risco residual, mitigado por procedimento e pela retirada física do caixa aposentado.

**Diário de provisionamento:**

- Arquivo só de acréscimo, fora do PostgreSQL, com `fsync`, no disco de backup; cada alocação de série, cadastro e readoção é gravada nele e **enviada aos destinos externos com confirmação antes da entrega** ao caixa.
- Nunca "série livre": a próxima série é a menor da faixa elegível, fora das excluídas, acima da maior série do sistema novo já vista em qualquer fonte (v0.2.1, `FISCAL_SPEC.md` §4.2).
- O diário segue a política dos backups: cifrado para as duas chaves públicas, envio confirmado, retenção, cópia desconectada e ensaio de perda da loja inteira (`BACKUP_RECOVERY.md` §2). Se todos os destinos forem destruídos, a perda é residual e declarada, e a alocação fica congelada até haver evidência.
- Depois de restaurar o servidor, alocação e cadastro ficam congelados até: diário lido, caixas relatando séries e encarnações, administrador confirmando a lista. A emissão nos caixas íntegros não para.
- Readoção autenticada recria a identidade igual; não reativa credencial revogada, usuário nem permissão.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Restaurar a cópia e "avançar" o contador por estimativa | Não há como saber com certeza o último número usado |
| Consultar a SEFAZ para descobrir o último número | Não cobre documento em contingência nunca transmitido; caro e incerto |
| Hardware de segurança (TPM selado, contador monotônico) | Desproporcional; o revisor também não exige |
| Lease de série renovado pelo servidor | Não impede um caixa isolado |
| Registro de séries só no PostgreSQL | Some junto numa restauração |

## Consequências

Cada restauração de caixa consome uma série (alerta com menos de 10 livres). Provisionar demora alguns segundos. O procedimento de restauração do caixa fica mais trabalhoso, mas nunca reabre número. Aceite: AC-R02, AC-R03. Documentos: `SYNC_PROTOCOL.md` §2.6 e §4.4, `FISCAL_SPEC.md` §4, `BACKUP_RECOVERY.md` §6 e §8, `DATA_MODEL.md` §2.5 e §3.
