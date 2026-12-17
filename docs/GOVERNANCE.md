# Governança do desenvolvimento

Versão 1.2 · 17/12/2026 · **Em vigor desde 17/12/2026**, aprovada pelo proprietário com G1 a G6 como recomendado (`REQUIREMENTS.md`, REG-05); na v1.2, repositório público no lugar do GitHub Pro (G5, REG-06) · Inclui os ajustes GOV-01 a GOV-05 da revisão do IAreview. As escolhas do proprietário estão marcadas **[G1]** a **[G6]** no texto e registradas em `OPEN_QUESTIONS.md` §2.1.

Este documento é a fonte única do **processo**: quem faz o quê, como uma tarefa anda da ficha até o ramo principal, o que conta como prova e como se resolvem desvios e divergências. Regras de **código** estão em `AGENTS.md`; o **método de revisão** do ChatGPT, em `CHATGPT_ROLE.md`; a **sequência** da obra, em `IMPLEMENTATION_PLAN.md`. Nada aqui muda arquitetura, escopo, regra de negócio ou ADR.

## 0. Princípios

1. **O GitHub é a verdade.** O que não está publicado não existe; o que não passou no CI do SHA da cabeça do PR não está testado; o que não está no `main` não está integrado. Relato de agente é indicação, nunca prova (§9).
2. **Uma fonte por assunto** (§2). Os outros documentos apontam para ela; não repetem.
3. **Esforço proporcional ao risco.** A classe da tarefa (§4) decide quem executa, quem revisa, com que profundidade e quem integra.
4. **Uma autorização por etapa.** A ordem do proprietário de iniciar uma etapa autoriza levar cada tarefa dela até a integração. Ninguém pede de novo o que já foi autorizado.
5. **Revisão por PR, nunca por commit;** o parecer vale para o SHA que o revisor leu; no máximo duas rodadas, e o que restar vai ao IAlead; achado que bloqueia precisa de base escrita ou de cenário concreto de falha (§7.3).
6. **A governança é pequena e tem dono.** Só muda com a aprovação do proprietário, e cada etapa termina cortando o que não serviu (§16).

## 1. Papéis e limites

| Papel | Quem | Faz | Não faz |
|---|---|---|---|
| **Proprietário (PO)** | Kleber (nos demais documentos, "o usuário") | Decide requisitos, prioridades, escopo e aceitação de risco do negócio; autoriza o início de cada etapa; responde as decisões D, U e G e leva as perguntas à loja e ao contador; encaminha as mensagens entre os agentes (§12); aceita cada etapa; aprova cada versão para a loja; executa as operações com dado real e com o mundo real (§4.4); aprova mudanças desta governança | Aprovar código PR a PR **[G1]**; revisar diff; decidir questão técnica |
| **IAlead** | Claude (Claude Code, na pasta do repositório) | Arquitetura, ADRs e especificação; decompõe o plano em lotes e fichas e classifica as tarefas; decide os PRs de classe C, as escalações e as divergências; investiga problemas difíceis; interpreta as provas técnicas; fecha lotes e etapas. **Tem a palavra técnica final, com evidência** (§8) | Executar tarefa de rotina (exceções no §14); revisar PRs A e B que não lhe forem escalados; decidir produto; aceitar risco do negócio |
| **IAreview** | ChatGPT (projeto Mercado, conector GitHub) | Revisão técnica independente do código publicado: correção, aderência às regras e à arquitetura, qualidade dos testes, documentação; conferência das fichas C contra a especificação; investigação de defeitos; identificação de riscos; auditoria de aceite e de coerência documental no fim de cada etapa. Método em `CHATGPT_ROLE.md` | Escrever o código; criar regra, exigência ou cerimônia; reabrir ADR ou decisão registrada sem evidência nova; pedir reexecução sem motivo; decidir produto |
| **IAexec** | OpenCode com DeepSeek | Executa a ficha: testes, código, documentos afetados; commit, push e PR; responde e corrige os achados; integra os PRs que a classe permite (§4.3). Decide detalhes de implementação dentro da ficha | Ampliar escopo; mudar regra, contrato, ADR, ficha ou esta governança; integrar PR de classe C; declarar pronto sem CI verde |

## 2. Fontes canônicas

