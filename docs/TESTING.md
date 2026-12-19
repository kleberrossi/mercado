# Estratégia e critérios de testes

Versão 0.2.12 · 19/12/2026 · Corrigida na revisão de coerência R4; §11 ligado à governança na v0.2.4; na v0.2.6, §5 item 6 (ADR-0025) e S10 (PI-05); na v0.2.7, ferramentas de teste no §1; na v0.2.9, nomes dos testes do LOTE-01 nas linhas AC-R14, AC-R24 e AC-R25 do §10; na v0.2.12, modo de execução dos testes no §1 (`CHANGELOG.md`) · Consolidada após a revisão independente (rodadas R1 a R3).

Os testes são o principal freio da manutenção por IA **[REV54]**. Nenhuma versão sai com teste falhando, e nenhuma regra de negócio existe sem teste. **Nenhum teste foi executado até aqui: não há implementação.** Tudo o que esta especificação garante só passa a valer quando o teste correspondente deste documento passar.

## 1. Níveis

| Nível | O que cobre | Onde | Roda em todo PR |
|---|---|---|---|
| Unidade | Domínio e casos de uso de cada módulo, sem entrada e saída | `Mercado.<Módulo>.Tests` | Sim |
| Propriedade | Invariantes de dinheiro, rateio, totais, máquinas de estados fiscal e de ação externa (sequências aleatórias de eventos) | Junto da unidade | Sim |
| Arquitetura | Fronteiras e convenções (§5) | `Mercado.Architecture.Tests` | Sim |
| Contrato | Amostras douradas de **todas as versões publicadas** de cada mensagem (convertidas pelos *upcasters* e aplicadas); OpenAPI; esquemas JSON; esquema da matriz normativa | `Mercado.Contracts.Tests` | Sim |
| Persistência | Mapeamentos, migrações, restrições e gatilhos (inclusive `change_log` e contador) em SQLite real e PostgreSQL real (Testcontainers) | `Persistence.*.Tests` | Sim |
| Queda | Processo separado, morto em cada ponto da finalização e de cada ação fiscal, sobre arquivo SQLite real (§6) | `Persistence.Terminal.Tests` | Sim |
| Sincronização | Servidor (PostgreSQL real) + 2 caixas em processos separados, com falhas injetadas (§7) | `Mercado.Sync.Tests` | Sim |
| Cenários fiscais | Máquinas de estados contra a SEFAZ simulada (§8) | `FiscalDocuments.Scenario.Tests` | Sim |
| Tela | Fluxos de teclado e fotos das telas (Avalonia.Headless) | `Mercado.Ui.Tests` | Sim |
| Migração | Banco sintético com as anomalias do Anexo D, **um fixture por regra MIG e combinações**, em PostgreSQL real; conferência C1 a C13 | `Mercado.Migration.Tests` | Sim |
| Mutação | Stryker.NET **só nos núcleos puros**: `Kernel`, motor tributário, domínio de `Sales`, máquina fiscal e de ação externa; nota mínima por núcleo | `tools/verify.ps1 -Mutation` | Não; antes de cada versão |
| Desempenho | Medições de §9 | `Mercado.Performance.Tests` | Não; em cada versão candidata |
| Homologação SEFAZ | Lista do `FISCAL_SPEC.md` §12 | `Fiscal.Homologation.Tests` | Não; manual, com certificado, fora do CI |
| Aceitação na loja | Aparelhos reais, um dia de vendas simuladas, ensaio de restauração e de volta | Roteiro em `deploy/runbooks/aceitacao.md` | Não; etapas 3 e 5 |

**Ferramentas de teste** (escolhidas pelo IAlead no `docs/tasks/LOTE-01.md`, para todos os projetos seguirem o mesmo padrão): xUnit v3 em todos os projetos de teste; FsCheck para os testes de propriedade; Stryker.NET para mutação; Testcontainers para PostgreSQL e SQL Server; Avalonia.Headless para tela. A ferramenta dos testes de arquitetura sai da prova E0-P9 (ADR-0024). Trocar uma delas exige Decisão técnica registrada no PR e este parágrafo atualizado.

