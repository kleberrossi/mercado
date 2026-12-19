# Especificação técnica e arquitetural — sistema novo do Mercado

**Versão 0.2.12 · 19/12/2026 · Consolidada após a revisão técnica independente (rodadas R1 a R3), corrigida na revisão de coerência documental R4 e com os ajustes finais do CD04. Arquitetura aprovada pelo revisor. A v0.2.3 acrescentou o plano de implementação; a v0.2.4 acrescentou a governança do desenvolvimento (proposta, aguardando o usuário); a v0.2.5 aplicou a revisão dessa governança e registrou a decisão sobre os dados da loja; a v0.2.6 prepara a arquitetura para agentes de IA externos (ADR-0025) e resolve os achados PI-01 a PI-08 do plano, sem mudar a baseline v0.2.2 além das correções descritas no `CHANGELOG.md`; a v0.2.7 registra as aprovações do proprietário (`REQUIREMENTS.md`, REG-05), põe a governança em vigor e publica o primeiro lote da etapa 0 ([docs/tasks/LOTE-01.md](docs/tasks/LOTE-01.md)); a v0.2.8 torna o repositório público, sem GitHub Pro (REG-06); a v0.2.9 e a v0.2.10 corrigem o LOTE-01 com as duas rodadas de revisão do IAreview; a v0.2.11 traz o adendo PR1-R2-03; a v0.2.12 registra o modo de execução dos testes e aplica as notas do IAreview no E0-01.** Mudanças em [CHANGELOG.md](CHANGELOG.md).

Base: `HANDOFF - novo sistema do mercado.md` e Anexos A (proposta, revisão 54) a E, **com as erratas de [ERRATA_ANEXOS.md](docs/ERRATA_ANEXOS.md)**. As decisões da seção 14 do handoff e as regras de segurança da seção 16 foram preservadas. Onde esta especificação decide algo novo, há um ADR.

**Situação:** o desenho tem consenso técnico entre o arquiteto e o revisor independente. **Nenhuma garantia está comprovada até haver teste.** Continuam abertas decisões do usuário, confirmações da loja, validações do contador e provas de homologação, listadas separadamente em [OPEN_QUESTIONS.md](docs/OPEN_QUESTIONS.md).

## Compilar e verificar

Pré-requisitos: SDK do .NET 10 fixado em `global.json` (só a correção de patch pode variar) e PowerShell 7 (`pwsh`), no Windows ou no Linux.

Na raiz do repositório, rode:

```pwsh
pwsh tools/verify.ps1
```

A verificação restaura os pacotes com travamento (`--locked-mode`), compila com avisos como erro, confere a formatação com `dotnet format --verify-no-changes` e executa os testes. O script funciona a partir de qualquer pasta e termina com o resumo de cada passo.

## 1. Organização

A pasta já está montada como ficará no repositório: `AGENTS.md` na raiz e o resto em `docs/`. A revisão fica em `revisao/` (fora do repositório do produto).

