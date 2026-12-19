# Histórico de versões da especificação

## Sistema — em desenvolvimento

- E0-01: esqueleto do repositório com um único comando de verificação (`pwsh tools/verify.ps1`) para Windows e Linux.

## v0.2.12 · 19/12/2026 · Notas do IAreview no E0-01 (issue #5)

O IAreview aprovou o PR #4 (E0-01) com duas notas. As duas foram aceitas. Na conferência da ficha (PR #6), o IAreview apontou o PR6-R1-01, também aceito. O E0-02a ainda não começou, então a ficha é corrigida no lugar (`GOVERNANCE.md` §11, item 6). Nenhuma regra, ID ou decisão mudou.

| Ponto | O que mudou | Onde |
|---|---|---|
| PR4-R2-01. Modo dos testes | O `dotnet test` roda no modo Microsoft.Testing.Platform, fixado no `global.json`; a `verify.ps1` reconhece projeto de teste por `IsTestProject` e exige ao menos um teste por projeto | `TESTING.md` §1 |
| PR4-R2-02. `IsTestProject` declarado | Cada projeto de teste declara `<IsTestProject>true</IsTestProject>` no `.csproj`: o IAlead conferiu que o `xunit.v3` 4.0.4 sozinho deixa a propriedade vazia, e o projeto deixaria de rodar sem aviso | `TESTING.md` §1; LOTE-01: regra comum, E0-02a (Ler, item 5, Aceite) |
| PR6-R1-01. Assemblies que a catraca lê | São os dos projetos com `IsTestProject=true`, o mesmo conjunto que o passo `tests` roda; a `verify.ps1` passa os caminhos à ferramenta, que não procura por pasta nem por nome. Um projeto sem a declaração não conta cobertura | `TESTING.md` §1; LOTE-01: regra comum, E0-02a (item 2, item 5, Aceite, invariantes) |

## v0.2.11 · 18/12/2026 · Adendo PR1-R2-03 ao LOTE-01

O IAreview mandou uma nota que não chegou antes da integração do PR #1: os `[Rule]` de exemplo dos testes da catraca ficavam de fora da regra dos exemplos não versionados. O E0-02a ainda não começou, então a ficha é corrigida no lugar (`GOVERNANCE.md` §11, item 6). Nenhuma regra, ID ou decisão mudou.

| Ponto | O que mudou | Onde |
|---|---|---|
| PR1-R2-03. `[Rule]` de exemplo | Ficam fora dos assemblies que a verificação lê: as condições da catraca são testadas com entradas em memória, e a leitura dos metadados, com um assembly compilado pelo teste numa pasta temporária. Nenhum exemplo cita ID real, e a verificação lê todos os assemblies de teste da solução, sem exclusão | LOTE-01: regra comum; E0-02a (item 5 e invariantes) |
| Imutabilidade por ficha | O cabeçalho dizia "imutável depois de iniciado", como se valesse para o lote; vale por ficha, como no `GOVERNANCE.md` §11, item 6 | LOTE-01, cabeçalho |
| Laboratório do E0-P9 | As conferências recebem o conjunto de assemblies; o E0-04 as aplica só ao produto | LOTE-01, E0-P9 (item 1); plano, linha E0-04 (v1.8) |
| `[Rule]` do módulo modelo | O E0-05 cita só ID real que o teste prova, nunca ID fictício | Plano, linha E0-05 (v1.8) |

## v0.2.10 · 18/12/2026 · Segunda rodada do IAreview no LOTE-01

O IAreview revisou o PR #1 na cabeça `912d7f0`, confirmou os cinco pontos da v0.2.9 e apontou dois novos (PR1-R2-01 e PR1-R2-02). Os dois foram aceitos e corrigidos antes de qualquer ficha começar. Nenhuma regra, ID ou decisão mudou.

