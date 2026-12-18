# Plano de implementação

Versão 1.8 do plano · especificação v0.2.11 · 17/12/2026 · **Etapa 0 autorizada pelo usuário em 17/12/2026** (`REQUIREMENTS.md`, REG-05); as ordens de trabalho estão em `docs/tasks/`, a começar pelo `LOTE-01.md`. Cada etapa seguinte depende de nova autorização. A v1.1 ajustou o plano à governança (`GOVERNANCE.md`): papéis, classe de risco e executor de cada entregável (§11), CI proporcional ao custo (§9.2), divisão do E0-06 e riscos do processo (§12). A v1.2 aplica a revisão da governança (GOV-01, GOV-02, GOV-05: E0-01, E0-02, E0-06a e E0-06b passam a C; credenciais conferidas no E0-06a; guarda ligada ao SHA aprovado) e a decisão sobre os dados da loja (REG-04). A v1.3 resolve os achados PI-01 a PI-08 da revisão do plano (novo entregável E2-25, cópia externa mínima; critérios de E0-P5, §3.3, §9.3, E3-23, E3-24 e §4.4) e inclui os pontos de preparação para agentes externos do ADR-0025 em E0-03, E0-05, E2-07, E2-09 e E2-12, sem entregável novo para isso. A resposta a cada achado está em `revisao/2026-12-17_resposta_plano_e_agentes.md` (fora do repositório). A v1.4 registra as aprovações do REG-05 e a partida do repositório (§3.1). A v1.5 registra o repositório público (REG-06): a proteção do `main` é ligada na partida, e o E0-06a só acrescenta as verificações obrigatórias. A v1.6 aplica a revisão do LOTE-01 pelo IAreview: partida da catraca e condição (e) no §9.3, PR só de documentos definido no §9.2 e E0-03 depois do E0-02. A v1.7 aplica a segunda rodada: PR só de documentos exclui arquivos em `src/`, `tests/` e `tools/` (§9.2). A v1.8 limita o E0-04 aos assemblies do produto e proíbe `[Rule]` fictício no E0-05 (PR1-R2-03).

Este plano diz **em que ordem** construir o que a especificação v0.2.2 (baseline aprovada) já decidiu, **como provar** cada parte e **o que espera por quem**. Ele **não reabre** decisão de arquitetura, tecnologia, regra ou ADR. Onde uma prova técnica falhar, a alternativa já prevista no documento ou no ADR correspondente é usada; mudança além disso exige ADR, como sempre (`AGENTS.md` §3 e §4).

## 0. Resumo em dez linhas

1. A obra segue as etapas da proposta **[REV54]** (handoff §13): 2 Base e migração, 3 Caixa com NFC-e, 4 Gestão, 5 Sombra, 6 Virada. A etapa 1 (preparação) está quase fechada; a 7 (complementos) fica fora do v1. Antes da 2 entra a **etapa 0: fundação e provas técnicas**.
2. **Cada etapa só termina pelo critério de saída**, mas o trabalho da etapa seguinte pode começar quando as dependências técnicas dele estiverem prontas (§2).
3. Três trilhas correm em paralelo depois da fundação: **servidor e sincronização**, **migração** e **núcleo fiscal**. O limite real do paralelismo é a revisão independente: no máximo 3 PRs de classe B ou C esperando revisão (`GOVERNANCE.md` §6).
4. A etapa 0 tem **10 provas técnicas** com critério objetivo e alternativa (§3.2), entre elas F6, F7, F8, F12 e F13.
5. Os entregáveis (≈ 70) são pequenos: cada um cabe em 1 a 3 PRs e tem módulo dono, regras, ADRs e critérios de aceite **já existentes** (§3 a §8).
6. Testes crescem por camada; a verificação é sempre `pwsh tools/verify.ps1`, igual no PC e no CI (§9).
7. **Quase nada do código está bloqueado** pelas pendências: elas bloqueiam **valores**, **provas com o mundo real** e a **entrada em produção** (§10).
8. O que mais atrasa o projeto não é código: contador (C1, C2, C3, C12), certificado e PC de teste para a homologação (F1), confirmações da loja (L9, L12, L15). Esses pedidos devem sair já (§13).
9. Cada tarefa fecha com evidência de teste, documentos atualizados e pendências registradas no grupo certo; o caminho de cada tarefa depende da sua classe de risco (§11 e `GOVERNANCE.md` §4 e §9).
10. Este plano muda por PR, como qualquer documento (§14).

## 1. Premissas

- **Baseline:** especificação v0.2.2 (`README.md`, `CHANGELOG.md`), com os ajustes finais do CD04 já registrados.
- **Escopo:** a matriz de `ARCHITECTURE.md` §9. Funções condicionadas à loja entram como entregáveis condicionais (§6, E4-10), **sem chave de configuração** antes de existirem (`AGENTS.md` §3, item 12).
- **Porte:** 2 caixas, ~4 mil vendas por ano. Nada de infraestrutura além do previsto em `PROJECT_STRUCTURE.md` e `DEPLOYMENT.md`.
- **Quem faz** (`GOVERNANCE.md` §1): o IAexec (OpenCode com DeepSeek) escreve código e testes e publica no GitHub; o IAreview (ChatGPT) revisa o código publicado; o IAlead (Claude) escreve os lotes e as fichas, decide os PRs de classe C e as divergências; o proprietário autoriza cada etapa, decide produto e risco, aceita as etapas e aprova as versões para a loja. A integração no ramo protegido segue a classe de risco (`GOVERNANCE.md` §4.3 e §6).
- **Dados reais:** nunca no repositório, no CI, em prompt ou em serviço externo (`AGENTS.md` §3, item 1; `SECURITY.md` §9). A migração real roda **só no PC de trabalho**, sobre cópias restauradas, e o que sai dela são relatórios agregados. **Até a preparação da virada definitiva, desenvolvimento e ensaios usam só as cópias existentes,** sem coletar dado novo da loja nem interferir na operação do SGM (`REQUIREMENTS.md`, REG-04); a coleta começa com a sombra (E5-01).
- **Fatos de apoio:** um único fato novo foi conferido para este plano, na cópia local `SMercado_Copia`, só por contagem agregada: a maior venda do legado tem **169 itens**; a média é 4,4 itens; 2 de 76.969 vendas com itens têm 100 itens ou mais. Serve de base para a prova F13.
- **Identificadores:** este plano não cria IDs de requisito. Os IDs `E0-01`, `E0-P1`, `E2-01`… são **só de planejamento** (entregável e prova). Uma prova sem F-ID (E0-P6 a E0-P10) recebe o próximo número livre em `OPEN_QUESTIONS.md` §6 quando for executada, para o resultado ficar no registro de fatos.

## 2. Visão geral

### 2.1 Etapas e portões

| Etapa | Conteúdo | Pode começar | Termina quando (resumo; detalhes em cada seção) |
|---|---|---|---|
| 0 | Fundação do repositório e provas técnicas | Com a autorização do usuário | Verificação verde em Windows e Linux; todas as provas com resultado registrado e alternativa escolhida onde falharam (§3.3) |
| 2 | Servidor, modelo de dados, backup e migração | Depois de E0-05 (E2-01 e E2-02 também esperam E0-P2 e E0-P7) | Critérios C1 a C13 da migração sobre a cópia real, duplicidades decididas, relacionamentos conferidos, backup triplo funcionando (§4.4) |
| 3 | Caixa com NFC-e: sincronização, venda, fiscal, aparelhos, tela, homologação | Sincronização: depois de E2-02 e E2-10. Núcleo fiscal: logo depois da etapa 0 | Um dia de vendas simuladas sem erro, biblioteca fiscal decidida pela homologação e cadastro fiscal validado pelo contador (§5.6) |
| 4 | Gestão: telas, relatórios, NF-e, saúde, atualização | Depois de E2-12 | A dona da loja faz o dia a dia, com dados reais no ambiente de sombra, e aprova; matriz de escopo congelada (§6.2) |
| 5 | Sombra (~2 semanas) e ensaios | Com as etapas 3 e 4 concluídas | Diferenças justificadas; ensaios de restauração, virada e volta aprovados (§7.2) |
| 6 | Virada | Com todos os portões do §8.1 | A primeira semana roda estável (§8.2) |

### 2.2 Dependências entre componentes

```
                      ┌────────────── etapa 0 ───────────────┐
                      │ E0-01 repositório ─► E0-02 rastreab.  │
                      │ ─► E0-03 Kernel ─► E0-04 arquitetura  │
                      │ E0-05 módulo modelo   provas P1..P10  │
                      └───────┬───────────────┬──────────┬────┘
                              │               │          │
          ┌───────────────────▼───┐   ┌───────▼──────┐   │ (trilha C, cedo)
          │ Trilha A: servidor    │   │ Trilha B:     │   ▼
          │ E2-01 persistência    │   │ migração      │  E3-10 simulador fiscal
          │ E2-02 change_log      │   │ E2-13..E2-22  │  E3-11 núcleo fiscal
          │ E2-03 Catalog         │   │ (depende de   │       │
          │ E2-04/05 Tax ─────────┼──►│  E2-10)       │       │
          │ E2-07/08 Identity,    │   └───────────────┘       │
          │       terminais       │                           │
          │ E2-10 fatos (sales,   │                           │
          │       fiscal, sync)   │                           │
          │ E2-12 host da API     │                           │
          └──────────┬────────────┘                           │
                     ▼                                         │
   E3-01 SQLite do caixa ─► E3-03 sync ↓ ─► E3-04 sync ↑ ─► E3-05 época
                     │                                         │
                     ▼                                         ▼
   E3-07 venda ─► E3-08 pagamento ─────────────► E3-12 Checkout ◄─ E3-16 Unimake
                                                    │
                     E3-13 contingência ◄───────────┤
                     E3-14 cancelamento             ▼
                     E3-15 rejeição         E3-17 impressão, E3-18 aparelhos
                                                    ▼
                                     E3-19 telas do PDV, E3-20 desempenho
                                                    ▼
          E3-21 homologação (F1) ─► E3-23 aceitação física ─► E3-24 saneamento (C1)
                                                    ▼
                                   etapa 4 (gestão) ─► etapa 5 (sombra) ─► etapa 6
```

