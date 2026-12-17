# ADR-0013: Código em inglês, documentação em português

- **Situação:** Aceita pelo arquiteto (revisão R1–R3: sem objeção)
- **Data:** 17/12/2026

## Contexto

O negócio e os usuários falam português; as bibliotecas, o .NET e a maior parte do código que os modelos de IA conhecem estão em inglês. Mistura sem regra gera nomes duplicados para a mesma ideia.

## Decisão

- Identificadores de código em inglês; siglas fiscais brasileiras mantidas (`Ncm`, `Cfop`, `Csosn`, `Nfce`).
- Textos de tela, mensagens ao usuário, documentação, ADRs, changelog e descrição de PR em português.
- O `GLOSSARY.md` é o de-para obrigatório; termo novo entra nele antes do código.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Tudo em português | Mistura inevitável com APIs em inglês (`Async`, `Handler`, `Repository`) |
| Tudo em inglês | A dona da loja e o usuário precisam ler os documentos e as telas |

## Consequências

Revisão de PR confere nomes contra o glossário.