**Execução dos testes** (decidida no E0-01, PR #4): o `dotnet test` roda no modo Microsoft.Testing.Platform, fixado no `global.json` (`test.runner`). O alvo VSTest e o `--logger trx` não funcionam nesse modo. A `tools/verify.ps1` reconhece um projeto de teste pela propriedade MSBuild `IsTestProject`, avaliada em todos os projetos da solução, sem filtro por pasta nem lista de exclusão, e roda cada um com `--minimum-expected-tests 1`: projeto de teste sem nenhum teste faz a verificação falhar. **Cada projeto de teste declara `<IsTestProject>true</IsTestProject>` no próprio `.csproj`,** porque o pacote `xunit.v3` sozinho não define a propriedade, e um projeto sem ela deixaria de rodar sem aviso. Projeto de apoio, como `tests/Mercado.Testing`, não declara. A catraca (§2) lê os `[Rule]` só desse mesmo conjunto de projetos: teste que a verificação não roda não conta cobertura.

## 2. Rastreabilidade das regras

- Cada teste que verifica uma regra leva o atributo `[Rule("ID")]`, com o ID de `DOMAIN_RULES.md`, `FISCAL_SPEC.md` (`FIS-INV-*`), `SYNC_PROTOCOL.md` (`SYN-G*`), `MIGRATION_SPEC.md` (`MIG-*`, `C*`) ou da matriz de risco (§10, `AC-*`).
- A verificação extrai todos os IDs dos documentos e todos os atributos dos testes; **falha se houver regra sem teste ou teste citando regra inexistente**. Gera a matriz regra × testes em `artifacts/rules-matrix.md`.
- **O atributo é índice, não prova.** A presença do atributo não demonstra que a assertiva está certa. Por isso:
  - a revisão de cada PR confere, por regra tocada, se a assertiva verifica de fato a regra (lista de conferência no modelo de PR);
  - o teste de mutação nos núcleos puros mede se os testes pegam mudanças de comportamento.
- Regra **[PENDENTE]** também tem teste: o teste fixa o comportamento padrão, para que a mudança futura seja consciente.

## 3. Dados de teste

- Somente sintéticos. Geradores para CPF/CNPJ válidos de teste, produtos, NCMs da tabela oficial pública e vendas.
- Construtores de objetos de teste (`SaleBuilder`, `ProductBuilder`) no projeto de apoio.
- **Proibido** usar backup, cópia de banco, XML ou qualquer dado real da loja em teste versionado (`SECURITY.md` §9). Os fatos verificados na cópia local do legado viram **fixtures sintéticos com a mesma forma**, nunca cópias.

## 4. Cobertura

- Medida, mas não é o critério principal. Meta orientativa: 90% de ramos nos domínios de `Sales`, `Tax`, `Payments` e `FiscalDocuments`.
- Os critérios obrigatórios são a rastreabilidade (§2), os cenários das seções 6 a 8 e a matriz de risco (§10).

## 5. Testes de arquitetura

Com NetArchTest (escolha registrada em ADR no início da implementação). Verificam:

1. As dependências de projeto da tabela de `PROJECT_STRUCTURE.md` §3 e de `MODULES.md` §3.
2. Nenhum tipo de domínio referencia EF Core, ASP.NET, Avalonia, Unimake, OpenAC, `System.IO`, `System.Net`.
3. Nenhum tipo de biblioteca externa aparece em `*.Contracts` ou em `Ports/*`.
4. DTOs de `Contracts` são `sealed record` imutáveis.
5. Nenhum uso de `DateTime.Now`, `DateTime.UtcNow`, `double`/`float` em tipos com `Cents`/`Milli`/`Pct4` no nome, `async void` fora de tela.
6. Casos de uso seguem a convenção de nomes; cada `Command` tem um `Handler` e carrega o `Actor` de quem o pediu [ADR-0025].
7. **Fronteira por tipo:** o código de um módulo só referencia tipos de entidade do próprio módulo (detecta `Set<EntidadeDeOutroModulo>()`, porque a referência ao tipo está no IL) [ADR-0005].
8. **SQL direto** (`FromSql`, `ExecuteSql`, `SqlQuery`) só em `Reporting` e nas migrações.
9. **Efeitos externos depois do commit:** nenhum assinante de evento de domínio chama `Printing`, `Devices`, HTTP ou alerta; esses efeitos só são criados como registros pendentes (`print_job`, `alert_outbox`) [ADR-0014].

## 6. Queda de energia e travamento

- O pipeline de finalização e cada ação fiscal têm pontos de interrupção nomeados (`AfterPaymentStarted`, `AfterPaymentLine`, `AfterSigned`, `AfterActionSending`, `AfterTransmitBeforeOutcome`, `AfterOutcomeBeforePrint`, `AfterPrintJobBeforeDrawer`…), ativos só no build de teste.
- Para cada ponto: o teste roda o caixa **num processo separado sobre um arquivo SQLite real**, mata o processo naquele ponto, reabre e confere que a recuperação leva ao estado da tabela de `FISCAL_SPEC.md` §10, sem venda perdida, sem número fiscal duplicado, sem documento eficaz duplicado, sem pagamento repetido sem conferência e **sem estado desconhecido tratado como sucesso**.
- O mesmo para: cancelamento, cancelamento por substituição e inutilização (antes e depois de cada envio); ativação de alterações vindas do servidor (cadastro pela metade nunca aparece); gravação da quarentena.
- **Aceitação física (etapa 3): só em equipamento de teste.** PC reserva do mesmo modelo, ou o hardware de destino antes de entrar em produção, com dados sintéticos e SEFAZ de homologação. **Nunca em PC que roda o legado.** Pelo menos 10 cortes durante a finalização; conferir com a ferramenta de diagnóstico.

## 7. Sincronização

Cenários obrigatórios, com o servidor em PostgreSQL real e 2 caixas em processos separados:

| # | Cenário | Esperado |
|---|---|---|
| S1 | Resposta perdida depois do commit do servidor → reenvio | `duplicate`; nenhuma duplicata |
| S2 | Buraco na sequência | `gap`; caixa reenvia a partir do certo |
| S3 | Mesmo `seq` com conteúdo diferente (caixa restaurado ou clonado). **Depois (v0.2.1):** importar pela via administrativa um fato legítimo tardio desse terminal, já aposentado, com `seq` ocupado | `conflict`; os dois envelopes guardados; **nada confirmado**; encarnação suspeita; caixa bloqueia venda e emissão; o outro caixa segue normal. Na importação: ambos os envelopes preservados, `watermark` intacto, credencial não reativada, venda e nota não duplicadas (`SYNC_PROTOCOL.md` §2.9). **(v0.2.2)** Transição tardia legítima (`paid_fiscal_pending` → `completed`) aplicada, não descartada como duplicata; documento com a mesma série e número e chave diferente vai para `document_conflict` sem violar a unicidade; promoção auditada quando o importado é o autorizado |
| S4 | **Servidor restaurado** para antes de: produto novo, regra nova, usuário novo, cadastro de terminal e alocação da série dele; depois, venda com tudo isso | Época nova; relatório da réplica; reenvio; snapshot; a venda entra sem duplicar e sem depender de cadastro vivo; referências ausentes ficam `unresolved` e conciliáveis; reaplicação só por ação do administrador |
| S5 | Igual ao S4, com o caixa novo off-line durante a restauração e tentativa de provisionar outro caixa | Alocação congelada; **nenhuma série histórica reatribuída**; readoção autenticada recria a identidade igual; terminal revogado continua revogado |
| S6 | Restauração no mesmo cluster, sem passar pela ferramenta (marca externa à frente) | API gira a época e fica fechada até terminar |
| S7 | Reenvio depois da restauração exige mensagem de versão antiga (além de N−1) | Lida pelos *upcasters*; aplicada |
| S8 | Dois pushes paralelos do mesmo caixa | Serializados pela trava; nenhuma aplicação dupla |
| S9 | Resposta atrasada chega depois de novo aperto de mão | Descartada (sessão antiga); nenhum ACK por ela |
| S10 | Mensagem acima de 256 KB; mensagem acima do teto da mensagem isolada; lote acima de 2 MB | A grande vai sozinha e é aplicada inteira; acima do teto, `incompatible`, alerta e nada perdido no caixa; o lote é dividido |
| S11 | Mensagem inaplicável (defeito do tratador) seguida de mensagens válidas; queda durante a gravação da quarentena; correção e reprocessamento | Fila daquele caixa parada; nada sobrescrito; nenhum ACK indevido; após correção, tudo aplicado em ordem |
| S12 | Banco **e** marca externa restaurados juntos, fora da ferramenta, com todos os caixas sem rede | Não detectado até o primeiro caixa conectar; ao conectar, o caixa detecta (watermark atrás) e rebobina; nenhuma venda perdida. Limite documentado (`SYNC_PROTOCOL.md` §4.2) |
| S13 | **Cursor:** duas transações replicáveis concorrentes com commits em ordem inversa; paginação intercalada; transação desfeita | Nenhuma alteração perdida; valores de `change_seq` contíguos; transação desfeita não deixa lacuna |
| S14 | **Fim de transação filtrado:** transação cuja última linha é configuração de outro caixa; transação inteira de outro caixa; transação dividida entre páginas. **(v0.2.1)** Página termina no meio de B depois de completar A; reinício; repetir com o fim de B filtrado | O caixa ativa pelo `scannedThrough` com `txComplete`; nenhuma ativação parcial; cursor avança sem tratar o filtro como perda. Depois do reinício, o cursor ativado está no fim de A e B é aplicada **inteira** |
| S15 | Produto novo e regra nova em ordem inversa; preço e perfil fiscal na mesma transação; alterações repetidas da mesma entidade; desativação de produto já vendido | Nenhum estado intermediário ativado; venda aberta nunca finaliza com combinação que não existiu no servidor |
| S16 | Snapshot com escritas simultâneas | Conteúdo e cursor da mesma foto; troca atômica |
| S17 | Reinício no meio da ativação | Área de espera descartada; retoma do cursor ativado (nunca da posição de leitura) |
| S18 | Dois caixas vendem fiado ao mesmo cliente sem rede (se fiado entrar) | Ambos aceitos + alerta |
| S19 | Caixa revogado conectado; caixa revogado off-line | Conectado: bloqueia venda e emissão, dados preservados. Off-line: vende e acumula |
| S20 | Exportação de emergência e importação do pacote: (a) identidade íntegra; (b) identidade em conflito | (a) aplicado pelo caminho normal; (b) pela importação administrativa (§2.9 do protocolo), sem ocupar `inbox` nem responder `duplicate`. Nada confirmado no caixa antes do `applied`/`duplicate` |

## 8. Cenários fiscais (simulador)

`Mercado.Fiscal.Simulator` implementa `IFiscalGateway` com respostas programáveis. **O simulador cobre toda a injeção de falhas; a homologação cobre só o que a SEFAZ permite** (`FISCAL_SPEC.md` §12).

1. Autorização normal.
2. Rejeição corrigível → nova versão do XML com o mesmo número → autorizada.
3. Rejeição por destinatário: correção **sem** `sale.recipient.fix` recusada; **com** a permissão, aceita e auditada.
4. Rejeição e desistência → `paid_fiscal_pending` → estorno registrado ou número para inutilizar. **(v0.2.1)** Pagamento registrado; rejeição ou denegação; sincronização; perda do caixa: o servidor tem a venda pendente com os pagamentos; depois, a mesma venda concluída ou abandonada não duplica; relatórios distinguem venda pendente, recebimento e documento fiscal.
5. Tempo esgotado **antes** de a SEFAZ processar → consulta "não consta" → reenvio do mesmo XML → autorizada.
6. Tempo esgotado **depois** de a SEFAZ autorizar → consulta "autorizada" → nenhuma segunda nota.
7. Tempo esgotado e SEFAZ fora do ar → contingência com número novo → depois: original autorizado → `extra_authorized` → cancelamento por substituição.
8. Igual ao 7, com cancelamento por substituição **recusado** e com **prazo vencido**, e reinício entre as etapas → `conflict_status` correto; nenhuma venda comercial duplicada; nenhum protocolo perdido; os dois documentos no relatório fiscal.
9. Igual ao 7, mas original "não consta" → cerca de inutilização (se comprovada) ou pendência explícita; **nunca** inutilização por consultas negativas.
10. Resposta de **duplicidade** em autorização e em evento → consulta correlacionada; confirmação só com chave, tipo, sequência e protocolo conferidos.
11. Correção que mudou a chave (mudança de mês ou de `tpEmis`) → a recuperação percorre todas as versões do XML.
12. Contingência rejeitada depois → alerta de prioridade alta.
13. Denegação.
14. Prazo de contingência perto do fim → alertas em 50% e 80%.
15. Regra (b) sabidamente vencida → emissão bloqueada, inclusive em contingência; regra (a) possivelmente antiga → venda com sinalização.
16. Venda que atravessa a meia-noite com troca de versão de regras; desconto aplicado depois do registro → tributação da emissão; preço do registro.
17. Relógio do caixa antes do último documento → emissão recusada (FIS-004).
18. Dois reconciliadores (caixa e servidor) e caixa antigo que volta depois da tomada da série → nenhum número novo na série tomada; nenhuma ação fiscal concorrente incompatível.
19. NF-e: perda do servidor depois da assinatura e antes do retorno; depois do retorno e antes da cópia externa → recuperação pela cópia confirmada; RPO declarado respeitado; nenhum número reutilizado. **(v0.2.1)** Rejeição, correção, cópia da nova versão falha → a nova versão não é transmitida até a própria cópia confirmar. Simulação de HML-1 negativo → protocolo e XML autorizado dependem da cópia pós-autorização.
20. Impressão incerta e gaveta → sem reabertura automática; segunda via marcada.
21. Sequências aleatórias de falhas (teste de propriedade): ao final, as invariantes FIS-INV-1 a 9 valem sempre.

## 9. Critérios de desempenho nos PCs antigos

**São metas iniciais, não fatos:** a etapa 3 mede no PC real e ajusta este quadro por ADR.

**PC de referência:** o caixa mais fraco da loja, com as especificações registradas aqui na etapa 3 (F3). Mínimo estimado: 4 GB de RAM e SSD **[REV54]**. Banco do caixa com o cadastro real em volume (cerca de 12.500 produtos) e 10 anos de vendas sintéticas.

**Servidor que também é caixa:** o PC do servidor atual é o caixa 2, o de maior movimento **[FATO, R3]**. Se ele continuar sendo caixa, as metas valem **com o servidor rodando no mesmo PC** (sincronização dos outros caixas, backup horário, relatório aberto na gestão), e o consumo do servidor é medido junto.

| Operação | Meta (p95, PC de referência) |
|---|---|
| Abrir o app em modo caixa até a tela de venda pronta (a frio) | ≤ 10 s |
| Ler um código de barras até o item aparecer com o total atualizado | ≤ 150 ms |
| Busca de produto por descrição (tecla P), 12.500 produtos | ≤ 300 ms |
| Ler a balança até o peso aparecer | ≤ 1 s (depende do aparelho) |
| Gravar pagamento e preparar a finalização (sem SEFAZ) | ≤ 500 ms |
| Montar e assinar a NFC-e | ≤ 1 s |
| Da tecla de finalizar até o início da impressão, com SEFAZ respondendo normalmente | ≤ 3 s + tempo da SEFAZ |
| Da tecla de finalizar até a impressão em contingência (SEFAZ fora, já detectada) | ≤ 2 s |
| Memória do app em modo caixa após 8 horas de uso | ≤ 400 MB, sem crescimento contínuo |
| Venda visível no servidor, com rede normal | ≤ 5 s |
| Aplicar 5.000 produtos alterados sem travar a venda | ≤ 60 s, com o registro de item mantendo a meta acima durante a aplicação |
| Abrir uma tela de gestão | ≤ 2 s |
| Relatório de vendas de 1 ano no servidor | ≤ 5 s |

**Como medir:**

- Instrumentação interna do app (não cronômetro manual), relatório por versão.
- **Amostra:** pelo menos 1.000 operações por meta (as de abertura a frio: 30 aberturas com reinício do PC entre elas).
- **Aquecimento** declarado e descartado; medição a frio separada da medição aquecida.
- **Carga simultânea:** sincronização ativa durante as medições de venda; uma rodada com disco sob pressão (cópia grande em andamento, disco com menos de 10% livre).
- Comparação com a versão anterior: piora acima de 20% em qualquer meta bloqueia a versão até explicação.
- Microbenchmarks (BenchmarkDotNet) para o motor tributário, o cálculo de totais e a busca no cadastro, no CI, só para detectar piora relativa.

## 10. Matriz de risco: critérios de aceite da revisão

Cada critério de aceite da revisão independente tem um ID `AC-Rnn`, prioridade e os testes que o cobrem. **A matriz é preenchida com os nomes dos testes antes de implementar a parte afetada**; um critério sem teste bloqueia a versão. P0 primeiro. **A matriz é autossuficiente:** o resumo de cada critério basta para escrever e executar os testes. Os pareceres da revisão (pasta `revisao/`, fora do repositório do produto) são só a origem histórica; a ligação com os documentos está em `revisao/2026-12-17_rastreabilidade_v02.md`.

| ID | Prioridade | Critério (resumo) | Testes |
|---|---|---|---|
| AC-R01 | P0 | Escritas concorrentes com commits em ordem inversa, paginação intercalada, rollback e lacunas: nada perdido; fim de transação filtrado | S13, S14 |
| AC-R02 | P0 | Restaurar cópia do caixa anterior a vendas confirmadas e off-line; PC antigo reaparece; nenhum número ou identidade reutilizado; perdas residuais identificadas | S3; queda §6; procedimento `BACKUP_RECOVERY.md` §8 em teste de aceitação |
| AC-R03 | P0 | Backup; produto, regra, usuário e terminal novos; venda; restauração; a venda entra sem duplicar; referências conciliáveis. **Adicional R3:** restaurar antes do cadastro e da série; caixa off-line; tentar provisionar outro; nenhuma série reatribuída; repetir com terminal revogado e fatos tardios | S4, S5, S6, S12, S19 |
| AC-R04 | P0 | NF-e emitida depois do backup; perda do disco; recuperar chave, XML e protocolo sem reutilizar número; fontes validadas na prática (homologação). **v0.2.1:** cópia confirmada por versão do XML; HML-1 negativo; último envio falho | Fiscal 19; homologação 7 |
| AC-R05 | P0 | Dois documentos autorizados, cancelamento rejeitado, prazo vencido, reinício entre etapas e resolução posterior | Fiscal 7, 8 |
| AC-R06 | P0 | Interromper antes e depois de cada envio de documento e evento; rejeição depois da contingência; impressão incerta; correção de destinatário permitida e proibida; duplicidade não é confirmação | §6; Fiscal 2, 3, 10, 11, 12, 20 |
| AC-R07 | P0 | Dois reconciliadores, retransmissão simultânea, caixa antigo que volta depois da tomada | Fiscal 18 |
| AC-R08 | P0 | Queda depois do pagamento aprovado e antes de registrar; rejeição fiscal depois da cobrança; nenhuma cobrança repetida automaticamente; trilha de conciliação. **v0.2.1:** venda `paid_fiscal_pending` chega ao servidor e não duplica ao concluir | §6 (`AfterPaymentStarted`, `AfterPaymentLine`); Fiscal 4 |
| AC-R09 | P0 | Fixture por regra MIG e combinações, em banco real; diferenças explicadas; originais auditáveis. **v0.2.1:** fixtures ECF, SAT e NF-e sem campo fabricado; pagamento nativo nulo rejeitado; item histórico | Migração |
| AC-R10 | P1 | Mensagem inválida seguida de válidas; reparo e reprocessamento; queda durante a quarentena; nada sobrescrito; nenhum ACK indevido | S11, S20 |
| AC-R11 | P1 | Pushes paralelos, ACK atrasado, restauração no mesmo cluster, colisão de `message_id`, corpo acima do limite | S1, S3, S6, S8, S9, S10 |
| AC-R12 | P1 | Alterações durante snapshot e paginação; produto e regra em ordem inversa; desativação de produto vendido; reinício no meio da ativação | S15, S16, S17 |
| AC-R13 | P1 | Venda atravessa a meia-noite com troca de versão; desconto depois do registro; regra ausente off-line; IBPT novo sem recalcular histórico; casos (a) e (b) | Fiscal 15, 16; unidade TRI-007, TRI-008 |
| AC-R14 | P1 | Rateio com itens pequenos, desconto total, quantidades fracionárias, etiqueta com preço, limites numéricos, alta precisão fiscal | Propriedade VEN-010, ITM-002, ITM-009. **Kernel (E0-03a), em `Mercado.Kernel.Tests`:** `DiscountAllocationPropertyTests.SharesSumExactlyToDiscount`, `DiscountAllocationPropertyTests.EachShareBetweenZeroAndItemValue`, `DiscountAllocationTests.OneCentItemsReceiveLargestRemainders`, `DiscountAllocationTests.FullDiscountZeroesEveryItem`, `DiscountAllocationTests.TieBreakByRemainderThenItemValueThenLine`, `ItemValuePropertyTests.FractionalQuantityRoundsHalfAwayFromZero`, `MoneyLimitTests.AboveDocumentedLimitThrows`. Etiqueta com preço (ITM-002) e alta precisão fiscal: nomes registrados pelo entregável que os implementar |
| AC-R15 | P1 | Matriz revisada pelo contador; XSD e NT vigentes fixados na versão; cenários aplicáveis | Contrato (esquema da matriz); homologação |
| AC-R16 | P1 | Restaurar backup baixado de cada destino com chave externa; manifesto coerente sob vendas simultâneas; perda do servidor e perda da loja inteira. **v0.2.1:** último envio falho (RPO = idade da última cópia confirmada); diário e XML extraordinários no ensaio de perda total; encadeamento do manifesto quebrado é detectado | Teste automatizado de backup; ensaio de restauração (aceitação) |
| AC-R17 | P1 | Credencial do servidor não é o único caminho para destruir todas as cópias; backup com espaço insuficiente; estimativa de retenção | Ensaio de aceitação; teste de alerta de cota |
| AC-R18 | P1 | Disco roubado, usuário revogado off-line, troca de senha, troca de TLS, servidor restaurado, credencial de terminal revogado | S19; unidade USR-003, USR-009, USR-010; aceitação |
| AC-R19 | P1 | Restauração que exige mensagem antiga; volta de versão depois de gerar estado novo; pacote adulterado; app interrompido na atualização | S7; teste de atualização (Velopack, prova F6) |
| AC-R20 | P1 | Origem em ordem diferente; duplicatas idênticas e colisões; venda local que aparece depois no central; duas rodadas; nova virada com alteração nos dois sistemas. **v0.2.1:** dois bancos de origem com o mesmo número local; banco que mudou de terminal | Migração (C8, três vias) |
| AC-R21 | P1 | Nenhuma divergência sem explicação; valor inferido não parece recebimento; fiscal não deduplicado pelo comercial | Migração (C3, C5, relatórios §5.1) |
| AC-R22 | P1 | Volta com pendência fiscal e cadastro alterado; operação no legado; nova virada; cada venda e nota contada uma vez | Ensaio de volta (§9.4 da migração) |
| AC-R23 | P1 | Falha de assinante desfaz fatos e fila; impressão nunca desfaz venda; fronteiras; dependências sintéticas de estoque e fiado | Arquitetura 7–9; unidade |
| AC-R24 | P1 | Esta matriz preenchida antes de implementar cada parte; corte de energia só em equipamento de teste; métricas definidas | §6, §9, §10. **Mecanismo da catraca (E0-02a), em `Mercado.Verification.Tests`:** `RatchetTests.UntestedIdMissingFromListFails`, `RatchetTests.ListedIdWithTestFails`, `RatchetTests.TestCitingUnknownIdFails`, `RatchetTests.IdAddedAgainstBaseFails`, `RatchetTests.IdAddedWithNewRuleInSamePullRequestPasses`, `RatchetTests.ListEntryThatIsNotDefinedIdFails`, `RatchetTests.InitialListWhenBaseHasNoListPasses`, `RatchetTests.UnavailableBaseFails`, `RuleSourceTests.IdDefinedTwiceFailsWithBothLocations` |
| AC-R25 | P2 | **Revisão documental:** matriz de escopo coerente com `MODULES.md` e `DOMAIN_RULES.md`; função ausente sem chave de configuração; status dos ADRs coerentes; referências cruzadas existentes | Verificador de referências da documentação (E0-02b, em `Mercado.Verification.Tests`): `ReferenceCheckerTests.UnknownIdFails`, `ReferenceCheckerTests.MissingAdrFails`, `ReferenceCheckerTests.MissingSectionFails`, `ReferenceCheckerTests.BrokenRelativeLinkFails`, `ReferenceCheckerTests.ExternalMaterialIsNotChecked`, `ReferenceCheckerTests.ValidDocumentsPass`; revisão humana a cada versão |
| AC-R26 | P1 | Fixture sintético de cada vínculo de NF-e (com venda, sem venda, venda com NFC-e e NF-e); contagem comercial não cresce. **v0.2.1:** chave repetida que é a mesma venda enviada duas vezes | Migração (MIG-33, C13) |
| AC-R27 | P1 | Regime nas regras; CEST por `(cest, ncm_pattern, segmento/item)`; IBPT com `ex` e tipo; itens históricos sem regra atual; C11 | Migração (MIG-18, 21, 22, 34, 35, C11); unidade TRI-009 |
| AC-R28 | P1 | Matriz de escopo aprovada pela loja; funções essenciais presentes; exportação de preços às balanças, se bloqueante | Aceitação na loja |

R25 (governança e consistência) é conferida pela revisão de coerência documental, não por teste.

## 11. Definição de pronto (para cada mudança)

Esta é a definição de pronto **técnica**. Os estados do processo (entregue, revisado, integrado, aceito) e o que conta como prova estão em `GOVERNANCE.md` §9; as regras de qualidade dos testes, em `AGENTS.md` §8.

1. `pwsh tools/verify.ps1` passa sem falha.
2. Toda regra nova ou alterada tem teste com `[Rule]`, e a lista de conferência semântica do PR foi preenchida.
3. Documentos afetados atualizados no mesmo PR (regras, contratos, modelo de dados, matriz de risco).
4. ADR criado se a mudança é arquitetural.
5. `CHANGELOG.md` atualizado.
6. Fotos de tela alteradas revisadas e aprovadas conscientemente (nunca aceitas em lote sem olhar).
