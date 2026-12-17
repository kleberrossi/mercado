# Modelo de dados inicial

Versão 0.2.6 · 17/12/2026 · Corrigida na revisão de coerência R4 e nos ajustes finais do CD04; na v0.2.6, canal na auditoria (ADR-0025) (`CHANGELOG.md`) · Consolidada após a revisão independente (rodadas R1 a R3).

> **Base:** Anexo D (102 tabelas do `SMercado`, 28 inconsistências, com as erratas de `ERRATA_ANEXOS.md`) e Anexo E (perfil das 1.223 colunas), validados pelo revisor na rodada R2, mais as verificações locais da rodada R3. Nomes de colunas são indicativos; tipos, chaves e restrições são o que importa.

## 1. Convenções

| Item | Regra |
|---|---|
| Chave primária | `id uuid` (UUIDv7) em todas as tabelas de entidade [ADR-0003] |
| Dinheiro | `bigint`, sufixo `_cents` [ADR-0004] |
| Quantidade | `bigint`, sufixo `_milli` (3 casas) |
| Alíquota e percentual fiscal | `bigint`, sufixo `_pct4` (4 casas de percentual: 1% = 10.000) [ADR-0004] |
| Data e hora | `timestamptz` no PostgreSQL (UTC); no SQLite, texto ISO 8601 com deslocamento. Relatórios em `America/Sao_Paulo` |
| Texto | UTF-8; o legado em Windows-1252 é convertido na migração |
| Versão de linha | `row_version bigint` em toda tabela editável |
| Rastreio | `created_at`, `created_by`, `updated_at`, `updated_by` nas tabelas editáveis |
| Origem | `origin text` = `native` ou `legacy` nas tabelas que recebem migração. **Definida pelo servidor ou pelo importador, nunca aceita do payload do caixa** |
| Fato × estado | **O conteúdo de um fato é imutável** (itens, valores, pagamentos, XML). **Colunas de estado ou projeção** (situação fiscal, situação de cancelamento, conciliação) mudam só por evento auditado. A lista de colunas congeladas de cada tabela é explícita e conferida por gatilho |
| Restrições por origem | Restrições de negócio estritas valem para `origin = 'native'`; dados `legacy` guardam o valor original em colunas `legacy_*` e passam pelas restrições condicionais [ADR-0023] |
| Referência a cadastro em tabela de fato | **Sem FK** para cadastro replicável (produto, usuário, regra, série, terminal); `reference_status` indica se o servidor conhece a referência [ADR-0022] |
| Apagar | Proibido nas tabelas de fato: o usuário da API não tem `DELETE` nelas |
| Esquema | Um por módulo: `catalog`, `tax`, `sales`, `fiscal`, `identity`, `customers`, `tills`, `audit`, `settings`, `sync`, `reporting`, `legacy`, `legacy_archive` |

## 2. Servidor (PostgreSQL)

### 2.1 `catalog`

| Tabela | Colunas principais | Restrições |
|---|---|---|
| `product` | `id`, `internal_code int`, `description varchar(120)`, `group_id`, `subgroup_id`, `unit_code`, `is_weighed bool`, `label_shelf_life_days int`, `status (active/inactive)`, `notes`, `origin`, `legacy_codigo int`, `row_version` | `internal_code` único; `legacy_codigo` único quando não nulo |
| `product_barcode` | `id`, `product_id`, `barcode varchar(14)`, `kind (ean13/ean8/gtin12/internal/scale_plu)`, `is_primary`, `check_digit_valid bool` | `barcode` único (CAD-001); um primário por produto |
| `product_price` | `id`, `product_id`, `price_cents`, `valid_from`, `valid_to`, `changed_by`, `reason`, `origin` | Sem sobreposição de vigência por produto (`EXCLUDE`); `CHECK (origin = 'legacy' OR price_cents > 0)` |
| `product_cost` | `id`, `product_id`, `cost_cents`, `valid_from`, `source (manual/legacy/purchase)` | Histórico; custo vigente = último. Custo zero ou ausente = "sem custo" (CAD-008) |
| `product_group`, `product_subgroup` | `id`, `name`, `legacy_code` | Subgrupo pertence a um grupo |
| `unit` | `code`, `description`, `allows_fraction` | Lista fechada (ITM-011) |
| `scale_label_format` | `id`, `prefix`, `code_start`, `code_length`, `value_kind (price/weight)`, `value_start`, `value_length`, `decimals` | **[LOJA: L10]** |

