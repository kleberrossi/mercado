# Especificação fiscal: tributação, emissão e contingência

Versão 0.2.6 · 17/12/2026 · Corrigida na revisão de coerência R4 e nos ajustes finais do CD04; na v0.2.6, versão 0 das regras no §3.5 (PI-07) (`CHANGELOG.md`) · Consolidada após a revisão independente (rodadas R1 a R3). Decisões em [ADR-0007], [ADR-0008], [ADR-0009], [ADR-0019], [ADR-0020] e [ADR-0021].

> **Prazos, códigos e leiautes legais não são parâmetros livres.** Eles ficam na **matriz normativa** versionada no repositório [ADR-0021] (§13), com a referência legal de cada valor, e só mudam por versão do sistema, com o aceite do contador registrado. O operador não os altera. `Settings` guarda só parâmetros operacionais (tempos de espera, limiares de alerta).
>
> **Marcações deste documento:** **[CONTADOR: Cn]** depende de validação do contador; **[HOMOLOGAÇÃO: HML-n]** depende de prova no ambiente de homologação da SEFAZ-SP; **[LOJA: Ln]** depende de confirmação operacional da loja. A lista completa está em `OPEN_QUESTIONS.md`.

## 1. Base

| Item | Situação |
|---|---|
| Regime | Simples Nacional; produtos com CSOSN 102 e 500 **[FATO]** |
| Documento do varejo | NFC-e (modelo 65). SAT proibido em SP desde 01/01/2026 **[FATO]** |
| NF-e (modelo 55) | Rara: 2 notas em 2026, ambas com o XML autorizado completo no legado, cada uma como único documento fiscal da sua venda **[FATO, verificado na rodada R3]** |
| Séries usadas pelo legado | NFC-e: 0, 1 e 2; NF-e: 2 e a série de contingência da `Firma` **[FATO]**. A numeração é por modelo |
| Contingência off-line da NFC-e | Permitida em SP **[FATO, a reconfirmar na matriz normativa; CONTADOR: C12]** |
| Reforma tributária | Campos de IBS e CBS: leiaute e datas fixados pela matriz normativa, não por esta especificação **[CONTADOR: C6, C12]** |
| Guarda de XML | 5 anos **[FATO]**; o sistema guarda por tempo indeterminado |
| Biblioteca | Unimake.DFe; plano B DFe.NET (Zeus) e ACBrLib **[REV54]**, atrás da porta `IFiscalGateway` |
| Venda sem documento fiscal | **O sistema não oferece opção de omitir documento fiscal obrigatório** (FIS-005). Toda venda concluída tem NFC-e (VEN-014). As vendas históricas sem documento ficam registradas como tal. Uma hipótese legal de dispensa só entra como requisito novo, com a referência legal **[DECISÃO: D5; PENDENTE: L2, para entender os 38% de 2026]** |

## 2. Divisão de responsabilidades

```
Sales.Checkout ──► Tax.ITaxDetermination      (o quê tributar e como)
      │
      └────────► FiscalDocuments.IFiscalIssuer (número, estado, contingência, ações externas)
                        │
                        └──► IFiscalGateway ──► Fiscal.Unimake ──► SEFAZ
                                              └► Fiscal.Simulator (testes)
Matriz normativa (contracts/fiscal/normative) ──► Tax, FiscalDocuments, adaptador
Mercado.Printing ◄── print_job gravado na mesma transação (§5.3)
```

- `Tax` não conhece XML. `FiscalDocuments` não conhece venda. O adaptador não conhece regra de negócio: recebe um `FiscalDocumentPayload` completo e só traduz para a biblioteca.
- Trocar de biblioteca = escrever outro adaptador e passar na mesma bateria de cenários (§12).

## 3. Módulo tributário (`Tax`)

### 3.1 Dados

| Dado | Origem | Observação |
|---|---|---|
| Tabela NCM oficial, com vigência | Carga por script da fonte oficial | Substitui `ClassFiscal` (236 NCMs repetidos e 5 inválidos) **[FATO]** |
| Tabela CEST oficial | Idem | Chave `(cest, ncm_pattern, segmento/item)`: um CEST pode valer para mais de um NCM. **Não se deduplica pelo código.** O legado tem 1.065 linhas, 821 CEST e 788 NCM distintos **[FATO]** |
| Tabela IBPT, com versão e vigência | Arquivo do IBPT | Chave `(código, ex, tipo, uf, versão)`, porque a fonte tem exceção (`EX`) e tipo de tabela **[FATO]** |
| Perfil fiscal do produto | NCM, CEST, origem, situação da revisão, quem aprovou e quando | Separado do cadastro comercial **[REV54]** |
| Regime tributário da empresa | Por período de vigência | Simples Nacional hoje |
| Naturezas de operação | Cadastro | Venda a consumidor final, venda a PJ, devolução… |
| Conjunto de regras (`rule_set_version`) | Rascunho → aprovado → publicado → aposentado | **Conteúdo imutável depois de publicado** |

