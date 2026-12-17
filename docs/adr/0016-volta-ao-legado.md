# ADR-0016: Volta ao sistema antigo

- **Situação:** Proposta, aguarda usuário (D4: aceitar que os relatórios do legado fiquem sem o período do sistema novo). A parte técnica está aceita pelo arquiteto, pendente de teste
- **Data:** 17/12/2026 · **Revisada na v0.2:** 17/12/2026 (revisão R22 e réplica R3 §3.5)

## Contexto

A proposta prevê voltar ao legado se algo grave aparecer **[REV54]**. A revisão mostrou que exigir a fila fiscal zerada impediria a volta justamente quando ela é necessária, que copiar o SQLite aberto sem a API de backup perde o WAL, e que exportar pendências não é o mesmo que aplicá-las.

## Decisão

- O legado fica instalado e intacto durante a primeira semana (ou mais).
- Séries fiscais do novo são diferentes das do legado, por modelo [ADR-0007].
- **A volta não exige a fila fiscal zerada:** as séries dos caixas são tomadas pelo servidor, que termina as pendências; o legado retoma nas próprias séries.
- Fila comercial em uma de três situações registradas: aplicada; pacote exportado e validado; dispositivo irrecuperável (perda no relatório).
- Cópia do SQLite sempre pela API de backup.
- Pacote auditável do período; preços e cadastros conciliados antes de reabrir o legado; nenhum documento do período novo emitido de novo.
- Nova virada só por inserção, com comparação de três vias e histórico consolidado (cada venda e nota uma vez).
- Procedimento ensaiado durante a sombra, incluindo pendência fiscal e cadastro alterado.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Gravar as vendas do novo no `SMercado` | Escrever no banco do legado sem conhecer suas regras é arriscado |
| Exigir fila fiscal zerada (v0.1) | Pode impedir a volta |
| Sem plano de volta | Inaceitável |

## Consequências

Relatórios do período ficam no novo (D4). Preços alterados no período são lançados à mão no legado. Aceite: AC-R22.
