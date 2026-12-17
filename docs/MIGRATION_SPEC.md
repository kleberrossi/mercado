# Migração e conciliação do legado

Versão 0.2.1 · 17/12/2026 · Corrigida na revisão de coerência R4 (`CHANGELOG.md`); na v0.2.5, §9.1 e §9.4 apontam para o REG-04 (coleta de dados) · Consolidada após a revisão independente (rodadas R1 a R3). Decisões em [ADR-0015], [ADR-0016] e [ADR-0023].

> Este documento depende dos Anexos D e E, **com as erratas de `ERRATA_ANEXOS.md`**. As contagens citadas são do backup de 12/12/2026; cada rodada mede de novo sobre o backup que usar.
>
> **Formato dos backups do legado [FATO, R3]:** o arquivo `.bkp` do SGM é um backup nativo do SQL Server (`.bak`) comprimido com zlib. A migração descomprime **uma cópia** e restaura a cópia no LocalDB; o original nunca é aberto para escrita.

## 1. Princípios

1. **Os originais nunca são alterados** **[REV54, seção 16]**. A migração lê bancos restaurados a partir de cópias dos backups, com o hash do arquivo de origem registrado.
2. **Nada é descartado em silêncio.** Todo registro de origem chega ao destino ou aparece num relatório com o motivo. Correções guardam o valor original.
3. **Repetível e determinística.** A mesma origem produz exatamente o mesmo resultado, com os mesmos identificadores (UUIDv5 derivado da chave do legado e do conteúdo, §4). Pode rodar quantas vezes for preciso **no banco de sombra**.
4. **Só toca no que é do legado.** A migração escreve apenas linhas com `origin = 'legacy'`; vendas e cadastros nativos do sistema novo nunca são alterados por ela.
5. **Nada inventado.** Valor ausente ou inválido fica ausente, com o original em coluna `legacy_*` e um status que diz por quê. Nenhum campo é preenchido com regra atual (ex.: tributação de item histórico) [ADR-0023].
6. **Fato não recebe `UPDATE`, nem na migração.** As rodadas de ensaio e de sombra carregam num **banco descartável**, recriado a cada rodada. A produção recebe **uma** carga, na virada, **só por inserção**. Os gatilhos de imutabilidade continuam estritos, sem exceção para o legado.
7. **Duplicidade se marca, não se apaga.** Exclusão dos totais só depois de confirmação registrada.
8. **Dados reais não saem do PC de trabalho:** a migração roda localmente; nada de backup, banco ou relatório com dado pessoal no repositório, no CI ou em serviço externo **[REV54, seção 16]**.

## 2. Fontes

| Fonte | Quando | Identificação |
|---|---|---|
| Backup do `SMercado` (servidor) | Ensaios, período de sombra e virada | Nome do arquivo + SHA-256 em `legacy.migration_run` |
| Backup do `TMercado` de cada caixa | Virada (vendas que não subiram) | Idem. **O número do caixa nunca é deduzido**, nem do campo local `Caixa` nem do nome do arquivo: cada venda é casada com o central por evidência (`Codant`, data e hora, total) e pela tabela de correspondência. Caso real: o `TMercado` do PC do servidor foi o Terminal 1 até 11/2020 e é o Terminal 2 desde 12/2020, sempre com `Caixa = 1` **[FATO, R3]** |
| XML do SAT e lotes de NFC-e | Ensaios e virada | Pasta de origem + SHA-256 de cada arquivo |
| XML das NF-e (`NFELOTENOTA`) | Ensaios e virada | Linha da tabela + SHA-256 do XML (MIG-33) |

## 3. Estágios

```
Cópia do backup ──► SQL Server de trabalho (LocalDB)
        │ Extrair (bytes fiéis, CP1252 → UTF-8)
        ▼
legacy.* (cópia bruta, 1 linha = 1 linha de origem, com run_id)
        │ Normalizar (regras MIG-xx, cada uma uma classe testada)
        ▼
legacy.norm_* + legacy.migration_issue (toda anomalia, com a regra)
        │ Conciliar (candidatos a duplicidade e decisões registradas)
        ▼
legacy.reconciliation_candidate / reconciliation_decision
        │ Carregar: no ensaio e na sombra, banco descartável recriado;
        │ na virada, só inserção, origin = 'legacy'
        ▼
Tabelas finais (catalog, tax, customers, sales, fiscal) + legacy_archive
        │ Conferir
        ▼
Relatório da rodada (totais originais × corrigidos, pendências)
```