| Assunto | Fonte única | Observação |
|---|---|---|
| Regras de negócio, arquitetura, contratos, dados, fiscal, sincronização, migração, segurança, backup, testes | Documentos de `docs/` com IDs estáveis; ADRs em `docs/adr/` | Como na especificação v0.2.2 |
| Requisitos do proprietário, situação dos portões de etapa, decisões do proprietário | `docs/REQUIREMENTS.md` | Sem situação regra a regra (ver abaixo) |
| Pendências (decisões, loja, contador, homologação, fatos, hipóteses) | `docs/OPEN_QUESTIONS.md` | Decidida, a pendência aponta para o registro do `REQUIREMENTS.md` |
| Sequência, entregáveis, provas, classe de cada entregável | `docs/IMPLEMENTATION_PLAN.md` | Muda por PR do IAlead |
| Processo (este documento) | `docs/GOVERNANCE.md` | Muda só com o PO |
| Regras para quem escreve no repositório | `AGENTS.md` | O OpenCode lê sozinho; o `CLAUDE.md` importa |
| Método, formatos e gravidade da revisão | `docs/CHATGPT_ROLE.md` | Cópia nos arquivos do projeto do ChatGPT |
| Ordens de trabalho | `docs/tasks/LOTE-NN.md` | Imutáveis depois de iniciadas |
| Relatório de cada tarefa | Corpo do PR, pelo modelo `.github/pull_request_template.md` | |
| Situação das tarefas | GitHub: PRs, CI, `main` | Nunca escrita à mão em documento |
| Cobertura das regras | `artifacts/rules-matrix.md`, gerado pela verificação (E0-02) | |
| Defeitos e dívidas técnicas | Issues do GitHub (rótulos `defeito`, `divida`) | |
| Decisão técnica pequena | Comentário "Decisão técnica" no PR | Se outros devem seguir, vira documento ou ADR |
| Definição de pronto técnica | `TESTING.md` §11 | Estados do processo no §9 |

## 3. Unidades de trabalho e granularidade

| Unidade | O que é | Quem decide |
|---|---|---|
| **Etapa** | Etapas 0 e 2 a 6 de `IMPLEMENTATION_PLAN.md` §2.1, cada uma com portão de saída | PO autoriza o início e aceita o fim |
| **Lote** | 3 a 8 tarefas que o IAlead libera juntas em `docs/tasks/LOTE-NN.md`, terminando num ponto em que vale replanejar com o que se aprendeu. É a unidade de trabalho do IAlead | IAlead |
| **Tarefa** | Uma ficha, um assunto, um módulo dono, **um PR**. Cabe numa sessão do executor. Orientação: até ~400 linhas de código de produção alteradas (testes, documentos e gerados fora da conta); acima disso, dividir (`E3-08a`, `E3-08b`) | IAlead, na ficha |
| **Commit** | Passo pequeno que compila, dentro do PR | IAexec |

Um entregável do plano vira de 1 a 3 tarefas. Uma tarefa nunca junta assuntos para "aproveitar a revisão".

## 4. Classes de risco

### 4.1 Definição

| Classe | Quando | Exemplos |
|---|---|---|
| **C — crítica** | Um erro pode perder ou corromper venda, dinheiro, documento fiscal ou dado migrado, ou abrir falha de segurança, e um teste comum talvez não perceba; ou a mudança decide o que a verificação, os testes e a integração conferem | Kernel, finalização, máquinas fiscais, séries, sincronização, fatos, migrações de banco, regras e conferência da migração, backup, atualização, segredos e autenticação; `verify.ps1`, CI, guarda, catraca, analisadores, permissões dos agentes |
| **B — padrão** | Função com regra de negócio fora do núcleo crítico | Catálogo, clientes, relatórios, telas com regra, impressão, aparelhos, roteiros de instalação |
| **A — rotina** | Sem regra de negócio nova e sem mudar comportamento de produção | Documento sem mudança de regra, texto de tela, esqueleto vazio, refatoração fora de C com testes intactos, teste novo fora de C, atualização de pacote sem mudança de comportamento |

### 4.2 Classe mínima pelos caminhos

| Classe mínima | Caminhos |
|---|---|
| C | `src/Kernel/`; módulos `Sales`, `Payments`, `FiscalDocuments` e `Tax`; `Adapters/Mercado.Persistence.Terminal`, `Mercado.Sync.*` e `Mercado.Backup`; `Tools/Mercado.Tools.LegacyMigration`; `contracts/sync/`, `contracts/fiscal/` e `contracts/release/`. **Verificação e integração:** `.github/workflows/`, `tools/verify.ps1` e o que ele chama, `tests/rules-without-tests.txt`, `Directory.Build.props`, `.editorconfig`, configuração do Stryker, `opencode.json`, `AGENTS.md`, `CLAUDE.md`, `docs/GOVERNANCE.md` e `docs/CHATGPT_ROLE.md` |
| B | Os demais caminhos de `src/`, `deploy/` e `tools/`; testes de área C sem mudança de produção |
| A | `docs/` sem mudança de regra; testes fora de área C; textos e recursos de tela |