| Documento | Conteúdo |
|---|---|
| [AGENTS.md](AGENTS.md) | Regras obrigatórias para quem escreve no repositório (ler primeiro); fluxo de uma tarefa, qualidade dos testes, relatório |
| [CLAUDE.md](CLAUDE.md) | Importa o `AGENTS.md` e resume o papel do Claude (IAlead) |
| [.github/pull_request_template.md](.github/pull_request_template.md) | Modelo do relatório de cada tarefa |
| [docs/GOVERNANCE.md](docs/GOVERNANCE.md) | **Governança (v1.2, em vigor):** papéis, fontes canônicas, classes de risco, fluxo, Git e integração, revisão, divergências, prova e pronto, testes por custo, comunicação, desvios e defeitos |
| [docs/REQUIREMENTS.md](docs/REQUIREMENTS.md) | Requisitos do proprietário nas palavras dele, portões de etapa e registro das decisões do proprietário |
| [docs/tasks/](docs/tasks/LOTE-01.md) | Ordens de trabalho (lotes de fichas), imutáveis depois de iniciadas; a etapa 0 começa pelo `LOTE-01.md` |
| [docs/CHATGPT_ROLE.md](docs/CHATGPT_ROLE.md) | Papel e método do revisor independente (ChatGPT); vai também para os arquivos do projeto no ChatGPT |
| [CHANGELOG.md](CHANGELOG.md) | O que mudou em cada versão da especificação |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Visão geral, princípios, implantação, camadas, requisitos de qualidade, lista de decisões, **matriz de escopo do v1** |
| [docs/PROJECT_STRUCTURE.md](docs/PROJECT_STRUCTURE.md) | Árvore do repositório, projetos, dependências permitidas, convenções, comando de verificação |
| [docs/MODULES.md](docs/MODULES.md) | Responsabilidade de cada módulo, dependências, eventos, efeitos depois do commit, como adicionar módulos |
| [docs/DOMAIN_RULES.md](docs/DOMAIN_RULES.md) | Regras de negócio com identificador, origem e teste obrigatório |
| [docs/DATA_MODEL.md](docs/DATA_MODEL.md) | Modelo inicial do PostgreSQL e do SQLite, integridade, de-para do legado |
| [docs/CONTRACTS.md](docs/CONTRACTS.md) | Contratos entre módulos, API, porta fiscal, aparelhos, compatibilidade de versões |
| [docs/SYNC_PROTOCOL.md](docs/SYNC_PROTOCOL.md) | Sincronização caixa ↔ servidor, recuperação após restaurar o servidor |
| [docs/FISCAL_SPEC.md](docs/FISCAL_SPEC.md) | Módulo tributário, séries, estados, ação fiscal externa, resposta perdida, contingência, queda de energia, matriz normativa |
| [docs/MIGRATION_SPEC.md](docs/MIGRATION_SPEC.md) | Migração, conciliação de duplicidades, virada e volta ao legado |
| [docs/SECURITY.md](docs/SECURITY.md) | Segredos, banco, rede, auditoria, LGPD |
| [docs/BACKUP_RECOVERY.md](docs/BACKUP_RECOVERY.md) | Backup, metas por cenário, kit de recuperação, cenários de desastre |
| [docs/TESTING.md](docs/TESTING.md) | Níveis de teste, cenários obrigatórios, metas de desempenho, **matriz de risco com os critérios de aceite** |
| [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) | Instalação, atualização, janela de volta de versão, monitoramento |
| [docs/GLOSSARY.md](docs/GLOSSARY.md) | De-para português → nomes no código |
| [docs/IMPLEMENTATION_PLAN.md](docs/IMPLEMENTATION_PLAN.md) | **Plano de implementação (v1):** etapas, dependências, provas técnicas da etapa 0, entregáveis rastreados a regras, ADRs e critérios de aceite, testes e CI, o que pode começar já e o que está bloqueado, encerramento de cada tarefa |
| [docs/OPEN_QUESTIONS.md](docs/OPEN_QUESTIONS.md) | Em **grupos separados**: decisões consensuais, decisões do usuário, confirmações da loja, validações do contador, hipóteses que dependem de homologação fiscal, fatos e provas técnicas |
| [docs/ERRATA_ANEXOS.md](docs/ERRATA_ANEXOS.md) | Correções aos Anexos D e E e fatos novos verificados na cópia local |
| [docs/adr/](docs/adr/README.md) | 25 registros: o modelo (0000) e 24 decisões, com o status de cada uma; o número 0024 fica reservado para a escolha da prova E0-P9 |
| `revisao/2026-12-17_rastreabilidade_v02.md` | **Rastreabilidade** (fora do repositório): cada acordo da revisão (R01 a R28, complementos da R3 e ajustes CD01 a CD10 da R4) → documento, seção, ADR e critério de aceite |
| `revisao/` (demais arquivos) | Histórico da revisão: pareceres, respostas, réplica, tréplica e a v0.1 (`snapshot-v0.1/`). **Fora do repositório do produto**; nada do produto depende deles para ser entendido ou testado |

## 2. Proposta de desenho para os dez pontos críticos

**Nenhum dos pontos abaixo está comprovado até haver teste.** A coluna "Onde" diz onde está o desenho; a coluna "Aceite" diz qual teste o comprova (`TESTING.md` §7, §8 e §10).