| Ponto | O que mudou | Onde |
|---|---|---|
| PR1-R2-01. Exemplos de teste versionados | Os exemplos que a verificação deve reprovar (documentos, listas, segredos, CPF e CNPJ, arquivos proibidos) são montados pelo próprio teste numa pasta temporária e nunca versionados; o padrão barrado não aparece literal no código do teste. A varredura e o verificador não ganham exclusão de caminho, e um exemplo de teste nunca entra na lista de números sintéticos | LOTE-01: regra comum; E0-02a (item 5 e invariantes); E0-02b (item 5, invariantes e "Parar se") |
| PR1-R2-02. Modo "documentos" com `.md` lido por teste | PR só de documentos também exige que nenhum arquivo esteja em `src/`, `tests/` ou `tools/`; o aceite do E0-06a ganha o caso de um `.md` em `tests/`, que roda como PR comum | Plano §9.2 (v1.7); LOTE-01, E0-06a (item 1, aceite e invariantes) |

## v0.2.9 · 17/12/2026 · Revisão do LOTE-01 pelo IAreview

O IAreview revisou o PR #1 (cabeça `a474e65`) e apontou cinco pontos no LOTE-01. Todos foram aceitos e corrigidos antes de qualquer ficha começar.

| Ponto | O que mudou | Onde |
|---|---|---|
| 1. Partida da catraca | No PR que cria a lista, a base ainda não tem o arquivo, e só aí a condição (d) não se aplica; a lista inicial precisa ser exatamente a dos IDs sem teste. Condição nova (e): entrada que não é ID definido falha | Plano §9.3; LOTE-01, E0-02a |
| 2. E0-03a depois do E0-02a | O atributo `[Rule]` nasce no E0-02a | LOTE-01 (ordem e E0-03a); plano, linha E0-03 e §2.2 |
| 3. E0-03b depois do E0-03a | Os dois usam o projeto `tests/Mercado.Kernel.Tests`, que nasce no E0-03a | LOTE-01 (ordem e E0-03b) |
| 4. CI de documentos antes das ferramentas | PR só de documentos definido (só `*.md`, sem fonte de IDs); até o E0-02b, o modo "documentos" roda a verificação completa, e nenhum modo passa sem rodar nada | Plano §9.2; LOTE-01, E0-06a e E0-02b |
| 5. Nomes dos testes dos AC-R | Nomes dos testes do lote registrados antes da implementação, como manda o plano §9.3; nenhuma ficha cita AC-R em `[Rule]`, porque cada uma cobre só parte do critério | `TESTING.md` §10 (AC-R14, AC-R24 e AC-R25); LOTE-01 |

## v0.2.8 · 17/12/2026 · Repositório público (REG-06)

O proprietário recusou o GitHub Pro e mandou deixar o repositório público. O registro, com as palavras dele, é o `REQUIREMENTS.md` REG-06.

| Item | O que mudou | Onde |
|---|---|---|
| Repositório público | GitHub Free com repositório público, onde a proteção do `main` é gratuita; U3 e G5 revistas, G4 ajustada | `REQUIREMENTS.md` REG-06; `OPEN_QUESTIONS.md` U3, G4, G5 e §2.1; `GOVERNANCE.md` §17; `PROJECT_STRUCTURE.md` §1 |
| Proteção na partida | A proteção do `main` é ligada na partida; o E0-06a só acrescenta as verificações obrigatórias | `GOVERNANCE.md` §17; plano E0-06a; `docs/tasks/LOTE-01.md` (E0-06a) |
| Nada que identifique a loja | Nome e cidade da loja fora dos documentos; regra nova para manter assim | `SECURITY.md` §9; `AGENTS.md`; `ARCHITECTURE.md`; `CHATGPT_ROLE.md` |

## v0.2.7 · 17/12/2026 · Aprovações do proprietário e LOTE-01 (FOUNDATION-1)

