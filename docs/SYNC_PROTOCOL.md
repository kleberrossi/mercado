# Protocolo de sincronização entre caixas e servidor

Versão 0.2.7 · 17/12/2026 · Corrigida na revisão de coerência R4 e nos ajustes finais do CD04; na v0.2.7, aprovação do teto (REG-05); na v0.2.6, teto da mensagem isolada no §2.1 (PI-05) (`CHANGELOG.md`) · Consolidada após a revisão independente (rodadas R1 a R3). Decisões em [ADR-0006], [ADR-0019] e [ADR-0022].

O protocolo tem dois sentidos independentes. **Para cima** (caixa → servidor) vão os fatos que só o caixa cria: vendas, documentos fiscais, movimentos de caixa e auditoria. **Para baixo** (servidor → caixa) vão os dados que só o servidor altera: cadastros, preços, regras fiscais, usuários e configurações **[REV54]**.

> **Status:** desenho com consenso da revisão. Nenhuma garantia abaixo está comprovada até os testes de `TESTING.md` §7 e §11 passarem.

## 1. Garantias

| # | Garantia |
|---|---|
| SYN-G1 | Um fato criado no caixa chega ao servidor **exatamente uma vez em efeito**, mesmo com reenvios, quedas e reinícios |
| SYN-G2 | O servidor aplica os fatos de cada caixa **na ordem em que foram criados** |
| SYN-G3 | O caixa **nunca apaga** um fato antes de o servidor confirmar que ele está gravado; no v1, o caixa não apaga nada |
| SYN-G4 | Se o servidor voltar de um backup, os caixas **reenviam o que o servidor perdeu**, sem ação manual, e os fatos entram mesmo que o servidor tenha perdido cadastros citados por eles |
| SYN-G5 | Uma mensagem com a mesma identificação e conteúdo diferente **nunca sobrescreve** a anterior **e nunca é confirmada ao caixa**: os dois conteúdos ficam guardados e o caso exige resolução administrativa |
| SYN-G6 | A sincronização nunca bloqueia a venda por si só: roda em segundo plano, com transações curtas. (Bloqueios deliberados, como o de §2.6, são decisões de segurança, não efeito da sincronização) |
| SYN-G7 | O caixa só ativa estados do cadastro que **existiram confirmados no servidor**: nunca metade de uma transação |
| SYN-G8 | Nenhuma alteração para baixo se perde por ordem de commit diferente da ordem de numeração |

## 2. Para cima: fila de saída do caixa

### 2.1 Gravação

Toda ação que cria um fato grava, **na mesma transação do SQLite**, o fato e uma linha na fila de saída (`outbox`):

| Campo | Conteúdo |
|---|---|
| `seq` | Inteiro contíguo do caixa, começando em 1. Nunca reaproveitado, nunca pula |
| `message_id` | UUIDv7 |
| `type` | `sale.completed`, `sale.paid_fiscal_pending`, `sale.cancel_requested`, `sale.canceled`, `sale.abandoned`, `sale.payment_refunded`, `fiscal.document_changed`, `fiscal.action_recorded`, `fiscal.number_inutilized`, `till.cash_movement_recorded`, `till.session_opened`, `till.session_closed`, `audit.recorded` |
| `type_version` | Versão do formato desta mensagem (ex.: 1) |
| `occurred_at` | Instante do fato em UTC + deslocamento local |
| `envelope_bytes` | **Os bytes exatos do envelope** (campos acima + `payload` JSON completo e autossuficiente: a venda inteira, com itens, pagamentos e tributação congelada). Gravados uma vez; nunca reserializados |
| `envelope_sha256` | Resumo de `envelope_bytes` |
| `acked_at` | Quando o servidor confirmou **esta** mensagem (§2.4) |