### 3.2 Regra tributária

- **Conjunto:** cada `rule_set_version` vale para **um regime do emitente** (`issuer_regime`, obrigatório). Mudança de regime = conjunto novo. A seleção usa o regime vigente na emissão.
- **Critérios de cada regra:** modelo do documento (65 ou 55); natureza da operação; tipo do destinatário (nenhum, PF, PJ contribuinte, PJ não contribuinte); UF de destino; alvo (produto específico, NCM exato, prefixo de NCM ou padrão).
- **De-para do legado:** a regra antiga varia por finalidade (`FinalidadeConfig`), tipo de nota (`TipoNFE`), NCM, UF (`CodUF`), tipo de pessoa (`TipoPessoa`) e regime (`RegimeTrib`) **[FATO]**. Finalidade → natureza da operação; tipo de nota → modelo; tipo de pessoa → tipo de destinatário; regime → `issuer_regime` do conjunto (MIG-34).
- **Resultado:** CFOP; CSOSN (ou CST, se o regime mudar); ICMS e ICMS-ST retido quando exigidos; CST e alíquotas de PIS e COFINS; grupo IBS/CBS (CST, classificação, alíquotas); observações obrigatórias. **Alíquotas com 4 casas decimais de percentual** (`_pct4`, 1% = 10.000) [ADR-0004].

### 3.3 Determinação (função pura)

Entrada: contexto (modelo, natureza, regime na data, UF do emitente, destinatário, **instante da emissão**) + itens (produto, perfil fiscal, quantidade, valor, parcela do desconto).

1. Escolhe a versão de regras **publicada, do regime vigente e vigente no instante da emissão**.
2. Para cada item, a regra mais específica: produto > NCM exato > maior prefixo de NCM > padrão.
3. **Empate é impossível em produção:** a publicação falha se dois critérios de mesma especificidade se sobrepõem.
4. Valida: NCM vigente na tabela oficial; CEST compatível com o NCM quando exigido; regra encontrada; combinação coerente (o legado tem 5 regras com CFOP 5405 e CSOSN 102, que o validador recusa **[FATO]**); nenhuma referência sabidamente vencida (§3.6).
5. Calcula o imposto aproximado (IBPT) do item.
6. Devolve, por item, um `ItemTaxSnapshot` completo, ou um erro com código (`TAX_NCM_MISSING`, `TAX_NCM_INVALID`, `TAX_CEST_MISMATCH`, `TAX_RULE_MISSING`, `TAX_PROFILE_NOT_APPROVED`, `TAX_REFERENCE_EXPIRED`).

**Quando roda (TRI-002, TRI-007):**

- **No registro do item**, para validar e bloquear cedo (ITM-006) e mostrar o valor.
- **De novo na finalização**, com o instante da emissão, **depois do rateio do desconto e antes da assinatura**. O `ItemTaxSnapshot` congelado é o da finalização. Se diferir do registro (regra que virou à meia-noite, desconto aplicado), prevalece o da emissão, com registro no log.
- O **preço comercial** fica congelado no registro do item (preço da gôndola no momento da leitura, ITM-010).

### 3.4 Versionamento e valores históricos

Responde ao ponto crítico "versionamento das regras tributárias e preservação dos valores históricos". [ADR-0009]

- **Conteúdo publicado nunca muda, sem exceção.** Correção = nova versão.
- **Vigência:** o fim de uma versão é **derivado** do `valid_from` da próxima versão publicada do mesmo regime; não existe `valid_to` editável. A publicação e a aposentadoria ficam numa tabela à parte (`rule_set_publication`), separada do conteúdo.
- **Fim normativo conhecido:** quando a própria norma já fixa o fim de uma regra ou referência, ele entra no conteúdo imutável como `normative_valid_until` (opcional). É diferente do fim derivado (§3.6).
- **O item vendido guarda o resultado inteiro** (`ItemTaxSnapshot`): NCM, CEST, origem, CFOP, CSOSN, PIS/COFINS, IBS/CBS, alíquotas e valores do IBPT, **o id da versão de regras, as versões das tabelas NCM, CEST e IBPT usadas** e a versão do motor. Colunas para relatório; JSON completo para auditoria.
- O XML autorizado é a prova final e fica guardado.
- Relatórios fiscais de períodos passados leem o snapshot, nunca recalculam.
- Mudança de lei com data marcada = nova versão publicada antes, com vigência futura. O caixa recebe e troca sozinho na data. Meta de planejamento: publicar com pelo menos 7 dias de antecedência (não é condição; a norma pode dar prazo menor).
- **Testes de "foto"** do motor: casos fixos com o resultado esperado para cada versão publicada. Mudança no motor que altere o resultado de uma versão antiga quebra o teste.

