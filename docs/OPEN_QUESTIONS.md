# Decisões, pendências e hipóteses

Versão 0.2.8 · 17/12/2026 · Corrigida na revisão de coerência R4; na v0.2.4, U3 atualizada e G1 a G6 incluídas; na v0.2.5, D6, G4, G5 e L12 revistas; na v0.2.6, U6 e F13; na v0.2.7, D6, U3 e G1 a G6 decididas; na v0.2.8, U3 e G5 revistas (`CHANGELOG.md`). Decisão tomada pelo usuário passa para o registro de `REQUIREMENTS.md` §4 e a linha daqui aponta para lá. Este documento impede que suposição vire requisito. Os grupos abaixo **não se misturam**: uma decisão consensual não depende de nenhuma resposta; cada pendência diz quem responde, o que o desenho faz até a resposta e o que muda com ela. Os IDs da v0.1 foram mantidos; itens novos recebem números novos; itens resolvidos ficam registrados como tal.

| Grupo | Quem resolve | Seção |
|---|---|---|
| Decisões consensuais | Já resolvidas (arquiteto + revisor) | §1 |
| Decisões do usuário | O usuário | §2 |
| Confirmações operacionais da loja | A dona da loja (com o usuário) | §3 |
| Validações do contador | O contador | §4 |
| Hipóteses que dependem de homologação fiscal | Teste no ambiente de homologação da SEFAZ-SP | §5 |
| Fatos a conferir e provas técnicas | Levantamento na loja ou prova de conceito | §6 |
| Hipóteses de desenho | Medição | §7 |

## 1. Decisões consensuais

Decisões técnicas com consenso entre o arquiteto e o revisor independente, nas rodadas R1 a R3. **Não dependem de resposta de ninguém** e só mudam com ADR novo. Nenhuma está comprovada até o teste correspondente passar (`TESTING.md` §10). A lista completa, com documento, seção, ADR e critério de aceite de cada uma, está em `revisao/2026-12-17_rastreabilidade_v02.md`. Resumo:

| Assunto | Decisão | ADR |
|---|---|---|
| Sincronização para baixo | Contador transacional, fluxo único, ativação por transação, `scannedThrough` com `txComplete` | 0006 |
| Sincronização para cima | ACK por mensagem; conflito nunca confirmado; sessão; classes de falha; limites; sem "pular" | 0006 |
| Restauração do servidor | Época, marca externa, detecção pelos caixas, relatório da réplica, fatos sem FK | 0006, 0022 |
| Banco de caixa restaurado | Nunca volta a emitir; reprovisionar; importar fatos | 0019 |
| Séries | Por modelo e por encarnação; diário de provisionamento; nunca "série livre"; um dono | 0007, 0019 |
| Ciclo fiscal | Máquinas separadas; ação fiscal externa única; documento canônico; duplicidade ≠ confirmação | 0008 |
| NF-e | Pelo servidor; cópia externa confirmada antes de transmitir | 0008 |
| Tributação | Regime no conjunto; fim derivado; redeterminação na finalização; casos (a)/(b) | 0009 |
| Normas fiscais | Matriz normativa versionada, não configurável | 0021 |
| Dinheiro | `_pct4`; rateio por maiores restos; `checked` | 0004 |
| Pagamento | `payment_started_at`; conferência na retomada; estorno registrado; venda paga não é abandonada | 0008 |
| Versões | Leitura de todas as versões; emissão negociada; janela de volta; manifesto assinado | 0011, 0018 |
| Migração | Restrições por origem; nada inventado; carga só por inserção; identidade por conteúdo; quatro relatórios | 0015, 0023 |
| Código | Um contexto por banco; fronteira por tipo; efeitos depois do commit | 0005, 0014 |
| Escopo | Função ausente não tem chave de configuração; matriz de escopo | `ARCHITECTURE.md` §9 |

## 2. Decisões do usuário

**Decididas até aqui: D6 e U3** (`REQUIREMENTS.md`, REG-05); as demais continuam abertas. As recomendações são do arquiteto e do revisor; a decisão é do usuário. A coluna "Até decidir" é sempre a opção mais segura. **Recusar uma proposta nunca ativa automaticamente uma alternativa menos segura**: os fundamentos acordados (por exemplo, o hash de gestão nunca é replicado; nenhuma chave que decifre backup real fica no servidor) continuam valendo, e a solução é reavaliada.

As decisões e pendências deste documento **não bloqueiam tudo**: cada uma bloqueia a parte afetada e a entrada em produção, não a implementação das partes independentes.

