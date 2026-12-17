# Arquitetura do sistema do Mercado

Versão 0.2.6 · 17/12/2026 · Corrigida na revisão de coerência R4; na v0.2.6, ADR-0025 no §8.2 e no §9 (`CHANGELOG.md`) · **Consolidada após a revisão técnica independente (rodadas R1 a R3).** Nenhum código foi escrito. O desenho tem consenso técnico; nada está comprovado até os testes de `TESTING.md` passarem. O que mudou da v0.1 e por quê está em `revisao/2026-12-17_rastreabilidade_v02.md`.

Este é o documento de entrada da especificação. Ele define a forma geral do sistema, os princípios que nenhuma mudança pode violar e onde cada assunto é detalhado. Os demais documentos ficam em `docs/` e as decisões em `docs/adr/`.

## 1. Como ler as marcações

Cada afirmação relevante leva uma marcação de origem. Assim, o revisor e os agentes sabem o que é fato, o que foi decidido e o que ainda é suposição.

| Marcação | Significado |
|---|---|
| **[FATO]** | Observado no sistema atual ou nos bancos analisados (handoff e anexos B a E) |
| **[REV54]** | Decisão já tomada na proposta, revisão 54, ou na seção 14 do handoff. Não muda sem nova decisão do usuário |
| **[ADR-nnnn]** | Decisão nova desta especificação, com justificativa em `docs/adr/` |
| **[HIPÓTESE]** | Suposição operacional ainda não confirmada. **Não é requisito.** O desenho precisa funcionar com qualquer resposta |
| **[ESTIMATIVA]** | Número calculado, ainda não medido |
| **[PENDENTE]** | Decisão em aberto, com dono definido em `docs/OPEN_QUESTIONS.md` |
| **[DECISÃO: Dn]** | Proposta que depende de aprovação do usuário (`OPEN_QUESTIONS.md` §2) |
| **[LOJA: Ln]**, **[CONTADOR: Cn]**, **[HOMOLOGAÇÃO: HML-n]** | Depende de confirmação da loja, do contador ou de prova no ambiente de homologação da SEFAZ (`OPEN_QUESTIONS.md` §3 a §5) |
| **[Rnn]** | Acordo da revisão independente, rastreado em `revisao/2026-12-17_rastreabilidade_v02.md` |

## 2. Contexto em poucas linhas

- Mercado de bairro no estado de São Paulo, Simples Nacional, **2 caixas em uso** e um PC servidor **[FATO]**.
- O uso real é **caixa, produtos e cupom fiscal**. Fiado, contas a pagar, compras e estoque estão sem uso desde 2021 **[FATO]**. Turno, sangria e suprimento não são usados no caixa 2 desde 06/10/2017 **[FATO, R3]**; o caixa 1 ainda não foi conferido.
- Volume pequeno: cerca de 4 mil vendas, 17 mil itens e 6 mil pagamentos por ano **[FATO]**; banco central na ordem de poucos GB em 10 anos **[ESTIMATIVA]**, medido no período de sombra.
- Toda venda de varejo com documento fiscal sai em NFC-e desde 16/01/2026; o SAT está proibido em SP **[FATO]**.
- **A qualidade mais importante é vender sem rede e nunca perder venda** **[FATO, dossiê]**.
- A manutenção será feita predominantemente por agentes de IA **[REV54]**.

## 3. Princípios obrigatórios

Os princípios são regras de projeto. Uma mudança que viole algum deles precisa de um ADR aprovado pelo usuário.

