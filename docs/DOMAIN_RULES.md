# Regras de negócio

Versão 0.2.7 · 17/12/2026 · Corrigida na revisão de coerência R4; na v0.2.7, USR-003 com D6 aprovada (`CHANGELOG.md`) · Consolidada após a revisão independente (rodadas R1 a R3). IDs da v0.1 mantidos; regras novas recebem números novos.

Cada regra tem um identificador estável. **Toda regra precisa de pelo menos um teste que cite o identificador** (atributo `[Rule("VEN-008")]`); a verificação falha se faltar. Regras marcadas **[HIPÓTESE]** ou **[PENDENTE]** não são implementadas como definitivas: viram configuração com o valor padrão indicado, até a decisão.

Origem: **[FATO]** comportamento ou dado observado no legado; **[REV54]** decisão da proposta; **[ADR]** decisão desta especificação; **[Rnn]** acordo da revisão independente; **[PENDENTE]** depende de resposta da loja ou do contador; **[DECISÃO: Dn]** depende de decisão do usuário (`OPEN_QUESTIONS.md`).

**Hipótese, exigência legal e função ausente não são a mesma coisa** (`AGENTS.md` §3, item 12): hipótese operacional vira configuração com valor padrão; exigência legal vem da matriz normativa (`FISCAL_SPEC.md` §13) e não é configurável; função que não entra no v1 não tem chave de configuração.

## 1. Venda (`VEN`)

| ID | Regra | Origem |
|---|---|---|
| VEN-001 | Toda venda pertence a um caixa e a um operador autenticado nele | [ADR-0010] |
| VEN-002 | Cada venda recebe um número contíguo por caixa (`sale_number`), além do id UUIDv7 | [ADR-0003] |
| VEN-003 | CPF ou CNPJ do consumidor é informado na abertura (tecla F12 do legado); depois de aberta, a venda não troca de documento. **Exceção única:** depois de uma rejeição da SEFAZ causada por dado do destinatário, a correção é permitida com `sale.recipient.fix` (supervisor) e auditoria, gerando nova versão do XML com o mesmo número (`FISCAL_SPEC.md` §6.1) | [FATO, dossiê] + [R06] |
| VEN-004 | CPF e CNPJ são validados pelo dígito verificador | [FATO, dossiê] |
| VEN-005 | Venda sem item ativo não pode ser finalizada | [ADR] |
| VEN-006 | Venda concluída é imutável. Correção só por cancelamento, que gera registro próprio | [P4] |
| VEN-007 | Nenhuma venda é apagada. Venda aberta e não concluída vira `Abandoned`, com motivo e auditoria. **Venda com pagamento não pode ser abandonada** sem estorno registrado de cada pagamento (VEN-015, PAG-009) | [REV54, seção 16] + [R08] |
| VEN-008 | Total bruto = soma dos itens ativos; total líquido = bruto − desconto; para finalizar, soma dos pagamentos − troco = total líquido, exatamente | [ADR-0004] |
| VEN-009 | Desconto na venda exige a permissão `sale.discount`; limite percentual configurável (padrão 10%); acima disso, supervisor. Sempre auditado | [FATO: 24 vendas com desconto] + [ADR] |
| VEN-010 | O desconto da venda é rateado nos itens ativos **pelo método dos maiores restos**: cada item recebe o piso da sua cota proporcional; os centavos que faltam vão, um a um, aos maiores restos. Desempate estável: maior resto, depois maior valor do item, depois menor número de linha. Sempre `0 ≤ cota ≤ valor do item` e soma exata | [ADR-0004] + [R14] |
| VEN-011 | Cancelar venda concluída exige `sale.cancel` e justificativa; segue as regras fiscais (`FISCAL_SPEC.md` §9). A venda passa a `cancel_requested` e só chega a `canceled` com o cancelamento fiscal homologado; se recusado, volta a `completed` com alerta. Cancelamento de NFC-e só no caixa dono da série, no v1 | [FATO, dossiê] + [R06, R07] |
| VEN-012 | Venda interrompida (queda de energia, travamento) é recuperada ao reiniciar, conforme o último estado gravado | [ADR-0008] |
| VEN-013 | Cada item registrado é gravado numa transação própria; a venda aberta sobrevive a uma queda | [ADR] |
| VEN-014 | Venda concluída no v1 sempre tem documento fiscal canônico: NFC-e autorizada ou em contingência (ou NF-e emitida pela gestão, `FISCAL_SPEC.md` §11). Não existe opção de omitir o documento (FIS-005) | [REV54] + [R15] + **[DECISÃO: D5]** |
| VEN-015 | Venda com pagamentos fechados e documento fiscal não autorizado (rejeitado sem correção, denegado) fica `paid_fiscal_pending`, visível na gestão. Sai desse estado por correção e emissão, ou por estorno registrado de todos os pagamentos. A venda sobe ao servidor ao entrar nesse estado (`sale.paid_fiscal_pending`), com itens e pagamentos; a saída gera `sale.completed` ou `sale.abandoned` com o mesmo id, sem duplicar a venda (`SYNC_PROTOCOL.md` §2.1) | [R08] |
| VEN-016 | Entrar na tela de pagamento grava `payment_started_at` em transação própria. **Toda venda retomada nesse estado passa por conferência obrigatória** antes de qualquer nova cobrança: mostra os pagamentos gravados e exige a confirmação "conferi o último comprovante / o extrato do PIX / a gaveta", mesmo sem nenhuma linha de pagamento | [R08] |
| VEN-017 | Cada linha de pagamento é gravada ao ser digitada, em transação própria (como VEN-013) | [R08] |