### 2.2 `tax`

| Tabela | Colunas principais | Restrições |
|---|---|---|
| `ncm` | `code char(8)`, `description`, `valid_from`, `normative_valid_until`, `source_version` | Chave `(code, valid_from)` |
| `cest` | `cest char(7)`, `ncm_pattern`, `segment`, `item`, `description`, `valid_from`, `normative_valid_until`, `source_version` | Chave `(cest, ncm_pattern, segment, item, valid_from)`; **um CEST pode valer para vários NCM** |
| `ibpt_rate` | `code`, `ex`, `table_type (ncm/nbs/lc116)`, `uf`, `federal_national_pct4`, `federal_import_pct4`, `state_pct4`, `municipal_pct4`, `valid_from`, `valid_until`, `version`, `source_key` | Chave `(code, ex, table_type, uf, version)` |
| `product_fiscal_profile` | `product_id` (PK), `ncm`, `cest`, `goods_origin smallint`, `review_status (pending/approved/rejected)`, `approved_by`, `approved_at`, `approval_basis (individual/batch_rule)`, `approval_batch_id`, `review_note`, `row_version` | Separado de `catalog.product` [REV54]; ligado só pelo id |
| `tax_regime_period` | `id`, `regime`, `valid_from`, `valid_to` | Sem sobreposição |
| `operation_nature` | `id`, `code`, `description`, `is_default_for_model` | — |
| `rule_set_version` | `id`, `number int`, `issuer_regime`, `valid_from`, `normative_valid_until`, `created_by`, `notes`, `content_sha256`, `engine_version` | **Conteúdo imutável depois de publicado** (gatilho); `number` único; **sem `valid_to`**: o fim é derivado da próxima publicação do mesmo regime |
| `rule_set_publication` | `id`, `rule_set_version_id`, `status (approved/published/retired)`, `actor`, `at`, `reason` | Só inserção; o status vigente é a última linha |
| `rule` | `id`, `rule_set_version_id`, `document_model (55/65)`, `operation_nature_id`, `recipient_kind`, `destination_uf`, `target_kind (product/ncm_exact/ncm_prefix/default)`, `target_value`, `cfop`, `csosn`, `cst_icms`, `icms_*_pct4`, `icms_st_retained_required bool`, `pis_cst`, `pis_pct4`, `cofins_cst`, `cofins_pct4`, `ibs_cbs_cst`, `ibs_cbs_class`, `ibs_pct4`, `cbs_pct4`, `mandatory_note` | Imutável quando a versão está publicada |
| `approval_batch` | `id`, `rule_set_version_id`, `criteria`, `product_count`, `approved_by`, `approved_at`, `accountant_reference` | Aprovação em lote de perfis (`FISCAL_SPEC.md` §3.5) |

### 2.3 `sales`