| # | Decisão | Recomendação | Até decidir, o desenho faz | Se a resposta for "não" |
|---|---|---|---|---|
| D1 | Backup na nuvem a cada hora no expediente, com retenção curta (48 h) | Sim, se a banda e as cotas permitirem (F10) | Só cópia noturna na nuvem. Na **perda da loja inteira**, perde-se até ~24 h de **tudo o que só existia na loja**: vendas, pagamentos, XML e movimentos dos caixas, além de cadastros (`BACKUP_RECOVERY.md` §1) | Fica assim, documentado |
| D2 | Cópia desconectada, cifrada, fora da loja | Semanal | Sem cópia desconectada; defesa contra ransomware só pela lixeira e pelo histórico dos drives | Risco maior de ransomware aceito por escrito |
| D3 | Senha de gestão separada da senha de caixa | Sim | Separada (é o padrão seguro) | O hash de gestão **continua não replicado** (fundamento acordado, USR-003). A solução é reavaliada, por exemplo: quem administra não opera caixa |
| D4 | Aceitar que, numa volta ao legado, os relatórios do legado fiquem sem o período do sistema novo (o período fica no novo e no pacote) | Aceitar | Procedimento de volta como descrito (`MIGRATION_SPEC.md` §9.3) | Seria preciso escrever vendas no `SMercado`, o que o ADR-0016 rejeita; reabrir a discussão |
| D5 | O sistema não oferece opção de omitir documento fiscal obrigatório | Confirmar | Toda venda concluída tem documento (FIS-005) | Só com hipótese legal de dispensa trazida pelo contador, como requisito novo |
| D6 | Senha de 6 caracteres para o Operador, aceitando o risco de força bruta num disco roubado, com as condições já escritas em `SECURITY.md` §5 e no ADR-0010 (funções mínimas do papel, recusa de senha trivial, criptografia de disco ou ausência documentada), sem exigência nova | **Decidida: sim** (`REQUIREMENTS.md`, REG-05). Arquiteto e revisor concordavam | — (USR-003 já traz o mínimo de 6 para o Operador) | — |
| D7 | Teste mensal de restauração semiautomático, com a chave do usuário fora do servidor (substitui U5) | Sim | Só a conferência sem decifrar (prova integridade, não restauração) | **Sem teste de restauração do backup real**, como risco declarado; a solução é reavaliada. Chave no servidor não é alternativa (`BACKUP_RECOVERY.md` §5) |
| D8 | Sem API fiscal de reserva por enquanto (substitui U1) | Não contratar inicialmente | Sem API; a porta fiscal permite incluir depois | Novo adaptador (Focus NFe), série própria, teste mensal |
| U1 | → substituída por D8 | — | — | — |
| U2 | Servidor: PC atual (que hoje também é o caixa 2) ou mini PC novo? Windows 11 ou Linux? | Separar servidor e caixa | Código portável; metas medidas com as duas funções juntas | Só o roteiro de instalação e as medições |
| U3 | Repositório: GitHub privado com Actions? | **Decidida:** GitHub com Actions, em repositório **público** (REG-03, REG-05 e REG-06) | — | — |
| U4 | Canal dos alertas no celular: e-mail, Telegram ou ntfy? | — | Painel de saúde + e-mail do monitoramento | Adaptador de alerta |
| U5 | → substituída por D7 | — | — | — |
| U6 | Contas de Google Drive e OneDrive da loja, com verificação em duas etapas | — | Não há backup na nuvem sem elas; a etapa 2 fecha com destinos de teste (`IMPLEMENTATION_PLAN.md` §4.4) | Bloqueia o ensaio de restauração (E5-03) e a entrada em produção |
| U7 | Prazo para anonimizar cliente sem movimento (LGPD), sem tocar nos documentos fiscais | — | Nada é anonimizado automaticamente | Rotina de anonimização |
| U8 | Quem guarda a chave de assinatura das versões e onde fica a cópia fora de linha | O usuário, separada do kit da loja | Requisito em `DEPLOYMENT.md` §4 | — |

### 2.1 Governança (G1 a G6)

Escolhas de processo de `GOVERNANCE.md`. **Todas decididas como recomendado em 17/12/2026** (`REQUIREMENTS.md`, REG-05); a governança está em vigor. A G5 foi revista no REG-06: repositório público em vez do GitHub Pro.

