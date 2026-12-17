# ADR-0018: Atualização automática do app

- **Situação:** Aceita pelo arquiteto, pendente de prova (ferramenta, F6)
- **Data:** 17/12/2026 · **Revisada na v0.2:** 17/12/2026 (revisão R19 e réplica R3 §3.7)

## Contexto

O app "atualiza sozinho", primeiro num caixa e depois nos outros, com volta de versão **[REV54]**. A revisão pediu proteção contra pacote adulterado e que a chave de assinatura não ficasse junto com o kit da loja.

## Decisão

Requisitos:

- Pacotes servidos pelo servidor da loja.
- **Manifesto de versão assinado com Ed25519**; pacotes conferidos antes de instalar; pacote adulterado recusado com alerta.
- **Chave privada de assinatura só com o usuário**, em cópia fora de linha, separada do kit de recuperação da loja; chave pública embutida no app.
- Anéis `piloto` e `estavel`; o estável só recebe depois de aprovação na gestão.
- Instala só com o caixa ocioso; cópia local do SQLite pela API de backup antes, marcada `backup_copy`.
- Volta = instalar a versão anterior, sem restaurar dados, dentro da janela de volta [ADR-0011].
- Atualização interrompida volta à versão instalada.

Ferramenta candidata: **Velopack**. Prova de conceito no início da implementação (F6); se falhar em algum requisito, atualizador próprio simples.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| ClickOnce / MSIX | Só Windows |
| Atualização manual | Depende de alguém lembrar |
| Chave de assinatura no servidor da loja | Servidor invadido publicaria versões |

## Consequências

O servidor guarda as últimas versões publicadas para permitir a volta. Perder a chave de assinatura exige trocar a chave pública por instalação manual em cada PC. Aceite: AC-R19.
