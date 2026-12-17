# ADR-0020: Código numérico da chave (cNF) derivado por HMAC

- **Situação:** **Proposta condicionada.** Só é adotada se o MOC, as notas técnicas vigentes e a homologação confirmarem a conformidade (HML-2). Se não, fica rejeitada e vale a geração convencional
- **Data:** 17/12/2026 (v0.2; revisão R04 e réplica R3 §3.3)

## Contexto

A chave de acesso inclui um código numérico (cNF) normalmente aleatório. Se o servidor perde um documento que transmitiu, conhecer o cNF permitiria recompor a chave e consultar a SEFAZ. A garantia principal de recuperação da NF-e, porém, já é a cópia externa confirmada antes da transmissão (`FISCAL_SPEC.md` §11).

## Decisão (condicionada)

- `cNF = HMAC(segredo da instalação, emitente‖modelo‖série‖número‖tpEmis) mod 10⁸`, evitando cNF igual ao número e sequências triviais.
- O segredo e a versão da derivação existem desde antes da primeira emissão, ficam no kit de recuperação e são registrados por série; rotação só em série nova.
- A busca de chaves usa também mês, ambiente e os demais campos da chave, com intervalo de números conhecido e limite de consultas.
- **Recurso complementar.** Nenhuma garantia do v1 depende dele.

## O que não promete

Recuperar XML, itens ou pagamentos; descobrir uma cauda de numeração sem intervalo conhecido; recuperar nota off-line nunca transmitida.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Só geração aleatória | É o padrão; vale se a condição não se cumprir |
| cNF derivado como requisito | Uma autorização bem-sucedida não prova conformidade normativa |

## Consequências

Mais um segredo para guardar, se adotado. Documentos: `FISCAL_SPEC.md` §16, `BACKUP_RECOVERY.md` §7, `SECURITY.md` §4.