| # | Decisão | Recomendação | Se a resposta for "não" |
|---|---|---|---|
| G1 | Os PRs entram no `main` pelas regras da classe de risco, **sem aprovação do usuário PR a PR**. O usuário autoriza cada etapa, decide produto e risco, aceita cada etapa e aprova cada versão para a loja. A REV54 pede aprovação por versão ("Você aprova cada versão"), não por PR | **Decidida: sim** (REG-05) | O usuário aprova no GitHub cada PR B e C, depois do parecer (um clique por PR); a classe A segue G2 |
| G2 | PR de classe A integrado com CI verde, revisado pelo IAreview depois, em lote | **Decidida: sim** (REG-05) | PRs A também esperam a revisão (em lote) antes de integrar: mais espera, mesmo resultado |
| G3 | Parecer de PR B vai direto ao IAexec, que integra se APROVADO; o IAlead recebe só os pareceres C, as escalações e as divergências. Ajusta o fluxo literal do REG-03 ("encaminha seu parecer ao Claude") para poupar o Claude nas tarefas comuns | **Decidida: sim** (REG-05) | Todo parecer vai ao IAlead, que decide cada integração: um passo a mais e mais uso do Claude por PR |
| G4 | Repositório com CI no GitHub Actions: Linux em todo PR; Windows nos PRs B e C, no `main` e no noturno; custo medido no E0-06a (substitui a parte pendente de U3). Repositório privado só teria proteção do `main` em plano pago: ver G5 | **Decidida: sim** (REG-05), num repositório público (REG-06) | `verify.ps1` à mão, com o resultado colado no PR: prova que depende do relato do executor, o problema que a governança quer evitar |
| G5 | Plano e credenciais (`GOVERNANCE.md` §17, item 2): **GitHub Pro ou superior**, porque no GitHub Free repositório privado não tem proteção de branch nem *rulesets*; o usuário é o único administrador e administra pelo navegador; proteção do `main` sem exceção para administrador; **cada agente usa credencial própria sem a permissão Administration** (token fino para o OpenCode e outro para o Claude Code), e a conta do usuário não fica autenticada no ambiente dos agentes; o conector do ChatGPT só neste repositório, sem Administration; conferência no E0-06a | **Revista no REG-06:** sem plano pago; repositório **público**, com a proteção do `main` gratuita. Credenciais como recomendado (REG-05) | Sem plano pago: repositório público (expõe especificação e código) ou `main` sem proteção técnica (a integração vira regra escrita, e o CI deixa de ser barreira). Outro arranjo de credenciais serve se nenhum agente conseguir desligar a proteção |
| G6 | O Claude executa nas exceções de `GOVERNANCE.md` §14 sem pedir caso a caso, com teto orientativo de ~10% dos PRs por etapa, informado na retrospectiva | **Decidida: sim** (REG-05) | Cada uso pede autorização do usuário: uma pergunta a mais por caso |

## 3. Confirmações operacionais da loja

| # | Pergunta | Até a resposta | Impacto |
|---|---|---|---|
| L1 | Para que serve o item "PRODUTOS DIVERSOS"? | Não existe no v1 (ITM-014) | Fluxo de item não cadastrado com classificação fiscal |
| L2 | Vendas sem documento fiscal (38% em 2026): como ficam? (com o contador) | Toda venda concluída tem documento (VEN-014, FIS-005) | Entender o histórico; não muda o v1 sem D5 |
| L3 | Há clientes com CNPJ (restaurantes, revenda)? Alguma venda exige NF-e na hora? | NF-e pela gestão, sem contingência | Nota com CNPJ; contingência de NF-e |
| L4 | Estoque: contagem antes da virada ou começar sem controle? | Sem saldo migrado (MIG-23) | Módulo `Inventory` na virada |
| L5 | Vai usar fiado, contas a pagar, entrada de notas? | Fora do v1 | Módulos `Finance`, `Purchasing` |
| L6 | Como o PIX é lançado hoje? | PIX como forma própria, confirmação manual (PAG-007) | Integração futura |
| L7 | Cheque, preço a prazo, vasilhame ainda são usados? | Fora do v1 | PAG-002, ITM-012, `Containers` |
| L8 | Qual maquininha de cartão? | Lançamento manual (PAG-006) | Integração TEF/POS |
| L9 | Como o dinheiro do caixa é conferido hoje? Turno é necessário? | `Tills` fora do v1 (proposta) | Módulo `Tills` na virada |
| L10 | Como os produtos de balança são pesados no caixa e qual o formato da etiqueta das balanças Toledo MGV? | Formato configurável (ITM-002, ITM-003) | Configuração inicial e testes |
| L11 | ~~O PC servidor é também o caixa 1?~~ **Respondido [FATO, R3]: é o caixa 2.** O caixa 3 foi desativado? | Funciona nos dois casos | Plano de instalação |
| L12 | **Novo.** No caixa 1, turno, sangria e suprimento também não são usados? (No caixa 2, último uso em 06/10/2017.) Basta a confirmação da loja, ou uma cópia do `TMercado` do caixa 1 que já exista; backup novo só na preparação da virada (`REQUIREMENTS.md`, REG-04) | `Tills` fora do v1 se confirmado | Matriz de escopo |
| L13 | **Novo.** Na tela de produto, a loja quer ver markup ou margem? (CAD-008) | Mostra os dois | Tela |
| L14 | **Novo.** Como a loja faz devolução depois da venda hoje? (com o contador, C13 deste documento) | Procedimento temporário a definir | Matriz de escopo; função futura |
| L15 | **Novo.** Funções essenciais da matriz de escopo: consulta de preço, reimpressão, troca de operador, exportação CSV. E: **o legado envia preços às balanças etiquetadoras?** Se sim, é bloqueante para a virada | Proposta em `ARCHITECTURE.md` §9 | Escopo do v1; exportação mínima ou procedimento substituto |