- Ferramenta: `Mercado.Tools.LegacyMigration`, linha de comando, lendo do SQL Server por `Microsoft.Data.SqlClient` com usuário de leitura local do LocalDB (nunca o `sa` do legado nem o servidor da loja).
- Cada estágio é uma transação ou um conjunto de transações idempotentes; uma rodada interrompida é reexecutada do começo daquele estágio.

## 4. Identificadores

| Entidade | Chave do legado | Id novo |
|---|---|---|
| Venda | `Resumo_vendas.Num_resumo` (único no central) | UUIDv5(`smercado/resumo_vendas/<Num_resumo>`) |
| Venda que só existe no caixa | **Banco de origem** (`legacy.source_db`) + `TResumo_vendas.Num_resumo` | UUIDv5(`tmercado/<source_db_id>/<Num_resumo>`) |
| Item | Venda + **resumo canônico do conteúdo da linha** + ordinal entre linhas idênticas | UUIDv5(id da venda + resumo + ordinal) |
| Pagamento | Idem | Idem |
| Produto | `Produto.Codigo` | UUIDv5(`smercado/produto/<Codigo>`) |
| Cliente | `Cliente.CODIGO` | UUIDv5(`smercado/cliente/<CODIGO>`) |

**Banco de origem, não número de caixa** (correção v0.2.1, R4 CD05): o mesmo `TMercado` foi o Terminal 1 e depois o Terminal 2, com o campo local sempre 1 (`ERRATA_ANEXOS.md` E3). Por isso a identidade de uma venda local usa o **banco de origem**, registrado em `legacy.source_db` com o arquivo de backup, o resumo dele e o PC de onde veio, declarado por quem fez a cópia. O terminal é um atributo separado (`legacy_terminal`), preenchido só por evidência (casamento com o central) e com `legacy_terminal_status` `matched`, `ambiguous` ou `unknown`; ambíguo vira caso de conciliação. Dois bancos de origem com o mesmo `Num_resumo` local não colidem. `legacy_central_num_resumo` guarda o número do central; o número local fica em `legacy_local_num_resumo`.

A chave natural de origem `Terminal` + `Codant` fica gravada (`legacy_terminal`, `legacy_codant`) e serve para conciliação e para achar, na virada, as vendas do caixa que ainda não subiram. Ela **não** é usada como identificador, porque há 2 colisões de 2014 com vendas diferentes **[FATO, Anexo D §10]**.

- **Posição física abandonada (v0.1 corrigida):** a ordem de leitura do SQL Server não é garantida. Linhas idênticas são intercambiáveis, então o ordinal entre elas é estável qualquer que seja a ordem de leitura.
- **Tabela de correspondência persistente** (`legacy.id_crosswalk`), guardada junto com as decisões de conciliação. Uma venda que existia só no `TMercado` e depois aparece no `SMercado` é casada por `Terminal`, `Codant`, data e hora, total e resumo dos itens, e **mantém o id**. Sem casamento, ou com ambiguidade, vira conflito para decisão humana.

## 5. Regras de transformação

A numeração MIG-01 a MIG-28 é a mesma da seção 11 do Anexo D. Cada regra é uma classe com testes próprios e registra em `migration_issue` cada registro afetado (regra, tabela, chave, valor original, valor novo).