### 3.5 Saneamento e aprovação pelo contador

- A migração cria a versão de regras **0**, "importada do legado", a partir de `CalcTributo` e `CalcTributoUF`, **em rascunho e não publicável em produção** **[FATO, REV54]**. Ela fica como registro do legado e nunca é publicada: o saneamento cria a partir dela uma **versão nova**, que o contador aprova e que é publicada (v0.2.6, PI-07).
- Os perfis migrados entram como `PendingReview`. A lista de correção traz, com o **denominador declarado**: os 219 sem NCM; os 12 com NCM fora do padrão; os 223 sem regra; os CEST incompatíveis (707 de 8.030 produtos com CEST **e** NCM válido no Anexo D; 8.213 produtos têm CEST, dos quais 183 sem NCM **[FATO, R3]**), **recalculados contra a tabela oficial**; os 851 em que `Perc_Icms` discorda da regra **[FATO, Anexo D]**.
- **Aprovação em lote:** o contador aprova as regras por NCM e as exceções; os perfis que caem numa regra aprovada são aprovados em lote, com registro de quem aprovou e com base em quê. Não há revisão manual de cada um dos 12 mil produtos.
- **Condição para a produção [REV54]:** conjunto de regras e perfis aprovados. Em produção, o caixa não emite com item sem perfil aprovado ou sem regra válida.
- Produto **novo** depois da virada: a política padrão é exigir aprovação antes de vender; a alternativa (aprovação pela dona da loja com base na regra por NCM) é configurável **[CONTADOR: C8]**.

### 3.6 Regra possivelmente antiga × regra sabidamente inválida (TRI-008)

| Caso | Comportamento |
|---|---|
| **(a)** O caixa não sabe se existe versão mais nova (está sem sincronizar) | Vende com a regra válida que tem; sinaliza a defasagem; alerta depois de N horas sem sincronizar. **Ausência de comunicação, sozinha, nunca bloqueia a venda** |
| **(b)** O caixa **sabe** que a regra, a referência (NCM, CEST, IBPT) ou o leiaute obrigatório estão fora de vigência (passou o `normative_valid_until`, ou a matriz normativa marca o leiaute como encerrado) e não há sucessor válido | Bloqueia o item ou a emissão; **a contingência não libera**; alertas com dias de antecedência |

O comportamento em cada caso, inclusive quando a NF-e é exigida no lugar da NFC-e, é validado com o contador **[CONTADOR: C11, C12]**. Os dois casos têm teste próprio.

## 4. Séries, numeração e autoridade [ADR-0007], [ADR-0019]

### 4.1 Séries

- **Séries novas e exclusivas do sistema novo, por modelo,** diferentes de todas as usadas pelo legado naquele modelo (§1). Se for preciso voltar ao legado, as numerações não colidem (`MIGRATION_SPEC.md` §9).
- **Uma série por encarnação de banco de caixa,** não por posição. Se o PC for trocado, ou o SQLite do caixa for restaurado, o caixa recebe identidade e série novas [ADR-0019].
- Faixa: **não fixada** até a validação do contador, que também confere as faixas reservadas pela legislação por modelo **[CONTADOR: C3]**. Como cada reprovisionamento consome uma série, o servidor mantém o registro de alocação e **alerta quando restarem menos de 10** séries na faixa.
- **O número é reservado só na finalização,** depois dos pagamentos registrados, na mesma transação que grava o XML assinado. Venda abandonada antes disso não consome número.
- O contador da série fica no SQLite do caixa e é espelhado no servidor pelas mensagens fiscais, para conferência, para detectar buracos e para detectar banco que voltou no tempo (`SYNC_PROTOCOL.md` §2.2).
- A série é identificada por **(emitente, modelo, número, ambiente)**, conferidos contra a chave de acesso de cada documento recebido.

### 4.2 Alocação e diário de provisionamento

1. Toda alocação de série e todo cadastro ou readoção de terminal é gravado, **antes de ser entregue ao caixa**, no **diário de provisionamento**: arquivo só de acréscimo, com `fsync`, no disco de backup, e **enviado aos destinos externos com confirmação** antes da entrega. Provisionamento é raro; esperar alguns segundos não pesa.
2. **Nunca existe "série livre", e a alocação respeita a faixa elegível** (correção v0.2.1, R4 CD10). Para cada emitente, modelo e ambiente, a **faixa elegível** `[de, até]` e a **lista de séries excluídas** (todas as usadas pelo legado naquele modelo, inclusive a de contingência cadastrada na `Firma`, e as reservadas pela legislação) vêm da validação do contador **[CONTADOR: C3]**; enquanto não vierem, **nenhuma série é alocada em produção**. A próxima série é a menor série da faixa, fora da lista de excluídas, **acima da maior série do sistema novo já vista** em qualquer fonte (banco, diário, marca externa, séries relatadas pelos caixas). As séries do legado não puxam a contagem para cima: ficam na lista de excluídas e são verificadas, não usadas como ponto de partida. Série já provisionada nunca é alocada de novo. **Esgotamento da faixa** gera alerta (a partir de 10 restantes) e exige procedimento administrativo com o contador; nunca volta a uma série antiga.
3. **Depois de restaurar o servidor**, a alocação de séries e o cadastro de terminais ficam **congelados** até: diário lido, caixas conhecidos relatando no aperto de mão as próprias séries e encarnações, e o administrador confirmando a lista de caixas esperados. Sem evidência completa, continua congelado. **A emissão nos caixas íntegros não para.**