## 4. Validações do contador

**Atenção aos nomes:** os itens C1 a C14 desta seção são perguntas ao contador. Os **critérios de conferência da migração** também se chamam C1 a C13, mas ficam em `MIGRATION_SPEC.md` §7. Nesta especificação, as perguntas ao contador aparecem sempre como **[CONTADOR: Cn]** ou com "contador" ao lado; os critérios da migração, como "critério Cn" ou ao lado de `MIGRATION_SPEC.md`. (A coincidência vem da v0.1; os IDs foram mantidos para não quebrar a rastreabilidade.)

| # | Pergunta | Até a resposta | Impacto |
|---|---|---|---|
| C1 | Revisar a regra fiscal por NCM e as exceções; aprovar perfis em lote | Versão de regras 0 em rascunho, não publicável | Condição para a produção |
| C2 | Prazos em SP: transmissão da contingência, cancelamento, cancelamento por substituição, inutilização | Matriz normativa com valores marcados "a confirmar"; produção bloqueada sem eles | `FISCAL_SPEC.md` §13 |
| C3 | Faixa de séries do sistema novo, evitando por modelo as do legado (NFC-e 0, 1, 2; NF-e 2 e contingência) e as faixas reservadas pela legislação | **Faixa não fixada** (a proposta "11 a 49 / 50" da v0.1 foi retirada até a confirmação) | Numeração |
| C4 | Código `tPag` do fiado e tipo de vale (refeição ou alimentação) | Códigos do legado | PAG-003 |
| C5 | ICMS-ST retido com CSOSN 500 na NFC-e | Campos opcionais na regra | Montagem do XML |
| C6 | Data de obrigatoriedade de IBS/CBS para o Simples | Campos prontos; versão de regras com vigência | Publicação de nova versão |
| C7 | Limite de valor da NFC-e e identificação do consumidor acima de certo valor | Matriz normativa | FIS-002 |
| C8 | Produto novo: precisa da aprovação do contador antes de vender? | Exigir aprovação (CAD-006) | Rotina da loja |
| C9 | SPED sai do sistema ou o contador cuida? | Fora do v1 | Módulo novo |
| C10 | Via adicional impressa em contingência é exigida em SP? | Não imprime | DANFCe |
| C11 | **Novo.** Em que hipóteses a NF-e substitui a NFC-e (o revisor citou a Portaria SRE 53/2026, **não verificada**)? Que comportamento ter nos casos (a) e (b) de regra antiga × inválida? | NF-e só pela gestão; casos (a)/(b) como em `FISCAL_SPEC.md` §3.6 | FIS-003, TRI-008, relação `replaces` |
| C12 | **Novo.** Leiaute, XSD e notas técnicas vigentes, com início e fim; normas citadas pelo revisor (Portaria SRE 40/2024, RC 34105/2026, Portaria SRE 53/2026, NTs de 14/12/2026), **não verificadas** por esta especificação | Matriz normativa sem esses valores; produção bloqueada sem eles | Conteúdo da matriz normativa |
| C13 | **Novo.** Procedimento temporário de devolução depois da venda (com L14) | Sem função de devolução | Matriz de escopo |
| C14 | **Novo.** Procedimento para número `Superseded` que "não consta", se a cerca de inutilização (HML-3) não se comprovar | Pendência explícita, visível, sem ação automática | `FISCAL_SPEC.md` §7.3 |

## 5. Hipóteses que dependem de homologação fiscal

