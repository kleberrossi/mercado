# Backup e recuperação de desastres

Versão 0.2.2 · 17/12/2026 · Consolidada após a revisão independente (rodadas R1 a R3), corrigida na revisão de coerência R4 e nos ajustes finais do CD04 (`CHANGELOG.md`). Decisões em [REV54], [ADR-0006], [ADR-0012] e [ADR-0019].

> **Decisões do usuário** que este documento propõe e que ainda **não foram aprovadas** estão marcadas **[DECISÃO: Dn]** e listadas em `OPEN_QUESTIONS.md` §2.

## 1. Metas por cenário

A perda máxima (RPO) depende de **onde** a cópia mais recente sobreviveu. Por isso as metas são por cenário, e não um número único. **Os valores de "~1 h" e "~24 h" são metas com envios bem-sucedidos, não limites incondicionais:** se envios falharem, o RPO real é a idade da última cópia externa **confirmada**, que o painel de saúde mostra por destino, com alerta (correção v0.2.1, R4 CD02).

| Dado | Cenário | RPO | RTO (meta inicial) |
|---|---|---|---|
| Vendas, pagamentos, documentos fiscais, XML e movimentos dos caixas | Perda do servidor (qualquer causa), **com o caixa de origem íntegro** | **Zero** (reenvio, `SYNC_PROTOCOL.md` §4) | A venda nunca para; servidor em até 4 h |
| Idem | Caixa perdido antes de enviar | O que não subiu: segundos com rede normal (alerta depois de 1 h sem enviar), mais a venda em andamento (`SYNC_PROTOCOL.md` §2.1) | Caixa novo em até 1 h, como terminal novo [ADR-0019] |
| Idem | **Perda da loja inteira** (servidor, disco de backup e caixas juntos: incêndio, roubo, ransomware que alcança a rede) | Até o **último backup externo íntegro e disponível**: meta de ~1 h com a cópia horária **[DECISÃO: D1]**; ~24 h (cópia noturna) sem ela | Servidor e caixas novos; dias |
| Cadastros, preços, regras e usuários | Disco do servidor com defeito, disco de backup inteiro | Último backup local (meta: ~1 h no expediente) | Junto com o servidor |
| Idem | Servidor e disco de backup perdidos juntos | Último backup externo íntegro e disponível: meta de ~1 h com D1, ~24 h sem | Idem |
| Alocações de série e cadastros de terminal | Qualquer, **desde que ao menos uma cópia confirmada do diário de provisionamento sobreviva** | **Zero**: o diário é confirmado fora do servidor antes de cada entrega (`FISCAL_SPEC.md` §4.2) | — |
| Idem | Todos os destinos do diário destruídos | **Perda residual declarada.** Alocação e cadastro ficam congelados até haver evidência (caixas relatando séries e encarnações, documentos na SEFAZ); nunca se aloca por estimativa | — |
| NF-e emitida pelo servidor | Perda do servidor, com a cópia extraordinária sobrevivente | **Identificação fiscal** (número, chave, XML assinado): zero a partir da cópia confirmada antes da transmissão. **Protocolo e XML autorizado:** pela consulta e recomposição do `nfeProc` **[HOMOLOGAÇÃO: HML-1]**; se HML-1 não se comprovar, dependem da cópia enviada depois da autorização (RPO dessa cópia). **Eventos posteriores** (cancelamento, carta de correção) e a **venda da gestão** ligada à nota: RPO do backup do servidor | — |

Identificar um documento fiscal (saber que o número existe e qual é a chave) não é o mesmo que recuperar a venda, os pagamentos ou os eventos posteriores. As metas de tempo são medidas no ensaio de restauração (§8), que inclui a perda da loja inteira.

## 2. O que entra no backup do servidor

Tudo sai **da mesma foto** do banco: uma conexão exporta a foto (`pg_export_snapshot()`), o `pg_dump --snapshot=<id>` e a exportação de XML usam essa foto, e o manifesto é calculado nela.

1. `pg_dump` do banco inteiro, formato personalizado (`-Fc`).
2. XML fiscais exportados em `xml/AAAA/MM/<chave>.xml`.
3. Configurações exportadas (sem segredos) e versão instalada.
4. **Manifesto interno:** época, versão do formato, contagens e totais de controle, `change_seq` máximo, `watermark` por caixa, cabeça da corrente de auditoria, maior série alocada, SHA-256 de cada arquivo.

Tudo vira um pacote cifrado com `age` para **duas chaves públicas** (dona da loja e usuário) [ADR-0012]. O servidor **não tem** chave privada.

**Manifesto externo, sem dado pessoal:** em cada backup, um arquivo pequeno à parte, com data, época, `change_seq`, `watermark` por caixa, cabeça da corrente de auditoria, maior série alocada, o SHA-256 do pacote e **o SHA-256 do manifesto externo anterior** (encadeamento). Fica nos mesmos destinos. Serve para conferir o pacote sem decifrá-lo, para detectar backup restaurado fora de ordem e para ancorar a auditoria (`SECURITY.md` §7).