### 4.3 Um dono por série

- Cada série tem **um único dono**: uma encarnação de caixa ou o servidor. O dono é registrado no servidor e no caixa; o reconciliador só age nas séries de que é dono.
- **Tomada pelo servidor** só por ação administrativa "aposentar terminal": revoga a credencial, marca a série `taken_over` e exige a confirmação na tela de que o PC está desligado ou retirado. Depois disso, o servidor **nunca emite número novo** na série, **não inutiliza número acima do maior conhecido** e age só nos documentos que conhece.
- Caixa antigo que volta: no aperto de mão recebe `series_retired` e bloqueia a emissão. Se emitir off-line antes disso, usa números da própria série (sem colisão); duplicidades na SEFAZ viram recusa e conciliação.
- **Cancelamento de NFC-e no v1: só no caixa dono da série.** A rota de cancelamento da API de gestão vale para a NF-e (dono: o servidor) e para séries tomadas.
- **Serialização local:** um único reconciliador por processo, com trava por documento compartilhada com o fluxo de finalização.

### 4.4 Invariantes

| Código | Invariante |
|---|---|
| FIS-INV-1 | Cada (emitente, modelo, série, número, ambiente) pertence a um único documento ativo, de uma única venda (ou nenhuma, na NF-e avulsa), para sempre. Documento importado em conflito fica em `document_conflict`; documento afastado por decisão auditada fica guardado como `displaced`, fora da contagem (`SYNC_PROTOCOL.md` §2.9) |
| FIS-INV-2 | **Uma venda nativa concluída tem exatamente um documento canônico.** Outros documentos autorizados da mesma venda ficam ligados a ela, visíveis nos relatórios fiscais e com pendência de conciliação até o cancelamento homologado ou uma decisão registrada |
| FIS-INV-3 | Cada versão do XML assinado é gravada antes da primeira transmissão daquela versão; nenhuma versão é apagada |
| FIS-INV-4 | O início de cada tentativa de ação externa é gravado antes do envio |
| FIS-INV-5 | **(a)** Uma decisão local que não afirma nada sobre a SEFAZ (marcar `Superseded`) pode ser tomada sem consulta. **(b)** A conclusão de um resultado externo (autorizado, não consta, evento homologado) só vem de resposta conclusiva ou de consulta correlacionada (§5.2) |
| FIS-INV-6 | Todo número reservado termina em: autorizado (talvez depois cancelado), denegado, inutilizado, ou **pendência explícita com procedimento validado** (§7.3) |
| FIS-INV-7 | Nenhum registro fiscal é apagado |
| FIS-INV-8 | Uma série nunca é reatribuída a outro terminal, encarnação ou dono |
| FIS-INV-9 | Um SQLite de caixa que voltou no tempo nunca volta a emitir [ADR-0019] |

## 5. Estados

Comercial, fiscal e impressão são máquinas **separadas**.

### 5.1 Documento fiscal

| Estado | Significado | Gravado junto |
|---|---|---|
| `Signed` | Número reservado, XML assinado, nunca transmitido | Reserva do número e a versão 1 do XML |
| `Transmitting` | Ação de autorização em andamento (§5.2) | Tentativa |
| `Authorized` | Protocolo recebido | XML autorizado (`procNFe`) |
| `Rejected` | SEFAZ recusou; número **não** consumido | Código e motivo |
| `Denied` | Uso denegado; número consumido | Código e motivo |
| `Uncertain` | Sem resposta conclusiva | Motivo técnico |
| `ContingencySigned` | Emitido em contingência off-line (`tpEmis = 9`), aguardando transmissão | — |
| `Superseded` | Era `Uncertain`; substituído por documento em contingência para a mesma venda; aguarda saber se chegou a ser autorizado | Ligação com o substituto |
| `PendingCancel` / `Canceled` | Cancelamento pedido / homologado | Ação e protocolo |
| `PendingCancelBySubstitution` / `CanceledBySubstitution` | Original autorizado sendo cancelado por substituição | Ação e protocolo |
| `PendingInutilization` / `Inutilized` | A inutilizar / inutilizado | Ação e protocolo |
| `Historical` | Documento do legado (SAT, NFC-e, NF-e, ECF), fora da máquina de estados | Origem e evidência (MIG-31, MIG-33) |