| Tabela | Colunas principais | Restrições |
|---|---|---|
| `sale` | `id`, `terminal_id`, `incarnation_id`, `sale_number bigint`, `operator_user_id`, `customer_id`, `consumer_document varchar(14)`, `consumer_document_kind (cpf/cnpj)`, `opened_at`, `payment_started_at`, `completed_at`, `status (open/completed/paid_fiscal_pending/abandoned/cancel_requested/canceled)`, `gross_cents`, `discount_cents`, `net_cents`, `item_count`, `approx_tax_*_cents`, `canonical_fiscal_document_id`, `sale_content_sha256`, `catalog_change_seq_seen`, `app_version`, `received_at`, `reference_status (resolved/unresolved)`, `origin`, `payment_info_status (complete/partial/absent/invalid_original)`, `legacy_source_db_id`, `legacy_central_num_resumo`, `legacy_local_num_resumo`, `legacy_terminal`, `legacy_terminal_status (matched/ambiguous/unknown)`, `legacy_codant`, `legacy_codcli`, `legacy_access_key`, `access_key_conflict bool`, `legacy_net_cents_raw`, `reconciliation_status (none/flagged/confirmed_duplicate)`, `duplicate_of_sale_id`, `excluded_from_totals bool` | Único `(terminal_id, sale_number) WHERE origin = 'native'`; `CHECK (origin = 'legacy' OR net_cents = gross_cents − discount_cents)`; único `legacy_central_num_resumo` (o `Num_resumo` do **central**) quando preenchido; único `(legacy_source_db_id, legacy_local_num_resumo)` quando preenchido (números locais iguais em bancos de origem diferentes não colidem); `CHECK (origin = 'legacy' OR status <> 'completed' OR canonical_fiscal_document_id IS NOT NULL)`; **o canônico é da mesma venda:** FK composta `(canonical_fiscal_document_id, id) → fiscal.document (id, sale_id)`, `DEFERRABLE INITIALLY DEFERRED` |
| `sale_item` | `id`, `sale_id`, `origin`, `line_number`, `product_id`, `barcode_read`, `scale_label_raw`, `description_snapshot`, `unit_code`, `quantity_milli`, `unit_price_cents`, `line_total_cents`, `discount_share_cents`, `cost_cents_snapshot`, `quantity_source (scanner/scale/scale_label/manual)`, `status (active/voided)`, `voided_at`, `voided_by`, `ncm`, `cest`, `goods_origin`, `cfop`, `csosn`, `pis_cst`, `cofins_cst`, `approx_tax_*_cents`, `tax_snapshot jsonb`, `tax_rule_set_version_id`, `ncm_table_version`, `cest_table_version`, `ibpt_version`, `tax_info_status (frozen/unknown_legacy/from_xml)`, `legacy_cod_produto`, `legacy_perc_icms_pct4`, `legacy_row_key` | Único `(sale_id, line_number)`; sem FK para produto; `CHECK (origin = 'legacy' OR (discount_share_cents >= 0 AND discount_share_cents <= line_total_cents))`; itens nativos concluídos têm `tax_info_status = 'frozen'` |
| `sale_payment` | `id`, `sale_id`, `line_number`, `method_code`, `tpag char(2)`, `amount_cents` (nulo só no legado), `amount_status (observed/invalid_original)`, `change_cents`, `card_brand`, `authorization_code`, `pix_txid`, `receipt_reference`, `origin`, `legacy_forma`, `legacy_amount_raw`, `legacy_row_key` | `CHECK (origin = 'legacy' OR (amount_cents IS NOT NULL AND amount_cents > 0))`; `CHECK (amount_cents IS NOT NULL OR amount_status = 'invalid_original')`; troco só em dinheiro |
| `payment_refund` | `id`, `sale_id`, `sale_payment_id`, `method_code`, `amount_cents`, `reason`, `receipt_reference`, `user_id`, `supervisor_user_id`, `occurred_at` | Só inserção; registra que o dinheiro foi devolvido (PAG-009); `amount_cents > 0` |

### 2.4 `fiscal`