- A sequência é atribuída dentro da transação a partir de `outbox_state.next_seq`, não por `AUTOINCREMENT`, para garantir contiguidade mesmo com transação desfeita. O SQLite tem um único escritor, então a ordem de `seq` é a ordem de commit.
- **XML fiscal vai junto** em `fiscal.document_changed` (comprimido, em base64), para o servidor ter o arquivo sem depender do caixa.
- **A venda inteira sobe uma vez**, na primeira mensagem de venda que o caixa grava para ela: `sale.completed`, `sale.paid_fiscal_pending` ou `sale.abandoned`, conforme o estado em que ela sai da finalização. Cada uma leva a venda inteira (itens, pagamentos, tributação congelada, documento fiscal no estado do momento) e o `sale_content_sha256`, resumo do conteúdo congelado (itens, pagamentos, totais).
- **Transição posterior da mesma venda** (correção v0.2.1, R4 CD06): `paid_fiscal_pending` → `completed` (corrigida e autorizada) ou → `abandoned` (todos os pagamentos estornados) gera nova mensagem `sale.completed` ou `sale.abandoned` **com o mesmo id de venda** e o mesmo `sale_content_sha256`. O servidor, ao encontrar a venda já gravada, confere o resumo: igual → só muda o estado (que é estado, não conteúdo do fato, `AGENTS.md` §3 item 4), se a transição for válida pela máquina de estados da venda; transição inválida ou resumo diferente → pendência de conflito, nada sobrescrito. As mesmas regras valem na importação administrativa (§2.9). A venda nunca é gravada duas vezes. Isso também elimina o defeito do legado em que o caixa 2 mandou a mesma venda duas vezes **[FATO]**.
- Mudanças fiscais posteriores (autorização da contingência, cancelamento, ação fiscal) e estornos vão em mensagens próprias, que citam o id da venda.
- **Limite declarado:** a venda ainda **aberta** (inclusive com pagamentos já digitados) só existe no caixa até sair da finalização. Se o PC for perdido nesse intervalo, perde-se essa venda em andamento, a não ser que o disco possa ser lido (`BACKUP_RECOVERY.md` §8). É no máximo uma venda por caixa.
- **Limites:** mensagens de até **256 KB** vão em lote, num pedido de no máximo **2 MB** (estimativa: venda de 200 itens com XML comprimido < 60 KB; medido na prova E0-P5). **Mensagem maior vai sozinha** num pedido próprio, até o **teto da mensagem isolada: 8 MB**, confirmado pela E0-P5 como pelo menos 10 vezes o maior caso medido. Só acima do teto a mensagem é incompatível (§2.5); como uma mensagem incompatível para a fila daquele caixa (§2.4, buraco), o teto fica muito acima de qualquer venda possível (v0.2.6, PI-05; aprovado pelo usuário, `REQUIREMENTS.md`, REG-05).

### 2.2 Aperto de mão e sessão

1. O caixa chama `POST /api/v1/sync/handshake` com: identidade do terminal e da **encarnação** do banco [ADR-0019], versão do app, versões de protocolo e de mensagem que entende, época que conhece, maior `seq` confirmado, maior número fiscal usado por série, cursor de cadastro, hora local.
2. O servidor responde: época atual, `watermark` daquele caixa, versões aceitas (a do caixa é a mais nova que ambos entendem, §2.7), situação do terminal (`active`, `revoked`, `series_retired`, `incarnation_conflict`, `unknown`), **`session_id`** novo e a hora do servidor.
3. Todo pedido seguinte leva o `session_id`; toda resposta o devolve. **O caixa descarta, sem efeito, qualquer resposta cuja sessão ou época não seja a atual dele**, mesmo que corresponda a um pedido seu (resposta atrasada de uma sessão anterior).

### 2.3 Envio

- Uma tarefa em segundo plano envia, em ordem de `seq`, lotes de até 50 mensagens ou 1 MB, logo depois de cada venda e a cada 10 segundos enquanto houver pendência.
- `POST /api/v1/sync/push` com `{ protocol, sessionId, terminalId, incarnationId, serverEpochSeen, messages[] }`, autenticado pela credencial do terminal sobre TLS com certificado fixado (`SECURITY.md` §6).
- Sem resposta: tenta de novo com espera crescente (1 s, 2 s, 4 s… até 60 s). Repetir é sempre seguro.

### 2.4 Aplicação no servidor

O push inteiro roda com a linha do caixa travada: `SELECT … FROM sync.terminal_watermark WHERE terminal_id = $1 FOR UPDATE` no início. Dois pushes do mesmo caixa nunca se intercalam.

Para cada mensagem, em ordem:

1. **`seq ≤ watermark`** (já aplicada): compara `envelope_sha256` com o guardado em `sync.inbox`.
   - Igual → `duplicate` (confirmação de novo).
   - Diferente → **`conflict`**: o envelope novo é guardado em `sync.quarantine` (em transação própria), **não** é confirmado, a encarnação é marcada `suspect` e o caixa recebe `incarnation_conflict` (§2.6). Alerta crítico.