## 2. Itens (`ITM`)

| ID | Regra | Origem |
|---|---|---|
| ITM-001 | O item é identificado pelo código de barras principal ou adicional, ou pela busca por descrição (tecla P) | [FATO] |
| ITM-002 | Código de etiqueta da balança etiquetadora (EAN-13 iniciado em 2): o formato (prefixo, posição e tamanho do código, se traz preço ou peso, dígito) é configuração. **O formato usado na loja precisa ser levantado** nos arquivos de configuração do legado e nas balanças Toledo MGV, sem copiar senhas. **Etiqueta com preço embutido:** o total da etiqueta é a verdade (é o que o cliente viu); quantidade = total ÷ preço unitário, arredondada a 3 casas; `vProd` = total; confere `|q × vUnCom − vProd|` dentro da tolerância da matriz normativa; a leitura original é guardada | [FATO: 2 balanças etiquetadoras na rede] + [R14] + **[PENDENTE: formato, L10; tolerância, HML-4]** |
| ITM-003 | Produto de balança: a quantidade vem da balança do caixa (tecla B). Digitar o peso à mão exige a permissão `sale.weight.manual` | [ADR] + **[HIPÓTESE: confirmar como a loja pesa hoje]** |
| ITM-004 | Leitura da balança instável ou negativa é recusada com mensagem | [FATO, dossiê] |
| ITM-005 | Item com valor acima do limite (padrão R$ 2.000) ou quantidade acima do máximo (padrão 200) exige liberação de supervisor | [FATO: limites atuais do legado] |
| ITM-006 | Item sem perfil fiscal aprovado ou sem regra tributária válida não é registrado em produção; a tela orienta chamar o gerente | [REV54] + [FATO: o legado já bloqueia sem NCM] |
| ITM-007 | Alterar o preço no item só se a configuração do caixa permitir e o operador tiver `price.override`; auditado | [FATO, dossiê] |
| ITM-008 | Estorno de item (tecla `-`/F7) marca o item como estornado, com quem e quando; não apaga. Exige `sale.item.void` | [FATO] + [P4] |
| ITM-009 | Valor do item = arredondar(quantidade em milésimos × preço em centavos ÷ 1000), metade para cima (afastando do zero). Intermediários em `decimal`, operações com `long` em contexto `checked`. **A confirmar na homologação** | [ADR-0004] + [R14] |
| ITM-010 | O item guarda, congelados: descrição, unidade, **preço (o vigente no registro do item)**, custo, código lido e tributação completa. A tributação congelada é a da **redeterminação na finalização** (TRI-007) | [P6], [ADR-0009] + [R13] |
| ITM-011 | Unidade vem de lista fechada (`UN`, `KG`, `CX`, `L`, `M` e outras cadastradas); não há texto livre | [FATO: 25 grafias no legado] |
| ITM-012 | Preço do item = preço de venda vigente do produto. Os níveis "a prazo", "adicional" e "promoção" (F2, F3, F4) não entram no v1 | [FATO: só o à vista é usado] + **[PENDENTE: preço a prazo]** |
| ITM-013 | Descrição do produto tem no máximo 120 caracteres (limite da NFC-e) | [ADR] |
| ITM-014 | Item genérico sem código ("PRODUTOS DIVERSOS") não existe no v1 | **[PENDENTE: regra definida com a dona da loja e o contador]** |