| Tabela | Colunas principais | Restrições |
|---|---|---|
| `series` | `id`, `issuer_cnpj`, `model (55/65)`, `number smallint`, `environment (homolog/production)`, `owner_kind (terminal/server)`, `owner_incarnation_id`, `status (active/retired/taken_over/recovered/needs_reconciliation)`, `allocated_at`, `provisioning_journal_seq`, `next_number_mirror`, `cnf_derivation_version` | Único `(issuer_cnpj, model, number, environment)` [ADR-0007]; **nunca reatribuída** (FIS-INV-8) |
| `series_range` | `issuer_cnpj`, `model`, `environment`, `range_from`, `range_to`, `approved_reference` (aceite do contador), `approved_at` | Faixa elegível por emitente, modelo e ambiente **[CONTADOR: C3]**; sem linha aprovada, nenhuma alocação em produção |
| `series_excluded` | `issuer_cnpj`, `model`, `environment`, `number`, `reason (legacy/legacy_contingency/reserved)`, `evidence` | Séries que o sistema novo nunca usa (legado, contingência da `Firma`, faixas reservadas) |
| `series_allocation_state` | `issuer_cnpj`, `model`, `environment`, `high_water_number`, `frozen bool`, `frozen_reason` | Uma linha por emitente, modelo e ambiente; `high_water_number` é a maior série **do sistema novo** já vista. A próxima é a menor da faixa, fora das excluídas, acima desse valor; esgotamento = alerta e procedimento, nunca reuso (`FISCAL_SPEC.md` §4.2) |
| `document` | `id`, `sale_id` (nulo na NF-e avulsa), `model (55/65/59; nulo só no ECF histórico)`, `historical_kind (sat/ecf/nfce/nfe)`, `series_id` (só documentos nativos; nulo no legado), `number int` (nulo no ECF histórico), `access_key char(44)` (chave da versão vigente; nulo no ECF), `legacy_series`, `legacy_number`, `legacy_coo` (ECF), `emission_type (1/9)`, `environment`, `issued_at`, `status` (`FISCAL_SPEC.md` §5.1), `role (canonical/superseded/extra_authorized/historical/displaced)`, `conflict_status`, `relation_to_sale (canonical/sole_document/replaces_nfce/standalone)`, `last_cstat`, `last_reason`, `protocol`, `authorized_at`, `contingency_at`, `contingency_reason`, `supersedes_document_id`, `superseded_by_document_id`, `terminal_id`, `incarnation_id`, `offsite_copy_status (pending/confirmed/failed/not_required)`, `offsite_copy_xml_version`, `offsite_copy_sha256`, `origin`, `legacy_tp_emissor`, `legacy_serial_sat` | **Nativos:** único `(series_id, number) WHERE origin = 'native' AND role <> 'displaced'` (FIS-INV-1); único `access_key WHERE role <> 'displaced'` (nativo e legado; nulo permitido no ECF); `CHECK (origin = 'legacy' OR (model IN (55, 65) AND series_id IS NOT NULL AND number IS NOT NULL AND access_key IS NOT NULL))`. **Legado:** `status = 'Historical'`; modelo, série, número e chave como no original, **nada fabricado** (ECF sem modelo, série nem chave; SAT modelo 59 sem série); chave repetida no legado: **um** documento por chave, ligado à venda escolhida; as demais vendas guardam `legacy_access_key` com `access_key_conflict = true` (MIG-31), sem perder nada. Séries nativas excluem as do legado (`series_excluded`), e a unicidade da chave confere isso na carga. Único `(id, sale_id)` (alvo da FK do canônico); índice parcial: **um documento `canonical` por venda** (FIS-INV-2) |
| `document_conflict` | `id`, `recovery_import_id`, `series_id`, `number`, `access_key`, `declared_status`, `xml bytea`, `xml_sha256`, `conflicting_document_id`, `detected_at`, `resolution (pending/kept_existing/promoted)`, `resolved_by`, `resolved_at` | Documento importado que disputa série e número com um já gravado (`SYNC_PROTOCOL.md` §2.9); só inserção, salvo a resolução; nunca entra no índice único |
| `document_xml` | `document_id`, `version`, `kind (signed/authorized/event/inutilization)`, `access_key`, `content bytea (comprimido)`, `sha256`, `created_at` | Só inserção; chave `(document_id, version, kind)` |
| `action` | `id`, `document_id` ou `series_id`, `kind (authorize/cancel/cancel_by_substitution/inutilize)`, `event_sequence`, `range_from`, `range_to`, `status (Requested/Sending/Confirmed/Refused/Uncertain)`, `owner_kind`, `requested_by`, `requested_at`, `justification`, `protocol`, `result_cstat` | Transições só por caso de uso, auditadas |
| `action_attempt` | `id`, `action_id`, `attempt_no`, `phase (started/finished)`, `at`, `outcome`, `cstat`, `reason`, `elapsed_ms`, `correlation (key, event, sequence, protocol)` | **Só inserção**: uma linha ao iniciar, outra ao terminar |
| `inutilization` | `id`, `series_id`, `number_from`, `number_to`, `action_id`, `status`, `protocol` | Faixas sem sobreposição |
| `legacy_xml_archive` | `id`, `access_key`, `model (55/59/65)`, `issued_at`, `source (file/smercado_nfelotenota)`, `source_file`, `content bytea`, `sha256` | XML do SAT, das NFC-e antigas e das 2 NF-e |

### 2.5 `identity`