O proprietário aprovou G1 a G6, D6, a leitura do REG-04, o novo limite de mensagem da sincronização (PI-05) e o ADR-0025, e autorizou a etapa 0. O registro, com as palavras dele, é o `REQUIREMENTS.md` REG-05.

| Item | O que mudou | Onde |
|---|---|---|
| Governança | Em vigor desde 17/12/2026; G1 a G6 decididas como recomendado; U3 decidida | `GOVERNANCE.md` (cabeçalho); `OPEN_QUESTIONS.md` §2 e §2.1; `AGENTS.md` (cabeçalho); `PROJECT_STRUCTURE.md` §1 |
| D6 | Operador com senha mínima de 6 caracteres, com as condições que já estavam escritas | `DOMAIN_RULES.md` USR-003; `SECURITY.md` §5; ADR-0010; plano E2-07 e E3-09 |
| REG-04 | Leitura confirmada: a coleta de dados atualizados começa na sombra (E5-01) | `REQUIREMENTS.md` REG-04 e REG-05 |
| PI-05 | Teto da mensagem isolada aprovado, como exige `AGENTS.md` §3, item 6 | ADR-0006; `SYNC_PROTOCOL.md` §2.1 |
| ADR-0025 | Aceito com a aprovação do usuário; `Pct4` e `Actor` entram na tabela de tipos do Kernel, onde faltavam | ADR-0025; `docs/adr/README.md`; `CONTRACTS.md` §3 |
| Ferramentas de teste | xUnit v3, FsCheck, Stryker.NET, Testcontainers, Avalonia.Headless; a de arquitetura sai da E0-P9 | `TESTING.md` §1 |
| Partida do repositório | A especificação entra no commit inicial do IAlead, antes da proteção, e é o único commit fora de PR; até haver CI, só o PR do LOTE-01 e o E0-01 entram sem ele | Plano §3.1 e linha E0-01 |
| LOTE-01 | Sete fichas: E0-01, E0-06a, E0-02a, E0-02b, E0-03a, E0-03b e E0-P9. O E0-02 e o E0-03 viraram duas fichas cada, pelo tamanho | `docs/tasks/LOTE-01.md` |

## v0.2.6 · 17/12/2026 · Preparação para agentes externos e achados do plano (GOVERNANCE-CLOSEOUT-1)

Pedido do usuário com o requisito novo de agentes de IA externos (RQ-16) e os oito achados da revisão independente do plano v1. **Nenhuma linha de código foi escrita;** nenhum agente, servidor MCP ou módulo novo foi especificado para o v1. A resposta item a item está em `revisao/2026-12-17_resposta_plano_e_agentes.md`.

| Item | O que mudou | Onde |
|---|---|---|
| RQ-16 | Requisito do usuário registrado com as palavras dele; fora do v1 | `REQUIREMENTS.md` §2; `ARCHITECTURE.md` §9 |
| ADR-0025 | Preparação para agentes externos: `Actor` explícito em todo comando e na permissão; canal e credencial de integração na auditoria; `Idempotency-Key` em toda escrita; OpenAPI com `operationId`, permissão e erros; nenhum módulo depende de IA; o que a integração futura não pode mudar sem o usuário | `docs/adr/0025-…` (novo); `CONTRACTS.md` §4.1; `DATA_MODEL.md` (`audit`); `MODULES.md` §2.6, §2.9, §5; `SECURITY.md` §5, §7; `TESTING.md` §5; `ARCHITECTURE.md` §8.2; plano E0-03, E0-05, E2-07, E2-09, E2-12 |
| PI-01 | O E0-01 cria só os projetos da etapa 0; os demais nascem com o primeiro PR que precisa deles | Plano E0-01; `PROJECT_STRUCTURE.md` §2 |
| PI-02 | Catraca compara a lista com a da base do PR: ID acrescentado só se a regra for nova no PR | Plano E0-02 e §9.3 |
| PI-03 | Prova reprovada só se resolve com a alternativa provada; alternativa que depende de ambiente externo bloqueia o entregável dependente | Plano §3.3 |
| PI-04 | Novo E2-25, cópia externa mínima (cifra, envio, confirmação relendo o resumo), antes do E2-08; E2-23 e E4-06 passam a usá-la | Plano §4.3, E2-08, E2-23, E4-06, §10.2, §11 |
| PI-05 | Mensagem acima de 256 KB vai sozinha, até o teto de 8 MB (a confirmar na E0-P5, ao menos 10 vezes o maior caso medido); só acima do teto é incompatível. Antes, uma venda grande parava a fila do caixa | `SYNC_PROTOCOL.md` §2.1, §2.5; ADR-0006; `TESTING.md` S10; plano E0-P5; `OPEN_QUESTIONS.md` F13 |
| PI-06 | E3-23 depende de E3-22 | Plano E3-23 |
| PI-07 | A versão 0 das regras fiscais nunca é publicada; o saneamento publica uma versão nova. O ADR-0009 dizia o contrário do `FISCAL_SPEC.md` | Plano E3-24; `FISCAL_SPEC.md` §3.5; ADR-0009 |
| PI-08 | U6 não bloqueia o fechamento da etapa 2; bloqueia o ensaio E5-03 e a produção | Plano §4.4 e §10.2; `OPEN_QUESTIONS.md` U6 |

