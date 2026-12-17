# ADR-0014: Eventos em processo e efeitos depois do commit

- **Situação:** Aceita pelo arquiteto, pendente de teste
- **Data:** 17/12/2026 · **Revisada na v0.2:** 17/12/2026 (revisão R23)

## Contexto

Módulos futuros (estoque, financeiro) precisam reagir a vendas na mesma transação **[REV54]**. Bibliotecas de mediador populares passaram a ter licença comercial. A revisão apontou que impressão, gaveta e alertas não podem estar dentro da transação, e que os resultados assíncronos do reconciliador fiscal precisam chegar à venda sem criar ciclo.

## Decisão

- Interfaces próprias e pequenas no `Kernel`: `IDomainEvent`, `IDomainEventHandler<T>`, `ICommandHandler<TCommand, TResult>`, `IQueryHandler<TQuery, TResult>`.
- A unidade de trabalho despacha os eventos **antes do commit**, na mesma transação. Falha de assinante desfaz tudo, inclusive a fila de saída. **Assinantes só gravam no mesmo banco.**
- **Efeitos externos** (impressão, gaveta, alerta, HTTP) são registros pendentes (`print_job`, `alert_outbox`) gravados na transação e executados depois do commit por um trabalhador, que grava o resultado.
- Resultados do reconciliador fiscal são eventos de `FiscalDocuments.Contracts` que `Sales` assina na mesma transação.
- Sem fila interna assíncrona entre módulos.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| MediatR | Licença comercial; dependência desnecessária |
| Fila interna assíncrona | Perde a transação única |
| Imprimir dentro da transação | Impressora com defeito desfaria a venda |

## Consequências

Pouco código próprio, coberto por testes. Assinante lento atrasa a transação. Aceite: AC-R23.