2. **`seq = watermark + 1`:** abre **uma transação**, grava `sync.inbox` (chave única `terminal_id + seq` e `message_id`), chama o tratador do tipo (ex.: `Sales` grava a venda e dispara `SaleCompleted`), avança o `watermark` e faz o commit → `applied`.
3. **`seq > watermark + 1`:** buraco → `gap`, com o `watermark`; o caixa reenvia a partir de `watermark + 1`.
4. **Falha da aplicação:** a transação é desfeita e a falha é classificada (§2.5).

**Os fatos não dependem de cadastro vivo [ADR-0022].** As tabelas de fato guardam os ids de produto, usuário, versão de regra, série e terminal **sem FK** para cadastros replicáveis; o conteúdo necessário já está no payload. Referência que o servidor não conhece gera `reference_status = unresolved` e uma pendência de conciliação — nunca quarentena. Uma série desconhecida é criada como `recovered` a partir do fato (a unicidade de série e número continua valendo).

**O servidor não recalcula a venda.** Ele confere a consistência (soma de itens, soma de pagamentos, documento fiscal coerente, chave de acesso coerente com emitente, modelo, série e ambiente) e registra divergência como pendência, mas grava o fato como aconteceu no caixa **[P6]**.

**Autenticação do envelope:** cada push é autenticado pela credencial do terminal sobre TLS com certificado fixado; o servidor grava o `envelope_sha256` associado ao `terminal_id` e à `incarnation_id` **autenticados naquele pedido**, nunca aos declarados no corpo. Não há assinatura por envelope: decisão registrada no [ADR-0006], porque a credencial do terminal já identifica a origem e uma chave de assinatura no caixa estaria no mesmo armazenamento que a credencial.

**A confirmação é por mensagem.** A resposta é `{ sessionId, serverEpoch, watermark, results: [{ seq, status: applied|duplicate|gap|conflict|deferred|incompatible, code? }] }`. O caixa marca `acked_at` **somente** nas mensagens com `applied` ou `duplicate`. O `watermark` é informativo e nunca confirma mensagem alguma sozinho. Dentro de uma época, o `watermark` só cresce; se diminuir, o caixa trata como restauração (§4) e alerta.

### 2.5 Classes de falha

| Classe | Exemplo | Tratamento |
|---|---|---|
| Transitória | Banco ocupado, tempo esgotado, falha de rede | `deferred`; nova tentativa automática; sem quarentena |
| Incompatível | Versão de mensagem desconhecida; acima do teto da mensagem isolada (§2.1) | `incompatible`; a mensagem não entra no servidor e fica no caixa; alerta; resolve com atualização de software |
| Conflito de identidade | Mesmo `seq` ou `message_id` com conteúdo diferente | `conflict`; os dois envelopes guardados; nada confirmado; encarnação suspeita (§2.6) |
| Corrompida | Bytes não conferem com o hash ou não desserializam | Pede reenvio até 3 vezes (`deferred`); persistindo, vai para a quarentena e para a exportação (§2.8) |
| Inaplicável | Defeito do tratador no servidor (exceção inesperada) | Quarentena; **a fila daquele caixa para** (aplicar fora de ordem violaria SYN-G2); alerta imediato; resolve com correção de software e reprocessamento |

- A quarentena é gravada **em transação própria**, depois do rollback da aplicação, e guarda o envelope original.
- "Referência ausente" deixa de ser classe de falha (ver §2.4).
- **Não existe "pular mensagem".**

### 2.6 Situação do terminal e bloqueios deliberados

| Situação devolvida | O caixa faz |
|---|---|
| `active` | Opera normalmente |
| `revoked` | **Bloqueia venda nova e emissão**; preserva os dados para exportação; mostra "chamar o administrador" |
| `series_retired` | Bloqueia a emissão naquela série (a série foi tomada pelo servidor, `FISCAL_SPEC.md` §4.3) |
| `incarnation_conflict` | **Bloqueia venda nova e emissão** (é quase certamente um banco que voltou no tempo ou foi clonado, [ADR-0019]); preserva tudo; mostra "chamar o administrador" |
| `unknown` | O servidor não conhece o terminal (ex.: cadastrado depois do backup restaurado). O caixa continua vendendo e acumulando até a readoção (§4.4) |