**Caminho crítico:** Kernel → Tax e Catalog → modelo de fatos e `change_log` → SQLite do caixa e sincronização → venda, pagamento, núcleo fiscal → Checkout → telas → homologação → aceitação física e saneamento → gestão → 2 semanas de sombra → virada. Os itens externos com prazo longo (contador, certificado, hardware de teste) estão no caminho crítico; por isso os pedidos do §13 saem antes do código.

**Antecipações recomendadas** (sequência, não decisão nova):

- O **núcleo fiscal** (E3-10, E3-11) depende só do Kernel e dos contratos de `Tax`; começa logo depois da etapa 0, em paralelo com a etapa 2. É a parte de maior dificuldade (handoff §13).
- A **suíte de homologação** (E3-21) roda assim que houver certificado válido (F1), CSC de homologação e um PC de caixa de teste, mesmo antes de o caixa estar completo: ela testa o adaptador, não a tela. Isso confirma ou troca a biblioteca cedo. A decisão de REV54 (Unimake, depois DFe.NET, depois ACBrLib, confirmada pelo teste da etapa 3) não muda.

## 3. Etapa 0 — Fundação e provas técnicas

Objetivo: ter o repositório, a verificação, o Kernel e as fronteiras funcionando, e eliminar cedo os riscos técnicos que poderiam derrubar uma decisão já tomada.

### 3.1 Entregáveis de fundação

| ID | Entregável | Regras e garantias | ADR | Aceite | Depende de |
|---|---|---|---|---|---|
| E0-01 | **Repositório e esqueleto:** `Mercado.slnx`, `Directory.Build.props`, `Directory.Packages.props` com travamento, `global.json`, `.editorconfig`, só os projetos que a etapa 0 usa (os demais nascem no primeiro PR que precisa deles, pelo molde do E0-05; PI-01), `opencode.json` só com modelo e permissões (as regras ficam no `AGENTS.md`), `.gitignore` com os bloqueios de `SECURITY.md` §9; `tools/verify.ps1` v1 (restauração travada, compilação com avisos como erro, formatação, testes) | P1, P9, P10 | 0001, 0013 | `verify.ps1` passa em Windows e Linux; revisão do IAreview antes da integração (`GOVERNANCE.md` §17, partida) | — |
| E0-02 | **Rastreabilidade e verificador de documentos:** atributo `[Rule("ID")]`; extração dos IDs de `DOMAIN_RULES.md`, `FISCAL_SPEC.md` (FIS-INV), `SYNC_PROTOCOL.md` (SYN-G), `MIGRATION_SPEC.md` (MIG, critérios C1 a C13 da migração) e `TESTING.md` §10 (AC-R); `artifacts/rules-matrix.md`; **catraca** comparada com a lista da base do PR (§9.3); verificador de referências da documentação (IDs, ADRs, seções `§` e links existem); varredura de segredos e de arquivos proibidos (`SECURITY.md` §9); `dotnet list package --vulnerable` | P10 | — | AC-R24 (mecanismo), AC-R25 | E0-01 |
| E0-03 | **Kernel:** `Money` (centavos), `Quantity` (milésimos), `Pct4`, arredondamento único, contexto `checked`, rateio por maiores restos, UUIDv7, `Result` e códigos de erro, `IClock`, `Actor` (quem age), contratos de evento de domínio e de unidade de trabalho | ITM-009, VEN-008 (aritmética), VEN-010 (rateio) | 0003, 0004, 0014, 0025 | Unidade e propriedade (AC-R14); mutação no Kernel com nota mínima registrada | E0-02 (o atributo `[Rule]`) |
| E0-04 | **Testes de arquitetura:** os 9 itens de `TESTING.md` §5, com a ferramenta escolhida pela prova E0-P9 e registrada no **ADR-0024**, como `TESTING.md` §5 já prevê. As conferências cobrem só os assemblies do produto; o laboratório do E0-P9, com violações de propósito, fica fora | P1, P2 | 0001, 0005, 0014 | AC-R23 (arquitetura 7 a 9) | E0-01, E0-P9 |
| E0-05 | **Módulo modelo** (`MODULES.md` §5, passo 2): `Domain/`, `Application/`, `Contracts`, `IModule`, um comando com `Handler` que recebe o `Actor`, teste com `[Rule]` citando só ID real que o teste de fato prova (nunca ID fictício: a catraca reprovaria por (c) do §9.3), convenções de nome e erro. É o molde que os agentes copiam | P1, P2, P10 | 0001, 0013, 0014, 0025 | Arquitetura passa sobre o módulo modelo | E0-03, E0-04 |
| E0-06a | **CI básico:** fluxo de PR rodando `verify.ps1` no Linux e no Windows conforme a classe (§9.2), cancelamento de execução superada, filtro para PR só de documentos; verificações obrigatórias acrescentadas pelo proprietário à proteção do `main`, ligada na partida (`GOVERNANCE.md` §6, item 1, e §17, item 2) | P10 | — | CI verde nos dois sistemas num PR de teste; integração recusada com CI vermelho; com cada token de agente, a leitura da proteção do `main` responde 403 (`GOVERNANCE.md` §17, item 2) | E0-01; proteção do `main` ligada na partida (G5, revista no REG-06) |
| E0-06b | **CI completo:** fluxo noturno com mutação e desempenho relativo (§9.2); guarda de integração (classe mínima pelos caminhos e rótulos de revisão, retirados a cada push novo; `GOVERNANCE.md` §6, item 7) | P10 | — | Noturno verde; guarda recusa um PR de teste com classe declarada abaixo da mínima e retira o rótulo de revisão quando chega commit novo | E0-02, E0-06a |

O repositório fica no GitHub (`REQUIREMENTS.md`, REG-03). **Partida:** a especificação aprovada (`README.md`, `CHANGELOG.md`, `AGENTS.md`, `CLAUDE.md`, `.github/pull_request_template.md`, `docs/` e um `.gitignore` inicial com os bloqueios de `SECURITY.md` §9; sem `revisao/`) entra no **commit inicial**, feito pelo IAlead com o token dele antes de o proprietário ligar a proteção: é o único commit fora de PR. Em seguida, o LOTE-01 entra por PR. Até existir CI, só esse PR de documentos e o E0-01 são integrados sem ele; o IAlead roda a `verify.ps1` uma vez antes de integrar o E0-01 (`GOVERNANCE.md` §17). O E0-06a vem logo depois do E0-01.

### 3.2 Provas técnicas

Regra comum: código de prova exploratória fica em `spikes/<prova>/`, fora da solução, e é arquivado depois do resultado; prova que vira teste permanente (E0-P4, E0-P5, E0-P6, E0-P7, E0-P9) nasce no projeto de teste definitivo. Cada resultado é registrado com ambiente, versões, números medidos e decisão, na linha da prova em `OPEN_QUESTIONS.md` §6 e no ADR afetado. **Nenhuma prova usa certificado, CSC ou dado real da loja**; quando precisa de certificado, usa um autoassinado gerado para o teste.