**O manifesto não é assinado** (correção v0.2.1, R4 CD08). Uma assinatura feita com chave guardada no servidor não protege contra quem já controla o servidor, e a chave de assinatura das versões (`DEPLOYMENT.md` §4) não é usada para isso. O valor do manifesto vem de **onde ele está**: as cópias já enviadas ficam em destinos que o servidor não consegue apagar (credencial sem poder de apagar, histórico de versões) e na cópia desconectada. Quem reescrever a história precisa alterar também essas cópias, e a quebra do encadeamento aparece na conferência mensal (§5), feita fora do servidor.

**Resumo conferido não é prova de restauração.** A conferência do §4 prova que o arquivo chegou íntegro e na ordem certa; só a restauração do §5 prova que ele restaura.

**Artefatos extraordinários** (enviados fora do horário do backup, cada um no momento em que é criado):

- **Diário de provisionamento** (`FISCAL_SPEC.md` §4.2): cada entrada nova é enviada antes da entrega ao caixa; o diário inteiro também entra em cada backup.
- **Cópia da NF-e antes da transmissão e depois da autorização** (`FISCAL_SPEC.md` §11).

Os dois seguem **a mesma política dos backups**: cifrados com `age` para as duas chaves públicas (o XML da NF-e tem dados do destinatário), envio com confirmação de resumo no destino, as mesmas retenções do §3, inclusão na **cópia desconectada** (que leva o diário inteiro e todos os XML extraordinários ainda não cobertos por um backup completo) e inclusão no **ensaio de perda da loja inteira** (§8).

## 3. Quando e onde

| Destino | Frequência | Retenção |
|---|---|---|
| Disco do servidor (pasta separada, idealmente outro disco) | A cada hora no expediente + completo à noite | 7 dias |
| **Nuvem, cópia horária** (o pacote cifrado da hora) **[DECISÃO: D1]** | A cada hora no expediente | 48 h |
| Google Drive (conta da loja) | Toda noite | 30 dias + 1 por mês por 5 anos |
| OneDrive (conta da loja) | Toda noite | 30 dias + 1 por mês por 5 anos |
| **Cópia desconectada** (HD externo ou pendrive guardado fora da loja) **[DECISÃO: D2]** | Toda semana | 8 semanas |

- `rclone copy`, nunca `sync`. A rotina de limpeza só apaga arquivos com o padrão de nome do backup e fora da retenção, e registra o que apagou.
- **Credencial da nuvem sem poder de apagar**, onde o provedor permitir; quando não permitir, o histórico de versões e a lixeira do drive ficam ligados e a cópia desconectada é a defesa contra ransomware.
- Destinos independentes: falha num não impede os outros.
- **Cotas:** o painel mostra o espaço usado em cada destino; alerta em 80%. O tamanho por backup é **[ESTIMATIVA]** e é medido no período de sombra (F9). Com 5 anos de mensais, o plano gratuito dos drives pode não bastar; se não bastar, a decisão de pagar plano ou reduzir retenção é do usuário.

## 4. Conferência automática

- Depois de cada cópia: tamanho e resumo conferidos no destino.
- Falha em qualquer etapa: alerta **[PENDENTE: canal do alerta, U4]** e marca vermelha no painel.
- Todo mês, o servidor baixa o último backup de um dos drives e confere, **sem decifrar**: tamanho, resumo, encadeamento do manifesto externo e coerência com os anteriores (época, `change_seq` e `watermark` não andam para trás dentro de uma época). Isso prova integridade, não restauração (§5).

## 5. Teste de restauração semiautomático **[DECISÃO: D7]**

Um teste 100% automático precisaria de uma chave privada no servidor, o que anula a proteção. Proposta:

- A parte automática é a do §4.
- **Uma vez por mês**, com lembrete, o usuário roda `Mercado.Tools.Admin verify-backup` num PC que não é o servidor, com a chave dele: decifra, restaura num banco temporário, compara os totais com o manifesto e com o manifesto externo, grava o resultado e apaga o banco temporário.
- O resultado aparece no painel de saúde. Mais de 45 dias sem teste = alerta.
- **Não existe alternativa com chave no servidor** (correção v0.2.1, R4 CD07): uma chave que decifra o backup real no servidor anula a proteção do [ADR-0012], e uma chave de teste que só decifra dados sintéticos não testa o backup real. Se o usuário recusar D7, fica **sem teste de restauração do backup real**, como risco declarado, e a solução é reavaliada.

## 6. Caixa