Cada documento nativo tem também `role` (`canonical`, `superseded`, `extra_authorized`) e `conflict_status` (`none`, `pending_substitution_cancel`, `cancel_rejected`, `deadline_expired`, `resolved`).

**XML versionado:** `document_xml.version`. Uma correção depois de rejeição cria uma versão nova; se mudar o mês de emissão ou o `tpEmis`, a chave muda junto, e cada versão guarda a sua chave. A recuperação percorre **todas** as versões transmitidas.

### 5.2 Ação fiscal externa (padrão único)

Autorização, cancelamento, cancelamento por substituição e inutilização seguem **a mesma máquina**, implementada uma vez [ADR-0008]:

```
Requested ──► Sending ──► Confirmed
                 │    ├──► Refused (resposta conclusiva negativa)
                 │    └──► Uncertain ──(consulta correlacionada)──► Confirmed | Refused | Requested (reenviar)
```

- `fiscal.action` guarda a intenção (tipo, alvo, modelo, ambiente, sequência do evento). `fiscal.action_attempt` é **só inserção**: uma linha no início e outra linha com o resultado.
- **Duplicidade não é confirmação.** Uma resposta de duplicidade gera consulta; a ação só vira `Confirmed` com retorno conclusivo correlacionado: chave, tipo de evento, sequência, protocolo e resultado.
- Tempo esgotado, conexão caída e resposta ilegível são sempre `Uncertain`.

### 5.3 Venda e impressão

- **Venda:** `open` → (`payment_started`) → `completed` | `paid_fiscal_pending` | `abandoned`; depois de concluída: `cancel_requested` → `canceled`. A venda só chega a `canceled` com o cancelamento fiscal homologado; se recusado, volta a `completed` com alerta.
- **Impressão:** `print_job` (`pending`, `printed`, `failed`, `uncertain`), gravado **na mesma transação** que conclui a venda e executado depois do commit. Falha de impressão nunca desfaz a venda. **Gaveta e impressão com resultado incerto:** a gaveta nunca é reaberta automaticamente e a impressão nunca é dada como feita; a reimpressão é manual e marcada como segunda via.

## 6. Emissão normal

1. **Transação A:** reserva o número, redetermina a tributação (§3.3), monta o `FiscalDocumentPayload`, chama `PrepareAsync` (monta e assina), grava o XML (versão 1), a chave, o QR Code e o estado `Signed`.
2. **Transação B:** grava a ação de autorização em `Sending` e o início da tentativa.
3. `TransmitAsync` com tempo-limite operacional (padrão proposto: 5 s para conectar e 15 s no total; medir na homologação).
4. **Transação C,** conforme o resultado:
   - `Authorized` → grava protocolo e XML autorizado, conclui a venda, define o documento canônico, enfileira `sale.completed` e o `print_job`.
   - `Rejected` → grava; a tela mostra o motivo. Correção permitida só pelo §6.1. Se ninguém corrige, a venda fica `paid_fiscal_pending` (VEN-015) e o número vai para `PendingInutilization`.
   - `Denied` → grava; venda `paid_fiscal_pending`; alerta.
   - `Uncertain` → §7.

**Atalho de contingência:** uma tarefa consulta o status do serviço da SEFAZ a cada 2 minutos. Com o serviço indisponível, o caixa emite direto em contingência (§8), sem esperar o tempo-limite em cada venda.

### 6.1 Correção de destinatário depois de rejeição

A troca livre do CPF/CNPJ depois de aberta a venda continua proibida (VEN-003). **Depois de uma rejeição causada por dado do destinatário**, a correção é permitida com a permissão `sale.recipient.fix` (supervisor), com auditoria, criando uma nova versão do XML com o mesmo número.

## 7. Resposta perdida, sem emissão duplicada

Responde ao ponto crítico "tratamento de respostas perdidas da SEFAZ, sem emissão duplicada". [ADR-0008]

**Princípio:** o sistema nunca supõe que a SEFAZ não recebeu. Ele pergunta, e só cria outro número quando não consegue perguntar.

### 7.1 Resolução