| Prova | O que se prova | Critério objetivo de sucesso | Se falhar | ADR / documento |
|---|---|---|---|---|
| **E0-P1 · F6 Velopack** | Atualização automática com os requisitos do ADR-0018 | Em VM Windows 10 e VM Linux, **sem internet**, com o pacote servido por HTTP local: (1) instala 1.0.0 e atualiza para 1.0.1; (2) pacote com 1 byte alterado e manifesto com assinatura Ed25519 inválida são **recusados antes de aplicar**, com registro; (3) anel `piloto` recebe 1.0.1 e `estavel` não, até a promoção; (4) volta de 1.0.1 para 1.0.0 instala e abre a mesma pasta de dados sem tocar no SQLite (resumo do arquivo igual); (5) processo morto em 20 momentos aleatórios da aplicação: 20 de 20 inícios seguintes abrem uma versão íntegra (antiga ou nova); (6) a aplicação só acontece quando o app sinaliza "ocioso"; (7) funciona numa conta do Windows sem administração | **Atualizador próprio simples**, já previsto no ADR-0018: pastas por versão, ponteiro trocado de forma atômica, conferência do manifesto pelo nosso código. Estimativa: 2 a 3 PRs | ADR-0018 passa a "Aceita" ou registra o atualizador próprio |
| **E0-P2 · F7 Npgsql SSPI e *peer*** | Acesso ao PostgreSQL sem senha em arquivo | Windows 10/11 com PostgreSQL da versão fixada: `pg_hba` com `sspi` e `pg_ident` mapeando a conta virtual do serviço para `mercado_api`; Linux com `peer` pelo soquete local e o usuário do `systemd`. Em ambos: o Npgsql conecta **sem senha em arquivo, variável de ambiente ou linha de comando** (conferido por busca nos arquivos de configuração e no ambiente do processo); continua conectando depois de reiniciar o PC; `mercado_api` recebe "permissão negada" ao tentar `DELETE` numa tabela de fato; migrações rodam como `mercado_owner` | **Senha forte gerada na instalação e guardada no armazenamento protegido** (`ISecretStore`), alternativa já prevista no ADR-0017. A confirmação final no sistema escolhido para o servidor fica em E2-24 (U2) | ADR-0017; `SECURITY.md` §3 |
| **E0-P3 · F8 ESC/POS, balança e serial no Linux** | OpenAC.Net e porta serial funcionando em Linux como em Windows | Em Windows e Linux: (1) porta serial virtual em par (com0com no Windows, `socat` no Linux) entrega quadros simulados da balança Toledo; a leitura devolve peso estável, instável e negativo corretamente (ITM-004); (2) o mesmo documento de cupom de teste (texto, negrito, QR Code, corte, pulso da gaveta) gera **bytes ESC/POS idênticos** nos dois sistemas, comparados com arquivo dourado; (3) as permissões necessárias no Linux (`dialout`, `lp`) ficam documentadas. O envio à MP-4200 TH real e a balança real ficam para E3-23 | **Implementação própria mínima** de ESC/POS e do protocolo da balança atrás das mesmas portas (`CONTRACTS.md` §8). Se só o Linux falhar: aparelhos ficam suportados só no Windows, registrado; isso só importa se U2 escolher Linux para o PC que também é caixa 2 | `CONTRACTS.md` §8 |
| **E0-P4 · F12 FTS5 com EF Core** | Busca de produto por descrição (tecla P) no SQLite do caixa | (1) `PRAGMA compile_options` do SQLite empacotado com o Microsoft.Data.Sqlite contém `ENABLE_FTS5`; (2) a tabela FTS5 é criada por migração do EF Core e atualizada **na mesma transação** da ativação da réplica; (3) com 12.500 produtos sintéticos com acentos, "acucar" encontra "AÇÚCAR" e a busca por prefixo funciona; (4) p95 ≤ 50 ms no PC de desenvolvimento (a meta final é 300 ms no PC de referência, `TESTING.md` §9); (5) a consulta sai pelo EF Core **sem `FromSql`** fora de `Reporting` e das migrações (tradução de função própria no `Persistence.Terminal`), ou a exceção fica escrita em `TESTING.md` §5, item 8, no mesmo PR | Coluna normalizada (sem acento, maiúscula) com `LIKE 'x%'` e índice; ou índice em memória carregado ao abrir (12.500 linhas cabem com folga). Fica a mais simples que cumprir a meta | `DATA_MODEL.md` §3 |
| **E0-P5 · F13 Tamanho de mensagem** | Limites de mensagem e teto da mensagem isolada (`SYNC_PROTOCOL.md` §2.1) | Gerador sintético mede os envelopes `sale.completed@1` e `fiscal.document_changed@1` (com XML comprimido em base64) para: (a) venda de **169 itens**, a maior do legado; (b) caso de estresse de 500 itens; descrições de 120 caracteres, tributação congelada completa, 3 versões de XML. Sucesso: (a) ≤ 128 KB (metade do limite) nas duas mensagens; (b) transmitida e aplicada inteira, sozinha no pedido se passar de 256 KB, com o tempo medido; (c) o teto da mensagem isolada (`SYNC_PROTOCOL.md` §2.1) fica em pelo menos 10 vezes o caso (b). Nenhuma venda real termina em `incompatible` por tamanho (PI-05) | Se (a) passar de 128 KB: reduzir o envelope sem mudar o contrato (compressão do payload inteiro) ou, se preciso, uma mensagem por versão de XML, **por atualização do ADR-0006 e `CONTRACTS.md` §9 antes de E3-04 congelar o contrato v1** | ADR-0006 |
| **E0-P6 · Durabilidade do SQLite** | WAL com `synchronous=FULL` pelo EF Core; um único escritor; cópia pela API de backup | Em Windows e Linux: (1) `PRAGMA journal_mode` = `wal` e `PRAGMA synchronous` = 2 lidos de volta em **toda** conexão aberta pelo EF Core; (2) processo filho grava transações curtas e informa cada commit concluído; o pai o mata 1.000 vezes em momentos aleatórios; em 1.000 de 1.000: tudo o que foi informado como confirmado está no arquivo, nada além do tentado, e `PRAGMA quick_check` = `ok`; (3) cópia pela API de backup durante escritas abre íntegra e recebe `db_role = 'backup_copy'`; o app recusa vender com ela; (4) latência de commit medida e registrada (informativa) | Pragmas aplicados ao abrir a conexão à mão, entregue ao contexto. `synchronous=FULL` **não é afrouxado** (P3); se a latência não couber na meta, a resposta é hardware (H5) | ADR-0005, ADR-0019; `TESTING.md` §6 |
| **E0-P7 · Contador transacional do `change_log`** | Mecanismo de `SYNC_PROTOCOL.md` §3.1 sob concorrência (SYN-G8) | PostgreSQL real: 8 escritores × 10.000 transações, 10% desfeitas, parte delas por SQL avulso (caminho do gatilho diferido), com um leitor paginando ao mesmo tempo. Em 10 execuções: `change_seq` contíguo entre as confirmadas; o leitor nunca vê `v+1` sem `v`; cada transação tem exatamente um `tx_end = true`; nenhum impasse | Corrigir o mecanismo dentro do ADR-0006, preservando SYN-G7 e SYN-G8; outro mecanismo só por atualização do ADR | ADR-0006; vira o teste S13 |
| **E0-P8 · Biblioteca fiscal sem SEFAZ** | Pré-checagem da Unimake.DFe antes da homologação | Com a versão fixada, certificado autoassinado e CSC fictício: (1) monta e assina NFC-e no leiaute vigente, com o grupo de IBS/CBS que a biblioteca oferece, e o XML **valida contra o XSD oficial**; (2) gera o QR Code de homologação de SP; (3) a API da biblioteca tem chamada para autorização, consulta por chave, status do serviço, consulta de evento, cancelamento, **cancelamento por substituição**, inutilização e emissão em contingência off-line, conferido em código que compila; (4) um adaptador de esboço implementa `IFiscalGateway` sem tipo da biblioteca na interface (teste de arquitetura); (5) montar e assinar ≤ 1 s p95 no PC de desenvolvimento | Repetir a mesma prova com DFe.NET e depois com ACBrLib (ordem da REV54) **só como alerta antecipado**; a escolha continua sendo da homologação (F5, HML-5) | ADR-0002, ADR-0008; `CONTRACTS.md` §7 |
| **E0-P9 · Ferramenta dos testes de arquitetura** | Os 9 itens de `TESTING.md` §5 são detectáveis | Num projeto-laboratório com **uma violação de cada item**: 9 de 9 detectadas; 0 falso positivo no esqueleto limpo; o item 7 (`Set<EntidadeDeOutroModulo>()`) é detectado pelo IL | NetArchTest não detectar algum item: ArchUnitNET, ou verificação própria pequena com Mono.Cecil só para o item que faltar | Novo ADR-0024 (escolha) |
| **E0-P10 · Avalonia em teste e no PC antigo** | Testes de tela estáveis no CI; abertura rápida | (1) Tela de amostra com fluxo de teclado (teclas F, Enter, Esc) e foto de tela, rodada 20 vezes em Windows e Linux pelo Avalonia.Headless: fotos idênticas (fontes embutidas, cultura e DPI fixos); (2) app mínimo publicado autocontido abre em ≤ 3 s a frio no PC mais fraco disponível (informativo; a meta do app completo é 10 s, `TESTING.md` §9) | Referência de foto por sistema ou comparação com tolerância declarada; ReadyToRun e corte de dependências para a abertura | `TESTING.md` §1 e §9 |

**Provas que dependem de ambiente externo e por isso ficam para depois:** F11 (credencial de nuvem sem poder de apagar) em E2-23, porque exige as contas U6; F5 e HML-1 a HML-6 em E3-21; F3 e o desempenho real em E3-23; F9 na sombra (E5-01); F10 na loja.

### 3.3 Critério de conclusão da etapa 0

1. `pwsh tools/verify.ps1` verde em Windows e Linux, no CI (E0-06a).
2. E0-01 a E0-05, E0-06a e E0-06b concluídos; o Kernel tem testes de propriedade e nota de mutação registrada.
3. As 10 provas com resultado registrado (aprovada, aprovada com ressalva, ou reprovada com a alternativa aprovada); ADR-0017 e ADR-0018 atualizados; ADR-0024 aceito pelo arquiteto.
4. **Prova reprovada só se resolve com a alternativa provada** (PI-03): a alternativa passa pelo mesmo critério objetivo da prova, ou pelo critério escrito para ela no PR que a escolhe quando o original não se aplica. Escolher a alternativa não basta. Alternativa que só pode ser provada mais tarde (por depender de ambiente externo) fica registrada, e o entregável que depende dela não começa antes dessa prova.

## 4. Etapa 2 — Servidor, dados, backup e migração

Correspondência com a proposta: "servidor com PostgreSQL e backup triplo, modelo de dados, script de migração, conciliação das vendas duplicadas e validação dos relacionamentos" (handoff §13).

### 4.1 Trilha A — Servidor e dados

