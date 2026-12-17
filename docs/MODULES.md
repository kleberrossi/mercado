# Módulos

Versão 0.2.6 · 17/12/2026 · Consolidada após a revisão independente (rodadas R1 a R3); na v0.2.6, `Actor` e operações pela API (ADR-0025).

Cada módulo tem uma responsabilidade, é dono dos próprios dados e expõe um projeto `Contracts`. Nenhum módulo lê ou escreve tabelas de outro. A lista de dependências permitidas (§3) é conferida por teste de arquitetura.

## 1. Mecanismos de comunicação entre módulos

| Mecanismo | Quando usar | Regra |
|---|---|---|
| **Consulta síncrona** por interface em `Contracts` | Um módulo precisa de um dado de outro para decidir agora (ex.: `Sales` pergunta ao `Catalog` o produto de um código de barras) | Interface de leitura, sem efeito colateral; devolve DTO imutável do `Contracts` |
| **Evento de domínio em processo** | Um módulo reage ao que outro fez, na mesma transação (ex.: no futuro, `Inventory` baixa estoque quando chega `SaleCompleted` no servidor) | Despachado antes do commit, pela unidade de trabalho; falha do assinante desfaz a transação inteira, inclusive a fila de saída [ADR-0014]. **O assinante só grava no mesmo banco** |
| **Efeito pendente** | Efeito externo causado por um fato: impressão, gaveta, alerta, chamada HTTP | Gravado como registro (`print_job`, `alert_outbox`) **na mesma transação** do fato e executado **depois do commit** por um trabalhador, que grava o resultado. Falha do efeito nunca desfaz o fato [ADR-0014] |
| **Mensagem de sincronização** | Caixa ↔ servidor | Só pelo protocolo de `SYNC_PROTOCOL.md`; nunca por acesso direto ao banco do outro lado |
| **API HTTP** | Modo gestão → servidor | Só pelo contrato `/api/v1` (`CONTRACTS.md` §4) |

Não há eventos assíncronos entre módulos dentro do mesmo processo, nem fila interna. O volume da loja não justifica e a transação única é mais simples de garantir **[ADR-0014]**.

## 2. Catálogo de módulos

### 2.1 `Catalog` — produtos e preços

- **Faz:** produto (descrição, unidade, grupo e subgrupo, se é de balança, validade para etiqueta, situação), códigos de barras (principal e adicionais), preço de venda e custo com histórico de vigência, interpretação do código de etiqueta da balança etiquetadora.
- **Não faz:** nada fiscal (NCM, CEST, CFOP ficam em `Tax`); estoque (`Inventory`, futuro); promoção (futuro, como extensão de preço).
- **Contratos principais:** `IProductLookup.FindByBarcode(code)`, `IProductLookup.Search(text, limit)`, `ProductSnapshot` (id, descrição, unidade, preço vigente, balança), eventos `ProductChanged`, `PriceChanged`.
- **Roda:** escrita só no servidor; leitura nos dois lados (o caixa usa a réplica).
- **Escopo de sincronização:** `catalog`.

### 2.2 `Tax` — tributação

- **Faz:** tabelas oficiais (NCM, CEST, IBPT), perfil fiscal do produto (NCM, CEST, origem da mercadoria, situação da revisão pelo contador), regime tributário da empresa por período, naturezas de operação, **conjuntos de regras versionados** e o **motor de determinação**, que recebe o contexto da operação e devolve, por item, CFOP, CSOSN/CST, alíquotas, campos de IBS/CBS e o imposto aproximado.
- **Não faz:** montar XML, numerar documento, transmitir (isso é `FiscalDocuments` e o adaptador).
- **Contratos principais:** `ITaxDetermination.Determine(TaxContext, IReadOnlyList<TaxItemInput>) → TaxDetermination` (resultado por item ou erro com código), `ItemTaxSnapshot` (tudo o que vai congelado no item), `IProductFiscalProfileLookup`.
- **Garantia:** o motor é uma função pura e determinística da versão das regras + entradas. A mesma entrada com a mesma versão sempre dá o mesmo resultado **[ADR-0009]**.
- **Roda:** publicação de regras e perfis só no servidor; determinação nos dois lados (o caixa usa a versão publicada que recebeu).
- **Escopo de sincronização:** `tax`.

### 2.3 `Sales` — vendas

