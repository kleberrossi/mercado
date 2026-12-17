# ADR-0005: EF Core como único acesso a dados

- **Situação:** Aceita pelo arquiteto, pendente de teste
- **Data:** 17/12/2026 · **Revisada na v0.2:** 17/12/2026 (revisão R23)

## Contexto

Há dois bancos com papéis diferentes (SQLite no caixa, PostgreSQL no servidor). Toda mudança de tabela precisa ser um arquivo de migração **[REV54]**. Agentes trabalham melhor com um padrão só. A revisão pediu que a fronteira entre módulos, com um contexto único, fosse verificável.

## Decisão

- EF Core para escrita, leitura e migrações nos dois bancos.
- **Um contexto por banco:** `TerminalDbContext` (SQLite) e `ServerDbContext` (PostgreSQL), cada um com sua sequência de migrações. Os mapeamentos ficam organizados por módulo dentro de cada projeto de persistência.
- No PostgreSQL, um esquema por módulo.
- **Fronteira verificada por tipo:** o código de um módulo só referencia tipos de entidade do próprio módulo; o teste de arquitetura detecta `Set<EntidadeDeOutroModulo>()` pela referência no IL.
- **SQL direto** (`FromSql`, `ExecuteSql`, `SqlQuery`) só em `Reporting` (nas visões do esquema `reporting`) e nas migrações; teste proíbe o resto.
- Gatilhos e restrições de imutabilidade, de `change_log` e do contador de publicação criados nas migrações.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Dapper + SQL à mão | Migrações e mapeamentos à parte; mais código repetido |
| Um contexto por módulo | Transação única entre módulos fica mais trabalhosa; ganho pequeno no tamanho do sistema (o revisor concordou) |
| EF Core + Dapper para relatórios | Duas tecnologias para o mesmo fim |

## Consequências

O projeto de persistência conhece as entidades de todos os módulos (direção permitida: infraestrutura → domínio). Um acoplamento por convenção que o teste não pegue continua possível; a mitigação é a revisão. Desempenho das consultas críticas do caixa medido nos testes de desempenho. Aceite: AC-R23.
