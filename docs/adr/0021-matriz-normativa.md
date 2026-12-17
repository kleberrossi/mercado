# ADR-0021: Matriz normativa fiscal versionada no repositório

- **Situação:** Aceita pelo arquiteto, pendente de teste. **O conteúdo** da matriz depende do contador (C2 a C7, C10 a C12) e da homologação (HML-4, HML-5); a regra de não oferecer omissão de documento fiscal aguarda a confirmação do usuário (D5)
- **Data:** 17/12/2026 (v0.2; revisão R15)

## Contexto

A v0.1 tratava prazos legais (contingência, cancelamento, inutilização), códigos `tPag` e limites como parâmetros configuráveis. Um parâmetro livre permite que alguém "resolva" uma rejeição mudando um prazo legal. A revisão citou normas de SP recentes que alteram esses valores; elas **não foram verificadas** por esta especificação.

## Decisão

- Prazos, códigos, leiautes, XSD e notas técnicas, escalas de campos, tolerâncias e hipóteses de NF-e no lugar da NFC-e ficam num **arquivo de dados versionado** (`contracts/fiscal/normative/sp.v1.json`), por UF, modelo, ambiente e vigência, **com a referência legal e o link de cada valor**.
- Validado por esquema e por testes; lido por `Tax`, `FiscalDocuments` e pelo adaptador.
- **Só muda por versão do sistema**, com o aceite do contador registrado no PR. O operador não altera. `Settings` guarda só parâmetros operacionais (tempos de espera, limiares).
- **O sistema não oferece opção de omitir documento fiscal obrigatório.** Hipótese legal de dispensa entra como requisito novo, com referência (FIS-005).

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Parâmetros em `Settings` (v0.1) | Exigência legal vira configuração do operador |
| Constantes no código | Mistura dado normativo com lógica; difícil de auditar |
| Serviço externo de regras fiscais | Dependência e custo desnecessários |

## Consequências

Mudança de norma exige versão do sistema (o que já acontece para leiaute). O contador revisa um arquivo legível, não código. Aceite: AC-R15. Documentos: `FISCAL_SPEC.md` §13, `MODULES.md` §2.10, `AGENTS.md` §3, item 12.