## v0.2.5 · 17/12/2026 · Revisão da governança (GOVERNANCE-REVIEW-1)

Ajustes pedidos pelo usuário a partir da revisão independente da proposta v0.2.4. **Nenhuma decisão de arquitetura, regra, ADR, critério de aceite ou escopo mudou;** nenhum mecanismo novo de processo foi criado. Nenhuma linha de código foi escrita. Resposta item a item em `revisao/2026-12-17_resposta_governance_review_1.md`.

| Item | O que mudou | Onde |
|---|---|---|
| GOV-01 | O parecer vale para o SHA lido; commit novo invalida a aprovação (a guarda retira o rótulo) e o delta volta à revisão; única exceção, merge do `main` que não toca arquivo do PR | `GOVERNANCE.md` §0, §6, §7.3; `CHATGPT_ROLE.md` §5.1; `AGENTS.md` §3 e §6; plano E0-06b |
| GOV-02 | GitHub Pro ou superior (repositório privado não tem proteção no Free); cada agente com credencial própria sem a permissão Administration; conta do usuário fora do ambiente dos agentes; conferência por 403 no E0-06a | `GOVERNANCE.md` §6 e §17; `OPEN_QUESTIONS.md` G4, G5; plano E0-06a; `PROJECT_STRUCTURE.md` §1; `CLAUDE.md` |
| GOV-03 | Depois da segunda rodada, o que restar vai ao IAlead; o limite não autoriza ignorar defeito, e defeito fora do delta é relatado | `GOVERNANCE.md` §7.3; `CHATGPT_ROLE.md` §7 |
| GOV-04 | APROVADO e APROVADO COM NOTAS: mesmo critério de integração; IMPORTANTE vira issue; o que precisa ser corrigido antes é BLOQUEANTE | `GOVERNANCE.md` §5.3, §7.3, §9; `CHATGPT_ROLE.md` §6; `AGENTS.md` §6 |
| GOV-05 | Enfraquecer verificação, teste ou integração é classe C; caminhos da verificação com piso C; E0-01, E0-02, E0-06a e E0-06b passam a C; linha no modelo de PR | `GOVERNANCE.md` §4, §13; `CHATGPT_ROLE.md` §4; `AGENTS.md` §5; plano §11; `.github/pull_request_template.md` |
| REG-04 | Dados atualizados da loja só na preparação da virada definitiva; desenvolvimento e ensaios com as cópias existentes. Leitura a confirmar: a coleta começa na sombra | `REQUIREMENTS.md` §4; `GOVERNANCE.md` §4.4; plano §1 e E5-01; `MIGRATION_SPEC.md` §9.1 e §9.4; `OPEN_QUESTIONS.md` L12 |
| D6 | Sem divergência técnica (o revisor retirou a objeção); recomendação "Sim", sem exigência nova de senha; o padrão continua 10 até a aprovação | `OPEN_QUESTIONS.md` §2 |
| PI-01 a PI-08 | **Não tratados:** o texto desses achados não chegou ao arquiteto. A autorização da etapa 0 espera por eles | `GOVERNANCE.md` §17, item 5 |