| # | Princípio | Consequência prática |
|---|---|---|
| P1 | **Monólito modular, sem microsserviços** [ADR-0001] | Dois executáveis (app e servidor) e bibliotecas compartilhadas. Módulos separados por fronteiras de código, não por rede |
| P2 | **Regras de negócio não dependem de bibliotecas externas** | O domínio não referencia EF Core, Avalonia, ASP.NET, Unimake ou OpenAC. Essas peças ficam em adaptadores atrás de interfaces |
| P3 | **A venda é local e durável antes de qualquer efeito externo** | A venda, o número fiscal e o XML assinado são gravados no SQLite do caixa antes de transmitir, imprimir ou sincronizar |
| P4 | **Nada é apagado** | Venda, item estornado, pagamento, documento fiscal e evento de auditoria são só acrescentados. Correção é um registro novo (cancelamento, estorno, ajuste) |
| P5 | **Repetir é seguro** | Todo envio entre caixa e servidor e toda transmissão à SEFAZ podem ser repetidos sem duplicar efeito (idempotência) |
| P6 | **O histórico é congelado** | O item vendido guarda a descrição, o preço e a tributação aplicados naquele momento. Nada é recalculado depois |
| P7 | **Contratos explícitos e versionados** | Tudo o que cruza processo (sincronização, API, banco local, fila fiscal) tem versão e testes de compatibilidade |
| P8 | **Uma fonte de verdade por dado** | Cadastros, preços, regras fiscais e usuários: servidor. Vendas, documentos fiscais e movimentos do caixa: o caixa que os criou, até o servidor confirmar o recebimento |
| P9 | **Portável por padrão** | O código roda em Windows 10/11 e Linux. Recurso específico do sistema operacional fica atrás de interface (porta serial, armazenamento protegido de segredos, serviço) |
| P10 | **Verificável por máquina** | Cada regra de negócio tem identificador e teste; cada fronteira de módulo é conferida por teste de arquitetura; um único comando valida tudo |

## 4. Visão de implantação

```
┌──────────────── Caixa (hoje 2 PCs) ────────────────┐
│ Mercado.App (modo caixa)                            │
│  ├─ telas do PDV (Avalonia)                         │
│  ├─ aplicação local: venda, tributação, fiscal      │
│  ├─ SQLite (WAL, synchronous=FULL): réplica de      │
│  │   cadastros + vendas + XML + fila de saída       │
│  ├─ adaptador fiscal (Unimake.DFe) ──────────────────┼──► SEFAZ-SP (NFC-e)
│  └─ adaptador de aparelhos (OpenAC.Net):            │
│      balança Toledo, Bematech MP-4200 TH, gaveta    │
└───────────────┬─────────────────────────────────────┘
                │ HTTPS na rede da loja (certificado fixado)
                ▼
┌──────────────── Servidor da loja ──────────────────┐
│ Mercado.Server (serviço do Windows ou systemd)      │
│  ├─ API ASP.NET Core /api/v1 (sincronização+gestão) │
│  ├─ tarefas: arquivo de XML, NF-e, alertas, backup  │
│  └─ PostgreSQL (um esquema por módulo)              │
│ Backup: pg_dump + XML + configuração → age → rclone │
│  ├─► disco local   ├─► HD externo (opcional)        │
│  ├─► Google Drive  └─► OneDrive                     │
└───────────────▲─────────────────────────────────────┘
                │ HTTPS
┌───────────────┴───── Escritório ────────────────────┐
│ Mercado.App (modo gestão): só fala com a API        │
└─────────────────────────────────────────────────────┘
```

- **Dois executáveis** **[REV54]**: `Mercado.App` (Avalonia, modos caixa e gestão) e `Mercado.Server` (ASP.NET Core + tarefas em segundo plano).
- **O modo gestão nunca acessa o PostgreSQL diretamente.** Só a API escreve no banco central. Isso mantém as regras num lugar só e deixa a ida para a nuvem possível **[REV54]**.
- **O caixa não depende do servidor para vender** **[REV54]**. Ele depende do servidor só para receber cadastros novos e para enviar o que vendeu.
- **O PC servidor de hoje também é o caixa 2, o de maior movimento** **[FATO, R3]** (a hipótese H1 da v0.1, "servidor = caixa 1", foi refutada: o banco local desse PC foi o Terminal 1 até 11/2020 e é o Terminal 2 desde 12/2020). O desenho funciona nos dois casos: no mesmo PC, o caixa continua com o próprio SQLite e fala com a API em `localhost`, e as metas de desempenho são medidas com as duas funções juntas (`TESTING.md` §9). A recomendação é separar, porque um defeito no PC derruba as duas funções **[PENDENTE: U2]**.