| Situação depois do `Uncertain` | Ação |
|---|---|
| Consulta responde **autorizado** | `Authorized`; segue normalmente |
| Consulta responde **não consta** e a SEFAZ está no ar | Reenvia **o mesmo XML** (mesma chave). Duplicidade → consulta correlacionada (§5.2) |
| Consulta impossível (sem internet ou SEFAZ fora), cliente esperando | **Numa única transação do SQLite:** marca o original `Superseded`, reserva **novo número** na mesma série, assina em **contingência off-line** e define o novo documento como canônico. Conclui a venda com ele |
| Depois, o reconciliador consulta o `Superseded` e ele está **autorizado** | Marca `extra_authorized`, `conflict_status = pending_substitution_cancel`; transmite o de contingência e pede o **cancelamento por substituição** do original, referenciando a chave do de contingência |
| O reconciliador consulta o `Superseded` e ele **não consta** | §7.3 |
| Cancelamento por substituição recusado ou fora do prazo | `conflict_status = cancel_rejected` ou `deadline_expired`; alerta crítico "duas NFC-e autorizadas para a mesma venda", com os dados para o contador. **Nenhuma ação automática; nada escondido dos relatórios fiscais** |

Relatórios fiscais listam por documento, com as pendências à vista. O relatório comercial conta por venda (uma vez).

### 7.2 Evento de substituição

O evento de cancelamento por substituição da NFC-e, sua ordem em relação à transmissão do documento de contingência e o prazo em SP vêm da matriz normativa **[HOMOLOGAÇÃO: HML-5; CONTADOR: C2]**. Se a Unimake.DFe não oferecer o evento, isso decide a biblioteca (§12).

### 7.3 Número `Superseded` que "não consta"

- **Inutilização como cerca [HOMOLOGAÇÃO: HML-3]:** se a norma aplicável e a homologação comprovarem que a SEFAZ recusa inutilizar um número já autorizado **e** recusa autorizar um número inutilizado, a inutilização é ela mesma a prova atômica, e o reconciliador inutiliza o número.
- **Se a cerca não se comprovar:** o número fica em **pendência explícita** (`conflict_status` próprio), visível na gestão e no relatório fiscal, e é resolvido por procedimento validado com o contador **[CONTADOR: C14]**. Consultas negativas, mesmo espaçadas, **não** são tratadas como prova de que o número nunca será autorizado.

## 8. Contingência off-line

- Entra quando: status do serviço indisponível; falha de conexão ou tempo esgotado sem possibilidade de consulta; ou decisão do operador com permissão (`fiscal.contingency.force`), registrada na auditoria.
- Documento com `tpEmis = 9`, data, hora e justificativa, assinado no caixa e impresso com o aviso de contingência. Via adicional, se a norma exigir **[CONTADOR: C10]**.
- O reconciliador transmite em segundo plano, em ordem de emissão, assim que a SEFAZ responde.
- **Prazo de transmissão** vem da matriz normativa **[CONTADOR: C2]**. Alertas em 50% e 80% do prazo; documento pendente no fim do expediente gera alerta.
- **Rejeição de documento em contingência** (cliente já saiu com o cupom): alerta de prioridade alta; correção na gestão, mantendo a chave sempre que possível, dentro do prazo.
- **Limite:** a contingência não corrige problema tributário (§3.6, caso b) nem é trava contra banco que voltou no tempo; essa proteção é a do [ADR-0019].
- A loja nunca usou contingência **[FATO]**: indicador permanente "Em contingência" no caixa e treinamento.

## 9. Cancelamento e inutilização

- **Cancelamento de NFC-e autorizada:** no caixa dono da série (§4.3), com permissão `sale.cancel` (supervisor, se o operador não tiver), justificativa no tamanho exigido e dentro do prazo da matriz normativa **[CONTADOR: C2]**. A venda vai a `cancel_requested`; com o evento homologado, a `canceled` (`sale.canceled`). Nada é apagado.
- **Estorno do pagamento** (devolver o dinheiro) é registro separado (`payment_refund`, PAG-009): registra que o dinheiro foi devolvido, não executa a devolução. Com documento autorizado ou em contingência, o estorno acompanha o cancelamento fiscal validado.
- **Devolução depois da venda** (fora do prazo de cancelamento) não é cancelamento: procedimento temporário definido com o contador no v1 **[CONTADOR: C13; LOJA: L14]**.
- **Inutilização:** pelo reconciliador, em faixas contíguas por série, com justificativa padrão, dentro do prazo da matriz normativa **[CONTADOR: C2]**, e só para números cuja situação é conhecida (§7.3). A gestão mostra os números pendentes.

## 10. Queda de energia durante a finalização

Responde ao ponto crítico "recuperação após falha de energia durante a finalização da venda". Cada estado gravado tem uma ação definida na inicialização do caixa, antes de liberar a tela de venda. **Nenhum estado desconhecido é tratado como sucesso.**

