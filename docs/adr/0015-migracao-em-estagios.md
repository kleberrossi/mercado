# ADR-0015: Migração em estágios, sem descarte, com identidade estável

- **Situação:** Aceita pelo arquiteto, pendente de teste
- **Data:** 17/12/2026 · **Revisada na v0.2:** 17/12/2026 (revisões R09, R20, R21, R26, R27)

## Contexto

O legado tem 28 tipos de inconsistência, vendas enviadas duas vezes, 2 colisões de número e 95 chaves de acesso repetidas **[FATO, Anexo D]**. O banco de um caixa mudou de identidade (Terminal 1 até 11/2020, Terminal 2 depois), com o campo local sempre 1 **[FATO, R3]**. A revisão mostrou que a posição física da linha não é estável, que inferir valores de pagamento parece fato conhecido, e que relatórios fiscais não podem ser deduplicados pelo comercial.

## Decisão

- Estágios: cópia bruta (`legacy.*`) → normalização por regras numeradas → conciliação → carga → conferência.
- **Identidade:** venda por UUIDv5 da chave do legado; item e pagamento por UUIDv5(venda + resumo canônico do conteúdo + ordinal entre linhas idênticas); **tabela de correspondência persistente**; número do caixa nunca deduzido.
- A migração só escreve linhas `origin = 'legacy'`; **nada inventado** (valor inválido fica nulo com o original guardado); itens históricos sem tributação preenchida pela regra atual.
- Duplicidade é candidata, nunca excluída automaticamente; decisão humana registrada e reaplicada.
- **Quatro relatórios separados:** bruto, comercial conciliado, pagamentos, fiscal por documento.
- Critérios C1 a C13; C8 sobre serialização canônica sem metadados.
- NF-e do legado com XML autorizado (MIG-33); histórico sem módulo no `legacy_archive`.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Script único direto para as tabelas finais | Sem trilha das correções |
| Excluir duplicatas automaticamente | Risco de apagar venda real |
| Identidade pela posição física (v0.1) | A ordem de leitura não é garantida |
| Inferir o valor do pagamento absurdo (v0.1) | Apresenta suposição como recebimento |

## Consequências

Mais tabelas de apoio no esquema `legacy`. Aceite: AC-R09, AC-R20, AC-R21, AC-R26, AC-R27.