Off-line, o caixa não recebe nenhuma dessas situações e continua operando. Isso é um limite aceito: o controle de um caixa que não se conecta é físico (retirar o PC) **[revisão R3, consenso]**.

### 2.7 Versões de mensagem

- O caixa **emite** a versão de cada tipo que o aperto de mão combinou (a mais nova que o servidor declarou aceitar). Se o servidor voltar de versão, o caixa volta a emitir a versão anterior nas mensagens novas; as já gravadas em versão mais nova esperam a atualização do servidor, sem perda.
- O servidor **lê** toda versão já publicada por meio de *upcasters* (funções puras `@1 → @2 → …`), testados com as amostras de cada versão. Isso permite o reenvio depois de uma restauração, mesmo de mensagens antigas. Detalhes em `CONTRACTS.md` §6.

### 2.8 Exportação de emergência

Quando a fila de um caixa não pode chegar ao servidor (servidor fora por muito tempo, quarentena que exige reparo, caixa que vai ser aposentado), o administrador gera com `Mercado.Tools.Admin export-pending` um **pacote cifrado** com os envelopes pendentes e o XML. Exportar não é aplicar: nada é marcado como confirmado no caixa até o servidor responder `applied` ou `duplicate`.

O pacote entra por um de dois caminhos, que **não se confundem** (correção v0.2.1, R4 CD04):

- **Recuperação contígua:** a identidade do terminal está íntegra e os envelopes continuam o `watermark` dele (servidor fora por muito tempo, caixa aposentado sem conflito). Entra **pelo caminho normal** do §2.4, com as mesmas regras (`gap`, `duplicate`, `conflict`).
- **Fatos tardios com identidade em conflito:** a encarnação está `suspect`, revogada ou aposentada, ou o `seq` já está ocupado por outro envelope. Entra pela importação administrativa do §2.9.

### 2.9 Importação administrativa de fatos tardios

Usada quando o caminho normal recusaria por construção: `seq` já ocupado com outro conteúdo, encarnação suspeita, terminal revogado ou aposentado (ex.: banco restaurado que vendeu antes de ser detectado, [ADR-0019]).

- **Entrada própria e auditada:** `Mercado.Tools.Admin import-late-facts`, com a permissão `sync.admin`, motivo obrigatório e registro em `audit`. Não é uma rota do caixa e não usa a credencial do terminal.
- **Envelope original preservado:** os bytes vão para `sync.recovery_import` com a identidade declarada (terminal, encarnação, `seq`), o resumo, o pacote de origem e quem importou. **Não ocupam** `sync.inbox`, **não substituem** o envelope já aplicado naquele `seq`, **não avançam** o `watermark` e **nunca** são respondidos como `duplicate` ao caixa.
- **Mesmos tratadores de domínio,** com a identidade de recuperação: cada fato é aplicado pelo tratador do tipo, marcado `recovery_import_id`, **na ordem de `seq` do pacote**, e só depois da decisão do administrador para cada envelope (importar, ignorar como já presente, manter em conflito).
- **Duplicidade comercial, sem descartar transições legítimas** (v0.2.2): a deduplicação olha **conteúdo** e **transição** separadamente.
  - Venda com id novo → importada.
  - Mesmo id e mesmo `sale_content_sha256`: o conteúdo já está presente, e a mensagem é avaliada como **transição de estado** pela máquina de estados da venda (`FISCAL_SPEC.md` §5.3). Transição válida a partir do estado atual e ainda não aplicada (ex.: `paid_fiscal_pending` → `completed`) → aplicada; estado já alcançado pela mesma transição → já presente; transição inválida ou que faria o estado voltar → conflito visível.
  - Mesmo id com conteúdo diferente → conflito visível, nada sobrescrito.
  - Mensagens que não carregam a venda inteira (pedido de cancelamento, cancelamento, estorno, mensagens fiscais) são deduplicadas pelo **id do próprio fato** (estorno, ação, evento), nunca pelo id da venda: duas ações diferentes da mesma venda nunca se anulam.
