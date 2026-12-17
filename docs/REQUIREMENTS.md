# Requisitos do proprietário, portões de etapa e registro de decisões

Versão 1.4 · 17/12/2026 · especificação v0.2.8 (REG-06).

## 1. Para que serve

Este documento é a fonte única de três coisas (`GOVERNANCE.md` §2):

1. **Os requisitos do proprietário, nas palavras dele** (§2), cada um ligado ao lugar da especificação que o atende e à forma de provar. É contra eles que o IAreview audita cada etapa: a regra pode estar certa e, ainda assim, ter encolhido em relação ao pedido.
2. **A situação dos portões de etapa** (§3), única situação escrita à mão em todo o repositório.
3. **O registro das decisões do proprietário** (§4).

O que ele **não** é:

- Não repete regras: as regras com ID ficam em `DOMAIN_RULES.md`, `FISCAL_SPEC.md`, `SYNC_PROTOCOL.md`, `MIGRATION_SPEC.md` e `TESTING.md` §10.
- Não diz a situação regra a regra: isso é a matriz gerada `artifacts/rules-matrix.md` (E0-02) e o histórico de PRs.
- Não guarda pendências: elas ficam em `OPEN_QUESTIONS.md`. Quando uma é decidida, a decisão entra aqui (§4) e a linha de lá aponta para cá.

## 2. Requisitos do proprietário (RQ)

Fontes: o handoff do projeto, `HANDOFF - novo sistema do mercado.md` (H), e a proposta revisão 54, aceita como base (REV54). Os dois ficam fora do repositório; as citações abaixo são literais e bastam para a auditoria.

| ID | Palavras do proprietário (fonte) | Onde a especificação atende | Como se prova | Portão |
|---|---|---|---|---|
| RQ-01 | "não podemos perder os dados do banco" (H §2); trocar o sistema "sem perder nenhum dado" (H §1) | `MIGRATION_SPEC.md` (MIG-01 a MIG-36, critérios C1 a C13); P4; ADR-0015, ADR-0016, ADR-0023 | AC-R09, AC-R20, AC-R21, AC-R22, AC-R26, AC-R27; C1 a C13 sobre a cópia real | Etapas 2, 5 e 6 |
| RQ-02 | Uma arquitetura "leve, moderna, muito confiável e estável e que não seja complicada de dar manutenção" (H §2) | `ARCHITECTURE.md` §3 (P1 a P10) e §7; ADR-0001; `MODULES.md` | Testes de arquitetura (`TESTING.md` §5; AC-R23); um único comando de verificação | Etapa 0 e todas |
| RQ-03 | "backup em drive como primeira opção, nos dois (Google Drive e OneDrive), além de uma cópia local" (H §2) | `BACKUP_RECOVERY.md`; ADR-0012; `SECURITY.md` §4 | AC-R16, AC-R17; ensaio E5-03 | Etapas 2 e 5 (depende de U6, D1, D2, D7) |
| RQ-04 | "possibilidade de ir para Supabase/Vercel no futuro" (H §2) | `ARCHITECTURE.md` §4 (a gestão só escreve pela API) e §8.1 | Teste de arquitetura das dependências (`TESTING.md` §5, item 1). Não é entrega do v1 | — |
| RQ-05 | "rodar em PCs mais antigos, com Windows 10" (H §2) | `TESTING.md` §9 (13 metas); `ARCHITECTURE.md` §7; P9 | AC-R24; E0-P10, E3-20 e E3-23 no PC de referência | Etapa 3 |
| RQ-06 | Caixa que vende sem rede e "nenhuma falha isolada para a venda" (H §6.3 e §6.5, REV54) | `ARCHITECTURE.md` §7 (disponibilidade e durabilidade); `SYNC_PROTOCOL.md`; `FISCAL_SPEC.md` §5, §7 e §10 | AC-R01 a AC-R08, AC-R10 a AC-R12; queda (`TESTING.md` §6) | Etapa 3 |
| RQ-07 | Trocar o SGM "por um app moderno, com visual melhor, as mesmas funções" (H §1) | `ARCHITECTURE.md` §9 (matriz de escopo); Anexo B; `MODULES.md` | AC-R28 (matriz aprovada pela loja); aprovação da dona da loja | Etapa 4 |
| RQ-08 | NFC-e e NF-e pela Unimake.DFe, ACBrLib como plano B, "a escolha é confirmada no teste do começo da etapa 3" (H §14, decisão de 08/11/2026) | `FISCAL_SPEC.md`; ADR-0002, ADR-0008; `CONTRACTS.md` §7 | E0-P8; E3-21 (HML-1 a HML-6); AC-R04 a AC-R07, AC-R15 | Etapa 3 |
| RQ-09 | "O saneamento fiscal é condição para a produção: o caixa novo só vende com nota depois que o contador validar o cadastro" (H §13) | `IMPLEMENTATION_PLAN.md` E3-24 e §8.1; TRI-005, CAD-006 | C1 respondido; versão de regras 0 publicada | Etapas 3 e 6 |
| RQ-10 | "Testes automáticos de preço, imposto, fechamento de caixa e sincronização, rodando a cada mudança. Nenhuma versão sai com teste falhando"; telas testadas por foto; documento de regras no repositório; banco versionado (H §11) | `TESTING.md`; `AGENTS.md`; `GOVERNANCE.md`; `PROJECT_STRUCTURE.md` §6 | Verificação em todo PR; catraca de rastreabilidade (E0-02) | Etapa 0 e todas |
| RQ-11 | "O usuário aprova cada versão. Depois, ela vai para um caixa só e, se estiver tudo bem, para os outros, com volta de versão" (H §11) | `DEPLOYMENT.md` §4 a §6; ADR-0011, ADR-0018; `GOVERNANCE.md` §6, item 9 | AC-R19; E0-P1; E4-09 | Etapas 4 e 6 |
| RQ-12 | Regras de segurança e privacidade obrigatórias: originais intocados, senhas do legado nunca usadas, backups com CPF só criptografados, senhas dos operadores não migradas, dados pessoais mínimos, nenhuma venda apagada, certificado e CSC nunca copiados (H §16) | `SECURITY.md`; `AGENTS.md` §3; P4 | Varredura de segredos (E0-02); AC-R18; persistência sem `DELETE` nos fatos | Todas |
| RQ-13 | "Não há mensalidade obrigatória: o único custo fixo é o certificado digital" (H §12, REV54) | `ARCHITECTURE.md` §8.1; D8 (sem API fiscal de reserva) | Nenhuma dependência paga nova sem registro do proprietário (§4) | Todas |
| RQ-14 | Etapas em que "cada uma só passa quando o critério de saída é cumprido" (H §13) | `IMPLEMENTATION_PLAN.md` §2.1 e os critérios de cada etapa | Auditoria de aceite do IAreview e aceite do PO (§3) | Todas |
| RQ-15 | Rotina: sistema operacional e PostgreSQL atualizados uma vez por mês; tabelas fiscais por script; painel de saúde uma vez por semana; teste de restauração do backup uma vez por mês (H §11) | `DEPLOYMENT.md` §7; `BACKUP_RECOVERY.md`; E4-02, E4-07, E4-08; D7 | Roteiros E5-05; ensaio E5-03 | Etapas 4 e 5 |
| RQ-16 | "O sistema deverá permitir futuramente que agentes de IA externos consultem informações e executem operações de negócio mediante instruções em linguagem natural, incluindo entradas e saídas de estoque, consultas, alterações de cadastro e demais operações dos módulos autorizados." (pedido GOVERNANCE-CLOSEOUT-1, 17/12/2026) | ADR-0025; `CONTRACTS.md` §4.1; `SECURITY.md` §5 e §7; `MODULES.md` §5 | Teste de arquitetura (todo comando carrega o `Actor`, `TESTING.md` §5, item 6); contrato do OpenAPI; idempotência em toda escrita. Não é entrega do v1 | — |