| ID | Entregável | Regras e garantias | ADR | Aceite | Depende de | Externo |
|---|---|---|---|---|---|---|
| E2-01 | **Persistência do servidor:** um contexto EF Core, um esquema por módulo, migrações como `mercado_owner`, usuários de `SECURITY.md` §3, sem `DELETE` nas tabelas de fato, mecanismo genérico de gatilho de colunas congeladas, Testcontainers | P4, `DATA_MODEL.md` §1 e §4 | 0005, 0017, 0022, 0023 | Persistência (cada garantia do `DATA_MODEL.md` §4 que for criada) | E0-05, E0-P2 | — |
| E2-02 | **Registro de alterações:** `sync.change_counter`, `change_log` por gatilho, `tx_end`, gatilho diferido para SQL avulso, leitura paginada com `scannedThrough`/`txComplete`, snapshot em `REPEATABLE READ` com o contador da mesma foto | SYN-G7, SYN-G8; `SYNC_PROTOCOL.md` §3.1, §3.3 | 0006 | S13; S16 (lado do servidor); AC-R01 (lado do servidor) | E2-01, E0-P7 | — |
| E2-03 | **`Catalog`:** produto, códigos de barras, preço com vigência sem sobreposição, desativação, interpretação configurável da etiqueta de balança, markup e margem calculados | CAD-001 a CAD-005, CAD-008, ITM-002 (interpretação), ITM-011, ITM-012, ITM-013 | 0004 | Unidade, propriedade de ITM-002 (AC-R14), persistência | E2-01 | L10 (formato real), L13 (exibição) |
| E2-04 | **`Tax`, referências e regras:** NCM, CEST por `(cest, ncm_pattern, segmento/item)`, IBPT por `(código, ex, tipo, uf, versão)`, perfil fiscal com aprovação, regime do emitente, conjuntos versionados e imutáveis com fim derivado, validação de publicação (sobreposição impede) | TRI-003, TRI-004 (publicação), TRI-009, TRI-010, CAD-006 | 0009 | Unidade e persistência; TRI-009 de AC-R27 | E2-01 | C8 (política padrão: exigir aprovação); C1 (conteúdo) |
| E2-05 | **`Tax`, motor de determinação** (função pura): especificidade, regime e vigência, imposto aproximado, distinção (a)/(b) de TRI-008, `ItemTaxSnapshot` | TRI-001, TRI-002, TRI-004, TRI-006, TRI-008 | 0009 | Propriedade (determinismo); unidade TRI-008 (AC-R13); mutação; microbenchmark | E2-04 | C5, C6, C11, C12 (conteúdo; não bloqueiam o motor) |
| E2-06 | **Matriz normativa:** esquema JSON, carregador, validação, valores "a confirmar" marcados e **bloqueando produção** | FIS-002, FIS-006 | 0021 | Contrato: esquema da matriz (AC-R15, parte) | E0-05 | C2, C3, C4, C7, C10, C11, C12, HML-4 (valores) |
| E2-07 | **`Identity`, usuários e permissões:** PBKDF2 calibrado, políticas de senha, credencial de caixa separada, papéis e permissões do v1 conferidas sobre o `Actor`, usuário sem senha migrado, sessões de gestão | USR-001, USR-002, USR-003 (Operador com 6, D6 aprovada), USR-008, USR-009, USR-010 (padrão de D3) | 0010, 0025 | Unidade USR-003, USR-009, USR-010 (AC-R18, parte) | E2-01 | D3, D6 (seguem o padrão seguro) |
| E2-08 | **Terminais, encarnações e séries:** cadastro, readoção, revogação, aposentadoria e tomada de série; alocação na faixa elegível, fora das excluídas e acima do maior visto; diário de provisionamento com `fsync` e cópia externa confirmada antes da entrega (pela cópia do E2-25); congelamento após restauração; registro de criptografia de disco | FIS-INV-8, USR-011; `FISCAL_SPEC.md` §4.1 a §4.3 | 0007, 0019 | Unidade e persistência; parte servidor de S5 | E2-07, E2-25 | **C3**: sem faixa validada, nenhuma série de produção é alocada; a homologação usa faixa própria do ambiente de homologação |
| E2-09 | **`Customers`, `Settings`, `Audit` no servidor:** cliente mínimo, configurações tipadas sem segredo, auditoria só de acréscimo com canal de origem, corrente de resumos e verificação diária | CAD-007, VEN-004 (validação de CPF/CNPJ); `SECURITY.md` §7 e §8 | 0014, 0025 | Unidade e persistência | E2-01 | U7 (nada é anonimizado até decidir) |
| E2-10 | **Modelo de fatos do servidor:** esquemas `sales`, `fiscal` e `sync` (inbox, quarentena, `recovery_import`, `watermark`, `recovered_reference`); índices únicos parciais; FK composta diferida do canônico; `document_conflict` e `displaced`; `CHECK` por origem; colunas `legacy_*` | FIS-INV-1, FIS-INV-2, FIS-INV-7; `DATA_MODEL.md` §2.3, §2.4, §2.6, §4 | 0022, 0023 | Persistência por garantia; AC-R09 (pagamento nativo nulo recusado) | E2-01 | — |
| E2-11 | **Visões de `reporting`:** `v_sale_original_totals`, `v_sale_effective`, `v_sale_item_effective`, `v_payment_observed`, `v_fiscal_documents`, `v_fiscal_pending`, `v_reconciliation` | `DATA_MODEL.md` §7; `MIGRATION_SPEC.md` §5.1 | 0005 | Persistência; AC-R21 (relatórios separados) | E2-10 | — |
| E2-12 | **Host `Mercado.Server`:** serviço do Windows ou `systemd`, HTTPS com certificado próprio gerado na instalação, `/api/v1` mínimo, OpenAPI gerado e conferido, com cada operação descrita, autenticação de terminal e de gestão, chave de idempotência em toda escrita | `CONTRACTS.md` §4, §5; `SECURITY.md` §6 | 0001, 0010, 0025 | Contrato (OpenAPI); idempotência repetindo `PUT` e ação | E2-07 | — |

### 4.2 Trilha B — Migração (`Mercado.Tools.LegacyMigration`)

Todos os testes usam um **banco sintético do legado**, criado por gerador, com as anomalias do Anexo D (corrigido pelas erratas). A rodada real (E2-22) é a única que toca a cópia restaurada, e roda só no PC de trabalho.

| ID | Entregável | Regras | ADR | Aceite | Depende de | Externo |
|---|---|---|---|---|---|---|
| E2-13 | **Base sintética e extração:** gerador do legado (tabelas "Migrar" do Anexo D) num SQL Server em contêiner; extração bruta para `legacy.*` com `run_id`; registro de fonte e de banco de origem com SHA-256; Windows-1252 → UTF-8 | MIG-28; `MIGRATION_SPEC.md` §2, §3 | 0015 | Fixture MIG-28; critério C1 da migração (contagem) | E2-10 | — |
| E2-14 | **Identidade e correspondência:** UUIDv5, resumo canônico do conteúdo + ordinal, `id_crosswalk`, `source_db`, terminal só por evidência | `MIGRATION_SPEC.md` §4 | 0015 | Critério C8; AC-R20 (dois bancos de origem com o mesmo número local; banco que mudou de terminal) | E2-13 | — |
| E2-15 | **Regras de vendas e pagamentos** | MIG-01 a MIG-07, MIG-12 a MIG-15, MIG-30 | 0023 | AC-R09 (fixture por regra e combinações); critérios C2, C4, C5, C6 | E2-14 | — |
| E2-16 | **Regras de cadastro, clientes e usuários** | MIG-10, MIG-11, MIG-16, MIG-24 a MIG-27, MIG-29 | 0023 | AC-R09; critério C9 | E2-14, E2-03 | — |
| E2-17 | **Regras fiscais e tributárias;** lista de saneamento com denominadores | MIG-17 a MIG-22, MIG-31, MIG-34, MIG-35 | 0009, 0023 | AC-R27; critério C10; AC-R09 (ECF, SAT e NF-e sem campo fabricado; item histórico) | E2-14, E2-04 | — |
| E2-18 | **Conciliação de duplicidades:** as cinco classes, relatório lado a lado, arquivo de decisões **fora do repositório**, aplicação repetível das decisões | MIG-08, MIG-09; `MIGRATION_SPEC.md` §6 | 0015 | Critério C3; AC-R20, AC-R21 | E2-15 | — |
| E2-19 | **XML do legado:** SAT, montagem das NFC-e a partir dos lotes, NF-e com `nfeProc`, eventos e inutilizações, cobertura por ano | MIG-32, MIG-33; `MIGRATION_SPEC.md` §8 | 0015 | AC-R26; critério C13 | E2-17 | F2 (XML do SAT a localizar; faltas só aparecem no relatório) |
| E2-20 | **Arquivo histórico e mapa das 102 tabelas:** `legacy_archive`, planilha `legacy-archive-map` | MIG-23, MIG-36; `MIGRATION_SPEC.md` §5.2 | 0015 | Critérios C11, C12 | E2-13 | L4 (saldo de estoque segue MIG-23) |
| E2-21 | **Carga e conferência:** carga só por inserção em banco descartável; relatório da rodada (Markdown e CSV, sem dados pessoais) | `MIGRATION_SPEC.md` §1, §3, §7 | 0015, 0023 | Critérios C1 a C13 sobre o sintético; AC-R09, AC-R21 | E2-15 a E2-20, E2-11 | — |
| E2-22 | **Rodada real local:** duas rodadas sobre `SMercado_Copia` (e `TMercado` disponíveis) no PC de trabalho; relatório agregado; lista de candidatos para decisão humana | Todas as MIG | 0015 | Critérios C1 a C13 sobre a cópia real; C8 entre as duas rodadas | E2-21 | **Decisões de duplicidade** pelo usuário (com a loja, se preciso) |

### 4.3 Trilha C — Operação do servidor

| ID | Entregável | Regras e garantias | ADR | Aceite | Depende de | Externo |
|---|---|---|---|---|---|---|
| E2-25 | **Cópia externa mínima** (antecipada do backup, PI-04): porta de cópia externa no `Mercado.Backup`; cifra com `age` para as duas chaves públicas, envia por `rclone copy` a cada destino configurado, **confirma relendo o resumo no destino** e registra a confirmação; destinos de teste (pasta local separada e um remoto de teste do `rclone`) até U6. Serve ao diário de provisionamento (E2-08) e, depois, ao backup (E2-23) e à NF-e (E4-06) | `FISCAL_SPEC.md` §4.2; `BACKUP_RECOVERY.md` §1 | 0012, 0019 | Integração com destino de teste: só confirma depois de reler o resumo; destino que falha não confirma; queda entre o envio e a confirmação não entrega a série | E0-05 | U6 (destinos reais, só na produção) |
| E2-23 | **Backup:** foto única (`pg_export_snapshot`, `pg_dump --snapshot`, XML, configuração), manifesto interno, `age` para duas chaves públicas, `rclone copy`, manifesto externo encadeado, conferência no destino, retenção, cotas, envio extraordinário (diário e NF-e), tudo sobre a cópia externa do E2-25; prova F11 | `BACKUP_RECOVERY.md` §2 a §4; `SECURITY.md` §4 | 0012 | Teste automatizado de backup com dados sintéticos e chaves de teste (AC-R16, parte); alerta de cota (AC-R17, parte) | E2-10, E2-08, E2-25 | **U6** (destinos reais), F11, F10; D1 e D2 só mudam a agenda; D7 o teste mensal |
| E2-24 | **Instalação do servidor** (`deploy/server`): PostgreSQL na versão fixada, `pg_hba`/`pg_ident`, usuários, conta do serviço, certificado, ferramentas com resumo conferido; F7 confirmado no sistema escolhido | `DEPLOYMENT.md` §2; `SECURITY.md` §3 | 0017 | Instalação do zero numa VM do sistema escolhido, seguindo só o roteiro | E2-12, E2-23 | **U2** |

