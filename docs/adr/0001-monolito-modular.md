# ADR-0001: Monólito modular em camadas

- **Situação:** Aceita pelo arquiteto, pendente de teste (revisão R1–R3: sem objeção)
- **Data:** 17/12/2026

## Contexto

A loja tem 2 caixas, um servidor e volume pequeno. A manutenção será feita por IA ao longo de anos. A revisão técnica recomendou monólito modular, com camadas e interfaces para as dependências externas. Precisamos de separação rigorosa sem o custo operacional de vários serviços.

## Decisão

- Dois executáveis: `Mercado.App` (Avalonia) e `Mercado.Server` (ASP.NET Core). Nenhum outro serviço próprio.
- Módulos por assunto (`Catalog`, `Tax`, `Sales`, `Payments`, `FiscalDocuments`, `Identity`, `Customers`, `Tills`, `Audit`, `Settings`, `Reporting`), cada um com domínio, aplicação e `Contracts`.
- Camadas: apresentação → aplicação → domínio; infraestrutura implementa portas.
- Fronteiras verificadas por testes de arquitetura em toda mudança.
- O mesmo domínio roda no caixa e no servidor.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Microsserviços | Operação e implantação muito mais complexas para 3 PCs; nenhum ganho de escala necessário |
| Projeto por camada por módulo (4 projetos × 11 módulos) | Excesso de projetos; o mesmo isolamento se obtém com `Contracts` separado + testes de arquitetura |
| Monólito sem módulos | Acoplamento cresce com o tempo; difícil para agentes saberem onde mexer |

## Consequências

- Uma única transação no servidor pode cobrir venda, estoque e fiado **[REV54]**.
- Adicionar estoque ou financeiro = módulo novo assinando eventos, sem mexer no núcleo.
- Exige disciplina verificada por máquina; sem os testes de arquitetura, as fronteiras se perdem.