| Prioridade | Questão | Proposta de desenho | Onde | Aceite |
|---|---|---|---|---|
| Crítica | Vendas já sincronizadas, mas posteriores ao último backup do servidor | O caixa não apaga nada; sequência contígua; ACK por mensagem; época e marca externa; detecção também pelos caixas; fatos sem dependência de cadastro vivo; relatório da réplica antes do snapshot | `SYNC_PROTOCOL.md` §4, `BACKUP_RECOVERY.md` §9, ADR-0006, ADR-0022 | AC-R03, AC-R11 |
| Crítica | Persistência segura de vendas, pagamentos e documentos fiscais | SQLite em WAL com `synchronous=FULL`; item e pagamento gravados ao registrar; XML gravado antes de transmitir; fila na mesma transação; só acréscimo; banco restaurado nunca volta a emitir | `FISCAL_SPEC.md` §4–6 e §10, `DATA_MODEL.md` §4, ADR-0004, ADR-0019 | AC-R02, AC-R06, AC-R08 |
| Crítica | Resposta perdida da SEFAZ sem emissão duplicada | Padrão único de ação fiscal externa; incerto só se resolve por consulta correlacionada; duplicidade não é confirmação; contingência só quando não dá para consultar; documento canônico e conflitos visíveis | `FISCAL_SPEC.md` §5 e §7, ADR-0008 | AC-R05, AC-R06, AC-R07 |
| Crítica | Falta de energia durante a finalização | Cada passo gravado antes do efeito; conferência na retomada do pagamento; tabela de recuperação completa; processo interrompido em cada ponto; corte físico só em equipamento de teste | `FISCAL_SPEC.md` §10, `TESTING.md` §6 | AC-R06, AC-R08 |
| Crítica | Volta ao legado sem perda do movimento | Séries novas por modelo; legado intacto; volta não exige fila fiscal zerada; três situações de fila; pacote auditável; nova virada só por inserção com comparação de três vias | `MIGRATION_SPEC.md` §9.3, ADR-0007, ADR-0016 | AC-R22 |
| Alta | Versionamento das regras tributárias e valores históricos | Conjuntos por regime, imutáveis, fim derivado; redeterminação na finalização; regra possivelmente antiga × sabidamente inválida; matriz normativa | `FISCAL_SPEC.md` §3 e §13, ADR-0009, ADR-0021 | AC-R13, AC-R15 |
| Alta | Autenticação e permissões sem rede | Só usuários de caixa replicados; gestão nunca replicada; supervisor com 10+; senha curta do operador como risco declarado; pin TLS completo | `SECURITY.md` §5–6, `DOMAIN_RULES.md` §7, ADR-0010 | AC-R18 |
| Alta | Versões diferentes de servidor e caixas | Leitura de todas as versões de mensagem; emissão negociada; janela de volta; manifesto assinado | `CONTRACTS.md` §6, `DEPLOYMENT.md` §4–6, ADR-0011, ADR-0018 | AC-R19 |
| Alta | Deduplicação do legado sem descarte | Classes de candidatos, decisão humana, duplicata carregada e marcada, quatro relatórios separados, identidade por conteúdo | `MIGRATION_SPEC.md` §4–7, ADR-0015, ADR-0023 | AC-R09, AC-R20, AC-R21 |
| Alta | Desempenho nos PCs antigos | 13 metas, PC de referência, amostra e aquecimento definidos, servidor que também é caixa | `TESTING.md` §9 | AC-R24 |

## 3. O que a v0.2 mudou

**v0.2.12:** notas do IAreview no E0-01. O `TESTING.md` §1 registra que os testes rodam no modo Microsoft.Testing.Platform e que cada projeto de teste declara `IsTestProject` no próprio `.csproj`; a ficha do E0-02a passa a exigir isso.

**v0.2.11:** adendo PR1-R2-03 ao LOTE-01, antes de o E0-02a começar. Os `[Rule]` de exemplo dos testes da catraca ficam fora dos assemblies que a verificação lê, e nenhum cita ID real. O E0-04 e o E0-05 ganham no plano as regras que evitam o mesmo problema no LOTE-02.

**v0.2.10:** segunda rodada do IAreview no PR do LOTE-01, com dois pontos corrigidos. Os exemplos que os testes da verificação devem reprovar (documentos, segredos, CPF, arquivos proibidos) são montados pelo teste numa pasta temporária e nunca versionados, sem exclusão de caminho na varredura. PR só de documentos também exige que nenhum arquivo esteja em `src/`, `tests/` ou `tools/`.

**v0.2.9:** o IAreview revisou o PR do LOTE-01 e apontou cinco pontos, todos corrigidos antes de qualquer ficha começar. A catraca ganhou a regra da partida e a condição (e). O E0-03a passou a depender do E0-02a, e o E0-03b, do E0-03a. O CI de documentos ficou definido para antes de as ferramentas existirem. Os nomes dos testes ligados a AC-R foram registrados no `TESTING.md` §10.

**v0.2.8:** o proprietário recusou o GitHub Pro e escolheu o repositório público, onde a proteção do `main` é gratuita (`REQUIREMENTS.md`, REG-06; U3 e G5 revistas). A proteção passa a ser ligada na partida, e o E0-06a só acrescenta as verificações obrigatórias. Antes de publicar, o nome e a cidade da loja saíram dos documentos, e `SECURITY.md` §9 ganhou a regra que mantém isso.

**v0.2.7:** o proprietário aprovou G1 a G6, D6, a leitura do REG-04, o novo limite de mensagem da sincronização (PI-05) e o ADR-0025, e autorizou a etapa 0 (`REQUIREMENTS.md`, REG-05). A governança entrou em vigor; o Operador passa a ter senha mínima de 6 caracteres (USR-003); as ferramentas de teste ficaram fixadas (`TESTING.md` §1); a partida do repositório ficou descrita no plano (§3.1); e o primeiro lote, com sete fichas (E0-01, E0-06a, E0-02a, E0-02b, E0-03a, E0-03b e E0-P9), foi escrito em `docs/tasks/LOTE-01.md`.