### 4.4 Critério de conclusão da etapa 2

1. **Da proposta:** os totais batem com o antigo, as duplicidades estão confirmadas e os relacionamentos conferem; na prática, critérios C1 a C13 da migração aprovados sobre a cópia real, com C8 (duas rodadas idênticas) e toda diferença explicada em `v_reconciliation`.
2. Decisões de conciliação registradas no arquivo de decisões, com quem decidiu.
3. S13 verde; persistência verde para todos os esquemas; AC-R09, AC-R20, AC-R21, AC-R26 e AC-R27 com testes nomeados em `TESTING.md` §10 e verdes.
4. Backup funcionando num servidor de teste com o disco local e destinos remotos de teste, com restauração de um backup sintético conferida. **U6 não bloqueia o fechamento da etapa 2** (PI-08): os destinos reais (Google Drive e OneDrive da loja) são exigidos no ensaio E5-03 e na entrada em produção (§8.1).

## 5. Etapa 3 — Caixa com NFC-e

### 5.1 Bloco A — Banco do caixa e sincronização

| ID | Entregável | Regras e garantias | ADR | Aceite | Depende de | Externo |
|---|---|---|---|---|---|---|
| E3-01 | **Persistência do caixa:** SQLite em WAL com `synchronous=FULL`, `foreign_keys=ON`, fila de escrita única, quatro grupos de tabelas, `db_identity` com vínculo à máquina, recusa de `backup_copy`, `schema_info` com `min_app_version`, migrações só aditivas (verificadas), cópia local a cada 15 min pela API de backup, `quick_check` ao iniciar, FTS5 (resultado de E0-P4) | FIS-007, FIS-INV-9; `DATA_MODEL.md` §3; `BACKUP_RECOVERY.md` §6 | 0005, 0011, 0019 | Persistência SQLite; queda (harness da E0-P6); AC-R02 (parte) | E0-P4, E0-P6, E2-10 (mesmas colunas dos fatos) | — |
| E3-02 | **Credencial do caixa e TLS fixado:** cadastro por pendrive ou código de 20 caracteres, segredo no `ISecretStore` (DPAPI de máquina ou `0600`), pin atual e seguinte | `SECURITY.md` §4, §6; `CONTRACTS.md` §5 | 0010 | Integração; troca de TLS (AC-R18, parte) | E2-08, E2-12 | — |
| E3-03 | **Sincronização para baixo no caixa:** área de espera, ativação por transação, cursor ativado durável, snapshot com troca atômica, réplicas de `catalog`, `tax`, `identity`, `customers`, `settings` | SYN-G7, SYN-G8; `SYNC_PROTOCOL.md` §3.2 a §3.4 | 0006 | S14, S15, S16, S17; AC-R01, AC-R12 | E2-02, E3-01 | — |
| E3-04 | **Sincronização para cima:** fila de saída com `seq` contíguo e bytes do envelope, aperto de mão e sessão, `push`, aplicação idempotente com ACK por mensagem, classes de falha, quarentena, limites, *upcasters* e amostras douradas em `contracts/sync/v1` | SYN-G1, SYN-G2, SYN-G3, SYN-G5, SYN-G6; `SYNC_PROTOCOL.md` §2.1 a §2.7; `CONTRACTS.md` §6 | 0006, 0011 | S1, S2, S3 (conflito), S7, S8, S9, S10, S11; AC-R10, AC-R11; S7 de AC-R19 | E2-10, E3-01, E3-02, E0-P5 | — |
| E3-05 | **Época e restauração do servidor:** época, marca externa, detecção pelos caixas, relatório da réplica, reenvio, referências `unresolved`, série `recovered`, congelamento, readoção, terminal revogado, `series_retired` | SYN-G4; `SYNC_PROTOCOL.md` §2.6, §4 | 0006, 0019, 0022 | S4, S5, S6, S12, S19; AC-R03; S19 de AC-R18 | E3-03, E3-04, E2-08 | — |
| E3-06 | **Exportação de emergência e importação administrativa de fatos tardios** (com os ajustes da v0.2.2: conteúdo × transição, `document_conflict`, `displaced`) em `Tools.Admin` (`export-pending`, `import-late-facts`) | `SYNC_PROTOCOL.md` §2.8, §2.9; FIS-INV-1 | 0006, 0019 | S3 (importação), S20; AC-R02, AC-R10 | E3-05, E3-11, E3-15 | — |

### 5.2 Bloco B — Venda e pagamento

| ID | Entregável | Regras e garantias | ADR | Aceite | Depende de | Externo |
|---|---|---|---|---|---|---|
| E3-07 | **`Sales`, venda e itens:** abertura com CPF/CNPJ, itens por código e busca, balança, estorno de item, desconto com rateio, totais, travas, liberação por supervisor, códigos de erro | VEN-001, VEN-002, VEN-003 (regra geral), VEN-004, VEN-005, VEN-006, VEN-008, VEN-009, VEN-010, VEN-013; ITM-001, ITM-003 a ITM-008, ITM-012, ITM-014 | 0003, 0004 | Unidade; propriedade (AC-R14); mutação no domínio de `Sales` | E0-05, E2-03, E2-05 (contratos) | H4 (pesagem); L1 (ITM-014 segue o padrão) |
| E3-08 | **`Payments` e etapa de pagamento:** formas do v1, `tPag` pela matriz, troco, valor absurdo, `payment_started_at`, linha gravada ao digitar, conferência obrigatória na retomada, estorno registrado | PAG-001, PAG-003 a PAG-007, PAG-009; VEN-007, VEN-016, VEN-017 | 0004, 0008 | Unidade; queda em `AfterPaymentStarted` e `AfterPaymentLine` (AC-R08, parte) | E3-07, E2-06 | C4 (padrão: códigos do legado); L6, L8 (lançamento manual) |
| E3-09 | **`Identity` no caixa:** login sem rede, bloqueio após 5 erros, permissões da última versão gravadas na ação, bloqueio de tela, troca de operador, liberação por supervisor | USR-004 a USR-007; VEN-001 | 0010 | Unidade; usuário revogado off-line (AC-R18, parte) | E3-03, E2-07 | — (D6 aprovada, REG-05) |

### 5.3 Bloco C — Fiscal

| ID | Entregável | Regras e garantias | ADR | Aceite | Depende de | Externo |
|---|---|---|---|---|---|---|
| E3-10 | **`Fiscal.Simulator`:** `IFiscalGateway` com respostas, atrasos e falhas programáveis | `CONTRACTS.md` §7; `TESTING.md` §8 | 0008 | Usado por todos os cenários fiscais | E0-P8, E0-05 | — |
| E3-11 | **`FiscalDocuments`, núcleo:** máquinas de documento e de ação fiscal externa, série com dono, reserva do número na finalização, versões de XML, documento canônico, invariantes, relógio | FIS-INV-1 a FIS-INV-9, FIS-004; `FISCAL_SPEC.md` §4, §5 | 0007, 0008 | Fiscal 1, 13, 17, 21; mutação na máquina fiscal | E3-10, E2-05 (contratos) | — |
| E3-12 | **Checkout (em `Sales`):** finalização numa transação (número, redeterminação, payload neutro, assinatura, gravação), transmissão, desfecho, `print_job` e fila na mesma transação, recuperação na inicialização (`FISCAL_SPEC.md` §10) | VEN-012, VEN-014, ITM-010, TRI-007, FIS-001, FIS-002, FIS-005 | 0008, 0009, 0014 | Queda: todos os pontos de `TESTING.md` §6; Fiscal 15, 16; AC-R06, AC-R08, AC-R13 | E3-07, E3-08, E3-11, E3-04 | D5 (segue FIS-005) |
| E3-13 | **Resposta perdida, contingência e reconciliador:** consulta correlacionada, duplicidade ≠ confirmação, contingência off-line, `Superseded`, alertas de prazo | `FISCAL_SPEC.md` §5.2, §7, §7.1, §8 | 0008 | Fiscal 5, 6, 7, 10, 11, 12, 14, 18; AC-R05 (parte), AC-R06, AC-R07 | E3-12 | C2 (prazos), HML-5, HML-6 (comportamento real) |
| E3-14 | **Cancelamento, cancelamento por substituição e inutilização** | VEN-011; `FISCAL_SPEC.md` §7.2, §7.3, §9 | 0008 | Fiscal 8, 9; AC-R05 | E3-13 | HML-3; C14 (se HML-3 não se comprovar) |
| E3-15 | **Rejeição, correção de destinatário e venda paga com fiscal pendente** (mensagem `sale.paid_fiscal_pending@1`) | VEN-003 (exceção), VEN-015; `FISCAL_SPEC.md` §6.1 | 0008 | Fiscal 2, 3, 4; AC-R06, AC-R08 | E3-12 | — |
| E3-16 | **Adaptador `Fiscal.Unimake`:** implementa a porta; NFC-e e NF-e no leiaute fixado na matriz; IBS/CBS; cNF **convencional** | `FISCAL_SPEC.md` §1, §14, §16; `CONTRACTS.md` §7 | 0002, 0008; 0020 **não** adotado até HML-2 | Contrato offline (XSD) com os mesmos casos do simulador | E0-P8, E2-06 | C12 (versão do leiaute); HML-5 pode trocar a biblioteca |

### 5.4 Bloco D — Impressão, aparelhos, tela e desempenho