| Regra | Resumo | Tratamento |
|---|---|---|
| MIG-01 | Código de barras no campo de pagamento | **Não inferir o valor (v0.1 corrigida):** a linha mantém a forma, `amount_cents` nulo, `amount_status = 'invalid_original'` e o original em `legacy_amount_raw`; o cabeçalho recebe `payment_info_status = 'invalid_original'`. Relatórios mostram "valor não informado"; o total comercial vem do cabeçalho |
| MIG-02 | Pagamentos ≠ total (> R$ 0,05) | Migrar como está; marcar para conferência |
| MIG-03 | Venda sem pagamento | **Nenhuma linha de pagamento criada (v0.1 corrigida);** cabeçalho com `payment_info_status = 'absent'` |
| MIG-04 | Venda sem itens | Só o cabeçalho, marcada |
| MIG-05 | Itens ≠ total | Prevalece o total gravado; marcar |
| MIG-06 | Total líquido ≠ total − desconto | Prevalece o líquido gravado |
| MIG-07 | `Qtde_itens` divergente | Recalcular pela contagem |
| MIG-08 | Mesma venda enviada duas vezes | Conciliação (§6); nunca automático |
| MIG-09 | Mesma chave de acesso em várias vendas | Conciliação (§6); investigar |
| MIG-10 | Item "PRODUTOS DIVERSOS" sem código | Item sem produto, com a descrição gravada e a marca `legacy_generic_item` |
| MIG-11 | Item com produto que não existe mais | Item sem produto, com a descrição gravada e o código antigo em `legacy_cod_produto` |
| MIG-12 | Número de item repetido | `line_number` novo atribuído pela ordenação canônica (resumo do conteúdo, depois ordinal); o número original fica em `legacy_row_key` |
| MIG-13 | Item com preço zero | Migrar como está (aceito só com `origin = 'legacy'`, [ADR-0023]) |
| MIG-14 | Cliente inexistente na venda | Venda sem cliente; código antigo em `legacy_codcli` |
| MIG-15 | `Num_caixa`, `Num_loja`, `Caixa` com lixo | Ignorar; usar `Terminal` |
| MIG-16 | Unidade digitada à mão | Mapear para a lista fechada por tabela de-para versionada; grafia sem mapeamento interrompe a rodada |
| MIG-17 | Sem NCM, NCM inválido, sem regra de NFC-e | Perfil fiscal `pending`; entra na lista de saneamento |
| MIG-18 | CEST incompatível | Perfil `pending`; lista do contador. **Recalculado contra a tabela oficial** pela chave `(cest, ncm_pattern, segmento/item)`, com o **denominador declarado**: 8.213 produtos com CEST, dos quais 183 sem NCM; os 707 do Anexo D são sobre os 8.030 com CEST e NCM válido **[FATO, R3]** |
| MIG-19 | `Perc_Icms` diverge da regra por NCM | Não migrar como dado ativo; fica em `legacy` |
| MIG-20 | Regra com CFOP 5405 e CSOSN 102 | Não entra na versão 0 sem revisão |
| MIG-21 | NCM e CEST repetidos | Usar as tabelas oficiais atuais. **O CEST não é deduplicado pelo código:** um CEST pode valer para vários NCM (o legado tem 1.065 linhas, 821 CEST e 788 NCM distintos) |
| MIG-22 | IBPT desatualizado | Carregar a tabela atual, com a chave `(código, ex, tipo, uf, versão)` |
| MIG-23 | Estoque negativo | Não migrar saldo como verdade **[PENDENTE: contagem ou sem controle]**; saldo antigo fica em `legacy` |
| MIG-24 | Valores absurdos em `EstoqueMin`, `PrecoLG`, margens | `EstoqueMin` absurdo vai para `legacy_archive` com o original; `PrecoLG` e margens não migram como dado ativo (CAD-008 calcula) |
| MIG-25 | Preço abaixo do custo | Migrar; lista de revisão |
| MIG-26 | Dígito verificador errado | Migrar; `check_digit_valid = false` |
| MIG-27 | Nascimento no futuro | Limpar (nascimento não é migrado, por LGPD) |
| MIG-28 | Texto em Windows-1252 | Converter para UTF-8; teste com os acentos reais encontrados |
| MIG-29 | Senhas de operador | Não migrar; criar usuários sem senha, com `must_set_password` **[REV54]** |
| MIG-30 | Troco negativo na mesma forma | Converter para `change_cents` do pagamento em dinheiro |
| MIG-31 | Documento fiscal da venda | `TpEmissorFiscal` e `ChAcesso` viram `fiscal.document` com `origin = 'legacy'` e estado `Historical`, fora da máquina de estados; o reconciliador os ignora. SAT = modelo 59, sem série; ECF = `historical_kind = 'ecf'`, sem modelo, série nem chave (o COO fica em `legacy_coo`); **nada é fabricado** para preencher campo vazio. Documentos do legado não entram em `fiscal.series` (só séries do sistema novo). Chave repetida (`SHARED_ACCESS_KEY`): um documento, ligado à venda escolhida; as demais guardam `legacy_access_key` com `access_key_conflict = true` |
| MIG-32 | XML do SAT e das NFC-e | Arquivo em `fiscal.legacy_xml_archive` (§8) |
| MIG-33 | **NF-e do legado** (`NFELOTENOTA` + `NFeVendas`) | `fiscal.document` (modelo 55, `origin = 'legacy'`, `Historical`) + `document_xml` autorizado (o `nfeProc` completo está na própria tabela), ligado à venda por `NFeVendas.CodVenda = Resumo_vendas.Num_resumo`. Relação classificada por evidência: `sole_document` (venda sem NFC-e), `replaces_nfce` ou `standalone` (sem venda). Em 12/12/2026: 2 NF-e, ambas `sole_document` **[FATO, R3]**. A contagem comercial não cresce; o inventário fiscal mostra os dois documentos |
| MIG-34 | Dimensões das regras fiscais do legado | De-para para a versão de regras 0: `FinalidadeConfig` → natureza da operação; `TipoNFE` → modelo; `CodClassFiscal` → NCM; `CodUF` → UF de destino; `TipoPessoa` → tipo de destinatário; `RegimeTrib` → `issuer_regime` do conjunto (um conjunto por regime). Combinação sem correspondência vai para a lista do contador |
| MIG-35 | Tributação dos itens históricos (`Detalhe_vendas`) | **Nada preenchido com a regra atual.** Campos tributários vazios, `tax_info_status = 'unknown_legacy'`; preservados descrição, código antigo, custo, quantidade, valores e `Perc_Icms` (`legacy_perc_icms_pct4`). Enriquecimento opcional pelo XML comprovado (SAT ou NFC-e), com `tax_info_status = 'from_xml'`; não exigido na virada |
| MIG-36 | Tabelas sem módulo funcional no v1 (compras, fiado, vasilhames, estoque, movimentos, fornecedores) | Para o esquema `legacy_archive`, só leitura, com consultas; destino por tabela no §5.2 |