- **Faz:** a venda (abertura, itens, estorno de item, desconto, totais), a máquina de estados da venda (`open`, `completed`, `paid_fiscal_pending`, `abandoned`, `cancel_requested`, `canceled`), o registro de **estorno de pagamento**, as travas (valor e quantidade máximos, item sem regra fiscal), a **orquestração da finalização** (`Checkout`), a conferência de retomada na etapa de pagamento, a recuperação de venda interrompida e o recebimento das vendas no servidor.
- **Não faz:** validar forma de pagamento (pergunta a `Payments`), decidir tributo (pergunta a `Tax`), controlar número fiscal (pede a `FiscalDocuments`).
- **Contratos principais:** comandos do caixa (`OpenSale`, `RegisterSaleItem`, `VoidSaleItem`, `ApplySaleDiscount`, `StartPayment`, `AddPayment`, `ConfirmPaymentReconciliation`, `RefundPayment`, `FixRecipient`, `FinalizeSale`, `AbandonSale`, `RequestSaleCancel`), consulta `ISaleQueries`, eventos `SaleCompleted`, `SaleCancelRequested`, `SaleCanceled`, `SaleAbandoned`, `SalePaymentRefunded`.
- **Portas de política** para extensões futuras, com implementação padrão: `ICheckoutPolicy` (ex.: limite do fiado quando `Finance` existir). Uma expansão pode exigir uma porta nova em `Sales`, criada uma vez, sem reescrever o núcleo.
- **Reage a `FiscalDocuments`:** os resultados assíncronos do reconciliador (contingência autorizada, cancelamento homologado ou recusado, conflito de documento) são eventos de `FiscalDocuments.Contracts` que `Sales` assina na mesma transação, para atualizar o estado da venda. `Sales` já depende desses contratos; não há ciclo.
- **Roda:** criação no caixa; recebimento e consulta no servidor.
- **Escopo de sincronização:** origem das mensagens `sale.*`.

### 2.4 `Payments` — formas de pagamento

- **Faz:** tabela de formas (dinheiro, crédito, débito, PIX, ticket/vale, fiado, cheque) com o código `tPag` da NFC-e, regras de validação (troco só em dinheiro, valor absurdo, valor acima do saldo), e no futuro as integrações de PIX com QR Code e TEF/POS.
- **Não faz:** guardar o pagamento da venda (ele faz parte da venda, em `Sales`).
- **Contratos principais:** `IPaymentPolicy.Validate(PaymentRequest, SaleBalance) → Result`, `PaymentMethodSnapshot`. Futuro: `IPaymentProvider` (PIX/TEF) com confirmação em duas fases.
- **Roda:** nos dois lados. **Escopo:** `settings` (a tabela de formas vem com as configurações).

### 2.5 `FiscalDocuments` — documentos fiscais

- **Faz:** séries (com dono, alocação e diário de provisionamento) e numeração, ciclo de vida da NFC-e e da NF-e, o padrão único de **ação fiscal externa** (autorização, cancelamento, cancelamento por substituição, inutilização), contingência off-line, consulta correlacionada de resposta perdida, documento canônico e conflitos, XML versionado, cópia externa confirmada da NF-e, reconciliação em segundo plano, documentos históricos do legado (fora da máquina de estados), arquivo de 5 anos no servidor. Lê a matriz normativa.
- **Não faz:** saber o que é uma venda. Recebe um `FiscalDocumentRequest` neutro montado pelo `Checkout` de `Sales`. Também não monta XML: chama a porta `Mercado.Fiscal.Gateway`.
- **Contratos principais:** `IFiscalIssuer.Issue(FiscalDocumentRequest) → FiscalIssueOutcome`, `IFiscalReconciler.RunOnce()`, consultas de situação, eventos `FiscalDocumentAuthorized`, `FiscalDocumentEnteredContingency`, `FiscalDocumentSuperseded`, `FiscalDocumentConflictChanged`, `FiscalDocumentCanceled`, `FiscalCancelRefused`, `FiscalNumberInutilized`.
- **Roda:** NFC-e no caixa; NF-e e arquivo no servidor [ADR-0008].
- **Escopo:** origem das mensagens `fiscal.*`.

### 2.6 `Identity` — usuários, permissões e caixas

- **Faz:** usuários, credenciais separadas de caixa e de gestão (só hash; a de gestão nunca sai do servidor), recusa de senhas triviais, papéis, permissões, sessões da gestão, liberação por supervisor no caixa, e o registro dos caixas (terminais), das **encarnações** e da credencial de cada um, com cadastro, readoção, revogação e aposentadoria [ADR-0019].
- **Contratos principais:** `IPermissionChecker.Has(Actor, Permission)` (`Actor` do Kernel: usuário, caixa, sistema ou, no futuro, integração [ADR-0025]), `ISupervisorOverride.Verify(login, secret, Permission)`, `TerminalIdentity`.
- **Roda:** cadastro no servidor; verificação nos dois lados. **Escopo:** `identity` [ADR-0010].