| Tabela | Colunas principais | Observação |
|---|---|---|
| `user` | `id`, `login`, `display_name`, `operator_code`, `status`, `must_set_password` | — |
| `user_credential` | `user_id`, `kind (terminal/management)`, `password_hash`, `password_params`, `set_at` | **Só a credencial `terminal` é replicada** aos caixas; a de gestão nunca sai do servidor [ADR-0010] |
| `role`, `user_role`, `role_permission`, `permission_set_version` | — | Versão replicada das permissões |
| `session` | `token_hash`, `user_id`, `expires_at`, `revoked_at` | Sessões da gestão |
| `terminal` | `id`, `number`, `name`, `credential_hash`, `enrolled_at`, `revoked_at`, `status` | — |
| `terminal_incarnation` | `id`, `terminal_id`, `machine_binding_hash`, `created_at`, `status (active/suspect/retired)`, `provisioning_journal_seq` | [ADR-0019] |
| `enrollment_code` | `code_hash`, `purpose (enroll/readopt)`, `server_pin_sha256`, `expires_at`, `used_at` | Código de uso único com o pin completo do certificado (`SECURITY.md` §6) |

### 2.6 Demais esquemas

| Esquema | Tabelas |
|---|---|
| `customers` | `customer (id, kind pf/pj, name, document, state_registration, phone, address_* opcionais, credit_limit_cents, sale_blocked, store_credit_blocked, check_blocked, status, origin, legacy_codigo)` |
| `tills` | `till_session`, `till_declaration`, `cash_movement` (como na v0.1) — módulo condicionado à matriz de escopo [LOJA: L9, L12] |
| `audit` | `event (id, occurred_at, recorded_at, source, channel (pdv/management/sync/system/integration), terminal_id, actor_user_id, integration_id (nulo no v1), supervisor_user_id, action, entity_type, entity_id, before jsonb, after jsonb, reason, permission_set_version, correlation_id, prev_hash, hash)` — só inserção; `hash` encadeado por origem; a cabeça da corrente vai no manifesto externo de cada backup (`SECURITY.md` §7) |
| `settings` | `setting (id, scope store/terminal, terminal_id, key, value jsonb, schema_version, row_version, updated_by, updated_at)` — só parâmetros operacionais; o que é legal fica na matriz normativa |
| `sync` | `server_instance (epoch, system_identifier, created_at, restored_from)`; `change_counter (value)`; `change_log (change_seq, ordinal, tx_end, table_name, row_id, operation, row_version, row_data jsonb, terminal_id, changed_at)`; `terminal_watermark (terminal_id, incarnation_id, last_seq, last_seen_at, app_version, protocol)`; `sync_session (session_id, terminal_id, epoch, started_at)`; `inbox (terminal_id, incarnation_id, seq, message_id, type, type_version, envelope_bytes, envelope_sha256, received_at, applied_at, status, error_code)`; `quarantine (… + envelope_bytes, class, reason)`; `recovered_reference (id, reported_by_terminal, table_name, row_id, row_version, row_data, reported_at, decision, decided_by, decided_at)`; `recovery_import (id, package_sha256, declared_terminal_id, declared_incarnation_id, declared_seq, type, envelope_bytes, envelope_sha256, imported_by, imported_at, reason, decision (import/already_present/conflict), decided_by, decided_at)` — importação administrativa de fatos tardios, separada de `inbox` (`SYNC_PROTOCOL.md` §2.9); `idempotency_key (user_id, method, route, key, request_sha256, response_status, response_body, expires_at)` |
| `legacy` | Cópias brutas das tabelas migradas (por rodada) + `source_db (id, kind central/caixa, physical_origin, backup_file, backup_sha256, restored_as, declared_by, notes)` — cada banco de origem tem identidade própria, declarada e não deduzida + `migration_run`, `migration_issue`, `reconciliation_candidate`, `reconciliation_decision`, `id_crosswalk`, `loaded_record (target_table, target_id, legacy_content_sha256, run_id)`. **As tabelas brutas com dados pessoais saem do banco de produção depois do aceite da virada** e ficam só no arquivo cifrado da migração (`SECURITY.md` §8) |
| `legacy_archive` | Histórico sem módulo funcional no v1 (compras, fiado, vasilhames, estoque, movimentos), só leitura, com consultas; ligações por id no lugar de dados pessoais (`MIGRATION_SPEC.md` §5.2) |

## 3. Caixa (SQLite)

O banco do caixa tem quatro grupos de tabelas, num único arquivo, em WAL com `synchronous=FULL`, `foreign_keys=ON`.