- **Duplicidade fiscal, sem violar a unicidade** (v0.2.2): série e número, e a chave, continuam únicos entre os documentos ativos de `fiscal.document`.
  - Mesma chave já gravada → compara o XML; versões novas do XML entram em `document_xml` do mesmo documento; igual → já presente.
  - Mesma série e número com **chave diferente** → o documento importado **não** entra em `fiscal.document`. Fica em `fiscal.document_conflict` (com o XML, a chave, o estado declarado e o envelope em `sync.recovery_import`), e o documento já gravado recebe `conflict_status = 'number_conflict'`. Nada é escolhido automaticamente.
  - A SEFAZ não autoriza dois documentos com a mesma série e número, então no máximo um deles é autorizado. A consulta correlacionada das duas chaves (`FISCAL_SPEC.md` §5.2) mostra qual. Se o autorizado for o importado, o administrador resolve por caso de uso auditado: o documento já gravado passa a `role = 'displaced'` (continua guardado, com todo o histórico, fora do índice único) e o importado é promovido a `fiscal.document`. Nenhum dos dois é apagado.
- **Não reativa nada:** credencial, terminal, usuário e permissão continuam como estão; a encarnação continua `suspect` ou aposentada.
- Testes: S3 e S20 (`TESTING.md` §7).

## 3. Para baixo: registro de alterações do servidor

### 3.1 Registro e ordem de commit

Toda escrita em tabela replicável gera uma linha em `sync.change_log`, **por gatilho do banco** (assim até uma correção manual por SQL replica):

| Campo | Conteúdo |
|---|---|
| `change_seq` | Número da **transação** de publicação (um por transação), do contador `sync.change_counter` |
| `ordinal` | Posição da linha dentro da transação (1, 2, 3…) |
| `tx_end` | `true` na última linha da transação |
| `table_name`, `row_id` | Tabela e linha replicadas |
| `operation` | `upsert` ou `deactivate` (nada é apagado; desativado fica inativo na réplica) |
| `row_version` | Versão da linha |
| `row_data` | **Conteúdo da linha naquele momento** (`to_jsonb(NEW)`) |
| `terminal_id` | Preenchido quando a linha é só para um caixa (configuração daquele caixa) |
| `changed_at` | Instante |

**Como o contador garante a ordem (SYN-G8):**

1. A unidade de trabalho que vai escrever dado replicável começa com `SELECT value FROM sync.change_counter FOR UPDATE`. A trava fica com a transação até o commit.
2. Os gatilhos `AFTER ROW` comuns (não diferidos) das tabelas replicáveis gravam a linha em `change_log`. Na primeira linha da transação, o gatilho incrementa o contador e guarda o valor numa variável local da transação (`set_config(…, is_local => true)`); as linhas seguintes reaproveitam o valor e recebem o próximo `ordinal`. Se a transação não tomou a trava antes (correção manual por SQL), o gatilho a toma.
3. Antes do commit, a unidade de trabalho marca `tx_end` na última linha. Para correções manuais por SQL, um gatilho de restrição diferido faz essa marcação; ele **só** marca o fim e não mexe no contador.

**Prova:** como a trava fica até o commit, uma transação só obtém `v+1` depois que a dona de `v` confirmou ou desfez. Se desfez, a seguinte recebe `v`, sem lacuna. Qualquer foto que enxergue `v+1` foi tirada depois do commit de `v+1`, posterior ao de `v`; logo enxerga `v`. Os valores são contíguos.

**Custo aceito:** as escritas de cadastro ficam em fila durante a transação inteira (segundos numa importação em massa). A unidade de trabalho pega o contador antes de qualquer outra trava, o que evita impasse.

### 3.2 Leitura pelo caixa: fluxo único e ativação por transação

- **Um só fluxo, um só cursor**, com todos os escopos juntos, em ordem de `(change_seq, ordinal)`. Produto, perfil fiscal, regra e preço chegam na ordem em que foram confirmados no servidor.
- `GET /api/v1/sync/changes?after=<change_seq>.<ordinal>&limit=1000` devolve:
  - `changes[]`: as linhas destinadas a todos os caixas ou àquele caixa, com `row_data`;
  - `scannedThrough: { changeSeq, ordinal, txComplete }`: a **maior posição examinada**, incluindo linhas de outros caixas que não foram entregues;
  - o `limit` conta linhas **examinadas**, não entregues; uma página pode vir sem nenhuma linha e só com `scannedThrough` avançando.
- **Ativação por transação (SYN-G7):** o caixa grava as linhas recebidas numa área de espera e ativa na réplica:
  - todas as transações com `change_seq < scannedThrough.changeSeq`;
  - a transação `scannedThrough.changeSeq` **somente se** `txComplete = true`.