| Último estado gravado | O que o caixa faz ao voltar |
|---|---|
| Venda aberta, sem `payment_started` | "Venda em andamento recuperada" com os itens; o operador continua ou abandona (motivo e auditoria) |
| Venda com `payment_started` (com ou sem linhas de pagamento) | **Conferência obrigatória** antes de qualquer nova cobrança: mostra os pagamentos gravados e exige "conferi o último comprovante da maquininha / o extrato do PIX / a gaveta". Não pode ser abandonada com pagamento sem estorno registrado (VEN-015, VEN-016) |
| `Signed` (nunca transmitido) | Transmite o mesmo XML; segue o §6 |
| Ação em `Sending` sem resultado | Trata como `Uncertain`; segue o §7 ou o §5.2 |
| `Uncertain` | Segue o §7 |
| `Superseded` com substituto já canônico | A venda está concluída pelo substituto; o reconciliador cuida do original |
| `PendingCancel*` / `PendingInutilization` com ação em `Sending` | `Uncertain` daquela ação; consulta correlacionada (§5.2) |
| `Authorized` ou `ContingencySigned` | A venda já está concluída (mesma transação). Segue para o `print_job` |
| `print_job` `pending` | Imprime |
| `print_job` `uncertain` | Pergunta ao operador se o cupom saiu; oferece segunda via; **não** abre a gaveta de novo automaticamente |
| `paid_fiscal_pending` | Mostra a pendência fiscal; segue o §6 (correção) ou o estorno |

- **Durabilidade:** SQLite em WAL com `synchronous=FULL`.
- **Integridade:** na inicialização, `PRAGMA quick_check`; falha bloqueia a venda e orienta o procedimento do [ADR-0019] (reprovisionar; nunca continuar com cópia restaurada).
- **Aceitação:** testes automáticos com o processo interrompido em cada ponto, inclusive antes e depois de cada envio de evento (`TESTING.md` §6); teste físico de corte de energia **só em equipamento de teste**, nunca em PC que roda o legado.

## 11. NF-e modelo 55

- Emitida **pelo servidor**, a partir da gestão, com série própria do servidor [ADR-0008]. Mesma máquina de estados, mesmo padrão de ação externa, mesma porta.
- **Cópia externa confirmada antes de transmitir, por versão do XML** (correção v0.2.1, R4 CD03): o servidor grava o XML assinado, a chave, o número e o estado na pasta do disco de backup (com `fsync`) e **só transmite uma versão depois de pelo menos um destino externo confirmar a cópia daquela versão**. A confirmação vale para o par (`document_xml.version`, SHA-256 do XML assinado que será efetivamente enviado). Uma correção depois de rejeição cria versão nova, às vezes com chave nova (§5.2); a confirmação da versão anterior **não** libera a nova, que espera a própria cópia. As versões anteriores, os eventos e os retornos continuam nas cópias. Depois da autorização, envia também o `nfeProc`. Estado: `offsite_copy_status` (`pending`, `confirmed`, `failed`) com `offsite_copy_xml_version` e `offsite_copy_sha256` no documento, novas tentativas e alerta. A cópia segue a política dos backups (`BACKUP_RECOVERY.md` §2).
- **Recuperação depois de perder o servidor:** número, chave e XML assinado vêm da cópia confirmada; a consulta de protocolo devolve o `protNFe`; o `nfeProc` é recomposto com o XML assinado guardado **[HOMOLOGAÇÃO: HML-1]**. **Se HML-1 não se comprovar,** o protocolo e o XML autorizado dependem da cópia enviada depois da autorização. Eventos posteriores e a venda da gestão seguem o RPO do backup (`BACKUP_RECOVERY.md` §1). O XML que o destinatário recebeu é recurso complementar, não garantia.
- Depois de restaurar o servidor, a série do servidor fica `needs_reconciliation` e nada é emitido nela até conciliar; se a situação for incerta, a série é nova.
- Sem contingência off-line no v1: com a SEFAZ fora, a NF-e espera **[LOJA: L3; CONTADOR: C11 — se alguma venda exige NF-e na hora]**.
- **Canonicidade:** NF-e nativa ligada a venda sem NFC-e é o documento canônico dela; NF-e avulsa ou de devolução não tem venda e não tem canonicidade; NF-e emitida em substituição a uma NFC-e é relação `replaces`, sem duplicar a venda **[CONTADOR: C11]**.
- **NF-e do legado:** as 2 notas de 2026 entram como `Historical` com o XML autorizado (MIG-33).

## 12. Teste de homologação que decide a biblioteca

Executado no começo da etapa 3, no ambiente de homologação da SEFAZ-SP, com o certificado da loja e os aparelhos de um caixa de teste **[REV54]**. Cada item vira um teste de `Mercado.Fiscal.Homologation.Tests`, rodado contra cada adaptador candidato na ordem Unimake → DFe.NET → ACBrLib. A suíte de homologação cobre o que a SEFAZ permite; a injeção de falhas fica no simulador (`TESTING.md` §8).

