# ADR-0011: Compatibilidade de versões, janela de volta e banco em duas fases

- **Situação:** Aceita pelo arquiteto, pendente de teste
- **Data:** 17/12/2026 · **Revisada na v0.2:** 17/12/2026 (revisão R19 e réplica R3 §3.5)

## Contexto

As versões saem primeiro num caixa e depois nos outros, com volta de versão **[REV54]**. A revisão mostrou que aceitar só N e N−1 impede reenviar, depois de restaurar o servidor, mensagens gravadas por versões mais antigas, e que uma mensagem `@2` esperando um servidor que voltou de versão trava a fila.

## Decisão

- **O servidor lê toda versão já publicada** de cada mensagem, por *upcasters* puros testados com amostras de cada versão; a `inbox` guarda os bytes originais.
- **O caixa emite a versão combinada** no aperto de mão; se o servidor voltar de versão, o caixa volta a emitir a anterior nas mensagens novas.
- **Janela de volta** (uma versão + 14 dias): a versão nova grava só formatos e estados que a anterior entende. Ativar algo incompatível é ação administrativa explícita e auditada, que encerra a volta simples.
- Voltar a versão do servidor nunca restaura o banco. Contração de esquema só depois de fechada a janela.
- Ordem: servidor, caixa piloto, demais caixas.
- SQLite do caixa: só mudanças aditivas; `min_app_version` gravado.
- Caixa antigo demais continua vendendo e guarda a fila.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Atualizar tudo de uma vez | Um defeito atinge todos os caixas |
| Volta de versão restaurando o SQLite | Perde vendas feitas depois da atualização |
| Aceitar só N e N−1 (v0.1) | Reenvio depois de restauração pode precisar de versões mais antigas |
| Tradutor bidirecional genérico | Desproporcional; o revisor também não exige |

## Consequências

Os *upcasters* acumulam com o tempo (funções pequenas e testadas). Durante a janela, recursos novos que mudam formato esperam. Aceite: AC-R19.