## 5. Visão lógica: camadas e módulos

```
Apresentação     Mercado.App: Ui.Pdv · Ui.Management · Ui.Shared
                 Mercado.Server: endpoints HTTP /api/v1
───────────────────────────────────────────────────────────────────────
Aplicação        casos de uso (comandos e consultas), orquestração,
                 portas (interfaces de repositório, fiscal, aparelhos)
───────────────────────────────────────────────────────────────────────
Domínio          Catalog · Tax · Sales · Payments · FiscalDocuments ·
                 Identity · Customers · Tills · Audit · Settings
                 Futuro: Inventory · Purchasing · Finance · Containers
───────────────────────────────────────────────────────────────────────
Infraestrutura   Persistence.Terminal (SQLite) · Persistence.Server (PostgreSQL)
(adaptadores)    Fiscal.Unimake · Devices.OpenAC · Sync.Terminal · Sync.Server
                 Backup · Monitoring · Tools.LegacyMigration
```

- **Regra de dependência:** as setas só apontam para dentro. Apresentação → Aplicação → Domínio. Infraestrutura → Aplicação/Domínio (implementa as portas). O domínio não conhece ninguém além do `Mercado.Kernel`.
- **Cada módulo** tem domínio, aplicação e um projeto `Contracts` público. Um módulo só usa outro pelo `Contracts` dele. O detalhamento está em `MODULES.md`.
- **O mesmo domínio roda nos dois lados.** O caixa usa `Sales`, `Tax` e `FiscalDocuments` para vender sem rede; o servidor usa os mesmos módulos para validar o que chega e para a gestão. Não há regra de negócio duplicada entre caixa e servidor.
- **Módulo tributário e interface fiscal separados** **[REV54]**: `Tax` decide a tributação de cada item a partir de regras versionadas; `FiscalDocuments` controla numeração, ciclo de vida e contingência; o adaptador `Fiscal.Unimake` só monta, assina e transmite. Trocar a Unimake pela DFe.NET ou pela ACBrLib mexe só no adaptador **[REV54, ADR-0008]**.

## 6. Fluxos principais

### 6.1 Venda no caixa (resumo; detalhes em `FISCAL_SPEC.md` e `DOMAIN_RULES.md`)

1. **Abrir venda:** grava a venda em aberto no SQLite.
2. **Registrar item:** consulta a réplica local do cadastro e do perfil tributário, aplica as travas e grava o item com o **preço do momento**. A tributação é determinada para validar e bloquear cedo. Cada item é uma transação curta.
3. **Pagar:** entrar na tela grava `payment_started_at`; cada pagamento é gravado ao ser digitado. Uma venda retomada nesse estado passa por conferência antes de qualquer nova cobrança.
4. **Finalizar:** numa transação, reserva o número da NFC-e, **redetermina a tributação com o instante da emissão**, monta e assina o XML e grava tudo. Só então transmite.
5. **Resultado:** autorizada, ou em contingência off-line, ou com resposta incerta (tratada pela máquina de ação fiscal externa). A conclusão da venda, o documento canônico, a mensagem para o servidor e o `print_job` entram na mesma transação.
6. **Imprimir e abrir a gaveta:** efeitos executados **depois do commit**, a partir do `print_job`. Resultado incerto nunca reabre a gaveta nem finge que imprimiu. Uma reimpressão nunca cria outra venda.

### 6.2 Sincronização (detalhes em `SYNC_PROTOCOL.md`)