- **Quando a última linha de uma transação é de outro caixa** (pergunta da rodada R3): o servidor examina essa linha, não a entrega, e devolve `scannedThrough` apontando para ela, com `txComplete = true` (o servidor sabe disso pelo `tx_end` gravado no `change_log`, que vale para todos). O caixa ativa a transação com o que recebeu dela. Se nenhuma linha da transação era para aquele caixa, não há nada a ativar e só o cursor avança.
- **Posição de leitura e cursor ativado são coisas diferentes** (correção v0.2.1, R4 CD01):
  - **posição de leitura:** o último `scannedThrough` recebido. Fica só em memória e diz de onde pedir a próxima página;
  - **cursor ativado:** gravado no SQLite **na mesma transação da ativação**; diz até onde a réplica está completa. Se `txComplete = true`, o cursor ativado passa a ser o próprio `scannedThrough`, o que inclui transações **inteiramente filtradas** (nenhuma linha entregue). Se `txComplete = false`, o cursor ativado passa a ser `(scannedThrough.changeSeq, 0)`, o fim da última transação completa. Como o `ordinal` começa em 1, ler depois de `(B, 0)` relê a transação B inteira.
- Um salto nas linhas **entregues** é normal (filtro); um salto no `change_seq` **examinado** é anomalia e leva a snapshot completo.
- A réplica do caixa espelha as tabelas replicáveis linha a linha e aplica cada linha pela `row_version` (versão mais antiga que a guardada é ignorada).
- **A área de espera não é durável:** guarda só as linhas da transação incompleta. Reinício (app fechado, queda de energia, erro) descarta a espera e a leitura recomeça do cursor ativado, relendo a transação incompleta desde a primeira linha. Nada da transação B se perde, mesmo quando a página parou no meio dela e o fim era de outro caixa (teste S14).
- Intervalo: a cada 30 segundos e logo após qualquer `push` que indicar `changesAvailable: true`.
- **Regras fiscais** descem como conjuntos publicados e imutáveis. O caixa guarda todas as versões publicadas, inclusive as de vigência futura, e escolhe na finalização a vigente na emissão **[ADR-0009]**.

### 3.3 Cópia completa (snapshot)

- `GET /api/v1/sync/snapshot` quando o caixa é novo, quando o cursor é mais antigo que o registro guardado, quando a época mudou, ou quando o cursor do caixa está **à frente** do maior `change_seq` do servidor.
- Montado numa transação `REPEATABLE READ`, com o contador lido **na mesma transação**: o conteúdo e o cursor devolvido correspondem à mesma foto.
- Vai numa resposta única comprimida (volume atual: alguns milhares de produtos, poucos MB; medir). Se um dia passar de um limite medido, é paginado pela mesma foto exportada (`pg_export_snapshot`).
- O caixa monta a cópia em tabelas de espera e troca tudo numa transação: nunca vê meio cadastro.

### 3.4 Defesa em profundidade e quanto o caixa pode ficar desatualizado

- Um estado confirmado com produto sem perfil fiscal aprovado ou sem regra válida é bloqueado no registro do item (ITM-006) e na redeterminação da finalização (TRI-007). Uma inconsistência transitória resulta em item bloqueado, nunca em documento errado.
- As tabelas de fato do SQLite **não têm FK** para a réplica.
- O caixa mostra há quanto tempo recebeu cadastros e quantas vendas ainda não subiram **[REV54]**.
- Depois de N horas sem receber cadastros (padrão 24 h), o caixa avisa o operador e o painel de saúde mostra os caixas sem a última versão de regras publicada. **Não saber se existe versão mais nova nunca bloqueia a venda.** Já uma regra ou referência **sabidamente vencida** bloqueia (TRI-008, `FISCAL_SPEC.md` §3.6).

## 4. Época do servidor e recuperação depois de restaurar um backup

Responde ao ponto crítico "recuperação de vendas já sincronizadas, mas posteriores ao último backup do servidor".

### 4.1 O problema

O servidor confirma a venda das 15h20 e o caixa marca como enviada. Às 15h30 o disco do servidor queima. O último backup é das 15h00. Depois da restauração, o servidor não tem a venda das 15h20, nem o produto cadastrado às 15h10 que ela cita, e o caixa acha que já mandou.

### 4.2 Detecção