| Grupo | Tabelas | Quem escreve |
|---|---|---|
| **Réplica** (só leitura para a venda) | Espelho linha a linha das tabelas replicáveis: produto, código de barras, preço (vigente e próximo), perfil fiscal, conjuntos de regras publicados (conteúdo completo, inclusive vigência futura), NCM, CEST, IBPT (só SP), cliente (mínimo), usuário com **credencial de caixa**, permissões, configurações | A ativação de alterações (`Sync.Terminal`) |
| **Espera** | `staged_change` (linhas recebidas e ainda não ativadas), `staged_snapshot_*` | Leitura de alterações e de snapshot |
| **Fatos do caixa** | `sale`, `sale_item`, `sale_payment`, `payment_refund`, `fiscal_series`, `fiscal_document`, `fiscal_document_xml`, `fiscal_action`, `fiscal_action_attempt`, `inutilization`, `print_job`, `till_session`, `cash_movement`, `audit_event` | Os casos de uso do caixa |
| **Controle** | `outbox`, `outbox_state (next_seq)`, `sync_state (server_epoch, session_id, activated_cursor (change_seq, ordinal), último seq confirmado)` — só o cursor ativado é durável (`SYNC_PROTOCOL.md` §3.2), `db_identity (terminal_id, incarnation_id, machine_binding_hash, db_role production/backup_copy, created_at)`, `schema_info (schema_version, min_app_version)`, `local_backup_log` | Sincronização e infraestrutura |

- Mesmas colunas e tipos dos fatos do servidor, para a mensagem ser uma cópia fiel.
- **As tabelas de fato não têm FK para a réplica.**
- **Um único escritor:** toda escrita passa por uma fila interna de uma conexão; leituras usam conexões próprias.
- **`db_role = 'backup_copy'`** é gravado em toda cópia local, logo depois da API de backup. O app recusa vender com um arquivo assim [ADR-0019].
- **Retenção:** no v1 o caixa não apaga nada. Qualquer limpeza futura exige ADR e só apaga o que o servidor confirmou e conferiu.
- **Índices críticos:** `catalog_barcode(barcode)`, busca por descrição com FTS5 em produto (prova técnica F12), `outbox(acked_at, seq)`, `fiscal_document(status)`, `fiscal_action(status)`.

## 4. Integridade garantida pelo banco

| Garantia | Como |
|---|---|
| Número fiscal único | `UNIQUE (series_id, number) WHERE origin = 'native' AND role <> 'displaced'` e `UNIQUE (access_key) WHERE role <> 'displaced'`, nos dois bancos; conflito de importação em `document_conflict`; chave repetida do legado tratada pela MIG-31 |
| Série nunca reatribuída | `UNIQUE (issuer_cnpj, model, number, environment)` em `series` + alocação só por `high_water_number + 1` |
| Um canônico por venda | Índice parcial único em `document (sale_id) WHERE role = 'canonical'` |
| O canônico é da mesma venda | FK composta `sale (canonical_fiscal_document_id, id) → document (id, sale_id)`, diferida |
| Pagamento nativo tem valor | `CHECK` com `amount_cents IS NOT NULL` fora do legado; nulo só com `invalid_original` |
| Venda única por caixa e número | `UNIQUE (terminal_id, sale_number) WHERE origin = 'native'` |
| Mensagem aplicada uma vez | `UNIQUE (terminal_id, seq)` e `UNIQUE (message_id)` em `sync.inbox` |
| Fato não se altera | Gatilho recusa `UPDATE` das colunas congeladas de `sale`, `sale_item`, `sale_payment`, `payment_refund`, `document_xml`, `action_attempt`, `audit.event`; usuário da aplicação sem `DELETE` nesses esquemas. **Sem exceção para o legado**: a carga final é só inserção (`MIGRATION_SPEC.md` §3) |
| Regra publicada não muda | Gatilho recusa `UPDATE` em `rule` e `rule_set_version` publicados |
| Valores coerentes | `CHECK` condicionais por origem (§1); troco só em dinheiro; parcela de desconto entre 0 e o valor do item |
| Preço sem sobreposição | `EXCLUDE USING gist` na vigência de `product_price` |
| Alteração replicável registrada | Gatilho em toda tabela replicável grava `sync.change_log` (`SYNC_PROTOCOL.md` §3.1) |

Regras que cruzam tabelas (soma dos itens = total, soma dos pagamentos = total) são do domínio e conferidas de novo no recebimento pelo servidor; divergência vira pendência, não rejeição.