- **Caixa → servidor:** fila de saída com sequência contígua por caixa. O servidor aplica cada mensagem uma única vez e **confirma mensagem por mensagem**; conteúdo diferente com a mesma identificação nunca é confirmado.
- **Servidor → caixa:** fluxo único de alterações, em ordem de commit (contador transacional), com ativação por transação inteira; ou, quando necessário, uma cópia completa de uma única foto.
- **Servidor restaurado de backup:** o servidor muda de "época"; os caixas relatam o que sabem do cadastro, reenviam tudo o que o servidor perdeu e baixam a cópia nova. Os fatos não dependem de cadastro vivo, então entram mesmo que o servidor tenha perdido o produto ou a regra que citam [ADR-0006], [ADR-0022].
- **Banco de caixa restaurado ou clonado nunca volta a emitir:** a recuperação é por reprovisionamento com identidade e série novas [ADR-0019].

### 6.3 Alteração de cadastro

A gestão chama a API → o módulo valida e grava → o registro de alterações recebe a mudança na mesma transação → os caixas baixam em segundos. Preço e cadastro só mudam com o servidor no ar **[REV54]**.

### 6.4 NF-e modelo 55

Rara (2 notas em 2026 **[FATO]**). É emitida **pelo servidor**, a partir da gestão, com série própria do servidor [ADR-0008]. Só é transmitida depois de uma cópia externa confirmada do XML assinado e da chave (`FISCAL_SPEC.md` §11).

### 6.5 Backup

Tarefa do servidor: `pg_dump` + exportação dos XML + configuração, **da mesma foto do banco** → criptografia com chave pública (`age`) → cópia com `rclone` para cada destino → conferência → aviso de falha. Manifesto externo sem dados pessoais. Teste de restauração mensal **semiautomático**, com a chave fora do servidor **[DECISÃO: D7]** [ADR-0012]. Detalhes em `BACKUP_RECOVERY.md`.

## 7. Requisitos de qualidade

| Atributo | Requisito | Onde é detalhado |
|---|---|---|
| Disponibilidade da venda | Nenhuma falha isolada fora do próprio caixa impede vender (internet, SEFAZ, rede da loja, servidor) **[REV54]** | `SYNC_PROTOCOL.md`, `FISCAL_SPEC.md` |
| Durabilidade da venda | Venda confirmada na tela já está gravada em disco com sincronização forçada (`synchronous=FULL`). Queda de energia não perde venda concluída nem itens já registrados | `DOMAIN_RULES.md`, `TESTING.md` |
| Recuperação do servidor | Vendas: perda zero enquanto o caixa de origem existir; na perda da loja inteira, até o último backup externo íntegro. Dados criados no servidor (cadastros): perda **por cenário**, de ~1 hora até a última cópia externa íntegra, metas com envios bem-sucedidos (`BACKUP_RECOVERY.md` §1). Séries e cadastros de terminal: perda zero se ao menos uma cópia do diário de provisionamento sobreviver. NF-e: identificação pela cópia confirmada; protocolo conforme HML-1. Volta do servidor em outro PC: meta de até 4 horas, sem parar a venda | `BACKUP_RECOVERY.md` |
| Fiscal | Nenhum número reaproveitado em outra venda; **exatamente um documento canônico por venda nativa concluída**; outro documento autorizado da mesma venda fica visível, ligado e em conciliação até o cancelamento homologado ou decisão registrada; todo número reservado termina autorizado (talvez cancelado), denegado, inutilizado ou em pendência explícita | `FISCAL_SPEC.md` §4.4 |
| Desempenho | Metas mensuráveis nos PCs antigos (registrar item, finalizar, iniciar o app), conferidas a cada versão. São metas iniciais, confirmadas na etapa 3 | `TESTING.md` §9 |
| Segurança | Nenhuma senha em arquivo de texto; um usuário de banco por serviço; backups criptografados; dados pessoais mínimos **[REV54]** | `SECURITY.md` |
| Portabilidade | Windows 10/11 e Linux, sem código que só compila em um deles | `PROJECT_STRUCTURE.md` |
| Compatibilidade | O servidor lê toda versão de mensagem já publicada; o caixa emite a versão combinada; o caixa nunca descarta dados por estar desatualizado; volta de versão sem restaurar banco, dentro da janela de volta | `CONTRACTS.md` §6, `DEPLOYMENT.md` §6 |
| Manutenção por IA | Regras escritas, testes obrigatórios, verificação automática de fronteiras e contratos | `AGENTS.md`, `TESTING.md` |