**Enfraquecer a verificação é sempre C**, em qualquer caminho e tamanho: tirar ou afrouxar teste, asserção, passo da `verify.ps1`, analisador, aviso, limite, item da catraca, regra da guarda ou permissão de agente tem revisão crítica antes da integração (§7) e decisão do IAlead. O executor não decide isso sozinho: é parada (§13, item 1).

A tabela é um piso grosseiro, para que nenhuma mudança crítica passe como rotina; a classe real de cada entregável está em `IMPLEMENTATION_PLAN.md` §11 (por exemplo, `Identity`, `Persistence.Server` e `Tools.Admin` têm piso B, mas seus entregáveis de segurança, de fatos e de restauração são C). O IAlead define a classe na ficha, **nunca abaixo da mínima**; na dúvida, a maior. Documento que muda regra tem a classe da área da regra. PR que toca caminho de classe maior que a declarada é reclassificado (o IAreview aponta; a guarda do §6, item 7 bloqueia).

### 4.3 O que muda com a classe

| | A | B | C |
|---|---|---|---|
| Ficha | A linha do plano basta, ou ficha curta | Ficha | Ficha com invariantes e bordas; conferida pelo IAreview antes da execução (§5.1) |
| Executor | IAexec | IAexec | IAexec (IAlead só no §14) |
| Testes | Os existentes, mais o que mudar | Unidade e integração da regra | Testes antes do código; propriedade, queda e cenários quando aplicáveis; mutação no noturno |
| Revisão do IAreview | Por lote, depois da integração **[G2]** | Antes da integração, completa | Antes da integração, completa e adversarial |
| Quem recebe o parecer | — | IAexec **[G3]** | IAlead |
| Quem integra | IAexec, com CI verde | IAexec, com parecer que aprova o SHA da cabeça (§7.3) **[G3]** | IAlead |
| CI no Windows | Não (roda no `main`) | Sim | Sim |

### 4.4 Operações com dado real e com o mundo real

Rodada real da migração (E2-22), homologação (E3-21), aceitação física (E3-23), saneamento com o contador (E3-24), sombra e ensaios (etapa 5) e virada (etapa 6) **não são PRs de código**. O PO executa, ou deixa executar na máquina dele por roteiro; **nenhum agente recebe dado real, certificado ou segredo** (`AGENTS.md` §3); o que um agente lê são relatórios agregados, sem dado pessoal. **Dados atualizados da loja só são coletados na preparação da virada definitiva;** até lá, inclusive nos ensaios, usam-se as cópias existentes, sem interferir na operação do SGM (`REQUIREMENTS.md`, REG-04). O registro (ambiente, versões, comando, números, decisões) entra num PR de documentação, e o IAreview o audita no portão da etapa.

## 5. Fluxo de uma tarefa

### 5.1 Antes: o lote

1. O IAlead escreve `docs/tasks/LOTE-NN.md` (cabeçalho com objetivo, ordem e paralelismo; uma ficha por tarefa) num PR de documentação, que ele mesmo integra com CI verde.
2. Se o lote tem ficha C, antes da integração o IAreview confere essas fichas contra os documentos canônicos (requisito reduzido, ausente ou excedido), numa rodada só.
3. Integrado o lote, a autorização da etapa basta: o PO manda o IAexec executar a próxima ficha.

### 5.2 Execução

O IAexec segue `AGENTS.md` §6: branch do `main`, testes, código, commits pequenos com push, PR em rascunho no primeiro push, `verify.ps1` uma vez no fim, PR pronto com o relatório.

### 5.3 Revisão e integração

| Classe | Caminho |
|---|---|
| A | CI verde → o IAexec integra. O IAreview revisa no fim do lote (§5.5) |
| B | CI verde → PO pede a revisão → parecer → PO cola no IAexec → APROVADO ou APROVADO COM NOTAS: abre as issues das notas e integra o SHA aprovado; CORRIGIR: corrige e pede a rodada 2; algo aberto depois da rodada 2, divergência ou ESCALAR: IAlead |
| C | CI verde → revisão completa e adversarial → parecer → PO cola no IAlead → o IAlead integra, devolve com ficha de correção ou assume (§14) |