### 5.1 Relatórios separados

Quatro relatórios, que nunca se misturam:

1. **Bruto**, como o legado contava (`v_sale_original_totals`).
2. **Comercial conciliado** (`v_sale_effective`).
3. **Pagamentos**, observados e não informados (`v_payment_observed`).
4. **Fiscal por documento** (`v_fiscal_documents`), independente da deduplicação comercial. Relatório fiscal nunca usa `excluded_from_totals`.

### 5.2 Destino das tabelas sem módulo no v1

O destino é decidido **tabela por tabela** a partir do catálogo de 102 tabelas do Anexo D, numa planilha versionada junto com a ferramenta (`legacy-archive-map`), com uma das opções: **módulo** (migra para o esquema do módulo), **arquivo** (`legacy_archive`, só leitura), **descartar com motivo** (tabela técnica vazia ou de configuração substituída) ou **dado pessoal** (sai do banco de produção depois do aceite e fica só no arquivo cifrado da migração; o arquivo histórico guarda ligações por id). Fornecedores, operadores, grupos e históricos de saldo têm linha própria na planilha. Nenhuma tabela fica sem decisão: isso é conferido pelo critério C12 (§7).

## 6. Conciliação de duplicidades

Responde ao ponto crítico "deduplicação dos registros legados sem descarte indevido".

### 6.1 Classes de candidatos

| Classe | Critério | O que a ferramenta faz |
|---|---|---|
| `EXACT_COPY` | Mesmo `Terminal` + `Codant`, mesma data e hora, mesmo total, mesmos itens (mesmo resumo do conjunto de itens) | Propõe manter uma (a que tem chave de acesso; empate: a de menor `Num_resumo`) |
| `FISCAL_RESEND` | Mesmo `Terminal` + `Codant`, mesmos itens e total, uma sem chave e outra com NFC-e | Propõe manter a que tem chave (os 10 casos do caixa 2 em 2026) |
| `COLLISION` | Mesmo `Terminal` + `Codant` e conteúdo diferente | Mantém as duas, sem proposta (os 2 casos de 2014) |
| `SHARED_ACCESS_KEY` | Mesma chave de acesso em vendas diferentes | Mantém todas e marca; investigação manual (95 chaves, quase todas de 2017 a 2019). **Não confundir com `EXACT_COPY`:** em 2026, no Terminal 2, as 2 linhas com a mesma chave são **a mesma venda enviada duas vezes** (mesmo `Codant`, data e total; uma só venda no caixa) **[FATO, R4; `ERRATA_ANEXOS.md` E6]** |
| `NEAR_TWIN` | Mesmo caixa, mesmo total, hora até 2 min, uma com nota e outra sem | Só informa; nunca propõe exclusão (12 casos em 2026) |

### 6.2 Decisão

