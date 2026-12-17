# ADR-0003: Identificadores UUIDv7 e sequência por caixa

- **Situação:** Aceita pelo arquiteto, pendente de teste (revisão R1–R3: sem objeção)
- **Data:** 17/12/2026

## Contexto

O caixa cria vendas sem rede. O legado usava um número gerado no central (`Num_resumo`) e guardava a origem em `Terminal` + `Codant`, o que gerou colisões (2 em 2014) e reenvios duplicados (12) **[FATO, Anexo D]**.

## Decisão

- Toda entidade tem `id` UUIDv7, gerado onde nasce (caixa ou servidor), sem consultar ninguém. UUIDv7 é ordenável no tempo e o .NET 10 gera nativamente (`Guid.CreateVersion7`).
- No código, cada entidade tem seu tipo de id (`SaleId`, `ProductId`), para não trocar um pelo outro.
- A venda tem também um número legível e contíguo por caixa (`sale_number`), único com o caixa.
- A fila de saída tem uma sequência contígua própria (`seq`), usada para ordem e detecção de buracos (ADR-0006).
- Dados migrados usam UUIDv5 derivado da chave do legado (ADR-0015).

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Inteiro gerado no servidor | Exige rede para criar venda |
| UUIDv4 | Sem ordem temporal; índices piores |
| Faixas de números por caixa | Frágil na troca de PC e no crescimento |

## Consequências

Ids de 16 bytes em todas as tabelas (irrelevante no volume da loja). Número legível continua disponível para tela e cupom.