Um requisito novo do proprietário entra aqui com o próximo número, a citação literal e a fonte, no mesmo PR que atualiza a especificação (`GOVERNANCE.md` §13, item 5).

## 3. Portões de etapa

**Regra:** só o PR de aceite da etapa muda a coluna "Situação", com o link da auditoria do IAreview, do relatório do IAlead e da retrospectiva (`GOVERNANCE.md` §5.6). Os valores possíveis são: não iniciada, em andamento, aceita.

| Etapa | Critério do proprietário (H §13) | Critério detalhado | Situação | Aceite |
|---|---|---|---|---|
| 0 — Fundação e provas | — (etapa técnica, criada pelo plano) | `IMPLEMENTATION_PLAN.md` §3.3 | Não iniciada | — |
| 1 — Preparação | "O SMercado está restaurado e cada tabela tem destino no banco novo" | Handoff §1 e §15; pendências F1, U2, U6, L e C em `OPEN_QUESTIONS.md` | Em andamento | — |
| 2 — Base e migração | "Os totais batem com o antigo, as duplicidades estão confirmadas e os relacionamentos conferem" | `IMPLEMENTATION_PLAN.md` §4.4 | Não iniciada | — |
| 3 — Caixa com NFC-e | "Um dia de vendas simuladas sai sem erro e o contador valida o cadastro fiscal" | `IMPLEMENTATION_PLAN.md` §5.6 | Não iniciada | — |
| 4 — Gestão | "A dona da loja faz o dia a dia com dados reais e aprova" | `IMPLEMENTATION_PLAN.md` §6.2 | Não iniciada | — |
| 5 — Sombra | "Cada diferença em preços, saldos e relatórios está documentada e justificada" | `IMPLEMENTATION_PLAN.md` §7.2 | Não iniciada | — |
| 6 — Virada | "A primeira semana roda estável" | `IMPLEMENTATION_PLAN.md` §8 | Não iniciada | — |

## 4. Registro de decisões do proprietário (REG)

Cada registro tem ID, data, a decisão (literal quando houver texto do proprietário), a fonte e os documentos afetados. Registro não se apaga: uma decisão mudada recebe registro novo que cita o anterior.