Enquanto um PR B ou C espera, o IAexec segue para a próxima ficha independente (limite no §6, item 6).

### 5.4 Depois da integração

Branch apagado; o que ficou para depois vira issue (§13); próxima ficha.

### 5.5 Fim do lote

O IAreview revisa de uma vez os PRs A integrados no lote e confere, pelos PRs, que cada B e C integrado no lote tinha parecer que aprovava o SHA integrado. O IAlead fecha o lote no cabeçalho do próximo, em até 15 linhas: PRs integrados, desvios, achados abertos (issues), ajustes ao plano.

### 5.6 Fim da etapa

1. IAreview: auditoria de aceite (`REQUIREMENTS.md` §2 e §3 contra a evidência) e revisão de coerência documental (AC-R25).
2. IAlead: relatório de fechamento (critérios do plano, provas, pendências que passam adiante).
3. PO: aceita ou devolve. O PR de aceite muda o portão em `REQUIREMENTS.md` §3 e traz a retrospectiva (§16).

### 5.7 Modelo da ficha

```
## <ID> — <título>
Classe: A|B|C · Executor: IAexec|IAlead · Branch: <tipo>/<ID>-<slug> · Depende de: <IDs ou —>
Objetivo: <1 a 3 linhas: o comportamento que passa a existir>
Ler: <seções e regras exatas; nada além>
Fazer: <itens>
Não fazer: <limites; o que fica para outra ficha>
Aceite: <comportamentos observáveis e testes; IDs [Rule] e AC-R cobertos>
Invariantes e bordas: <obrigatório em C>
Pendências: <IDs de OPEN_QUESTIONS e o "até decidir" a seguir>
Parar se: <condições próprias da tarefa, além de AGENTS.md §5>
```

A ficha aponta para a regra; não a reescreve. Uma ficha que resume uma regra com palavras próprias é exatamente onde nasce o requisito reduzido.

## 6. Git, PR e integração

1. **`main` protegido:** só por PR; verificações obrigatórias verdes no SHA da cabeça (Linux sempre; Windows em B e C); histórico linear; sem push forçado; sem exceção para administrador. O PO configura **[G5]**; nenhuma credencial de agente consegue desligar isso (§17, item 2).
2. **Branches:** `feat/<ID>-<slug>`, `fix/<issue>-<slug>`, `docs/<assunto>`, `spike/<ID>-<slug>`, `lote/LOTE-NN`. Sempre a partir do `main` atualizado; vida curta (dias); um PR por branch; pilha de PRs só quando a ficha mandar.
3. **Commits:** pequenos e compiláveis; mensagem em português começando pelo ID (`E0-03: adiciona Money e arredondamento`).
4. **Push:** a cada passo que compila e sempre antes de encerrar a sessão. **Nenhuma sessão termina com commit não publicado.** Para atualizar com o `main`, `git merge origin/main` no branch; **sem push forçado em PR aberto**, porque o revisor perde a referência do SHA.
5. **PR:** título `<ID>: <resumo>`; corpo pelo modelo; rótulo `classe-A`, `classe-B` ou `classe-C`; em rascunho até a verificação local passar.
6. **Integração:** *squash*, com o título como mensagem; branch apagado. Quem integra: §4.3. No máximo **3 PRs B ou C esperando revisão**; acima disso o IAexec não abre outro e avisa.
7. **Guarda de integração** (E0-06b): o CI calcula a classe mínima pelos caminhos e falha se o rótulo for menor; em B e C exige o rótulo `revisao-aprovada`, posto por quem recebeu o parecer que aprova e colou o parecer no PR; em C, também `decisao-ialead`; a cada push novo, retira esses rótulos (§7.3, item 3). Se custar mais que um PR pequeno, fica só a regra escrita.
8. **`main` vermelho:** tudo para; corrigir ou reverter o PR culpado vem antes de qualquer integração. Reverter é melhor que consertar às pressas.
9. **Versões para a loja:** só o PO aprova e publica (`DEPLOYMENT.md` §5); etiqueta `vX.Y.Z` no `main`. A política de correção em produção é escrita antes da etapa 6.

## 7. Revisão independente

### 7.1 O que é revisado e quando