| ID | Entregável | Regras e garantias | ADR | Aceite | Depende de | Externo |
|---|---|---|---|---|---|---|
| E3-17 | **`Printing` e trabalhador do `print_job`:** DANFCe neutro com QR Code e imposto aproximado, segunda via, efeito depois do commit, gaveta nunca reaberta sozinha | PAG-010, TRI-006; `FISCAL_SPEC.md` §15 | 0014 | Fotos do cupom; Fiscal 20 | E3-12 | C10 (via adicional) |
| E3-18 | **Aparelhos:** `Devices.OpenAC` e `Devices.Simulated` (`IScale`, `IReceiptPrinter`, `ICashDrawer`), tela de diagnóstico | ITM-004; `CONTRACTS.md` §8 | 0002 | Unidade com portas virtuais; arquivos dourados ESC/POS | E0-P3 | Hardware real só em E3-23 |
| E3-19 | **Telas do PDV:** abertura com CPF (F12), leitura, busca (P), balança (B), estorno (`-`/F7), desconto, pagamento, conferência na retomada, venda recuperada, pendência fiscal, **consulta de preço, reimpressão, troca de operador**, faixa de homologação; instrumentação de tempos | `ARCHITECTURE.md` §6.1 e §9; `TESTING.md` §1 (tela) | 0001 | Fluxos de teclado e fotos (Avalonia.Headless) | E3-07 a E3-18, E0-P10 | L15 (funções essenciais) |
| E3-20 | **Desempenho:** `Mercado.Performance.Tests` com 12.500 produtos e 10 anos de vendas sintéticas, as 13 metas de `TESTING.md` §9 instrumentadas, comparação entre versões | `TESTING.md` §9 | — | AC-R24 (métricas definidas e medidas) | E3-19 | F3 (PC de referência), H2, H5 |

### 5.5 Bloco E — Prova com o mundo real

| ID | Entregável | O que fecha | Aceite | Depende de | Externo |
|---|---|---|---|---|---|
| E3-21 | **Suíte de homologação** (`Mercado.Fiscal.Homologation.Tests`): os 12 itens de `FISCAL_SPEC.md` §12, na ordem Unimake → DFe.NET → ACBrLib, manual e fora do CI | F5; HML-1 a HML-6; decisão da biblioteca; ADR-0008 e ADR-0020 | Homologação 7 de AC-R04; AC-R15 (parte) | E3-16 (e o adaptador alternativo, se preciso) | **F1** (certificado válido), CSC de homologação, PC de caixa de teste |
| E3-22 | **Ajuste pela homologação:** aplicar o resultado de cada HML (valor de tolerância na matriz, cerca de inutilização ligada ou pendência C14, recomposição do `nfeProc`, ADR-0020 adotado ou rejeitado; troca de adaptador, se HML-5 reprovar a Unimake) | HML-1 a HML-6 | Cenários fiscais do simulador atualizados e verdes | E3-21 | Contador (C14, se aplicável) |
| E3-23 | **Aceitação física em equipamento de teste:** MP-4200 TH, balança Toledo e gaveta reais; pelo menos 10 cortes de energia na finalização; **um dia de vendas simuladas**; medições no PC de referência e ajuste de `TESTING.md` §9 por ADR; nunca em PC que roda o legado | `TESTING.md` §6 e §9; ITM-002 com o formato real (L10) | AC-R02 (procedimento), AC-R24 | E3-19, E3-20, E3-22 (depois dos ajustes da homologação; PI-06) | PC de teste e aparelhos da loja; F3; L10 |
| E3-24 | **Saneamento fiscal com o contador:** lista de saneamento (E2-17); a partir da versão 0 importada, que continua rascunho e nunca é publicada (`FISCAL_SPEC.md` §3.5), uma **versão nova saneada**; perfis aprovados em lote com registro; publicação dessa versão | TRI-005, CAD-006 | Versão saneada aprovada pelo contador e publicada, sem pendência bloqueante; versão 0 intacta em rascunho (PI-07) | E2-17, E2-04, E2-05 | **C1**, C5, C8, C11 |

### 5.6 Critério de conclusão da etapa 3

1. **Da proposta:** um dia de vendas simuladas sai sem erro (E3-23) e o contador valida o cadastro fiscal (E3-24).
2. Biblioteca fiscal decidida pela homologação, com HML-1 a HML-6 registrados como comprovados ou com a alternativa adotada (E3-21, E3-22).
3. Verdes no CI: queda (`TESTING.md` §6, todos os pontos); S1 a S17, S19, S20; Fiscal 1 a 18, 20, 21 (o 19 é da NF-e, etapa 4).
4. AC-R01, AC-R02, AC-R03, AC-R05 a AC-R08, AC-R10 a AC-R14, AC-R23 e AC-R24 com testes nomeados e verdes; AC-R18 nas partes de unidade e S19.
5. Metas de desempenho medidas no PC de referência e quadro de `TESTING.md` §9 ajustado por ADR, se preciso.

## 6. Etapa 4 — Gestão

### 6.1 Entregáveis

| ID | Entregável | Regras e garantias | ADR | Aceite | Depende de | Externo |
|---|---|---|---|---|---|---|
| E4-01 | **Base da gestão:** `ApiClient`, `Ui.Management`, login de gestão, sessões, checagem de permissão | USR-003, USR-008; `CONTRACTS.md` §4 | 0010 | Contrato da API; telas | E2-12, E2-07 | — |
| E4-02 | **Produtos e preços** (telas e API), importação das tabelas oficiais (NCM, CEST, IBPT) por script | CAD-001 a CAD-008, TRI-006 | 0009 | Unidade; telas | E4-01, E2-03, E2-04 | L13 |
| E4-03 | **Fiscal na gestão:** fila de perfis pendentes, edição, aprovação e publicação de regras; painel fiscal (`v_fiscal_pending`); resolução auditada de `Uncertain` manual (alternativa de HML-6) e de `number_conflict` / `displaced` | TRI-003, TRI-004, CAD-006; `SYNC_PROTOCOL.md` §2.9 | 0008, 0009 | Unidade; AC-R05 (resolução posterior) | E4-01, E3-11 | — |
| E4-04 | **Usuários, caixas e sincronização** (telas): papéis; cadastro de caixa; aposentar (tomar série); revogar; quarentena, reprocessamento, referências recuperadas | USR-008, USR-011; `FISCAL_SPEC.md` §4.3; `SYNC_PROTOCOL.md` §2.5 | 0010, 0019 | AC-R03 e AC-R18 (aceitação) | E4-01, E2-08, E3-05 | — |
| E4-05 | **Relatórios** (`Reporting`): vendas por período, hora, grupo, forma e caixa; curva ABC; lucro; conferência fiscal; as quatro famílias separadas; CSV | `MODULES.md` §2.11; `MIGRATION_SPEC.md` §5.1 | 0005 | AC-R21; meta "relatório de 1 ano ≤ 5 s" | E2-11, E4-01 | — |
| E4-06 | **NF-e pelo servidor:** emissão na gestão, série do servidor, cópia externa confirmada **por versão** antes de transmitir, cópia pós-autorização, recuperação, `needs_reconciliation` após restauração | FIS-003; `FISCAL_SPEC.md` §11 | 0008 | Fiscal 19; AC-R04 (parte simulada) | E3-11, E3-16, E2-23, E2-25 | L3, C11; HML-1 (só muda o RPO declarado); U6 (destino externo real) |
| E4-07 | **Saúde e alertas:** pulsação, painel (`DEPLOYMENT.md` §7), alertas, verificação diária da corrente de auditoria, envio externo de erros com filtro de dados pessoais testado | `SYNC_PROTOCOL.md` §7; `SECURITY.md` §7, §8 | — | Teste do filtro; teste de cada alerta | E3-04, E2-09 | **U4** (canal; até lá, painel e e-mail) |
| E4-08 | **`Tools.Admin`:** cadastrar e readotar caixa, `restore` (gira época, congela séries), `verify-backup`, leitura do diário de provisionamento | `BACKUP_RECOVERY.md` §5, §8; `SYNC_PROTOCOL.md` §4.4 | 0012, 0019 | S4, S5 pela ferramenta; restauração de backup sintético | E2-23, E3-05 | D7 (uso mensal com a chave do usuário) |
| E4-09 | **Atualização automática:** pacotes no servidor, manifesto Ed25519, anéis, só com o caixa ocioso, cópia `backup_copy` antes, volta de versão, janela de volta e `release.admin` | `DEPLOYMENT.md` §4 a §6; `CONTRACTS.md` §6 | 0011, 0018 | AC-R19 (teste de atualização) | E0-P1, E3-01 | **U8** (chave real; até lá, chave de teste) |
| E4-10 | **Funções condicionais da matriz de escopo**, cada uma um entregável próprio **só se a loja confirmar o uso**: `Tills` (CXA-001 a CXA-004; CXA-005 testada como ausência de chave); fiado e cheque (PAG-002, PAG-008, S18); exportação mínima às balanças MGV, se bloqueante | `ARCHITECTURE.md` §9 | 0001 (módulo novo pelo `MODULES.md` §5) | Testes das regras; S18 se houver fiado | Etapa 3 | **L5, L7, L9, L12, L15** |

### 6.2 Critério de conclusão da etapa 4

1. **Da proposta:** a dona da loja faz o dia a dia com dados reais, no ambiente de sombra local, e aprova.
2. Matriz de escopo congelada com as respostas da loja (AC-R28); funções condicionais incluídas ou fora, sem chave de configuração.
3. Fiscal 19 verde; AC-R04 (parte simulada), AC-R19 e AC-R21 verdes.

## 7. Etapa 5 — Sombra e ensaios

### 7.1 Entregáveis

| ID | Entregável | Fecha | Aceite | Externo |
|---|---|---|---|---|
| E5-01 | **Rodada diária de sombra** no PC de trabalho, primeira coleta de dados atualizados (REG-04): backup do legado → migração num banco descartável → comparação de totais originais e corrigidos, preços e relatórios; medição do tamanho do backup | `MIGRATION_SPEC.md` §9.1; F9 | Cada diferença documentada e justificada | Backups diários do legado trazidos pelo usuário |
| E5-02 | **Nova virada incremental e comparação de três vias** (`legacy.loaded_record`) | `MIGRATION_SPEC.md` §9.3 | AC-R20 (nova virada), AC-R22 (cada venda e nota contada uma vez) | — |
| E5-03 | **Ensaios de restauração:** servidor perdido; perda da loja inteira; NF-e depois do backup; backup baixado de cada destino e restaurado com a chave externa | `BACKUP_RECOVERY.md` §1, §8 | AC-R16, AC-R17, AC-R04 (recuperação) | D2, D7, U6 |
| E5-04 | **Ensaio de virada e de volta**, com pendência fiscal e cadastro alterado, cronometrado | `MIGRATION_SPEC.md` §9.2 a §9.4; ADR-0016 | AC-R22 | **D4** |
| E5-05 | **Roteiros** em `deploy/`: servidor, caixa, `aceitacao.md`, `virada.md`, `voltar-ao-legado.md`, `restaurar-servidor.md`, troca de PC de caixa | `DEPLOYMENT.md` §2, §3, §8 | Cada roteiro executado por quem não o escreveu, sem improviso | U2 |