| ID | Data | Decisão | Fonte | Afeta |
|---|---|---|---|---|
| REG-01 | 07/11 e 08/11/2026 | Servidor na loja com backup triplo criptografado; C# .NET 10, Avalonia, ASP.NET Core, PostgreSQL e SQLite; Unimake.DFe e OpenAC.Net, ACBrLib como plano B, confirmação no teste da etapa 3. Texto canônico em `ARCHITECTURE.md` §8.1 | H §14 | Toda a especificação |
| REG-02 | 17/12/2026 | Depois do debate técnico, a palavra técnica final é do arquiteto (Claude); escopo, decisões já aprovadas e risco do negócio continuam com o proprietário. *Registro do arquiteto na rodada R1 da revisão; texto não literal* | Conversa de 17/12/2026 (revisão R1) | `GOVERNANCE.md` §1 e §8 |
| REG-03 | 17/12/2026 | Modelo de trabalho: Product Owner (Kleber), IAlead (Claude), IAreview (ChatGPT), IAexec (OpenCode com DeepSeek). "O executor implementa, testa, realiza commits e publica o trabalho no GitHub." "O ChatGPT consulta diretamente o repositório pelo conector GitHub, examina o código, os diffs, os testes e as evidências, e encaminha seu parecer ao Claude." "O Claude tem a palavra técnica definitiva […]. Divergências devem ser resolvidas com evidências técnicas, não pela autoridade nominal do modelo." "A governança deve facilitar o desenvolvimento, não se transformar em um projeto paralelo." | Pedido GOVERNANCE-DESIGN-1 | `GOVERNANCE.md`; `CHATGPT_ROLE.md`; `AGENTS.md`; U3 (hospedagem no GitHub) |
| REG-04 | 17/12/2026 | Dados da loja: "os dados atualizados do mercado serão coletados somente na preparação da virada definitiva. Durante o desenvolvimento e os ensaios, utilizar as cópias existentes, sem interferir na operação do SGM." *Leitura do arquiteto, confirmada pelo proprietário no REG-05: a sombra (E5-01, cerca de duas semanas antes da virada) é o começo da preparação da virada e é quando o proprietário passa a trazer os backups atualizados; os ensaios de restauração, virada e volta (E5-03, E5-04) usam as cópias existentes* | Pedido GOVERNANCE-REVIEW-1 | `GOVERNANCE.md` §4.4; `IMPLEMENTATION_PLAN.md` §1, E5-01; `MIGRATION_SPEC.md` §9.1 e §9.4; `OPEN_QUESTIONS.md` L12 |
| REG-05 | 17/12/2026 | "Aprovo G1 a G6, D6, REG-04, PI-05 e ADR-0025, conforme a especificação v0.2.6." "Autorizo o início da Etapa 0." "Elabore e publique o LOTE-01 conforme a governança estabelecida." "OpenCode com DeepSeek será o executor padrão, Claude será o líder técnico e ChatGPT realizará a revisão independente diretamente sobre o código publicado no GitHub." "Preservar o escopo aprovado e seguir a governança sem solicitar novamente autorizações já concedidas." *Efeitos: a governança v1.1 entra em vigor, com G1 a G6 como recomendados; o Operador passa a ter senha mínima de 6 caracteres (USR-003); a leitura do REG-04 fica confirmada (a coleta de dados atualizados começa na sombra, E5-01); o teto da mensagem isolada da sincronização (PI-05) e o ADR-0025 ficam aprovados; a etapa 0 começa pelo LOTE-01* | Pedido FOUNDATION-1 | `GOVERNANCE.md`; `OPEN_QUESTIONS.md` §2 e §2.1; `DOMAIN_RULES.md` USR-003; `SECURITY.md` §5; ADR-0006, ADR-0010, ADR-0025; `SYNC_PROTOCOL.md` §2.1; `IMPLEMENTATION_PLAN.md`; `docs/tasks/LOTE-01.md` |
| REG-06 | 17/12/2026 | Sobre o GitHub Pro: "Não, mano, nvou assinar isso pra quê, paizão?" "proteação pra que isso, mano? é um app de caixa de mercado" "pode deixar publico vai" *Efeitos: sem plano pago; o repositório passa a ser **público** no GitHub Free, onde a proteção do `main` (`GOVERNANCE.md` §6, item 1) não custa nada; G5 e U3 revistas. Antes da publicação, o nome e a cidade da loja saíram dos documentos, e o repositório público começou sem o histórico anterior. As credenciais continuam como no REG-05. A proteção é ligada na partida pelo IAlead, no navegador do proprietário e a pedido dele; o E0-06a só acrescenta as verificações obrigatórias* | Publicação do LOTE-01 | `GOVERNANCE.md` §17; `OPEN_QUESTIONS.md` U3, G4, G5 e §2.1; `PROJECT_STRUCTURE.md` §1; `SECURITY.md` §9; `IMPLEMENTATION_PLAN.md` E0-06a; `docs/tasks/LOTE-01.md` (E0-06a) |

Decisões pendentes do proprietário: `OPEN_QUESTIONS.md` §2 (D1 a D5, D7, D8, U2 e U4 a U8). G1 a G6, U3 e D6 foram decididas no REG-05; U3 e G5 foram revistas no REG-06.