1. **Época:** `sync.server_instance` guarda um identificador de época e o `system_identifier` do cluster PostgreSQL.
2. **Marca externa:** a API guarda num arquivo fora do PostgreSQL (pasta de dados do serviço) a época, o maior `change_seq`, os `watermark` por caixa e a maior série alocada. Ao iniciar, se o banco estiver **atrás** da marca, outro cluster, ou restaurado pela ferramenta, a API **gera uma época nova, fica fechada para os caixas até terminar** e registra na auditoria "servidor restaurado de backup de <data>".
3. **A restauração só pela ferramenta** (`Mercado.Tools.Admin restore`), que gira a época, congela a alocação de séries (`FISCAL_SPEC.md` §4.3) e atualiza a marca.
4. **Detecção pelos caixas, mesmo sem época nova:** o caixa rebobina se `watermark do servidor < maior seq confirmado no caixa`, e pede snapshot se o cursor dele estiver à frente do maior `change_seq` do servidor. Assim, mesmo uma restauração manual que leve junto a marca externa é percebida pelos caixas.
5. **Limite declarado:** se o banco **e** a marca externa forem restaurados juntos, fora da ferramenta, e nenhum caixa estiver à frente (por exemplo, todos sem rede desde antes do backup), a restauração não é detectada pelo servidor até o primeiro caixa conectar. Nesse intervalo, nenhuma venda se perde (os caixas guardam tudo); o risco é a gestão operar sobre cadastros antigos. A mitigação é o procedimento: restaurar só pela ferramenta. Esse caso tem teste próprio (`TESTING.md` §7, S12).

### 4.3 Recuperação, nesta ordem

1. **O caixa conta o que sabe:** `POST /api/v1/sync/replica-report` com o conteúdo completo das linhas da réplica cuja versão é mais nova que a do servidor. O servidor guarda numa área de recuperação (`sync.recovered_reference`). **Nada é reativado automaticamente.** A gestão mostra o que pode ser reaplicado; o administrador reaplica item a item ou em bloco, autenticado e auditado. Regras publicadas voltam completas (o caixa tem o conteúdo e o `content_sha256` confere). Usuários e permissões exigem ação própria.
2. **Rebobinar:** o caixa volta a enfileirar as mensagens com `seq > watermark do servidor` e reenvia. Como não apaga nada (SYN-G3), todas existem; como o servidor é idempotente, nada duplica; como os fatos não dependem de cadastro vivo (§2.4), tudo entra.
3. **Snapshot:** só então o caixa baixa a cópia completa da época nova.
4. **Aviso para a gestão:** "Servidor restaurado do backup de DD/MM HH:MM", com a lista do que precisa ser reaplicado ou refeito. Vendas não entram nessa lista, porque voltam sozinhas.

### 4.4 Terminal desconhecido depois da restauração (readoção)

Um caixa cadastrado depois do backup recebe `unknown` e continua vendendo. A recuperação é a **readoção autenticada**: o administrador gera um código de cadastro na gestão (presença física); o caixa apresenta `terminal_id`, número, encarnação e séries; o administrador confere com o diário de provisionamento (`FISCAL_SPEC.md` §4.3) e confirma; o servidor recria a identidade igual. **Readoção não reativa** credencial revogada, usuário ou permissão: cada um exige ação própria, auditada.

### 4.5 O que se perde e o que não se perde

| Dado | Depois de restaurar o servidor |
|---|---|
| Vendas, documentos fiscais, XML, movimentos e auditoria dos caixas | **Nada se perde, desde que o caixa de origem esteja inteiro.** Se a loja inteira se perder (servidor, disco de backup e caixas), vale o último backup externo íntegro (`BACKUP_RECOVERY.md` §1) |
| Cadastros, preços, regras fiscais e usuários alterados depois do backup | O que algum caixa tinha recebido volta pela área de recuperação, por decisão do administrador. O resto se perde: desde o último backup íntegro disponível (meta de ~1 hora no expediente com envios bem-sucedidos; `BACKUP_RECOVERY.md` §1) |
| Histórico de preços entre o backup e a restauração | Perdido (a réplica tem só o vigente e o próximo). O preço vendido está em cada venda |
| Alocações de série e cadastros de terminal | Preservados no diário de provisionamento, **se ao menos uma cópia confirmada dele sobreviver** (§4.4, [ADR-0019]). Sem nenhuma, a alocação fica congelada até haver evidência (`FISCAL_SPEC.md` §4.2) |
| NF-e emitida pelo servidor depois do backup | Número, chave e XML assinado: pela cópia externa confirmada antes da transmissão. Protocolo e XML autorizado: pela consulta e recomposição (HML-1) ou, se HML-1 não se comprovar, pela cópia enviada depois da autorização. Eventos posteriores e a venda da gestão ligada a ela seguem o RPO do backup (`FISCAL_SPEC.md` §11) |