### 2.7 `Customers` — clientes

- **Faz:** cliente com o mínimo exigido pela nota e, se usado, pelo fiado (nome, CPF/CNPJ, IE para NF-e, telefone, endereço só quando a NF-e exigir), limite e bloqueios.
- **Não faz:** guardar dado pessoal sem uso (LGPD) **[REV54]**.
- **Roda:** cadastro no servidor; consulta no caixa. **Escopo:** `customers`.

### 2.8 `Tills` — gestão de caixa

- **Faz:** turno (abertura, fechamento cego, fechamento parcial, reabertura com registro), sangria e suprimento.
- **[PENDENTE: L9, L12]** Turno, sangria e suprimento não são usados no caixa 2 desde 06/10/2017 **[FATO, R3]**. **v0.1 corrigida:** o módulo não nasce "desligável"; ele entra implementado ou fica fora do v1, pela matriz de escopo (`ARCHITECTURE.md` §9). Proposta: fora do v1, se o caixa 1 confirmar o não uso.
- **Roda:** movimentos criados no caixa (inclusive sem rede); conferência no servidor.

### 2.9 `Audit` — auditoria

- **Faz:** registro só de acréscimo de ações sensíveis (cancelamento, estorno, desconto, alteração de preço, liberação por supervisor, reabertura de turno, mudança de permissão, publicação de regra fiscal, restauração de backup), com quem fez, de onde (caixa e canal), quando, antes e depois [ADR-0025].
- **Contrato:** `IAuditLog.Record(AuditEntry)`, chamado pelo caso de uso na mesma transação da ação.
- **Roda:** nos dois lados; o do caixa sobe pela sincronização.

### 2.10 `Settings` — configurações

- **Faz:** configurações da loja e de cada caixa no banco, tipadas e validadas, no lugar dos `.ini` **[REV54, dossiê]**: limites das travas, aparelhos de cada caixa, parâmetros fiscais **operacionais** (ambiente, tempos de espera, limiares de alerta), formato da etiqueta de balança. **Prazos, códigos e leiautes legais não são configurações:** vêm da matriz normativa [ADR-0021].
- **Não guarda segredo** (certificado, CSC, senhas): isso fica no armazenamento protegido do sistema operacional (`SECURITY.md`).
- **Escopo:** `settings`.

### 2.11 `Reporting` — relatórios

- **Faz:** consultas de leitura no servidor (vendas por período, por hora, por grupo, por forma de pagamento, por caixa, curva ABC, apuração de lucro, conferência fiscal), sempre a partir das visões do esquema `reporting`.
- **Regra:** nenhum relatório lê tabela de módulo diretamente. As visões do esquema `reporting` são o contrato de leitura (`DATA_MODEL.md` §7). Quatro famílias que nunca se misturam: bruto, comercial conciliado, pagamentos (observados e não informados) e **fiscal por documento** (sem deduplicação comercial).
- Consulta ao histórico sem módulo (`legacy_archive`), só leitura.

## 3. Dependências permitidas

`→` lê o `Contracts` do outro. Tudo depende de `Kernel`; isso não está na tabela.

| Módulo | Depende de |
|---|---|
| `Catalog` | — |
| `Tax` | — |
| `Payments` | — |
| `Identity` | — |
| `Customers` | — |
| `Settings` | — |
| `Audit` | — |
| `FiscalDocuments` | `Tax` (tipos de snapshot), `Settings`, `Audit`, porta `Fiscal.Gateway` |
| `Sales` | `Catalog`, `Tax`, `Payments`, `Customers`, `Identity`, `Settings`, `Audit`, `FiscalDocuments` (comandos e eventos) |
| `Tills` | `Identity`, `Settings`, `Audit`, `Sales` (totais por forma, para o fechamento) |
| `Reporting` | visões do esquema `reporting` (não referencia domínio) |