PRs B e C antes da integração; PRs A por lote, depois; fichas C antes da execução; registros de operação e de provas técnicas no portão; a etapa inteira na auditoria de aceite.

### 7.2 Método

Passos, profundidade por classe, formatos do parecer, gravidade e vereditos: `CHATGPT_ROLE.md` §3 a §6.

### 7.3 Regras que valem para todos

1. Achado **BLOQUEANTE** cita a base (ID de regra, ADR, seção da especificação, item de `AGENTS.md`) ou descreve um cenário concreto de falha (entrada → resultado errado). Sem isso, é SUGESTÃO.
2. **SUGESTÃO** nunca bloqueia e não exige resposta.
3. **O parecer vale para o SHA que o revisor leu.** Integra-se esse SHA. Commit novo depois do parecer invalida a aprovação (a guarda retira o rótulo) e o delta volta à revisão como a rodada seguinte. Única exceção: merge do `main` que não toca nenhum arquivo do PR; quem integra confere que nenhum arquivo listado por `git diff --name-only <sha aprovado> HEAD` é do PR, declara isso no PR e repõe o rótulo. Depois de aprovado, o IAexec só atualiza com o `main` se o GitHub acusar conflito.
4. **Duas rodadas por PR; o que restar vai ao IAlead.** A segunda confere os itens da primeira e o delta desde o SHA revisado. BLOQUEANTE aberto ou contestação mantida depois dela, ou mudança depois de um APROVADO da rodada 2, vão ao IAlead: ele integra com Decisão técnica (§8), devolve com ficha de correção e confere a correção ele mesmo, ou assume (§14). **O limite encerra a discussão, não o defeito:** BLOQUEANTE nunca se ignora por falta de rodada, e defeito visto fora do delta na rodada 2 é relatado.
5. O revisor lê o código publicado, não o relatório; o que não conseguir ver, declara como "não verificado".
6. Quem recebe o parecer cola o texto como comentário do PR (`gh pr comment`) antes de agir. O parecer fica no GitHub.
7. A resposta a cada BLOQUEANTE e IMPORTANTE também vai como comentário: CORRIGIDO (com o commit), CONTESTADO (com a evidência), ESCLARECIDO ou, só para IMPORTANTE, ISSUE #n.
8. **APROVADO e APROVADO COM NOTAS se integram pelo mesmo critério:** nenhum BLOQUEANTE aberto, CI verde no SHA aprovado, rótulo posto. Cada IMPORTANTE vira issue antes da integração; corrigi-lo no mesmo PR é mudança depois do parecer (item 3). Se o revisor acha que algo precisa ser corrigido antes de integrar, o achado é BLOQUEANTE e o veredito é CORRIGIR.

## 8. Divergências

1. **IAexec × IAreview:** o IAexec contesta com evidência; na rodada 2 o IAreview mantém ou retira; se mantiver, decide o IAlead (§7.3, item 4).
2. **IAreview × IAlead:** o IAlead responde cada BLOQUEANTE com evidência técnica (teste e resultado, trecho de código, seção da especificação, medição). O IAreview pode manter uma vez, **com evidência nova**. O IAlead decide e registra a **Decisão técnica** no PR, em até 10 linhas: achado, decisão, evidência, risco residual. Se a decisão muda arquitetura, vira ADR. Vale a evidência, não o nome do modelo: decisão contrariada depois por teste ou incidente é reaberta sem cerimônia.
3. **Risco do negócio:** se o risco residual atinge venda, dado, fiscal ou segurança, o IAreview marca **RISCO PARA O PROPRIETÁRIO** no parecer e o PO decide se aceita o risco ou exige a correção. A palavra técnica do IAlead não inclui aceitar risco do negócio (`REQUIREMENTS.md`, REG-02).
4. **Decisão fechada não se reabre sem evidência nova:** ADR aceito, registro do proprietário e Decisão técnica de PR.

## 9. Estados, prova e definição de pronto

| Estado | Significa | Prova |
|---|---|---|
| **Entregue** | PR fora do rascunho, relatório preenchido, CI verde no SHA da cabeça | O PR e a execução do CI |
| **Revisado** | Parecer APROVADO ou APROVADO COM NOTAS **sobre o SHA da cabeça**, com as notas IMPORTANTE em issue (§7.3, itens 3 e 8) | Comentário do parecer no PR |
| **Integrado** | Commit no `main` | O `main` |
| **Aceito** | Etapa aceita pelo PO | `REQUIREMENTS.md` §3, com o link |

