# ADR-0017: Acesso ao PostgreSQL sem senha em arquivo

- **Situação:** Aceita pelo arquiteto, pendente de prova (F7, etapa 2)
- **Data:** 17/12/2026

## Contexto

O legado acessa o banco como `sa` com a senha aberta no `.ini` **[FATO]**. A regra é um usuário de banco por serviço e nenhuma senha em arquivo de texto **[REV54]**.

## Decisão

- PostgreSQL escuta só em `localhost`.
- Windows: autenticação SSPI; a conta do serviço `Mercado.Server` é mapeada para `mercado_api`. Linux: autenticação `peer` pelo socket local.
- Usuários separados para API, migrações e backup, com o mínimo de permissão.
- Se a autenticação integrada não funcionar no ambiente escolhido, a alternativa é senha forte guardada no armazenamento protegido do SO, nunca em arquivo de texto.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Senha na `appsettings.json` | Viola a regra da seção 16 |
| Senha em variável de ambiente | Vaza em diagnósticos e listas de processos |

## Consequências

A instalação do servidor configura `pg_hba.conf` e o mapeamento de usuários; roteiro em `deploy/server`.