### 7.2 Critério de conclusão da etapa 5

1. **Da proposta:** cada diferença em preços, saldos e relatórios documentada e justificada, ao longo de cerca de 2 semanas.
2. E5-03 e E5-04 aprovados, com os tempos medidos no plano da virada.
3. Todos os portões do §8.1 resolvidos ou com data.

## 8. Etapa 6 — Virada

### 8.1 Portões de entrada em produção

Nada vai à produção sem todos estes itens. Cada um é verificável por um registro (decisão escrita, resposta, teste verde ou ensaio).

| Portão | Condição |
|---|---|
| Decisões do usuário | D1 a D8 decididas, aceitas ou recusadas com o risco por escrito; U2, U3, U4, U6 e U8 resolvidas (U7 pode ficar para depois: nada é anonimizado automaticamente) |
| Loja | L1 a L15 respondidas; matriz de escopo congelada (AC-R28) |
| Contador | C1 (regras), C2 (prazos), C3 (faixa de séries), C4, C5, C6, C7, C10, C11, C12 (conteúdo da matriz normativa); C8 (política de produto novo); C13 (devolução); C14, se HML-3 não se comprovou. C9 já tem padrão (fora do v1) |
| Homologação | F5 e HML-1 a HML-6 comprovados ou com a alternativa adotada e documentada |
| Fatos | F1 (certificado válido), F3 e F4 registrados; F9, F10 e F11 medidos |
| Testes | Todos os AC-R de prioridade P0 e P1 verdes; AC-R25 na revisão desta versão; desempenho medido no PC de referência |
| Ensaios | E5-03 e E5-04 aprovados; roteiros de E5-05 prontos |

### 8.2 Entregáveis e conclusão

| ID | Entregável | Conclusão |
|---|---|---|
| E6-01 | Conferência dos portões do §8.1, assinada pelo usuário | Lista completa |
| E6-02 | Virada pelo roteiro (`MIGRATION_SPEC.md` §9.2), com conferência C1 a C13 e séries novas por modelo | Caixas vendendo no sistema novo |
| E6-03 | Primeira semana acompanhada (painel diário, critérios de volta combinados antes, `MIGRATION_SPEC.md` §9.3) | **Da proposta:** a primeira semana roda estável |

## 9. Estratégia incremental de testes e CI

### 9.1 O que entra na verificação a cada etapa

| Etapa | Suítes que passam a rodar em todo PR |
|---|---|
| 0 | Unidade, propriedade, arquitetura, verificador de documentos, catraca de rastreabilidade, varredura de segredos, harness de queda (E0-P6) |
| 2 | + persistência em PostgreSQL real (Testcontainers), S13, migração com o banco sintético do legado (SQL Server em contêiner), contrato da OpenAPI e da matriz normativa |
| 3 | + persistência SQLite, queda em todos os pontos, sincronização com servidor e 2 caixas em processos separados (S1 a S20), cenários fiscais no simulador, tela (Avalonia.Headless), amostras douradas das mensagens |
| 4 | + contrato da API com o `ApiClient`, telas de gestão, Fiscal 19 |

**Fora do CI, sempre:** homologação SEFAZ (manual, com certificado), migração com dados reais (só no PC de trabalho), corte físico de energia, chave real de assinatura.

### 9.2 Onde e quando roda

- **Em todo PR:** `pwsh tools/verify.ps1` no Linux; no Windows, nos PRs de classe B e C, em cada integração no `main` e no noturno (`GOVERNANCE.md` §10.2). PR só de documentos (só arquivos `*.md`, nenhum deles fonte de IDs do §9.3 nem em `src/`, `tests/` ou `tools/`, onde um `.md` pode ser lido por código ou teste) roda só o verificador de documentos e a varredura de segredos; enquanto esses passos não existem (até o E0-02b), roda a verificação completa no Linux, e nunca passa sem rodar nada. Um PR A que quebre o Windows aparece no `main` e é tratado como `main` vermelho (`GOVERNANCE.md` §6, item 8). Testes com PostgreSQL e SQL Server em contêiner rodam no Linux; o comportamento do PostgreSQL no Windows é coberto pela E0-P2 e pelo roteiro de instalação (E2-24).
- **Noturno e antes de cada versão:** mutação (Stryker.NET) nos núcleos puros (`TESTING.md` §1); propriedade com mais iterações; microbenchmarks comparados com a versão anterior; uma rodada longa de sincronização com falhas aleatórias.
- **Em cada versão candidata:** desempenho completo (`TESTING.md` §9) e roteiro de aceitação reduzido no ambiente de homologação (`DEPLOYMENT.md` §5).
- **Tempo:** a verificação de PR deve ficar abaixo de ~20 minutos. Se passar, a suíte pesada é dividida ou paralelizada, **nunca pulada**.
- **Teste instável** é defeito de prioridade alta: corrige ou reverte a mudança que o causou. Marcar como ignorado é proibido (`AGENTS.md` §3, item 8).

### 9.3 Rastreabilidade sem travar o começo

A verificação falha se houver regra sem teste (`TESTING.md` §2). Para isso valer desde o primeiro dia sem bloquear tudo, há uma **catraca**: `tests/rules-without-tests.txt` lista os IDs ainda sem teste. A verificação falha se (a) um ID sem teste não estiver na lista, (b) um ID da lista já tiver teste (a lista só encolhe), (c) um teste citar ID inexistente, (d) a lista ganhar um ID em relação à versão da base do PR (no CI, o SHA base do PR; na máquina, `git merge-base HEAD origin/main`), salvo se a regra também for nova no mesmo PR, ou (e) a lista tiver uma entrada que não é ID definido. Sem (d), retirar um teste e pôr o ID na lista passaria (PI-02); mexer na lista é classe C (`GOVERNANCE.md` §4.2). **Partida da catraca:** no PR que cria a lista, a base ainda não tem o arquivo, e só nesse caso (d) não se aplica; (a), (b) e (e) garantem que a lista inicial seja exatamente a dos IDs sem teste. Com a lista na base, (d) vale sempre, e base indisponível faz a verificação falhar. Cada entregável remove da lista os IDs que cobre. Na entrada em produção, a lista está vazia (exceto funções fora do v1, que continuam listadas com o motivo). O mesmo vale para os AC-R: **antes de implementar a parte afetada, o PR preenche a coluna "Testes" de `TESTING.md` §10 com os nomes dos testes** (AC-R24).

### 9.4 Ordem dentro de cada entregável

1. Ler as regras e os critérios citados na linha do entregável.
2. Escrever os testes com `[Rule]` (e o nome em `TESTING.md` §10, se houver AC-R) e vê-los falhar.
3. Implementar no módulo dono, respeitando as camadas.
4. Rodar a verificação completa.
5. Atualizar documentos e encerrar (§11).

## 10. O que pode começar já × o que está bloqueado

**Regra geral:** as pendências bloqueiam **valores**, **provas com o mundo real** e a **produção**, quase nunca o código. Enquanto não houver resposta, o código segue a coluna "Até decidir" de `OPEN_QUESTIONS.md`, que é sempre a opção segura.

### 10.1 Pode começar já (com a autorização do usuário)

Toda a etapa 0 (U3/G4 decididos, REG-05); os entregáveis da etapa 2 exceto os destinos reais do backup (U6) e a instalação no servidor escolhido (U2); da etapa 3, E3-01 a E3-20; da etapa 4, E4-01 a E4-08. Nenhum deles precisa de resposta da loja, do contador ou da homologação para ser escrito e testado.

### 10.2 Bloqueado, por grupo