Cada item é um teste de `Mercado.Fiscal.Homologation.Tests` (`FISCAL_SPEC.md` §12). **Enquanto não for comprovado, o desenho não depende dele.**

| # | Hipótese | Se comprovada | Se não comprovada |
|---|---|---|---|
| HML-1 | O `nfeProc` pode ser recomposto a partir do XML assinado guardado e do `protNFe` devolvido pela consulta | Recuperação da NF-e pela cópia confirmada + consulta | Recuperação depende de o `nfeProc` ter entrado na cópia externa depois da autorização; RPO da NF-e passa a ser o da cópia pós-autorização |
| HML-2 | O cNF derivado por HMAC é conforme ao MOC e às NTs vigentes | ADR-0020 pode ser adotado | ADR-0020 rejeitado; geração convencional |
| HML-3 | A SEFAZ-SP recusa inutilizar número já autorizado **e** recusa autorizar número inutilizado (cerca) | Reconciliador inutiliza o `Superseded` que não consta | Pendência explícita + procedimento C14 |
| HML-4 | Tolerância de `|q × vUnCom − vProd|` para etiqueta com preço embutido | Valor na matriz normativa | Arredondamento da quantidade ajustado; teste com casos reais sintéticos |
| HML-5 | Evento de cancelamento por substituição da NFC-e: disponível na biblioteca, ordem em relação à transmissão do documento de contingência, prazo | Fluxo do `FISCAL_SPEC.md` §7.1 | Decide a troca de biblioteca (DFe.NET, ACBrLib) |
| HML-6 | Resposta de duplicidade e consulta de evento permitem correlacionar chave, tipo, sequência e protocolo | Confirmação por consulta correlacionada | A ação fica `Uncertain` até resolução manual |

## 6. Fatos a conferir e provas técnicas

| # | Fato ou prova | Como conferir |
|---|---|---|
| F1 | Validade do certificado A1 da loja | O usuário confere no PC da loja (sem enviar o arquivo a ninguém) |
| F2 | XML do SAT de 2021 a 2023 e parte de 2024 e 2025 | Procurar nos caixas, na pasta do SBO Fiscal |
| F3 | Especificação dos PCs dos caixas (processador, RAM, disco, edição do Windows) | Levantamento na loja; define o PC de referência |
| F4 | Edição do Windows dos caixas permite criptografia de disco? | Idem (USR-011) |
| F5 | Unimake.DFe cobre consulta de evento, cancelamento por substituição, contingência e IBS/CBS | Teste de homologação |
| F6 | Velopack atende os requisitos de atualização (assinatura, servidor local, anéis, volta, interrupção) | Prova de conceito no início da implementação |
| F7 | Autenticação integrada do Npgsql (SSPI e *peer*) | Prova de conceito na etapa 2 |
| F8 | **Novo.** ESC/POS, balança e porta serial no Linux | Prova de conceito na etapa 0 |
| F9 | **Novo.** Tamanho do backup e crescimento | Medição no período de sombra |
| F10 | **Novo.** Banda de upload da loja suporta a cópia horária (D1) | Medição na loja |
| F11 | **Novo.** Credencial de nuvem sem poder de apagar nos drives escolhidos | Prova com o `rclone` |
| F12 | **Novo.** FTS5 com EF Core e Microsoft.Data.Sqlite | Prova de conceito na etapa 0 |
| F13 | **Novo.** Tamanho real de uma venda grande com XML comprimido (lote até 256 KB; teto da mensagem isolada de 8 MB a confirmar, `SYNC_PROTOCOL.md` §2.1) | Medição com dados sintéticos |

## 7. Hipóteses de desenho

| # | Hipótese | Onde aparece | Se for falsa |
|---|---|---|---|
| H1 | ~~O PC servidor é também o caixa 1~~ **Refutada [FATO, R3]:** é o caixa 2 | `ARCHITECTURE.md` §4 | Nada muda no código; metas medidas com servidor e caixa juntos |
| H2 | Os tempos de resposta da SEFAZ permitem a meta de 3 s + SEFAZ | `TESTING.md` §9 | Ajustar tempo-limite e metas |
| H3 | O volume continua na ordem de 4 mil vendas por ano | `DATA_MODEL.md` §6 | Revisar retenção e índices |
| H4 | Produto de balança é sempre pesado no caixa ou lido por etiqueta | ITM-003 | Ajustar permissão de peso manual |
| H5 | 4 GB de RAM e SSD bastam no caixa | `TESTING.md` §9 | Trocar PC ou reduzir a réplica |