- O SQLite do caixa recebe uma **cópia local** a cada 15 minutos e ao fechar o app, pela **API de backup do SQLite** (cópia consistente com o app aberto; nunca cópia do arquivo). Ficam as últimas 48 cópias.
- **Toda cópia local é marcada `db_role = 'backup_copy'`** logo depois de feita. O app recusa vender com um arquivo assim.
- **Uma cópia local nunca volta a ser o banco de produção.** Ela serve só como **fonte de importação** dos fatos que não subiram, no procedimento do [ADR-0019] (§8). Restaurar e continuar emitindo reabriria números já usados.
- **[RECOMENDADO]** Se houver pendrive ou segundo disco no caixa, a cópia vai para lá.
- A defesa principal do caixa é o envio a cada venda.

## 7. Kit de recuperação e guarda das chaves

- **Kit de recuperação** (papel e/ou gerenciador de senhas pessoal, guardado fora da loja): as duas chaves privadas `age`; o identificador da instalação; a lista dos destinos e das contas; o segredo de derivação do cNF, se o [ADR-0020] for adotado; o roteiro de restauração. **Não contém** certificado nem CSC, que têm procedimento próprio com o contador.
- **A chave privada de assinatura das versões do sistema** (Ed25519, `DEPLOYMENT.md` §4) fica **só com o usuário**, separada do kit da loja.
- Perder as duas chaves `age` = perder o acesso aos backups da nuvem. A geração das chaves inclui uma restauração de teste com cada uma.

## 8. Cenários e procedimentos

Cada cenário tem um roteiro em `deploy/runbooks/`, testado no ensaio antes da virada.

| Cenário | O que fazer | Resultado esperado |
|---|---|---|
| Internet cai | Nada; NFC-e em contingência | Venda normal |
| Rede da loja cai | Nada; caixas vendem sozinhos | Fila esvazia quando volta |
| Servidor quebra (disco, placa) | Instalar o servidor noutro PC; `Mercado.Tools.Admin restore` (gira a época, congela a alocação de séries); os caixas relatam a réplica, reenviam e baixam o snapshot; o administrador reaplica o que a área de recuperação mostrar; confirma os caixas esperados e libera a alocação | Vendas completas; cadastros até a janela do §1 |
| Servidor roubado, incêndio, ransomware | Igual, a partir da nuvem (ou da cópia desconectada), com a chave privada | Idem, com o RPO do cenário |
| NF-e emitida depois do backup | Recuperar pela cópia externa confirmada (XML assinado + chave) e pela consulta de protocolo; se HML-1 falhar, pela cópia pós-autorização | Nenhum número ou chave reutilizado; protocolo e XML autorizado conforme §1 |
| **Perda da loja inteira** | Servidor e caixas novos; restaurar do destino externo mais recente íntegro (ou da cópia desconectada), com a chave privada; ler o diário de provisionamento e os XML extraordinários; reprovisionar todos os caixas (identidades e séries novas); conciliar documentos fiscais com a SEFAZ antes de liberar a alocação | Perda até o último backup externo íntegro (§1); nenhum número fiscal reutilizado. **Ensaiado antes da virada** |
| PC de caixa quebra | Cadastrar o PC novo como **terminal novo, série nova**; se o disco antigo puder ser lido, importar dele os fatos que faltam (recuperação contígua ou importação administrativa, `SYNC_PROTOCOL.md` §2.8 e §2.9); aposentar o terminal antigo (números pendentes: `FISCAL_SPEC.md` §4.3 e §7.3) | Perda só do que não subiu e não pôde ser lido |
| **SQLite do caixa corrompido** | 1. Tentar `sqlite3 .recover` numa cópia do arquivo corrompido. 2. Reprovisionar o caixa (**identidade e série novas**). 3. Importar, do arquivo recuperado e das cópias locais, **só os fatos que o servidor não tem**, com a identidade antiga, pela **importação administrativa de fatos tardios** (`SYNC_PROTOCOL.md` §2.9), porque a identidade antiga está aposentada ou suspeita. Só quando a identidade antiga está íntegra e os envelopes continuam o `watermark` dela o pacote entra pelo caminho normal, como **recuperação contígua** (`SYNC_PROTOCOL.md` §2.8). 4. Aposentar a identidade antiga [ADR-0019] | Nenhum número fiscal reaberto; perda só do que não subiu e não pôde ser recuperado |
| Certificado vence | Alerta 30 dias antes; renovar e instalar | Sem parada |
| Atualização com defeito | Voltar a versão (`DEPLOYMENT.md` §6) | Sem perda de dados |
| Apagamento ou corrupção lógica no banco central | Restaurar o backup anterior num banco de consulta e extrair o que for preciso; restauração completa só se necessário | Decisão caso a caso, registrada |

## 9. Ponto crítico: venda sincronizada e posterior ao último backup

Resolvido pela combinação de: caixa que não apaga nada (SYN-G3), sequência contígua por caixa, época do servidor e marca externa, detecção pelos próprios caixas, fatos sem dependência de cadastro vivo e reenvio automático (`SYNC_PROTOCOL.md` §4). O backup por hora protege o que só existe no servidor; as vendas são protegidas pelos próprios caixas. Testes obrigatórios em `TESTING.md` §7.