- A ferramenta **nunca exclui** nada sozinha. Ela gera o relatório de candidatos com a evidência lado a lado.
- A confirmação é gravada em `legacy.reconciliation_decision` (candidato, decisão, quem decidiu, quando, justificativa) por meio de um arquivo de decisões versionado fora do repositório, que a ferramenta lê em cada rodada. Rodadas seguintes aplicam as mesmas decisões.
- Venda confirmada como duplicata é carregada mesmo assim, com `reconciliation_status = 'confirmed_duplicate'`, `duplicate_of_sale_id` e `excluded_from_totals = true`. Ela continua consultável; só sai dos totais, pelas visões de `reporting`.
- Chave de acesso repetida: o documento fiscal é criado uma vez, ligado à venda escolhida; as outras vendas guardam a chave em coluna de legado, com a marca de conflito, para não violar a unicidade da chave.

## 7. Conferência de cada rodada (critérios de aceite)

Os critérios C1 a C13 abaixo **não** são as perguntas ao contador de `OPEN_QUESTIONS.md` §4, que têm a mesma letra.

| # | Critério | Tolerância |
|---|---|---|
| C1 | Vendas na origem = vendas `legacy` no destino (incluindo duplicatas marcadas) | Exata |
| C2 | Total por mês e por caixa, como o legado contava = `v_sale_original_totals` | Exata, ao centavo |
| C3 | Total corrigido = total original − duplicatas confirmadas, mês a mês. **Generalizado:** toda diferença entre o bruto e o conciliado é explicada por uma regra, registro a registro (`v_reconciliation`) | Exata; cada diferença listada |
| C4 | Itens por mês: quantidade de linhas e soma dos valores | Exata |
| C5 | Pagamentos por forma e por mês | Exata para os valores observados; os de valor não informado (MIG-01, MIG-03) contados à parte, um a um |
| C6 | Itens e pagamentos sem venda | Zero |
| C7 | Toda anomalia com regra; contagens coerentes com o Anexo D no backup de 12/12/2026 | Diferenças explicadas no relatório |
| C8 | Duas rodadas sobre a mesma origem dão resultado idêntico: resumo criptográfico da serialização canônica **só das colunas migradas**, em ordem de id, **sem metadados** (`run_id`, `loaded_at`) | Exata |
| C9 | Produtos e códigos de barras: mesma contagem; nenhum código perdido | Exata |
| C10 | Lista de saneamento fiscal gerada, com contagens por problema e o **denominador** de cada contagem | — |
| C11 | As tabelas declaradas inativas (sem módulo no v1, §5.2) não têm movimento novo no backup final. Se tiverem, a virada para e a decisão é registrada | Zero linhas novas |
| C12 | Toda tabela do catálogo do Anexo D tem destino decidido na planilha do §5.2 | Exata |
| C13 | Documentos fiscais do legado: todas as chaves de `Resumo_vendas` e as 2 NF-e em `fiscal.document`; cobertura de XML por ano no relatório | Exata; faltas listadas |

O relatório da rodada sai em Markdown e CSV, com totais agregados e sem dados pessoais, para a dona da loja conferir.

## 8. XML fiscal do legado

- **SAT:** um arquivo por cupom; importar, conferir a chave e ligar à venda.
- **NFC-e:** estão em lotes de envio e de retorno **[FATO]**. Montar o XML autorizado de cada nota juntando a nota assinada do lote de envio com o protocolo do lote de retorno, pela chave. Eventos e as 110 inutilizações de 2026 entram junto.
- **NF-e:** o `nfeProc` completo das 2 notas de 2026 está em `NFELOTENOTA` (a `NFEXMLCORPO` está vazia) **[FATO, R3; errata do Anexo D §12]**. Importado pela MIG-33.
- Relatório de cobertura: vendas com chave e sem XML, por ano. Os do SAT de 2021 a 2023 e parte de 2024 e 2025 faltam e precisam ser buscados nos caixas **[PENDENTE]**.

## 9. Período de sombra, virada e volta

### 9.1 Sombra (cerca de 2 semanas) **[REV54]**

Cada dia: backup do legado → rodada completa num **banco de sombra descartável** → relatório comparando totais originais e corrigidos, preços e relatórios. Cada diferença é documentada e justificada antes da virada. A sombra também mede o tamanho do backup e o crescimento (F9). Os backups diários da sombra são a primeira coleta de dados atualizados da loja, já na preparação da virada; antes disso, só as cópias existentes (`REQUIREMENTS.md`, REG-04).

### 9.2 Virada (resumo; passo a passo em `deploy/runbooks/virada.md`)