## 3. Pagamentos (`PAG`)

| ID | Regra | Origem |
|---|---|---|
| PAG-001 | Formas do v1: dinheiro, cartão de crédito, cartão de débito, ticket/vale e **PIX como forma própria** | [FATO] + [REV54] |
| PAG-002 | Fiado e cheque **entram no v1 implementados, ou ficam fora**, conforme a matriz de escopo (`ARCHITECTURE.md` §9); função ausente não tem chave de configuração | [R25] + **[PENDENTE: uso pela loja, L5 e L7]** |
| PAG-003 | Cada forma tem o código `tPag` da NFC-e. O legado usa 15 para o fiado e 11 para o ticket; o código correto do fiado (no leiaute, 05 é "crédito loja") e o tipo de vale aceito (refeição ou alimentação) **precisam ser confirmados com o contador** | [FATO, Anexo D] + **[PENDENTE]** |
| PAG-004 | Troco só em dinheiro. Nas outras formas, o valor não pode passar do saldo restante | [ADR] |
| PAG-005 | Valor de pagamento absurdo: entrada com mais de 7 dígitos ou digitada em rajada (típico de leitor de código de barras) é recusada; troco igual ou maior que R$ 200 (maior cédula) pede confirmação explícita | [FATO: 24 pagamentos com código de barras] |
| PAG-006 | Cartão no v1 é lançado à mão (maquininha avulsa); a integração (TEF/POS) é futura e usará confirmação em duas fases | [FATO] + **[PENDENTE: qual maquininha]** |
| PAG-007 | PIX no v1: o operador confirma o recebimento na tela. QR Code com confirmação automática é futuro | **[PENDENTE: como o PIX é lançado hoje]** |
| PAG-008 | Fiado (se incluído no v1 pela matriz de escopo): exige cliente, respeita limite e bloqueios; sem rede usa o saldo local; o servidor soma e avisa se dois caixas ultrapassarem o limite | [REV54] + **[PENDENTE: L5]** |
| PAG-009 | **Estorno de pagamento** (`payment_refund`): registra que o dinheiro foi devolvido ao cliente (forma, valor, motivo, referência do comprovante, operador, supervisor). Não executa a devolução. Exige `sale.payment.refund`. Só inserção; nunca apaga o pagamento original | [R08] |
| PAG-010 | Gaveta e impressão com resultado incerto: a gaveta nunca é reaberta automaticamente e a impressão nunca é dada como feita; reimpressão manual marcada como segunda via | [R08] |

## 4. Fiscal e tributário (`FIS`, `TRI`)

As invariantes `FIS-INV-1` a `FIS-INV-9` e as máquinas de estados estão em `FISCAL_SPEC.md` e também são regras com teste obrigatório.