**v0.2.6:** requisito novo RQ-16 (agentes de IA externos no futuro): a arquitetura já atendia o essencial (só a API escreve, casos de uso fora da tela, OpenAPI versionado, permissão por operação, nenhuma porta aberta); o ADR-0025 fecha três lacunas sem implementar nada de IA: quem age é explícito em todo comando (`Actor`), a auditoria grava o canal, toda escrita aceita `Idempotency-Key`. Achados PI-01 a PI-08 do plano resolvidos, com novo entregável E2-25 (cópia externa mínima), teto de mensagem isolada na sincronização (ADR-0006) e versão 0 das regras fiscais nunca publicada (ADR-0009). Resposta em `revisao/2026-12-17_resposta_plano_e_agentes.md`.

**v0.2.5:** revisão da governança pelo IAreview (GOV-01 a GOV-05): aprovação ligada ao SHA revisado, credenciais dos agentes sem poder sobre a proteção (exige GitHub Pro no repositório privado), escalação ao IAlead depois de duas rodadas, mesmo critério de integração para APROVADO e APROVADO COM NOTAS, enfraquecimento da verificação como classe C. Registro REG-04 (dados atualizados só na preparação da virada); D6 revista. Os achados PI-01 a PI-08 da revisão do plano não foram recebidos e continuam abertos. Resposta em `revisao/2026-12-17_resposta_governance_review_1.md`.

**v0.2.4:** governança do desenvolvimento ([docs/GOVERNANCE.md](docs/GOVERNANCE.md)), com `REQUIREMENTS.md`, `CHATGPT_ROLE.md`, `CLAUDE.md`, modelo de PR e `AGENTS.md` v0.3; plano de implementação v1.1 (classes de risco, executor, CI por custo). Seis escolhas aguardam o usuário (G1 a G6, `OPEN_QUESTIONS.md` §2.1). Nenhuma decisão de arquitetura, regra, ADR ou escopo mudou. Justificativa em `revisao/2026-12-17_proposta_governanca.md`.

**v0.2.3:** plano de implementação v1 ([docs/IMPLEMENTATION_PLAN.md](docs/IMPLEMENTATION_PLAN.md)), para revisão independente da sequência, das dependências, dos riscos e da viabilidade. Nenhuma decisão, regra ou ADR mudou.

**v0.2.2:** ajustes finais do CD04 (documentos fiscais conflitantes, recuperação contígua × importação administrativa, transições de venda já existente).

**v0.2.1:** correções de coerência CD01 a CD10 da revisão R4 (cursor ativado, RPO por cenário, cópia da NF-e por versão, importação de fatos tardios, restrições do histórico, venda paga com fiscal pendente, padrões seguros de D3/D6/D7, manifesto encadeado, AC-R25, erratas E3/E6 e faixa de séries). Detalhes em [CHANGELOG.md](CHANGELOG.md).

**v0.2:**

- Incorpora os acordos das duas rodadas da revisão independente (R01 a R25 e R26 a R28, mais os complementos da réplica R3), com rastreabilidade em `revisao/2026-12-17_rastreabilidade_v02.md`.
- Cinco ADRs novos (0019 a 0023) e revisão de treze ADRs existentes (0004 a 0012, 0014 a 0016 e 0018). Status em `docs/adr/README.md`.
- Erratas dos anexos em `docs/ERRATA_ANEXOS.md`.
- Critérios de aceite da revisão na matriz de risco (`TESTING.md` §10).
- Pendências separadas em grupos que não se misturam (`OPEN_QUESTIONS.md`).
- A v0.1 está preservada em `revisao/snapshot-v0.1/`.

## 4. O que esta versão **não** decidiu

- As decisões do usuário D1 a D5, D7 e D8 (`OPEN_QUESTIONS.md` §2). D6 e as escolhas de governança G1 a G6 foram aprovadas (`REQUIREMENTS.md`, REG-05).
- A integração com agentes de IA externos em si (fornecedor, modelo, canal, protocolo, credencial): fica para um ADR futuro, com decisão do usuário (ADR-0025).
- Nada do que depende da loja ou do contador (`OPEN_QUESTIONS.md` §3 e §4).
- O que depende de prova no ambiente de homologação da SEFAZ-SP (`OPEN_QUESTIONS.md` §5).
- A confirmação da biblioteca fiscal, que depende do teste de homologação.