- **"Concluído", em qualquer mensagem, quer dizer Integrado** e vem com o número do PR.
- Um PR só fica Entregue se também cumprir `TESTING.md` §11 (pronto técnico), o escopo da ficha (nada faltando nem sobrando) e os documentos afetados no mesmo PR.
- **É prova:** PR, SHA e diff no GitHub; CI no SHA da cabeça; artefatos do CI (como a matriz de regras); para prova técnica ou medição fora do CI, o registro no PR com ambiente, versões, comando e números; para operação com dado real, o relatório agregado.
- **Não é prova:** "funcionou aqui", resumo de agente, verde num SHA anterior, verde só local quando existe CI.

## 10. Testes proporcionais ao risco e ao custo

### 10.1 O que testar

Pela classe (§4.3). As regras de qualidade estão em `AGENTS.md` §8: comportamento e não texto do código; teste que falharia se a regra fosse violada; correção de defeito com teste que falha antes; sem duplicar teste existente; nunca fixar comportamento errado como esperado.

### 10.2 Quando rodar

| Quem | O quê | Quando |
|---|---|---|
| IAexec | Testes do projeto afetado | Durante o trabalho |
| IAexec | `pwsh tools/verify.ps1` completo | Uma vez, antes de tirar o PR do rascunho |
| CI Linux | `verify.ps1` | Todo push em PR pronto; em rascunho, só compilação e unidade |
| CI Windows | `verify.ps1` | PRs B e C, cada integração no `main` e o noturno |
| Noturno | Mutação nos núcleos puros, propriedade ampliada, sincronização longa | Toda noite em que o `main` mudou; antes de cada versão |
| Versão candidata | Desempenho e aceitação reduzida | `DEPLOYMENT.md` §5 |
| IAlead e IAreview | Nada por rotina | Só para investigar uma divergência concreta |

### 10.3 Economia

- Execução superada por um push novo é cancelada; PR só de documentos roda só o verificador de documentos e a varredura de segredos.
- Sem reexecução sem mudança; uma única reexecução por falha de infraestrutura, anotada no PR.
- Suíte completa nunca como ritual. Suíte pesada é dividida ou paralelizada, nunca pulada (`IMPLEMENTATION_PLAN.md` §9.2: PR abaixo de ~20 minutos).
- O custo do CI é medido no E0-06 **[G4]**; se o plano do GitHub apertar, o Windows sai dos PRs B e fica no `main` e no noturno, nunca dos PRs C.

## 11. Documentação e rastreabilidade

1. **Um assunto, uma fonte** (§2). Outro documento aponta; não repete nem resume regra.
2. **O documento muda no mesmo PR que o comportamento.** Documento que contradiz o código é defeito, com a prioridade da área.
3. **Nenhuma prosa de situação.** Nenhum documento diz que uma tarefa está "feita", "pronta" ou "em andamento": isso é o GitHub. Única exceção: os portões em `REQUIREMENTS.md` §3, mudados só pelo PR de aceite da etapa, com o link da prova.
4. **IDs estáveis,** nunca reaproveitados: regras e critérios (`DOMAIN_RULES.md`, `TESTING.md` §10), entregáveis (`IMPLEMENTATION_PLAN.md`), pendências (`OPEN_QUESTIONS.md`), registros do proprietário (`REQUIREMENTS.md`).
5. **Decisões:** de produto, no registro do `REQUIREMENTS.md` §4; de arquitetura, em ADR; técnica pequena, como Decisão técnica no PR.
6. **Fichas são ordens, não situação:** imutáveis depois de iniciadas; correção é ficha nova ou adendo datado no lote seguinte.
7. A verificação confere referências entre documentos (E0-02); o IAreview confere a coerência no fim de cada etapa (AC-R25).

## 12. Comunicação e continuidade

### 12.1 Mensagens

O PO é o roteador. As mensagens são curtas porque o conteúdo está no repositório.