| ID | Regra | Origem |
|---|---|---|
| TRI-001 | A tributação de cada item é decidida pelo módulo `Tax`, nunca por campo do cadastro comercial | [REV54] |
| TRI-002 | Vale a versão de regras publicada, **do regime do emitente vigente** e vigente na data e hora da emissão | [ADR-0009] + [R27] |
| TRI-003 | Conjunto publicado é imutável; correção é nova versão | [ADR-0009] |
| TRI-004 | Regra mais específica vence: produto > NCM exato > maior prefixo > padrão; sobreposição de mesma especificidade impede a publicação | [ADR-0009] |
| TRI-005 | Em produção, só se emite com perfil fiscal aprovado e regra válida (saneamento pelo contador antes da virada) | [REV54] |
| TRI-006 | O imposto aproximado (Lei 12.741/2012) usa a tabela IBPT vigente, com partes federal, estadual e municipal | [FATO: a do legado está desatualizada] |
| TRI-007 | A tributação é determinada no registro do item (para validar e bloquear cedo) e **redeterminada na finalização**, com o instante da emissão, depois do rateio do desconto e antes da assinatura. Prevalece a da emissão; diferença é registrada no log | [R13] |
| TRI-008 | (a) Não saber se existe versão de regras mais nova **não** bloqueia a venda: vende com a regra válida, sinaliza e alerta depois de N horas sem sincronizar. (b) Regra, referência (NCM, CEST, IBPT) ou leiaute **sabidamente fora de vigência**, sem sucessor válido, bloqueia o item ou a emissão; a contingência não libera | [R13] + **[CONTADOR: C11, C12]** |
| TRI-009 | Cada conjunto de regras pertence a um regime do emitente (`issuer_regime`); mudança de regime = conjunto novo | [R27] |
| TRI-010 | O fim de vigência de uma versão é derivado da próxima versão publicada do mesmo regime; não existe fim editável. Um fim fixado pela norma entra no conteúdo imutável (`normative_valid_until`) | [R13] |
| FIS-001 | CPF ou CNPJ informado na venda sai no documento fiscal | [FATO] |
| FIS-002 | Limite de valor da NFC-e e obrigatoriedade de identificar o consumidor acima de certo valor: parâmetros | **[A CONFIRMAR com o contador; em 2026 houve venda de R$ 15.153]** |
| FIS-003 | Venda a CNPJ que exija NF-e vai para a tela de NF-e da gestão. As hipóteses em que a NF-e substitui a NFC-e vêm da matriz normativa | **[PENDENTE: há clientes com CNPJ? L3; CONTADOR: C11]** |
| FIS-004 | O caixa recusa emitir documento fiscal se o relógio local estiver antes do instante do último documento emitido por ele | [R25] |
| FIS-005 | O sistema não oferece opção de omitir documento fiscal obrigatório. Hipótese legal de dispensa só entra como requisito novo, com a referência legal | [R15] + **[DECISÃO: D5]** |
| FIS-006 | Prazos, códigos, leiautes e tolerâncias legais vêm da matriz normativa versionada; não são parâmetros do operador | [R15], [ADR-0021] |
| FIS-007 | Um SQLite de caixa restaurado de cópia, clonado ou que voltou no tempo nunca volta a emitir; a recuperação é por reprovisionamento com identidade e série novas | [R02], [ADR-0019] |

## 5. Cadastros (`CAD`)