## 5. Do legado para o novo (núcleo)

| Legado (`SMercado`) | Novo | Observação |
|---|---|---|
| `Produto` | `catalog.product` + `product_barcode` + `product_price` + `product_cost` + `tax.product_fiscal_profile` | `CodigoBar` → código de barras primário; `Codigo` → `legacy_codigo` e `internal_code`; `PPrazo`, `PAdicional`, `PrecoLG`, margens e `Perc_Icms` ficam em `legacy` |
| `CodAdicional` | `catalog.product_barcode` | — |
| `Grupo`, `SubGrupo` | `catalog.product_group`, `product_subgroup` | 17 + 17 |
| `ClassFiscal`, `TabelaCEST`, `TabelaIBPT` | `tax.ncm`, `tax.cest`, `tax.ibpt_rate` **recarregados das fontes oficiais** | NCM do produto vem de `ClassFiscal.Valor`; CEST pelo vínculo `Produto.CodCEST`, reconferido contra a tabela oficial |
| `CalcTributo` + `CalcTributoUF` | `tax.rule_set_version` nº 0, rascunho | De-para das dimensões em MIG-34 |
| `Cliente` | `customers.customer` | Só os campos mínimos |
| `FORNECE` e históricos de compras, fiado, vasilhames, estoque | `legacy_archive` | Destino por tabela em `MIGRATION_SPEC.md` §5.2 |
| `Firma` | `settings` (dados da empresa) + `tax.tax_regime_period` | — |
| `FormaPgto` | Tabela fixa de formas | Códigos 1 a 6 → `method_code` |
| `Resumo_vendas` | `sales.sale` + `fiscal.document` (quando há chave) | `Terminal` + `Codant` em `legacy_*` |
| `Detalhe_vendas` | `sales.sale_item` | Sem unidade, NCM, CEST, CFOP ou CSOSN no legado: `tax_info_status = 'unknown_legacy'`; **nada preenchido com regra atual** |
| `Lista_Receb` | `sales.sale_payment` | Valor absurdo: `amount_cents` nulo e `amount_status = 'invalid_original'` (MIG-01) |
| `NFELOTENOTA` + `NFeVendas` | `fiscal.document` (modelo 55, `Historical`) + `document_xml` | As 2 NF-e com `nfeProc` completo (MIG-33) |
| `TResumo_vendas` etc. de cada caixa | Só as vendas que faltarem no `SMercado`, casadas por evidência (`Codant`, data e total) e pela tabela de correspondência | **O número do caixa nunca é deduzido do campo local** (`MIGRATION_SPEC.md` §4) |

As regras de transformação estão em `MIGRATION_SPEC.md`.

## 6. Tamanho previsto **[ESTIMATIVA]**

Com cerca de 4 mil vendas e 17 mil itens por ano, o banco deve ficar na ordem de poucos GB em 10 anos, incluindo XML, fila, histórico e as cópias brutas da migração. **A estimativa não está comprovada:** o tamanho do dump comprimido e o crescimento são medidos no período de sombra (F9) e usados para dimensionar retenção e cotas (`BACKUP_RECOVERY.md` §3). Não há particionamento nem visão materializada no v1.

## 7. Visões de leitura (`reporting`)

| Visão | Uso |
|---|---|
| `v_sale_effective` | **Comercial conciliado**: vendas concluídas, sem as duplicidades confirmadas do legado. Única fonte para totais comerciais |
| `v_sale_original_totals` | **Bruto**, como o legado contava, com as duplicidades (comparação do período de sombra) |
| `v_sale_item_effective` | Itens das vendas efetivas |
| `v_payment_observed` | Pagamentos com valor observado; os de valor não informado aparecem como "não informado", nunca somados como recebidos |
| `v_fiscal_documents` | **Fiscal por documento**: todos os documentos reais (nativos, legados, canônicos, `extra_authorized`), independente da deduplicação comercial. Relatório fiscal nunca usa `excluded_from_totals` |
| `v_fiscal_pending` | Contingências, incertos, conflitos (`conflict_status`), a cancelar, a inutilizar, cópias externas de NF-e não confirmadas |
| `v_reconciliation` | Para cada regra MIG que altera agregados, a diferença entre bruto e conciliado, registro a registro |