## 5. Situações de falha e o que acontece

| Situação | Comportamento |
|---|---|
| Servidor grava e a resposta se perde | Caixa reenvia; servidor responde `duplicate`; caixa confirma |
| Resposta atrasada chega depois de novo aperto de mão | Descartada (sessão antiga) |
| Caixa desliga no meio do envio | Mensagens continuam na fila; reenvio ao voltar |
| Mensagem corrompida | Até 3 reenvios; persistindo, quarentena e exportação (§2.5, §2.8) |
| Mesmo `seq` com conteúdo diferente | `conflict`; nada confirmado; encarnação suspeita; caixa bloqueado até resolução (§2.6) |
| Dois caixas vendem fiado ao mesmo cliente sem rede | Servidor aceita as duas vendas e gera alerta de limite excedido **[REV54]** |
| Caixa com versão muito antiga | Continua vendendo e acumulando; tela pede atualização (`CONTRACTS.md` §6) |
| Caixa revogado e conectado | Bloqueia venda nova e emissão; dados preservados para exportação |
| Caixa revogado e off-line | Continua vendendo; o controle é físico (retirar o PC) |
| PC do caixa substituído ou SQLite restaurado | Reprovisionamento: **terminal novo, série nova**; a cópia antiga é só fonte de importação, com a identidade antiga [ADR-0019] |
| Relógio do caixa errado | O aperto de mão compara com a hora do servidor; diferença acima de 2 minutos gera alerta. O caixa recusa emitir com hora anterior à do último documento emitido (FIS-004) |

## 6. Mensagens da versão 1 (resumo)

Os esquemas completos ficam em `contracts/sync/v1/*.schema.json`, com exemplos em `samples/`.

| Tipo | Conteúdo essencial |
|---|---|
| `sale.completed@1` | Venda inteira: id, terminal, encarnação, `sale_number`, operador, cliente ou CPF/CNPJ informado, itens (com estornados), descontos, pagamentos, tributação congelada de cada item (com versões das regras e das tabelas de referência), versão do cadastro visto, documento fiscal canônico no estado atual, `sale_content_sha256`. Também é a transição de uma venda `paid_fiscal_pending` já enviada (§2.1) |
| `sale.paid_fiscal_pending@1` | Mesmo conteúdo de `sale.completed@1`, com o documento fiscal no estado não autorizado (rejeitado sem correção, denegado). Gravada na mesma transação em que a venda entra nesse estado (VEN-015) |
| `sale.cancel_requested@1` / `sale.canceled@1` | Id da venda, motivo, quem pediu, supervisor; o `canceled` só depois do cancelamento fiscal homologado |
| `sale.abandoned@1` | Venda aberta não concluída, com os itens; nunca tem pagamento sem estorno registrado nem documento autorizado. Também é a transição de uma venda `paid_fiscal_pending` cujos pagamentos foram todos estornados (mesmo id) |
| `sale.payment_refunded@1` | Estorno registrado: forma, valor, motivo, referência do comprovante, supervisor |
| `fiscal.document_changed@1` | Documento fiscal completo no novo estado, com as versões de XML e o protocolo |
| `fiscal.action_recorded@1` | Ação fiscal externa (autorização, cancelamento, substituição, inutilização) com tentativas e resultado |
| `fiscal.number_inutilized@1` | Série, faixa, protocolo, XML |
| `till.*@1` | Turno e movimentos de dinheiro |
| `audit.recorded@1` | Entrada de auditoria |

## 7. Pulsação

Separada da fila: `POST /api/v1/sync/heartbeat` a cada 60 segundos, com versão do app, fila pendente (quantidade e idade da mais antiga), documentos fiscais pendentes, espaço em disco, validade do certificado, diferença de relógio e versão das regras publicadas que o caixa tem. Alimenta o painel de saúde e os alertas (caixa sem sincronizar há mais de 1 hora, contingência pendente, certificado vencendo, caixa sem a última regra) **[REV54]**.