| ID | Regra | Origem |
|---|---|---|
| CAD-001 | Código de barras é único entre todos os produtos (principal e adicionais) | [FATO: não há repetidos hoje] |
| CAD-002 | Dígito verificador de EAN errado gera aviso, não bloqueio | [FATO: 59 produtos] |
| CAD-003 | Produto não é apagado; é desativado e some da réplica do caixa | [P4] |
| CAD-004 | Preço abaixo do custo gera aviso | [FATO: 33 produtos] |
| CAD-005 | Mudança de preço cria um registro de preço com vigência, exige `price.change` e é auditada | [ADR] |
| CAD-006 | Produto novo nasce com perfil fiscal pendente; a política de aprovação é configurável. Perfis que caem numa regra por NCM aprovada podem ser aprovados em lote, com registro de quem aprovou e com base em quê | **[PENDENTE com o contador: C8]** + [R27] |
| CAD-007 | Cliente guarda só o que a nota e o fiado usam; CPF e CNPJ validados | [REV54, LGPD] |
| CAD-008 | Markup e margem são calculados, nunca digitados nem guardados: **markup = (preço − custo) ÷ custo**; **margem = (preço − custo) ÷ preço**. Custo zero ou desconhecido = "sem custo" (nenhum dos dois é mostrado). Qual dos dois a tela mostra por padrão | [FATO: margens absurdas no legado] + [R21] + **[PENDENTE: L13]** |

## 6. Gestão de caixa (`CXA`) — condicionada à matriz de escopo

No caixa 2 (o PC do servidor), turno, sangria e suprimento não são usados desde 06/10/2017 **[FATO, R3]**. Se o caixa 1 confirmar o mesmo, o módulo `Tills` fica **fora do v1** e estas regras ficam guardadas para quando entrar **[PENDENTE: L9]**. Se entrar, entra implementado, sem chave para desligar (R25).

| ID | Regra | Origem |
|---|---|---|
| CXA-001 | Sangria e suprimento têm valor, motivo, operador e hora; podem ser feitos sem rede | [REV54] |
| CXA-002 | Fechamento cego: o operador informa o que contou por forma sem ver o esperado; a diferença só aparece para quem tem `till.close.review` | [Dossiê: melhoria prevista] |
| CXA-003 | Esperado em dinheiro = vendas em dinheiro (líquidas de troco) + suprimentos − sangrias | [Dossiê] |
| CXA-004 | Reabrir turno exige permissão e é auditado; os valores originais não são apagados | [Dossiê] |
| CXA-005 | (v0.1: "turno opcional por configuração") **Substituída:** o módulo entra ou não pela matriz de escopo; não há chave de configuração | [R25] + **[PENDENTE: L9, L12]** |

## 7. Usuários e permissões (`USR`)

| ID | Regra | Origem |
|---|---|---|
| USR-001 | Senhas do legado não migram. Cada usuário define a sua no primeiro acesso, com o servidor no ar | [REV54] |
| USR-002 | Só o hash da senha é guardado: PBKDF2-HMAC-SHA256 com sal por usuário e número de iterações calibrado para levar até 1 s no caixa mais lento, nunca abaixo do mínimo recomendado pela OWASP na época | [ADR-0010] |
| USR-003 | Senha de **gestão**: mínimo 10 caracteres; seu hash **nunca** é replicado aos caixas. Senha de **Supervisor** (liberação no caixa, funciona sem rede): credencial de caixa própria, mínimo 10 caracteres, replicada. Senha de **Operador**: mínimo **6** caracteres, só para o papel Operador, com as funções mínimas de caixa (D6, aprovada no `REQUIREMENTS.md`, REG-05) | [ADR-0010] + [R18] |
| USR-009 | Senhas triviais são recusadas em qualquer papel: lista de senhas comuns, sequências, repetições e derivadas do login ou do nome | [R18] |
| USR-010 | Só usuários com papel de caixa (Operador, Supervisor) são replicados aos caixas. Quem tem permissão de gestão e também vende tem uma **senha de caixa separada** **[DECISÃO: D3]**. Recusar D3 não leva o hash de gestão aos caixas (USR-003) | [R18] |
| USR-011 | Caixa sem criptografia de disco: a ausência fica documentada no cadastro do caixa e aparece no painel de saúde | [R18] |
| USR-004 | No caixa, o login funciona sem rede, com o hash replicado; 5 tentativas erradas bloqueiam aquele usuário no caixa por 5 minutos | [ADR-0010] |
| USR-005 | Sem rede, valem as permissões da última versão recebida; cada ação sensível grava a versão usada | [ADR-0010] |
| USR-006 | Liberação por supervisor: o supervisor digita login e senha no caixa; a auditoria grava os dois usuários | [FATO, dossiê] |
| USR-007 | O caixa bloqueia a tela depois de N minutos sem uso (padrão 10); a venda aberta é preservada | [ADR] |
| USR-008 | Permissões do v1. **Caixa:** `sale.discount`, `sale.cancel`, `sale.item.void`, `sale.weight.manual`, `sale.recipient.fix`, `sale.payment.refund`, `price.override`, `limit.override`, `fiscal.contingency.force`, `till.close.review`, `till.reopen` (as duas últimas só se `Tills` entrar). **Gestão:** `catalog.read`, `catalog.write`, `price.change`, `tax.read`, `tax.write`, `tax.rules.edit`, `tax.rules.approve`, `tax.reference.import`, `customer.read`, `customer.write`, `sales.read`, `fiscal.read`, `fiscal.cancel`, `fiscal.nfe.issue`, `reports.read`, `user.admin`, `terminal.admin`, `terminal.retire`, `sync.admin` (quarentena, reprocessamento, exportação, referências recuperadas), `settings.admin`, `release.admin` (ativar formato incompatível, `DEPLOYMENT.md` §6), `admin` (saúde detalhada) | [Dossiê: 7 ações especiais + gestão] + [R25] |