| De → para | Mensagem |
|---|---|
| PO → IAexec | `PARA: IAexec — nova sessão · Execute <ID> de docs/tasks/LOTE-NN.md.` ou `… Retome <ID>; o estado está no PR #<n>.` |
| IAexec → PO | Última linha da sessão: `ENTREGA <ID> · PR #<n> · head <sha7> · CI <verde\|vermelho\|rodando> · classe <X> · próximo: <revisão IAreview \| integrado \| bloqueio>` |
| PO → IAreview | `Revise o PR #<n>.` · `Rodada 2 do PR #<n>.` · `Revisão do lote LOTE-NN.` · `Confira as fichas C do PR #<n>.` · `Investigue a issue #<n>.` · `Auditoria de aceite da etapa <N>.` |
| IAreview → PO | Resposta que começa com `ENCAMINHAR PARA: IAexec \| IAlead \| PO`, pronta para colar |
| PO → IAlead | `PARA: IAlead · <parecer colado>` · `Bloqueio no PR #<n>.` · `Próximo lote.` |

### 12.2 Sessões

- **IAexec:** uma sessão nova por tarefa (contexto pequeno e barato). O estado entre sessões é o PR (seção "Andamento" do corpo).
- **IAreview:** uma conversa por lote ou por etapa. Começa lendo `docs/CHATGPT_ROLE.md` no `main`; a memória da conversa nunca é a situação.
- **IAlead:** uma sessão do Claude Code por lote ou por etapa. Perto de ~70% do contexto, avisa e escreve a passagem no cabeçalho do próximo lote.

### 12.3 Língua

Português com o PO, nos documentos, PRs, commits e pareceres; código em inglês (ADR-0013).

### 12.4 Cópia do papel do ChatGPT

A cópia de `CHATGPT_ROLE.md` nos arquivos do projeto do ChatGPT acompanha a versão do repositório. Quando o arquivo mudar, o PO troca a cópia; o IAreview avisa se as versões diferirem e segue a do repositório.

## 13. Desvios, bloqueios, defeitos e escopo

1. **Desvio (DV):** adaptação pequena que preserva a intenção da ficha (nome, local de arquivo, divisão de classe auxiliar, teste a mais). O IAexec segue e registra `DV-n` no PR com o porquê. **Não é desvio, é parada:** mudar comportamento, regra, contrato ou esquema além da ficha, ampliar escopo ou enfraquecer teste ou verificação. Enfraquecimento aceito pelo IAlead segue como classe C (§4.2).
2. **Bloqueio:** condições em `AGENTS.md` §5. O IAexec deixa o PR em rascunho com a seção BLOQUEIO (o quê, por quê, opções) e para. Questão técnica vai ao IAlead; produto, dado, loja ou contador, ao PO, que pode pedir as opções ao IAlead. Duas abordagens diferentes sem sucesso no mesmo obstáculo já são bloqueio.
3. **Defeito:** issue com rótulo `defeito` e gravidade.
   - **S1** — venda bloqueada, perda ou corrupção de dado, erro fiscal, falha de segurança, `main` vermelho: o lote para e a correção vem primeiro.
   - **S2** — função errada com contorno: entra no próximo lote.
   - **S3** — menor: fila.

   Quem acha abre a issue (o IAreview, pelo PO). Correção em `fix/<n>-…`, com a classe da área e com teste que falha sem a correção. S1 ou classe C passam pelo IAlead; as demais vão direto ao IAexec, com a issue como ficha.
4. **Dívida técnica:** issue com rótulo `divida`, citada no PR que a criou. Nunca `TODO` solto no código.
5. **Mudança de escopo** (função nova ou retirada, regra ou critério de aceite alterado): só o PO decide. O IAlead descreve o impacto em até 10 linhas (o que muda, entregáveis afetados, risco). Decidida, entra no registro (`REQUIREMENTS.md` §4); a especificação muda primeiro, o código depois. Achado de revisão que pede função nova é SUGESTÃO ao IAlead.
6. **Contradição** entre documentos, ou entre documento e código: defeito de documentação. Se afeta a tarefa, o IAexec para; o IAlead corrige a fonte canônica.

## 14. Claude como executor (exceção)

O IAlead executa uma tarefa só quando uma destas condições vale, e anota o motivo na ficha:

1. **Molde:** código que os agentes vão copiar. Hoje, só o E0-05 (módulo modelo).
2. **Falha repetida:** o IAexec falhou duas vezes na mesma tarefa (dois ciclos sem resolver o mesmo BLOQUEANTE, ou CI vermelho sem diagnóstico) **e** o IAlead conferiu que a ficha está certa. Se a ficha estava errada, ele a reescreve e devolve ao IAexec.
3. **Diagnóstico difícil:** defeito S1, ou de concorrência, durabilidade ou sincronização, sem causa conhecida depois da investigação do IAexec ou do IAreview. O IAlead diagnostica; a correção volta ao IAexec quando a causa estiver clara, salvo se for pequena.
4. **Repasse mais caro que a execução:** mudança de até ~30 linhas em que escrever a ficha custa mais que fazer, como ajuste na especificação ou correção pontual achada ao decidir um PR C.