## v0.2.4 · 17/12/2026 · Governança do desenvolvimento (proposta v1)

A pedido do usuário (GOVERNANCE-DESIGN-1), com as lições do projeto GTT. **Nenhuma decisão de arquitetura, regra, ADR, critério de aceite ou escopo mudou;** a baseline continua a v0.2.2. Nenhuma linha de código foi escrita. Justificativa em `revisao/2026-12-17_proposta_governanca.md`.

| O que traz | Onde |
|---|---|
| Papéis (proprietário, IAlead, IAreview, IAexec), fontes canônicas, lote e ficha, classes de risco A/B/C, fluxo de cada tarefa, Git e integração, revisão independente, divergências, estados e prova, testes por custo, comunicação e sessões, desvios e defeitos, Claude como executor de exceção, economia de tokens, mudança da governança | `docs/GOVERNANCE.md` (novo) |
| Requisitos do proprietário nas palavras dele (RQ-01 a RQ-15), portões de etapa, registro das decisões do proprietário (REG-01 a REG-03) | `docs/REQUIREMENTS.md` (novo) |
| Papel, passos, profundidade, formatos, gravidade e rodadas da revisão do ChatGPT | `docs/CHATGPT_ROLE.md` (novo) |
| `CLAUDE.md` que importa o `AGENTS.md`; modelo de PR | `CLAUDE.md`, `.github/pull_request_template.md` (novos) |
| `AGENTS.md` v0.3: o que ler, proibições 13 a 18, "pare e reporte", fluxo de uma tarefa com Git, qualidade dos testes, relatório. Seções e itens antigos mantêm a numeração | `AGENTS.md` |
| Plano v1.1: classe e executor de cada entregável (E0-05 com o Claude), E0-06 dividido em 06a e 06b, CI Windows por classe, riscos do processo | `docs/IMPLEMENTATION_PLAN.md` §1, §3.1, §9.2, §10, §11, §12 |
| U3: hospedagem no GitHub decidida pelo modelo de trabalho; G1 a G6 abertas | `docs/OPEN_QUESTIONS.md` §2 e §2.1 |
| Integração conforme a classe; aprovação do usuário por versão, como na REV54 | `docs/PROJECT_STRUCTURE.md` §1 e §2, `docs/DEPLOYMENT.md` §5 |
| Definição de pronto técnica ligada aos estados do processo | `docs/TESTING.md` §11 |

## v0.2.3 · 17/12/2026 · Plano de implementação (plano v1)

Novo documento [docs/IMPLEMENTATION_PLAN.md](docs/IMPLEMENTATION_PLAN.md), a pedido do revisor no encerramento da revisão ("avançar para o planejamento da implementação e as provas técnicas da etapa 0"). **Nenhuma decisão, regra, ADR ou critério de aceite mudou;** a baseline continua a v0.2.2. Nenhuma linha de código foi escrita.

| O que traz | Onde |
|---|---|
| Etapas (0, 2 a 6) com portões de saída da proposta, dependências entre componentes e caminho crítico | §2 |
| Dez provas técnicas da etapa 0 (F6, F7, F8, F12, F13 e mais cinco), cada uma com critério objetivo e alternativa | §3.2 |
| Cerca de 70 entregáveis pequenos, cada um ligado a regras, ADRs e critérios AC-R ou cenários já existentes | §3 a §8 |
| Testes e CI incrementais, com catraca de rastreabilidade | §9 |
| O que pode começar já × o que espera por D, U, L, C, HML e F | §10 |
| Ficha e encerramento de cada tarefa; riscos do plano; pedidos a fazer já | §11 a §13 |