| Pendência | Bloqueia | Enquanto isso |
|---|---|---|
| **D1** | Agenda do backup em produção; portão §8.1 | E2-23 implementa a cópia na nuvem como destino com agenda; produção sem resposta usa só a noturna |
| **D2** | E5-03 (parte da cópia desconectada); portão | O mesmo código copia para disco local; só o procedimento depende |
| **D3** | Nada no código | Senha de caixa separada (padrão); ADR-0010 continua "aguarda usuário" |
| **D4** | Aceite de E5-04 e do ADR-0016; portão | Procedimento como em `MIGRATION_SPEC.md` §9.3 |
| **D5** | Nada no código | FIS-005: toda venda concluída tem documento |
| **D7** | Rotina mensal em produção; portão | `verify-backup` construído (E4-08) |
| **D8** | Nada | Sem API fiscal de reserva |
| **U2** | E2-24, confirmação final da F7, medições com servidor e caixa no mesmo PC | Código portável; provas em Windows e Linux |
| **G1 a G6** | Entrada em vigor da governança (`GOVERNANCE.md`) | Nada começa: a implementação já depende da autorização do proprietário |
| **U4** | Adaptador do canal de alerta (E4-07) | Painel e e-mail |
| **U6** | Destinos reais de E2-23 e E2-25, F11, cópia externa real da NF-e (E4-06), E5-03; entrada em produção. Não bloqueia o fechamento da etapa 2 (§4.4) | Destinos locais e de teste |
| **U7** | Nada no v1 | Nada é anonimizado |
| **U8** | Primeira versão assinada para a loja (E4-09) | Chave de teste em desenvolvimento |
| **L1, L2** | Nada no código | ITM-014 e VEN-014 seguem o padrão |
| **L3** | Uso real da NF-e (E4-06 já está no escopo) | NF-e pela gestão, sem contingência |
| **L4** | Nada no v1 | MIG-23 |
| **L5, L7** | E4-10 (fiado, cheque) | Fora do v1, sem chave |
| **L6, L8** | Nada | Lançamento manual |
| **L9, L12** | E4-10 (`Tills`) | Fora do v1, sem chave |
| **L10** | Valores do formato de etiqueta; parte de E3-23 | Interpretação configurável (E2-03) |
| **L11** | Plano de instalação (E5-05) | Funciona nos dois casos |
| **L13** | Nada | A tela mostra os dois |
| **L14** | Procedimento de devolução; portão | Sem função de devolução |
| **L15** | Congelamento do escopo (AC-R28); talvez E4-10 (MGV) | Consulta de preço, reimpressão e troca de operador já estão em E3-19 |
| **C1** | E3-24 e o fim da etapa 3; produção | Versão de regras 0 em rascunho, não publicável |
| **C2, C4, C5, C6, C7, C10, C11, C12** | Valores da matriz normativa (E2-06); produção | Valores marcados "a confirmar", que bloqueiam produção; desenvolvimento e homologação usam o leiaute público vigente, marcado |
| **C3** | Alocação de série em produção | Faixa de homologação separada; nenhuma série de produção alocada |
| **C8** | Nada no código | Exigir aprovação (CAD-006) |
| **C9** | Nada | Fora do v1 |
| **C13** | Procedimento de devolução; portão | — |
| **C14** | Só se HML-3 não se comprovar | Pendência explícita, sem ação automática |
| **HML-1** | Declaração do RPO da NF-e | A cópia pós-autorização é enviada de qualquer jeito (E4-06) |
| **HML-2** | ADR-0020 | cNF convencional; o HMAC só entra se comprovado **antes da primeira emissão** da série (`FISCAL_SPEC.md` §16) |
| **HML-3** | Inutilização automática do `Superseded` que não consta | Pendência explícita |
| **HML-4** | Valor da tolerância na matriz | Teste com casos sintéticos |
| **HML-5** | Escolha final da biblioteca | Unimake (REV54); a porta isola a troca |
| **HML-6** | Confirmação automática por consulta correlacionada | `Uncertain` até resolução manual (E4-03) |
| **F1** | E3-21 (homologação) e produção | Simulador e E0-P8 |
| **F2** | Nada; só a cobertura no relatório (E2-19) | Faltas listadas |
| **F3, F4** | Medições finais (E3-23); registro USR-011 | Metas iniciais |
| **F9, F10, F11** | Ver E5-01, D1 e E2-23 | Estimativas |

## 11. Classe de risco, executor e procedimento de cada tarefa

**Procedimento:** ficha, fluxo, relatório, revisão e integração estão em `GOVERNANCE.md` §5 e §6 e em `AGENTS.md` §6 e §9; a ficha segue o modelo do `GOVERNANCE.md` §5.7, aponta para a linha do entregável e lista o que ler. Pendência que toca a tarefa segue o "Até decidir"; se a tarefa exigir decidi-la, o executor para e reporta (`AGENTS.md` §5). `DATA_MODEL.md` é indicativo: o PR que cria a tabela acerta o documento. O andamento é o histórico de PRs; este plano só muda quando o plano muda.

**Classe e executor de cada entregável** (`GOVERNANCE.md` §4). A tabela dá a classe do entregável; um PR que o divide nunca fica abaixo da classe mínima pelos caminhos (`GOVERNANCE.md` §4.2), e o IAlead pode subir a classe na ficha.

| Classe | Entregáveis |
|---|---|
| **C** | E0-01, E0-02, E0-06a e E0-06b (criam a verificação, `GOVERNANCE.md` §4.1); E0-03; provas E0-P4, E0-P6 e E0-P7; E2-01, E2-02, E2-04 a E2-08, E2-10, E2-13 a E2-21, E2-23, E2-25; E3-01 a E3-09, E3-11 a E3-16, E3-22; E4-03, E4-06, E4-08, E4-09; E4-10 na parte de fiado; E5-02 |
| **B** | E0-04, E0-05; provas E0-P1 a E0-P3, E0-P5, E0-P8 a E0-P10; E2-03, E2-09, E2-11, E2-12, E2-24; E3-10, E3-17 a E3-20; E4-01, E4-02, E4-04, E4-05, E4-07, E4-10 (exceto fiado); E5-05 |
| **Operação** (`GOVERNANCE.md` §4.4: o PO executa ou deixa executar na máquina dele; agentes só leem relatório agregado) | E2-22, E3-21, E3-23, E3-24, E5-01, E5-03, E5-04, E6-01 a E6-03 |

- **Executor:** IAexec em todos, exceto o **E0-05 (módulo modelo)**, que o IAlead executa por ser o molde que os agentes vão copiar (`GOVERNANCE.md` §14).
- **Provas técnicas:** o IAexec mede e registra; o IAlead lê o resultado, escolhe a alternativa quando a prova falha e atualiza o ADR. Código exploratório em `spikes/` é descartável: o IAreview confere o método e o registro, não o código.
- **Classe A** não aparece na tabela: são os PRs pequenos que surgem dentro dos entregáveis (documentos, textos de tela, refatorações e testes fora de área C).

## 12. Riscos do plano

| Risco | Efeito | Mitigação | Sinal de alerta |
|---|---|---|---|
| A Unimake.DFe não cobrir contingência, cancelamento por substituição ou IBS/CBS (HML-5) | Troca de adaptador no meio da etapa 3 | E0-P8 cedo; porta própria; homologação antecipada assim que F1 permitir | E0-P8 sem a chamada de substituição |
| Respostas do contador demorarem (C1, C2, C3, C12) | Produção parada com o código pronto | Perguntas enviadas já (§13); lista de saneamento gerada cedo (E2-17) | Sem resposta 30 dias depois do envio |
| Falta de PC de teste e de aparelhos da loja | E3-21 e E3-23 atrasam | Simuladores e portas virtuais; pedir o empréstimo cedo | Etapa 3 sem data de bancada |
| Gargalo de revisão e de roteamento (o PO leva as mensagens) | Fila de PRs parada | Classe A integrada sem esperar revisão; lotes; no máximo 3 PRs B ou C esperando; mensagens curtas (`GOVERNANCE.md` §12) | Mais de 3 PRs esperando |
| Agente implementar invariante errada com teste "verde" | Defeito em núcleo fiscal ou de sincronização | Testes antes do código; conferência semântica; mutação; revisão adversarial do IAreview e decisão do IAlead nos PRs C | Nota de mutação caindo; achado BLOQUEANTE de teste incapaz de pegar defeito |
| Executor barato declarar pronto o que não está | Falsa conclusão, retrabalho | Prova só pelo GitHub: CI no SHA da cabeça e integração bloqueada sem ele; revisor lê o código, não o relatório (`GOVERNANCE.md` §9) | Relatório que diverge do diff ou do CI |
| Ficha reduzir o requisito | Código certo para a ficha e errado para a regra | Ficha aponta para a regra, não a reescreve; fichas C conferidas pelo IAreview contra a regra canônica antes da execução | Achado REDUZIDO ou AUSENTE |
| Governança crescer e virar projeto paralelo | Custo e lentidão | Teto de tamanho, ferramentas limitadas e retrospectiva por etapa (`GOVERNANCE.md` §16) | Regra nova sem incidente que a justifique |
| PCs antigos lentos (H5) | Metas não cumpridas | E0-P10 e E3-20 medem cedo; réplica enxuta | p95 acima da meta no PC de referência |
| Duplicidades do legado sem decisão humana | Etapa 2 sem fechar | Relatório com evidência lado a lado; decisões em blocos curtos | Candidatos sem decisão após a rodada real |
| Escopo crescendo (149 recursos do legado) | Prazo | Matriz de escopo; função nova só por documento e ADR quando for módulo | Pedido de função fora da matriz |
| Dado real vazando para repositório, CI ou agente | Incidente de privacidade | `SECURITY.md` §9 na verificação; migração real só local | Qualquer achado da varredura |
| Mudança normativa durante a obra (IBS/CBS, NTs) | Retrabalho fiscal | Matriz normativa versionada (ADR-0021); C6, C12 | NT nova publicada |
| Velopack não atender (F6) | Atualizador próprio | Alternativa já prevista no ADR-0018 | E0-P1 reprovada |

## 13. Pedidos a fazer já (antes do código, porque têm prazo longo)

1. **Ao usuário:** G1 a G6, U3 e D6 já decididos (REG-05; U3 e G5 revistas no REG-06); criar o repositório e as credenciais da partida (`GOVERNANCE.md` §17, item 2; `docs/tasks/LOTE-01.md`); U2 e U6 durante a etapa 0; U8 antes da etapa 4; revisar D1 a D5, D7 e D8 sem pressa (nenhuma bloqueia código).
2. **Ao contador, primeiro:** C1, C2, C3 e C12, que bloqueiam a produção; depois C4 a C8, C10, C11, C13 e C14.
3. **À loja:** L9 e L12 (turno no caixa 1), L10 (etiqueta das balanças), L15 (funções essenciais e envio às balanças), L3, L5, L7, L14; levantamento F3 e F4 dos PCs; disponibilidade de um PC reserva e dos aparelhos para a bancada de teste.
4. **Ao usuário, na loja:** F1 (validade do certificado, conferida no próprio PC, sem enviar o arquivo a ninguém) e o CSC de homologação, que a homologação exige.

## 14. Manutenção deste plano

- O plano é um documento da especificação e muda por PR, com registro no `CHANGELOG.md`.
- Mudança de **sequência, de entregável ou de classe** é decisão do arquiteto (IAlead), registrada aqui; a classe nunca fica abaixo do piso de `GOVERNANCE.md` §4.2. Mudança que toque decisão, regra ou ADR segue o caminho normal (`AGENTS.md` §4 e §5).
- Ao fim de cada etapa, uma revisão curta confere este plano com o que aconteceu e ajusta as etapas seguintes.