Interpretar uma prova técnica e atualizar o ADR é papel normal do IAlead, não execução: a medição é do IAexec.

Quando o IAlead executa, valem as mesmas regras de branch, PR e CI, e a revisão independente da classe: em B e C, a integração exige o APROVADO do IAreview ou, em divergência, a Decisão técnica registrada (§8). Teto orientativo: ~10% dos PRs de uma etapa, informado na retrospectiva **[G6]**.

## 15. Economia de modelos e de tokens

- **IAexec:** uma sessão por tarefa; lê a ficha, o `AGENTS.md` e só o que a ficha manda; mostra resultado resumido (testes que falharam e as linhas que importam), nunca log inteiro.
- **IAreview:** lê o diff, os arquivos tocados e as regras citadas; profundidade pela classe; achados curtos, sem recontar o código.
- **IAlead:** trabalha por lote; lê pareceres e relatórios e abre o diff só onde a decisão de um PR C exige; usa subagentes de modelo menor para buscas e conferências mecânicas; não reexecuta suítes.
- **PO:** mensagens do §12.1.
- **Sem cerimônia:** sem revisão por commit, sem autorização repetida, sem reexecução sem mudança, sem relato de contexto em toda mensagem (só perto do limite).

## 16. Mudança desta governança

1. Só o PO muda este documento; o IAlead propõe por PR.
2. **Retrospectiva** em cada portão de etapa, em até 10 linhas no PR de aceite: regra que custou e não pegou defeito nem evitou risco é proposta para remoção; regra nova só com incidente ou risco concreto.
3. **Teto de tamanho:** `AGENTS.md`, este documento e `CHATGPT_ROLE.md` somam no máximo ~700 linhas. Ferramentas de governança: só a `verify.ps1` (com catraca de regras, verificador de documentos e varredura de segredos) e a guarda de integração. Qualquer outra precisa do PO.
4. **Nunca:** revisão por commit, prosa de encerramento, registro de situação escrito à mão, orçamento de tamanho por arquivo, teste que fixa texto do código, pedido repetido de autorização.

## 17. Implantação (uma vez, antes do E0-01)

1. O PO aprova este documento e decide G1 a G6.
2. O PO cria o repositório no GitHub, **público** (`REQUIREMENTS.md`, REG-06), e configura a proteção do §6, item 1 **[G4, G5]**:
   - **Plano:** GitHub Free. No repositório público a proteção de branch é gratuita; no privado ela exigiria o GitHub Pro, que o PO recusou (REG-06). Por ser público, nada que identifique a loja ou seus clientes entra no repositório (`SECURITY.md` §9).
   - **Credenciais dos agentes:** o PO é o único administrador e administra pelo navegador. Cada agente usa credencial própria, limitada a este repositório e **sem a permissão Administration** (a que altera proteções): um token de acesso fino para o OpenCode e outro para o Claude Code (no ambiente dele, `GH_TOKEN`, com o `git` autenticado pelo mesmo token via `gh auth setup-git`). A conta do PO não fica autenticada no `gh` nem no gerenciador de credenciais do Git do ambiente onde os agentes rodam. O conector do ChatGPT é instalado só neste repositório, sem Administration.
   - **Conferência no E0-06a:** com cada token de agente, `gh api repos/<dono>/<repo>/branches/main/protection` responde 403; o resultado vai no PR.
3. A pasta local do repositório fica **fora de `D:\Projetos\Mercado`**, que guarda arquivos originais do servidor e nunca recebe escrita.
4. O PO coloca `CHATGPT_ROLE.md` nos arquivos do projeto Mercado no ChatGPT.
5. Os achados do IAreview sobre o `IMPLEMENTATION_PLAN.md` (PI-01 a PI-08) estão resolvidos no plano, com a resposta a cada um em `revisao/`.
6. O PO autoriza a etapa 0; o IAlead publica o LOTE-01.

**Partida:** antes de existir CI, o E0-01 (classe C, porque cria a verificação) é revisado pelo IAreview e integrado pelo IAlead depois de rodar a `verify.ps1` uma vez na própria máquina; o E0-06a (CI básico e proteção do `main`) vem logo em seguida.