Fato novo usado no plano (contagem agregada na cópia local, sem dado pessoal): a maior venda do legado tem 169 itens; base da prova F13.

## v0.2.2 · 17/12/2026 · Ajustes finais do CD04 (encerramento da revisão)

O revisor encerrou a revisão independente e aprovou a arquitetura, deixando três uniformizações do CD04 para a implementação. Foram registradas já, para não levar contradições conhecidas ao código. Nenhuma decisão mudou.

| Item | O que mudou | Onde |
|---|---|---|
| Documentos fiscais conflitantes | O importado que disputa série e número fica em `fiscal.document_conflict`, fora do índice único; o gravado recebe `number_conflict`. Se a consulta mostrar que o autorizado é o importado, decisão auditada afasta o gravado (`role = 'displaced'`, guardado, fora do índice) e promove o importado. Nada é apagado | `SYNC_PROTOCOL.md` §2.9; `DATA_MODEL.md` §2.4, §4; `FISCAL_SPEC.md` FIS-INV-1; `TESTING.md` S3 |
| Recuperação contígua × importação administrativa | ADR-0019 e o procedimento de caixa corrompido deixam de dizer "caminho normal" e apontam os dois caminhos | ADR-0019; `BACKUP_RECOVERY.md` §8 |
| Transições de uma venda já existente | Deduplicação separa conteúdo de transição: mesmo conteúdo com transição válida e ainda não aplicada é aplicado; ações diferentes da mesma venda são deduplicadas pelo id do próprio fato, nunca pelo id da venda; importação na ordem de `seq` | `SYNC_PROTOCOL.md` §2.1, §2.9; `TESTING.md` S3 |

## v0.2.1 · 17/12/2026 · Correção de coerência documental (revisão R4)

Origem: `revisao/2026-12-17_parecer_coerencia_v02_R4.md` (CD01 a CD10). Resposta do arquiteto: `revisao/2026-12-17_resposta_arquiteto_R4.md`. **Nenhuma decisão de R01 a R28 foi reaberta, nenhuma tecnologia trocada, nenhum ADR novo.** As mudanças só tornam explícito o que os acordos já implicavam.

