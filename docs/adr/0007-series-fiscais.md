# ADR-0007: Séries fiscais novas, por modelo e por encarnação

- **Situação:** Aceita pelo arquiteto, pendente de teste (faixa de séries a confirmar com o contador, C3)
- **Data:** 17/12/2026 · **Revisada na v0.2:** 17/12/2026 (revisões R02, R03, R07, R26 e réplica R3 §3.2) · **Ajustada na v0.2.1:** coerência documental R4 (`CHANGELOG.md`)

## Contexto

Cada caixa do legado já usa série própria **[FATO]**. A numeração é por modelo: o legado usa, na NFC-e (65), as séries 0, 1 e 2, e na NF-e (55), a série 2 e a de contingência **[FATO, R3]**. A volta ao legado precisa ser possível sem colisão. Um caixa que quebra pode deixar incerto o último número usado. Um banco de caixa restaurado pode reabrir números já usados. Um servidor restaurado pode esquecer que já entregou uma série.

## Decisão

- O sistema novo usa séries que o legado nunca usou **naquele modelo**. A faixa não é fixada até o contador confirmar (C3).
- **Uma série por encarnação de banco de caixa**, não por posição nem por PC [ADR-0019].
- **Alocação nunca reaproveita e respeita a faixa elegível (C3):** a próxima série é a menor da faixa, fora das excluídas (legado e reservadas), acima da maior série do sistema novo já vista em qualquer fonte; esgotamento gera alerta e procedimento administrativo, nunca volta a série antiga (v0.2.1, `FISCAL_SPEC.md` §4.2). Toda alocação passa pelo diário de provisionamento, confirmado fora do servidor antes da entrega. Depois de restaurar o servidor, a alocação fica congelada até haver evidência completa.
- **Um dono por série** (encarnação ou servidor). Tomada pelo servidor só por "aposentar terminal". Cancelamento de NFC-e só no caixa dono, no v1. Sem lease.
- Série identificada por (emitente, modelo, número, ambiente), conferidos contra a chave de cada documento.
- O número é reservado só na finalização, na mesma transação que grava o XML assinado.
- Números não autorizados terminam inutilizados quando a situação deles é conhecida, ou em pendência explícita (`FISCAL_SPEC.md` §7.3).

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Continuar as séries do legado | Volta ao legado colidiria |
| Série por posição de caixa, reaproveitada na troca de PC | Risco de reutilizar número já usado |
| Pedir ao servidor o próximo número | Exige rede para vender |
| Lease de série com renovação | Não impede um caixa isolado de emitir; a exclusividade vem de a série não ser compartilhada |
| Registro de séries só no PostgreSQL | Some junto com o banco numa restauração |

## Consequências

Mais séries ao longo dos anos (uma por encarnação); alerta quando restarem menos de 10 na faixa. Alocação de série demora alguns segundos (cópia externa). A loja precisa saber que o número do cupom recomeça na virada. Aceite: AC-R02, AC-R03, AC-R07.
