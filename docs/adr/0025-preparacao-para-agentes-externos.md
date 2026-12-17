# ADR-0025: Preparação para agentes de IA externos

- **Situação:** Aceita, aprovada pelo usuário em 17/12/2026 (`REQUIREMENTS.md`, REG-05); os pontos de preparação estão pendentes de teste. A integração em si terá ADR próprio, com decisão do usuário, quando for feita
- **Data:** 17/12/2026
- **Decidido por:** arquiteto, a partir do requisito do usuário RQ-16 (`REQUIREMENTS.md`) e das diretrizes do revisor independente

## Contexto

O usuário quer que, no futuro, agentes de IA externos consultem informações e executem operações de negócio a partir de instruções em linguagem natural: entradas e saídas de estoque, consultas, alterações de cadastro e demais operações dos módulos autorizados (RQ-16). Nada disso entra no v1. O objetivo agora é não criar limitação que dificulte essa integração depois.

**O que a arquitetura já oferece:**

- **Um só caminho de escrita no banco central:** a API `/api/v1`. O modo gestão também é só cliente dela (`ARCHITECTURE.md` §4). Um agente seria mais um cliente, com os mesmos casos de uso, validações e permissões, sem regra nova.
- **Casos de uso independentes de tela:** comandos e consultas na camada de aplicação (`ARCHITECTURE.md` §5), testados sem interface.
- **Contrato da API versionado** em `contracts/openapi/v1.json` e conferido pela verificação (`CONTRACTS.md` §1 e §9): é dele que um servidor MCP ou um cliente REST tiram as operações.
- **Erros com código estável**, concorrência por `If-Match` e paginação por cursor (`CONTRACTS.md` §4.1).
- **Permissão por operação** (`CONTRACTS.md` §4.2; USR-008) e **auditoria só de acréscimo** (`SECURITY.md` §7).
- **Nenhuma porta aberta;** acesso de fora da loja só por túnel (`SECURITY.md` §6).
- **A loja não depende de nada externo para vender:** o caixa vende e emite sem servidor (P3; `ARCHITECTURE.md` §4).

**Lacunas.** As três custam caro se descobertas depois, porque se espalham por todos os casos de uso:

1. **Quem age é sempre uma pessoa.** `IPermissionChecker.Has(userId, …)` (`MODULES.md` §2.6) e a sessão só por login e senha supõem um usuário humano; não há lugar para uma credencial que não seja de pessoa nem de caixa.
2. **A auditoria não grava o canal.** `audit.event` tem `source`, `terminal_id` e `actor_user_id`, mas não diz se a ação veio da tela do caixa, da tela de gestão, da sincronização, de uma tarefa do sistema ou de uma integração, nem qual credencial de integração agiu.
3. **A idempotência cobre só o `POST` que cria.** Ações como aprovar, publicar, mudar preço e revogar, os `PUT` e, no futuro, a entrada de estoque não aceitam a chave. Para um agente que repete o pedido depois de um tempo esgotado, isso importa.

## Decisão

**No v1, sem implementar agente, servidor MCP, credencial de integração nem módulo novo:**

1. **Quem age é explícito.** O `Mercado.Kernel` define `Actor`: tipo (`User`, `Terminal`, `System`, `Integration`), identificador, usuário responsável (quando o tipo é `Integration`), canal e identificador de correlação. Todo comando recebe o `Actor` de quem o chama (tela, endpoint, sincronização, tarefa). **Nenhum caso de uso lê o usuário de sessão, tela ou contexto HTTP.** A permissão é conferida por `IPermissionChecker.Has(Actor, Permission)`. No v1 só existem `User`, `Terminal` e `System`; `Integration` fica reservado, e nenhuma credencial desse tipo é emitida.
2. **A auditoria grava a origem.** `audit.event`, no servidor, ganha `channel` (`pdv`, `management`, `sync`, `system`, `integration`) e `integration_id` (sempre nulo no v1). `actor_user_id` continua sendo a pessoa responsável. Entradas que chegam do caixa recebem `channel = pdv`.
3. **Toda escrita da API aceita `Idempotency-Key`:** `POST`, `PUT`, `DELETE` e ações, com o comportamento que `CONTRACTS.md` §4.1 já define para a criação. A chave vale por credencial, método e rota.
4. **O OpenAPI descreve cada operação:** `operationId` estável, resumo, permissão exigida e códigos de erro possíveis. É o que permite gerar ferramentas sem ler o código.
5. **Nenhum módulo depende de IA.** Nenhum projeto de `src/` referencia biblioteca de IA, de LLM ou de MCP (pacote novo já exige justificativa, `AGENTS.md` §3, item 10). A futura integração é um adaptador fora dos módulos, que chama os mesmos casos de uso pelo mesmo caminho de autorização, sem regra própria. Agente ou LLM fora do ar não muda nada na loja.
6. **Módulos novos** (`MODULES.md` §5), como o de estoque, expõem suas operações pela API com permissão, idempotência e auditoria de origem, como os do v1.

**Fica escrito desde já o que o ADR da integração não poderá mudar sem decisão do usuário:**

- Credencial de integração própria, emitida na gestão por quem tem permissão, ligada a um usuário responsável, com permissões que são subconjunto das dele, com validade e revogável. Nunca a senha de uma pessoa.
- Nenhum acesso ao banco: só a API.
- Nenhuma porta aberta: o agente roda na rede da loja ou chega pelo túnel já previsto (`SECURITY.md` §6).
- Toda escrita feita por integração é auditada, mesmo as que não seriam auditadas se feitas pela tela, e exige `Idempotency-Key`.
- Fora do alcance da integração, até decisão do usuário: venda e emissão no caixa; emissão e cancelamento fiscal; usuários, permissões e caixas; versões; restauração; administração da sincronização.
- Dado pessoal de cliente enviado a serviço externo de IA só com decisão do usuário (`SECURITY.md` §8).
- Fornecedor, modelo, canal, protocolo (MCP, REST ou os dois) e eventual confirmação humana para operações de risco são escolhidos nesse ADR, não agora.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Agente com leitura ou escrita direta no banco | Contorna regras, permissões e auditoria; expõe dado pessoal; contraria "só a API escreve" (`ARCHITECTURE.md` §4) |
| API separada para agentes | Duplica regras e diverge da API da gestão |
| Implementar já a credencial de integração e um servidor MCP | Sem uso no v1; amplia o escopo e escolhe fornecedor e protocolo antes da hora |
| Não fazer nada agora | O usuário implícito nos casos de uso e a auditoria sem canal se espalham por todos os módulos; corrigir depois custa uma revisão geral |

## Consequências

- **Custo no v1:** um tipo no Kernel (E0-03), a convenção no módulo modelo (E0-05), a assinatura do `IPermissionChecker` (E2-07), duas colunas na auditoria (E2-09), idempotência em toda escrita e OpenAPI descrito (E2-12). Nenhum entregável novo.
- **Testes:** arquitetura (todo comando carrega o `Actor`, `TESTING.md` §5, item 6); contrato (OpenAPI com `operationId`, permissão e erros); unidade da idempotência em `PUT` e em ação.
- **Documentos:** `CONTRACTS.md` §4.1; `DATA_MODEL.md` (`audit`); `MODULES.md` §2.6, §2.9 e §5; `SECURITY.md` §5 e §7; `TESTING.md` §5; `ARCHITECTURE.md` §8.2 e §9.
