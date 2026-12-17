# Glossário (português → código)

Versão 0.2.1 · 17/12/2026 (`CHANGELOG.md`). Nome canônico obrigatório no código [ADR-0013]. Termo novo entra aqui antes de entrar no código.

| Termo do negócio | Nome no código | Observação |
|---|---|---|
| Abandono de venda | `SaleAbandoned`, `AbandonSale` | Venda aberta não concluída; nunca apagada |
| Abertura de turno | `TillSessionOpened` | |
| Ação fiscal externa | `FiscalAction`, `FiscalActionAttempt` | Autorização, cancelamento, substituição, inutilização (`FISCAL_SPEC.md` §5.2) |
| Aparelhos (balança, impressora, gaveta) | `Devices` | |
| Aposentar terminal | `RetireTerminal` | Toma as séries do caixa para o servidor |
| Área de recuperação (referências) | `RecoveredReference` | Cadastros relatados pelos caixas depois de restaurar o servidor |
| Auditoria | `Audit`, `AuditEntry` | |
| Balança (do caixa) | `Scale` | |
| Balança etiquetadora / código de etiqueta | `ScaleLabel`, `ScaleLabelFormat` | Etiqueta EAN-13 iniciada em 2 |
| Banco de origem (migração) | `LegacySourceDatabase` | Cada cópia de banco do legado; base da identidade das vendas só locais (`MIGRATION_SPEC.md` §4) |
| Cadastro de produtos | `Catalog` | |
| Caixa (o PC) | `Terminal` | Número de exibição: `TerminalNumber` |
| Caixa (o turno, o dinheiro) | `Till`, `TillSession` | |
| Cancelamento | `Cancel`, `Canceled` | |
| Cancelamento por substituição | `CancelBySubstitution` | Evento da NFC-e |
| Chave de acesso | `AccessKey` | 44 dígitos |
| Cliente | `Customer` | |
| Código de barras | `Barcode` | |
| Conferência de retomada (pagamento) | `PaymentReconciliation` | VEN-016 |
| Consumidor (CPF/CNPJ na nota) | `ConsumerDocument` | |
| Contador (profissional) | `Accountant` | |
| Contingência off-line | `OfflineContingency`, `EmissionMode.OfflineContingency` | `tpEmis = 9` |
| Cópia externa confirmada | `OffsiteCopyStatus.Confirmed` | NF-e só transmite depois dela |
| Cursor ativado (sincronização) | `ActivatedCursor` | Só ele é durável; posição de leitura fica em memória (`SYNC_PROTOCOL.md` §3.2) |
| Custo | `Cost` | |
| Desconto | `Discount` | |
| Diário de provisionamento | `ProvisioningJournal` | Fora do PostgreSQL [ADR-0019] |
| Documento canônico | `FiscalDocumentRole.Canonical` | Um por venda nativa concluída (FIS-INV-2) |
| Documento fiscal | `FiscalDocument` | NFC-e ou NF-e |
| Encarnação (do banco do caixa) | `TerminalIncarnation`, `IncarnationId` | [ADR-0019] |
| Época do servidor | `ServerEpoch` | Muda a cada restauração |
| Estoque | `Inventory` | Módulo futuro |
| Estorno de item | `VoidSaleItem`, `SaleItemVoided` | |
| Estorno de pagamento | `PaymentRefund`, `RefundPayment` | Registro da devolução do dinheiro (PAG-009) |
| Faixa elegível de séries | `SeriesRange`, `ExcludedSeries` | Aprovada pelo contador (C3); a alocação fica dentro dela (`FISCAL_SPEC.md` §4.2) |
| Fechamento cego | `BlindClose` | |
| Fiado | `StoreCredit` | |
| Fila de saída | `Outbox` | |
| Forma de pagamento | `PaymentMethod` | |
| Gaveta | `CashDrawer` | |
| Gestão (modo do app) | `Management` | |
| Grupo / subgrupo | `ProductGroup` / `ProductSubgroup` | |
| Importação administrativa de fatos tardios | `LateFactImport`, `RecoveryImport` | Fatos de identidade em conflito; separada da fila normal (`SYNC_PROTOCOL.md` §2.9) |
| Imposto aproximado (IBPT) | `ApproximateTax` | Lei 12.741/2012 |
| Impressora de cupom | `ReceiptPrinter` | |
| Inutilização | `Inutilization` | Mantido o termo fiscal |
| Item da venda | `SaleItem` | |
| Janela de volta (de versão) | `RollbackWindow` | Uma versão + 14 dias (`DEPLOYMENT.md` §6) |
| Liberação por supervisor | `SupervisorOverride` | |
| Manifesto externo (do backup) | `ExternalBackupManifest` | Sem dados pessoais |
| Marca externa (do servidor) | `ServerHighWaterMark` | Arquivo fora do PostgreSQL |
| Matriz normativa | `NormativeMatrix` | [ADR-0021] |
| Natureza da operação | `OperationNature` | |
| Operador | `Operator` (papel), `User` (entidade) | |
| Pagamento | `Payment`, `SalePayment` | |
| Perfil fiscal do produto | `ProductFiscalProfile` | |
| Permissão | `Permission` | |
| Preço de venda | `Price` | |
| Readoção (de terminal) | `ReadoptTerminal` | `SYNC_PROTOCOL.md` §4.4 |
| Regime tributário | `TaxRegime` | |
| Regra tributária / conjunto de regras | `TaxRule` / `TaxRuleSetVersion` | |
| Resposta incerta (perdida) | `Uncertain` | Estado fiscal |
| Resumo do conteúdo da venda | `SaleContentSha256` | Confere que a mesma venda não mudou entre mensagens (`SYNC_PROTOCOL.md` §2.1) |
| Sangria | `CashWithdrawal` | |
| Série (fiscal) | `FiscalSeries` | |
| Sessão de sincronização | `SyncSessionId` | Por aperto de mão |
| Sincronização | `Sync` | |
| Suprimento | `CashSupply` | |
| Ticket / vale | `Voucher` | |
| Trabalho de impressão | `PrintJob` | Executado depois do commit |
| Tributação | `Tax` | |
| Troco | `Change` | |
| Turno de caixa | `TillSession` | |
| Unidade | `Unit`, `UnitCode` | |
| Vasilhame | `Container` | Módulo futuro |
| Venda | `Sale` | |
| Venda paga com pendência fiscal | `SaleStatus.PaidFiscalPending` | VEN-015 |
| Virada | `Cutover` | |