- **Sem ciclos.** `FiscalDocuments` nunca referencia `Sales`; quem liga a venda ao documento é o `Checkout`, dentro de `Sales`.
- Balança, impressão e gaveta não entram no domínio. A tela do caixa lê o peso pela porta `Devices` e passa ao comando `RegisterSaleItem` o valor e a origem (`Scale` ou `Manual`); o domínio só valida.
- Impressão e gaveta: o `Checkout` grava o `print_job` na transação da conclusão; um trabalhador do caixa executa depois do commit, chamando `Printing` e `Devices`, e grava o resultado. Impressora com defeito nunca desfaz uma venda gravada; resultado incerto nunca reabre a gaveta sozinho.
- Acesso a dados: **um único contexto do EF Core por banco**; a fronteira entre módulos é conferida por tipo (`TESTING.md` §5, itens 7 e 8) [ADR-0005].

## 4. Eventos publicados (v1)

| Evento | Publicado por | Onde | Uso hoje | Uso futuro |
|---|---|---|---|---|
| `SaleCompleted` | `Sales` | caixa (vira mensagem) e servidor (ao receber) | auditoria, painel | `Inventory` (baixa), `Finance` (fiado) |
| `SaleCancelRequested` / `SaleCanceled` | `Sales` | idem | auditoria | estorno de estoque e de fiado (só no `SaleCanceled`, depois da homologação) |
| `SalePaymentRefunded` | `Sales` | idem | auditoria, fechamento | `Finance` |
| `FiscalDocumentAuthorized` / `...EnteredContingency` / `...Superseded` / `...ConflictChanged` / `...Canceled` / `FiscalCancelRefused` | `FiscalDocuments` | caixa e servidor | `Sales` (estado da venda), painel fiscal, alertas | — |
| `ProductChanged`, `PriceChanged` | `Catalog` | servidor | registro de alterações para os caixas | etiquetas, balança etiquetadora |
| `TaxRuleSetPublished` | `Tax` | servidor | registro de alterações | — |
| `CashMovementRecorded` | `Tills` | caixa e servidor | fechamento | `Finance` |

No servidor, a recepção de uma venda grava a venda e dispara `SaleCompleted` na mesma transação; os assinantes futuros (estoque, fiado) escrevem nessa mesma transação **[REV54: venda, estoque e fiado juntos]**.

**`SaleCompleted` tem campos estáveis** e separa os efeitos: **comerciais** (id da venda, terminal, número, instante UTC, itens com quantidade e valor, pagamentos, cliente) e **fiscais** (id do documento canônico, modelo, situação no momento). Um assinante comercial (estoque) não depende da situação fiscal; mudanças fiscais posteriores chegam por eventos próprios.

## 5. Como adicionar um módulo (estoque, compras, financeiro…)

1. Escrever um ADR curto com responsabilidade, dados e eventos que assina.
2. Criar `src/Modules/<Nome>/Mercado.<Nome>` e `Mercado.<Nome>.Contracts` a partir do módulo modelo.
3. Implementar `IModule` (registro de serviços, endpoints `/api/v1/<nome>`, escopos de sincronização se houver, permissões novas). Toda operação do módulo fica disponível pela API, com permissão, `Idempotency-Key` e auditoria de origem, para que um agente externo possa usá-la no futuro sem mudança no módulo [ADR-0025].
4. Criar o esquema `<nome>` no PostgreSQL por migração; se o caixa precisar do dado, criar as tabelas de réplica no SQLite por migração aditiva.
5. Assinar eventos existentes. **Nenhuma reescrita do domínio de `Sales`, `Tax` ou `FiscalDocuments` é necessária** para estoque, compras ou financeiro. Uma expansão pode exigir uma **porta de política** nova em `Sales` (como `ICheckoutPolicy`), criada uma vez com implementação padrão (v0.1 corrigida: "nenhuma mudança" era forte demais).
6. Adicionar as dependências na tabela do §3, as regras em `DOMAIN_RULES.md` e os testes.

## 6. Módulos futuros previstos

| Módulo | Responsabilidade | Assina |
|---|---|---|
| `Inventory` | Movimentos de estoque (kardex), saldo calculado, balanço, perdas, consumo interno | `SaleCompleted`, `SaleCanceled`, entrada de compras |
| `Purchasing` | Entrada de nota por XML (inclusive Distribuição DF-e), vínculo código do fornecedor ↔ produto, conversão de unidade | — (publica `GoodsReceived`) |
| `Finance` | Fiado (contas a receber), contas a pagar, juros, recebimentos | `SaleCompleted` (parcela de fiado), `CashMovementRecorded` |
| `Containers` | Vasilhames emprestados e devolvidos | — |
| `Promotions` | Preço promocional por período | lido por `Catalog` ao resolver o preço |
| `Labels` | Etiquetas de gôndola e exportação para balança etiquetadora | `ProductChanged`, `PriceChanged` |