## 8. Decisões

### 8.1 Herdadas da revisão 54 (não mudam sem decisão do usuário)

- C# com .NET 10 LTS; app Avalonia único (caixa e gestão); API ASP.NET Core como serviço; PostgreSQL no servidor; SQLite em modo WAL no caixa.
- Servidor na loja; backup criptografado no disco local, no Google Drive e no OneDrive, como cópia e não sincronização; desenho pronto para Supabase + Vercel.
- NFC-e e NF-e pela Unimake.DFe; balança, impressora e gaveta pela OpenAC.Net; ACBrLib como plano B; APIs fiscais fora do caminho principal. A escolha é confirmada no teste do começo da etapa 3.
- Módulo tributário separado do cadastro comercial; parte fiscal atrás de interface própria.
- Série de NFC-e própria por caixa; só o caixa cria dados sem conexão; venda, estoque e fiado gravados juntos no servidor.

### 8.2 Novas nesta especificação

| ADR | Decisão |
|---|---|
| 0001 | Monólito modular em camadas, com fronteiras verificadas por testes de arquitetura |
| 0002 | Registro das decisões herdadas da revisão 54 |
| 0003 | Identificadores UUIDv7 gerados no caixa + sequência por caixa |
| 0004 | Dinheiro em centavos, quantidade em milésimos e alíquotas em `_pct4`, como inteiros; arredondamento; rateio por maiores restos |
| 0005 | EF Core como único acesso a dados; um contexto por banco; esquema do PostgreSQL por módulo |
| 0006 | Sincronização: fila contígua, ACK por mensagem, sessão, contador transacional para baixo, época, marca externa e reenvio após restauração |
| 0007 | Séries novas e exclusivas por modelo, distintas das do legado; uma série por encarnação; alocação sempre acima do máximo visto; um dono por série |
| 0008 | Máquinas de estados separadas (venda, documento, ação fiscal externa, impressão); documento canônico; resposta perdida por consulta correlacionada, contingência e cancelamento por substituição; NF-e pelo servidor com cópia externa antes de transmitir |
| 0009 | Regras versionadas por regime, imutáveis depois de publicadas, fim derivado; redeterminação na finalização; tributação congelada no item |
| 0010 | Autenticação local só de usuários de caixa; gestão nunca replicada; credencial por caixa; pin TLS completo no cadastro |
| 0011 | Leitura de todas as versões de mensagem (*upcasters*); emissão negociada; janela de volta; banco em duas fases |
| 0012 | Backup criptografado com chave pública (`age`); chave de leitura fora do servidor |
| 0013 | Código em inglês, documentação em português, glossário canônico |
| 0014 | Despacho de eventos em processo, sem biblioteca externa de mediador |
| 0015 | Migração em estágios (bruto → normalizado → conciliado), sem descarte, com identificadores determinísticos |
| 0016 | Volta ao sistema antigo: séries separadas, dados do novo preservados, re-virada incremental |
| 0017 | Acesso do servidor ao PostgreSQL sem senha (SSPI no Windows, *peer* no Linux) |
| 0018 | Atualização automática do app: manifesto assinado com Ed25519, anéis; ferramenta candidata (Velopack) a validar |
| 0019 | Encarnação do banco do caixa e diário de provisionamento de séries |
| 0020 | cNF derivado por HMAC — **proposta condicionada** à conformidade e à homologação |
| 0021 | Matriz normativa fiscal versionada no repositório |
| 0022 | Fatos sem FK para cadastro replicável; recuperação de referências pelo relatório da réplica |
| 0023 | Restrições condicionais por origem e carga de migração só por inserção |
| 0025 | Preparação para agentes de IA externos: quem age explícito (`Actor`), auditoria com canal, idempotência em toda escrita, OpenAPI descrito; integração fora do v1 |

O status de cada ADR está em `docs/adr/README.md`. Aceite técnico do arquiteto não substitui a aprovação do usuário onde o `AGENTS.md` a exige.