| Item | O que mudou | Onde |
|---|---|---|
| CD01 | Posição de leitura (em memória) separada do **cursor ativado** (durável). Com `txComplete = false`, o cursor ativado fica no fim da última transação completa, `(B, 0)`; a área de espera não é durável; reinício relê a transação incompleta inteira. Transações inteiramente filtradas avançam o cursor ativado | `SYNC_PROTOCOL.md` §3.2; `DATA_MODEL.md` §3 (`sync_state`); `TESTING.md` S14, S17 |
| CD02 | Matriz de RPO refeita: perda da loja inteira também para vendas, pagamentos e XML; "~1 h / ~24 h" são metas com envios bem-sucedidos, e o RPO real é a idade da última cópia confirmada; diário só tem RPO zero se uma cópia sobreviver; NF-e separa identificação fiscal (cópia confirmada) de protocolo (HML-1 ou cópia pós-autorização); D1 menciona o movimento comercial | `BACKUP_RECOVERY.md` §1, §8; `SYNC_PROTOCOL.md` §4.5; `FISCAL_SPEC.md` §11; `ARCHITECTURE.md` §7; `OPEN_QUESTIONS.md` D1; `TESTING.md` AC-R04, AC-R16 |
| CD03 | Cópia externa da NF-e confirmada **por versão** do XML e pelo SHA-256 do que será enviado; versão nova espera a própria cópia | `FISCAL_SPEC.md` §11; `DATA_MODEL.md` §2.4; `TESTING.md` Fiscal 19 |
| CD04 | Dois caminhos para o pacote exportado: recuperação contígua (caminho normal) e **importação administrativa de fatos tardios** (`sync.recovery_import`), que preserva o envelope original, não ocupa `inbox`, não avança `watermark`, não responde `duplicate`, não reativa nada e trata duplicidade comercial e fiscal | `SYNC_PROTOCOL.md` §2.8, §2.9 (novo); `DATA_MODEL.md` §2.6; `TESTING.md` S3, S20 |
| CD05 | `sale_item.origin`; nulabilidade explícita do pagamento; documento do legado sem modelo, série ou chave fabricados (ECF, SAT); unicidade fiscal nativa; FK composta garante que o canônico é da mesma venda; identidade de venda local pelo **banco de origem** (`legacy.source_db`), não pelo caixa; número central e local separados | `DATA_MODEL.md` §2.3, §2.4, §2.6, §4; `MIGRATION_SPEC.md` §4, MIG-31; `TESTING.md` AC-R09, AC-R20, AC-R26 |
| CD06 | Nova mensagem `sale.paid_fiscal_pending@1`, gravada ao entrar no estado, com a venda inteira; a saída (`sale.completed` ou `sale.abandoned`) usa o mesmo id e o `sale_content_sha256`; limite declarado: venda ainda aberta só existe no caixa | `SYNC_PROTOCOL.md` §2.1, §6; `DOMAIN_RULES.md` VEN-015; `DATA_MODEL.md` §2.3; `TESTING.md` Fiscal 4, AC-R08 |
| CD07 | Padrões seguros até a aprovação: Operador com 10 até D6; recusar D3 não replica o hash de gestão; recusar D7 não põe chave no servidor. Recusa nunca ativa alternativa menos segura | `OPEN_QUESTIONS.md` §2; `SECURITY.md` §5; `DOMAIN_RULES.md` USR-003, USR-010; `BACKUP_RECOVERY.md` §5; ADR-0010, ADR-0012 |
| CD08 | Manifesto externo **não assinado** e **encadeado**; resumo conferido ≠ prova de restauração; diário e cópias de NF-e seguem a política dos backups e entram na cópia desconectada e no ensaio de perda total | `BACKUP_RECOVERY.md` §2, §4, §8; `SECURITY.md` §7; `CONTRACTS.md` §1; ADR-0012, ADR-0019 |
| CD09 | AC-R25 criado (revisão documental); a matriz de aceite fica autossuficiente; os pareceres ficam só em `revisao/` | `TESTING.md` §10; rastreabilidade |
| CD10 | **Erratas corrigidas** (E3: todas as vendas têm par, 1 casa com Terminal 0; E6: a chave repetida é a mesma venda enviada duas vezes, e há 1 NFC-e série 1). Alocação de séries dentro da **faixa elegível**, fora das excluídas (legado, contingência da `Firma`, reservadas); séries do legado não puxam a contagem; esgotamento = alerta e procedimento | `ERRATA_ANEXOS.md`; `MIGRATION_SPEC.md` §6; `FISCAL_SPEC.md` §4.2; `DATA_MODEL.md` §2.4; ADR-0007, ADR-0019 |
| — | Coerência: limite de paginação da API excetua `sync/changes`; cinco termos novos no glossário | `CONTRACTS.md` §4.1; `GLOSSARY.md` |

Documentos sem mudança nesta versão mantêm o cabeçalho "Versão 0.2".

## v0.2 · 17/12/2026 · Consolidação após as rodadas R1 a R3

Acordos R01 a R28 e complementos da réplica R3; ADRs 0019 a 0023; erratas dos anexos; critérios de aceite; pendências em grupos separados. Mapa: `revisao/2026-12-17_rastreabilidade_v02.md`.

## v0.1 · 17/12/2026 · Primeira versão

Preservada em `revisao/snapshot-v0.1/`.
