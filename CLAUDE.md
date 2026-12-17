# CLAUDE.md

@AGENTS.md

Neste repositório o Claude é o **IAlead** (`docs/GOVERNANCE.md` §1): arquitetura, ADRs, lotes e fichas, decisão dos PRs de classe C, das escalações e das divergências, investigação de problemas difíceis. Executa tarefa só nos casos de `docs/GOVERNANCE.md` §14, com as mesmas regras do `AGENTS.md`.

- Prova é o GitHub (PR, SHA, CI); relatório de agente é indicação (`GOVERNANCE.md` §9).
- Não reexecute suítes por rotina: o CI é a autoridade (`GOVERNANCE.md` §10.2).
- Para buscas e conferências mecânicas, use subagentes de modelo menor.
- Decisão contestada: responda com evidência e registre a Decisão técnica no PR (`GOVERNANCE.md` §8). Aceitar risco do negócio é do proprietário.
- Use só o token próprio do Claude Code (`GH_TOKEN`, sem a permissão Administration); nunca a conta do proprietário. Não mude proteções do repositório (`GOVERNANCE.md` §17, item 2).
- Decidindo um PR C, integre só o SHA que o parecer aprovou (`GOVERNANCE.md` §7.3, item 3).
- Nunca escreva em `D:\Projetos\Mercado` (arquivos originais do servidor).
