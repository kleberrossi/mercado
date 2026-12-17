# ADR-0022: Fatos sem dependência de cadastro vivo e recuperação de referências

- **Situação:** Aceita pelo arquiteto, pendente de teste
- **Data:** 17/12/2026 (v0.2; revisão R03 e réplica R3 §3.2)

## Contexto

Depois de restaurar o servidor, os caixas reenviam vendas que citam produtos, regras, usuários, séries e terminais criados depois do backup. Com FK para o cadastro, essas vendas iriam para a quarentena, e a recuperação dependeria de recadastrar tudo à mão, antes. Os caixas, por outro lado, têm na réplica o conteúdo de boa parte desse cadastro perdido.

## Decisão

- **Tabelas de fato não têm FK para cadastro replicável** (produto, usuário, versão de regra, série, terminal), nos dois bancos. O conteúdo necessário já está congelado no fato.
- Referência desconhecida → `reference_status = 'unresolved'` e pendência de conciliação; **nunca quarentena**.
- Série desconhecida → criada como `recovered`, identificada por (emitente, modelo, número, ambiente) e conferida contra a chave.
- **Depois de uma época nova, antes de rebobinar,** o caixa envia `POST /sync/replica-report` com as linhas da réplica mais novas que as do servidor. O servidor guarda em área de recuperação; **nada é reativado automaticamente**; o administrador reaplica, autenticado e auditado.
- A unicidade fiscal (série, número, chave) continua valendo sem exceção.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| FK com quarentena até recadastrar | Vendas presas; recadastro manual arbitrário |
| Reativar automaticamente o que os caixas relatam | Pode reativar usuário revogado ou regra substituída |
| Caixa enviar o cadastro junto de cada venda | Mensagens maiores sem necessidade; o fato já traz o que importa |

## Consequências

Integridade referencial dos fatos passa a ser conferida por relatório de conciliação, não pelo banco. Relatórios lidam com `unresolved`. Aceite: AC-R03. Documentos: `SYNC_PROTOCOL.md` §2.4 e §4.3, `DATA_MODEL.md` §1 e §3.