## 9. Escopo do v1 (matriz)

**Regra:** função que não entra no v1 **não tem chave de configuração** que prometa ligá-la. Ou entra implementada, ou fica de fora (R25). A matriz é **proposta** e fica congelada depois das confirmações da loja (`OPEN_QUESTIONS.md` §3). Critério: a jornada diária real aprovada pela loja.

| Função | Proposta | Situação |
|---|---|---|
| Venda no caixa, produtos, preços, NFC-e, contingência, cancelamento | **Incluído** | — |
| Relatórios de venda, conferência fiscal | **Incluído** | — |
| NF-e modelo 55 pela gestão | **Incluído** | Rara (2 em 2026) |
| Clientes (mínimo da nota) | **Incluído** | — |
| Consulta de preço | **Incluído** (essencial) | Confirmar com a loja (L15) |
| Reimpressão (segunda via do DANFCe) | **Incluído** (essencial) | Exigida em falha de impressão |
| Troca de operador | **Incluído** (essencial) | É o login e o logout do caixa |
| Exportação de relatórios | **Incluído** (CSV dos relatórios principais) | — |
| Estorno de pagamento registrado | **Incluído** | Necessário para venda paga sem documento (VEN-015) |
| Devolução depois da venda | **Procedimento temporário** definido com o contador; função depois | CONTADOR C13; L14 |
| Turno, sangria, fechamento | **Fora do v1**, se o caixa 1 confirmar o não uso | L9, L12 |
| Envio de preços às balanças etiquetadoras (Toledo MGV) | **Bloqueante, se a loja usar**: exportação mínima ou procedimento substituto antes da virada | L10, L15 |
| Fiado, cheque | Fora do v1, salvo resposta da loja | L5, L7 |
| Estoque, compras, contas a pagar, vasilhames, promoções, PIX integrado, TEF, etiquetas de gôndola, painel no celular, gestão pela web | **Futuro** | — |
| Agentes de IA externos operando pela API (RQ-16) | **Futuro**; só a preparação entra no v1 | ADR-0025 |

O que torna o futuro possível: módulos novos assinando eventos (`SaleCompleted`, `SaleCanceled`) e registrando o próprio esquema, telas e escopos de sincronização (`MODULES.md` §5). Os 149 recursos do legado listados no Anexo B **não** são implementados antes da virada.

## 10. Riscos arquiteturais que continuam abertos

| Risco | Mitigação no desenho | O que fecha o risco |
|---|---|---|
| A Unimake.DFe não cobrir algum caso (contingência, cancelamento por substituição, IBS/CBS) | Porta fiscal própria; DFe.NET e ACBrLib como alternativas | Teste de homologação do começo da etapa 3 |
| Regras legais de prazo (contingência, cancelamento, inutilização) diferentes do que está aqui | Prazos na matriz normativa versionada, com a referência legal, mudando só por versão [ADR-0021] | Conferência com o contador e com a legislação de SP vigente |
| PCs dos caixas lentos demais | Metas medidas a cada versão; réplica local enxuta | Medição no PC real na etapa 3 |
| Venda sem documento fiscal e item "PRODUTOS DIVERSOS" sem regra definida | Sem opção de omitir documento fiscal (FIS-005); o modelo aceita os documentos históricos como estão | **[DECISÃO: D5]**; L1, L2 |
| Imagem de disco de caixa inteira restaurada e ligada off-line | Encarnação, vínculo com a máquina, detecção no aperto de mão; retirada física do caixa aposentado | Aceito como risco residual, com procedimento [ADR-0019] |
| Comportamento da SEFAZ-SP diferente do esperado em eventos e inutilização | Pendência explícita em vez de certeza artificial | Homologação (HML-3, HML-5, HML-6) |
| Caixa quebra com vendas que ainda não subiram | Envio a cada venda; alerta de caixa sem sincronizar há mais de 1 hora; cópia local periódica do SQLite | Aceito como risco residual **[REV54]** |