1. Fechamento: os caixas legados mandam as pendências; conferir a fila do legado vazia.
2. Conferir que o SBO Fiscal não tem documento pendente.
3. Backup final do `SMercado` e de cada `TMercado`, com hash, guardados nos três destinos.
4. Carga única de migração na produção, **só por inserção**, com as decisões de conciliação já confirmadas; vendas dos caixas que faltarem entram pelo casamento por evidência e pela tabela de correspondência (§4).
5. Conferência C1 a C13.
6. Antes de abrir: as séries do sistema novo diferem, **por modelo**, de todas as usadas pelo legado (NFC-e 0, 1 e 2; NF-e 2 e a de contingência) [ADR-0007].
7. Na abertura, os caixas vendem no sistema novo, com as **séries novas**.

### 9.3 Volta ao legado sem perder movimento

Responde ao ponto crítico "rollback para o sistema legado sem perda do movimento comercial e fiscal". [ADR-0016]

**Condições que tornam a volta possível, preparadas antes da virada:**

- O legado continua instalado e intacto em todos os PCs, com os bancos parados, não removidos.
- **As séries de NFC-e do sistema novo são outras** [ADR-0007]. Ao voltar, o legado continua a própria numeração sem colisão.
- O sistema novo continua sendo a fonte do período em que operou; nada dele é apagado.
- O servidor consegue terminar as pendências fiscais de séries de caixas que pararam (transmitir contingência, cancelar por substituição, inutilizar o que for comprovável), **depois de tomar as séries** pela ação "aposentar terminal" (`FISCAL_SPEC.md` §4.3), com o mesmo certificado.

**Quando voltar:** decisão do usuário com a dona da loja, na primeira semana, por critérios combinados antes da virada (ex.: caixa sem conseguir vender em tempo aceitável, falha fiscal que a contingência não resolve, suspeita de perda de dado).

**Procedimento:**

1. Parar a venda no sistema novo.
2. **Fila comercial (v0.1 corrigida: não exige a fila fiscal zerada).** Para cada caixa, uma das três situações, registrada:
   - **(a) fila aplicada no servidor** (o caso normal);
   - **(b) pacote exportado e validado, mas não aplicado** (`SYNC_PROTOCOL.md` §2.8), com a cópia do SQLite feita **pela API de backup**;
   - **(c) dispositivo irrecuperável:** a perda residual aparece no relatório da volta.
3. **Fiscal em andamento não impede a volta.** As séries dos caixas são tomadas pelo servidor ("aposentar terminal"), e o reconciliador do servidor termina as pendências. O legado retoma nas próprias séries, sem conflito. Nenhum documento do período novo é emitido de novo.
4. Backup final do sistema novo.
5. Gerar o **pacote auditável do período**: vendas, pagamentos, eventos fiscais, XML de todas as notas (para o contador), cadastros e preços alterados (da auditoria), movimentos; estoque e fiado só se ativos.
6. **Antes de reabrir o legado,** conciliar os preços e cadastros necessários para vender corretamente.
7. Ligar o legado; conferir uma venda de teste com a série dele.
8. Manter o servidor novo em modo consulta, para os relatórios do período e para as pendências fiscais.

**O que o legado não terá:** as vendas do período no sistema novo. Elas ficam no sistema novo, com as notas na SEFAZ e no pacote do contador. **Os relatórios do legado ficam sem esse período**; isso precisa ser aceito formalmente **[DECISÃO: D4]**. Estoque e fiado não precisam de acerto se não estiverem em uso **[FATO]**; se o fiado tiver sido ativado no sistema novo, a lista de saldos em aberto entra no pacote para lançamento manual.

**Nova virada depois de uma volta:** a migração roda sobre o backup novo do legado e **insere só os registros novos**. As vendas antigas têm os mesmos identificadores (§4); as vendas feitas no legado depois da volta entram como novas; as vendas nativas do sistema novo não são tocadas.

- **Comparação de três vias por registro:** a última versão carregada do legado (resumo guardado em `legacy.loaded_record`), o legado atual e o sistema novo atual.
  - Só o legado mudou: proposta de atualização, aplicada **só a cadastro** e depois de confirmação.
  - Os dois mudaram: conflito, com decisão manual.
  - Fato nunca é atualizado.
- **Histórico consolidado:** cada venda e cada nota contadas uma vez nos dois sistemas, por id, pela tabela de correspondência e pela chave de acesso. É critério de aceite da nova virada.

### 9.4 Ensaio

A virada e a volta são ensaiadas pelo menos uma vez durante a sombra, num ambiente de teste, sobre as cópias existentes (REG-04), com cronometragem. O tempo medido entra no plano da virada. O ensaio inclui o cenário **volta com pendência fiscal e cadastro alterado**.