## 8. Códigos de erro principais

| Código | Quando |
|---|---|
| `SALE_EMPTY` | Finalizar sem item ativo |
| `SALE_PAYMENT_MISMATCH` | Pagamentos não fecham o total |
| `SALE_DOCUMENT_INVALID` | CPF/CNPJ inválido |
| `SALE_ITEM_NOT_FOUND` | Código lido não existe |
| `SALE_ITEM_TAX_RULE_MISSING` | Item sem regra fiscal válida |
| `SALE_ITEM_LIMIT_EXCEEDED` | Valor ou quantidade acima da trava |
| `SALE_SCALE_UNSTABLE` | Balança instável ou negativa |
| `PAYMENT_AMOUNT_ABSURD` | Valor recusado pela PAG-005 |
| `PAYMENT_CHANGE_NOT_ALLOWED` | Troco em forma que não é dinheiro |
| `SALE_HAS_PAYMENTS` | Tentativa de abandonar venda com pagamento sem estorno (VEN-007) |
| `SALE_PAYMENT_RECONCILIATION_REQUIRED` | Retomada de venda com `payment_started_at` sem a conferência (VEN-016) |
| `FISCAL_CLOCK_BEHIND` | Relógio do caixa antes do último documento (FIS-004) |
| `FISCAL_DB_NOT_PRODUCTION` | Banco marcado `backup_copy`, encarnação suspeita ou terminal revogado (FIS-007) |
| `USER_PASSWORD_TRIVIAL` | Senha recusada pela USR-009 |
| `PERMISSION_DENIED` | Falta permissão; a tela oferece liberação por supervisor |
| `TAX_*` | Erros do motor tributário (`FISCAL_SPEC.md` §3.3) |
| `FISCAL_*` | Erros do ciclo fiscal |
| `SYNC_*` | Erros de sincronização (`SYNC_PROTOCOL.md`) |

## 9. Arredondamento e dinheiro

- Dinheiro em centavos (`long`), quantidade em milésimos (`long`). Nenhum `double` em cálculo de valor [ADR-0004].
- Ordem de cálculo: valor de cada item → soma → desconto da venda → rateio nos itens (VEN-010) → redeterminação da tributação (TRI-007) → imposto aproximado por item → soma do imposto aproximado.
- Alíquotas em `_pct4` (4 casas de percentual; 1% = 10.000). A escala de cada campo do XML vem do XSD fixado na matriz normativa.
- O modo de arredondamento é um só, definido no `Kernel`, e coberto por testes de propriedade (a soma do rateio é sempre igual ao desconto; nenhuma cota passa do valor do item; o total nunca é negativo).