1. Emitir NFC-e com CPF, sem CPF e com CNPJ; emitir NF-e.
2. Emitir em contingência off-line e transmitir depois.
3. Resposta perdida: cortar a rede do nosso lado depois do envio; consultar; reenviar o mesmo XML; tratar a duplicidade com consulta correlacionada (HML-6).
4. Cancelar; **cancelar por substituição** (HML-5); inutilizar faixa.
5. **Cerca de inutilização:** tentar inutilizar número autorizado; tentar autorizar número inutilizado (HML-3).
6. Rejeição por dado do destinatário, correção e reenvio com o mesmo número.
7. **Recompor `nfeProc`** a partir do XML assinado guardado e da consulta de protocolo (HML-1).
8. Preencher IBS e CBS conforme o leiaute fixado na matriz.
9. Etiqueta de balança com preço embutido: conferir a tolerância de `vProd` (HML-4).
10. **cNF derivado**, se a matriz normativa não o proibir (HML-2).
11. Imprimir DANFCe na Bematech MP-4200 TH com QR Code; abrir a gaveta; ler a balança Toledo.
12. Medir tempos (assinatura, transmissão, consulta) no PC de caixa de teste.

## 13. Matriz normativa [ADR-0021]

Arquivo de dados versionado em `contracts/fiscal/normative/sp.v1.json`, validado por esquema e por testes. Por UF, modelo, ambiente e vigência, traz, **com a referência legal e o link de cada valor**:

| Entrada | Quem confirma |
|---|---|
| Prazo de transmissão da contingência off-line | Contador + legislação vigente (C2) |
| Prazos de cancelamento e de cancelamento por substituição | Contador + homologação (C2, HML-5) |
| Prazo de inutilização | Contador (C2) |
| Códigos `tPag` (inclusive fiado e vale) | Contador (C4) |
| Identificação do consumidor e limite de valor da NFC-e | Contador (C7) |
| Hipóteses em que a NF-e substitui a NFC-e | Contador (C11) |
| Versão de leiaute, XSD e notas técnicas, com início e fim | Contador + homologação (C12) |
| Escala de cada campo numérico do XML | XSD fixado (C12) |
| Tolerância de `vProd` | MOC + homologação (HML-4) |
| Via adicional na contingência | Contador (C10) |
| ICMS-ST retido com CSOSN 500 | Contador (C5) |
| Faixas de série reservadas por modelo | Contador (C3) |

A homologação não substitui a avaliação do contador e da legislação. Normas citadas pelo revisor para o levantamento (Portaria SRE 40/2024, RC 34105/2026, Portaria SRE 53/2026, NTs de 14/12/2026) estão em `OPEN_QUESTIONS.md` C12; **não foram verificadas por esta especificação**.

## 14. Certificado, CSC e XML

- **Certificado A1:** no repositório de certificados do sistema operacional (Windows) ou em arquivo protegido com senha no armazenamento protegido (Linux). Nunca no repositório Git, em log ou em serviço externo. **Validade do atual não conferida [F1]**. Alerta 30 dias antes do vencimento **[REV54]**.
- **CSC:** no armazenamento protegido, por ambiente.
- **XML:** no SQLite do caixa (comprimido), enviado ao servidor pela sincronização, guardado no PostgreSQL e exportado em `xml/AAAA/MM/<chave>.xml` em cada backup, da mesma foto do dump (`BACKUP_RECOVERY.md` §2). Prazo legal de 5 anos; o sistema não apaga.
- **XML do legado:** SAT, lotes de NFC-e e as 2 NF-e (`MIGRATION_SPEC.md` §8). Os do SAT de 2021 a 2023 ainda precisam ser localizados nos caixas **[F2]**.

## 15. Cupom (DANFCe) e imposto aproximado

- O desenho do DANFCe é código nosso, em `Mercado.Printing`, gerando um documento neutro que o adaptador ESC/POS imprime **[REV54]**.
- Inclui o valor aproximado dos tributos (Lei 12.741/2012), separado em federal, estadual e municipal, a partir da tabela IBPT vigente.
- Testes de foto do cupom para detectar mudança involuntária de leiaute.

## 16. Código numérico da chave (cNF) [ADR-0020, proposta condicionada]

- **Padrão:** geração convencional (aleatória), atendidas as regras do leiaute.
- **Opção condicionada:** `cNF = HMAC(segredo da instalação, emitente‖modelo‖série‖número‖tpEmis) mod 10⁸`, evitando cNF igual ao número e sequências triviais. Adotada **somente** se o MOC, as notas técnicas vigentes e a homologação confirmarem a conformidade **[HOMOLOGAÇÃO: HML-2]**.
- Se adotada: o segredo e a versão da derivação existem desde antes da primeira emissão, ficam no kit de recuperação e são registrados por série; rotação só em série nova; a busca de chaves usa os demais campos da chave e um intervalo conhecido de números e meses, com limite de consultas.
- **O que não promete:** recuperar XML, itens ou pagamentos; descobrir uma cauda de numeração sem intervalo conhecido; recuperar nota off-line nunca transmitida. É recurso complementar; nenhuma garantia do v1 depende dele.
