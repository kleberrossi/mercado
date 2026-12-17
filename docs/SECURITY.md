# Segurança, credenciais e privacidade

Versão 0.2.8 · 17/12/2026 · Corrigida na revisão de coerência R4; na v0.2.6, agentes externos e canal na auditoria (ADR-0025); na v0.2.7, D6 aprovada no §5; na v0.2.8, repositório público no §9 (`CHANGELOG.md`) · Consolidada após a revisão independente (rodadas R1 a R3). Decisões em [ADR-0010], [ADR-0012], [ADR-0017], [ADR-0018] e [ADR-0019].

## 1. Regras herdadas (obrigatórias) **[REV54, seção 16 do handoff]**

- Nunca alterar os arquivos originais do legado; trabalhar em cópias.
- Nunca copiar, repetir ou usar a senha `sa` do `MSConfig.ini` nem a do `Backup.ini`; nunca conectar no servidor da loja com elas.
- No sistema novo: um usuário de banco por serviço e nenhuma senha em arquivo de texto.
- Backups com CPF e endereço só por pendrive ou pasta particular; nos drives, sempre criptografados.
- Senhas de operadores não migram; só hash.
- LGPD: cliente com o mínimo que a nota e o fiado usam.
- Nenhuma venda é apagada.
- Certificado digital e CSC: não abrir, não copiar para outros lugares, não enviar a nenhum serviço, **inclusive assistentes de IA**.

## 2. Ativos e ameaças principais

| Ativo | Ameaça | Proteção |
|---|---|---|
| Certificado A1 e CSC | Roubo, vazamento em log ou repositório | Armazenamento protegido do SO; nunca em texto; varredura de segredos no CI |
| Dados de clientes (CPF, telefone) | Vazamento por backup, log ou envio a serviço externo | Mínimo necessário; backup com chave pública; filtro de dados pessoais no envio de erros |
| Vendas e documentos fiscais | Alteração, apagamento | Só acréscimo; gatilhos; usuário sem `DELETE`; auditoria encadeada |
| Banco central | Acesso indevido pela rede da loja | PostgreSQL escutando só em `localhost`; acesso externo só pela API |
| API | Uso por PC não autorizado | Credencial por caixa; sessão por usuário; TLS |
| Backups na nuvem | Leitura por quem invadir a conta; apagamento por ransomware | Criptografia com chave pública; chave privada fora do servidor; contas da loja com verificação em duas etapas; lixeira e histórico dos drives |
| Atualizações do app | Pacote adulterado | Pacotes e manifesto de versão assinados com Ed25519; chave privada só com o usuário, fora do kit da loja [ADR-0018] |
| Banco do caixa | Cópia restaurada ou clonada que volta a emitir | Encarnação, vínculo com a máquina, `db_role`, detecção no aperto de mão [ADR-0019] |
| Diário de provisionamento | Perda junto com o servidor | Cópia externa confirmada antes de cada entrega de série (`FISCAL_SPEC.md` §4.2) |

## 3. Banco de dados

| Usuário do PostgreSQL | Permissões | Usado por |
|---|---|---|
| `mercado_owner` | Dono dos esquemas; só para migrações | Instalador e atualizador, em execução pontual |
| `mercado_api` | `SELECT`, `INSERT`, `UPDATE` nos esquemas dos módulos; **sem `DELETE`** nas tabelas de fato; sem DDL | API |
| `mercado_backup` | Leitura para o `pg_dump` | Tarefa de backup |
| `mercado_report` | `SELECT` no esquema `reporting` | Relatórios (se separados no futuro) |

- **Sem senha em arquivo [ADR-0017]:** no Windows, autenticação SSPI (a conta do serviço do Windows é mapeada para o usuário do banco); no Linux, autenticação `peer` pelo socket local. PostgreSQL só escuta em `localhost`. **[A validar na etapa 2:** suporte do Npgsql à autenticação integrada no Windows do servidor escolhido; alternativa é a senha guardada no armazenamento protegido do SO, nunca em arquivo de texto.]
- Na nuvem, se um dia for (Supabase), a conexão usa a senha do provedor guardada como segredo do ambiente de execução.

## 4. Segredos no caixa e no servidor

| Segredo | Onde fica | Como é lido |
|---|---|---|
| Certificado A1 | Repositório de certificados do Windows (máquina local, chave não exportável); no Linux, arquivo PFX com permissão só do usuário do serviço e senha no armazenamento protegido | `ICertificateProvider` |
| CSC (por ambiente) | Armazenamento protegido | `ICscProvider` |
| Segredo do caixa (credencial da API) | Armazenamento protegido | `ITerminalCredentialStore` |
| Segredo de derivação do cNF (só se o [ADR-0020] for adotado) | Armazenamento protegido + kit de recuperação | Adaptador fiscal |
| Chave privada de assinatura das versões | **Fora da loja**, com o usuário, em cópia fora de linha; nunca no servidor nem no kit da loja | Processo de publicação de versão |
| Chaves públicas do backup | Configuração (não são segredo) | Tarefa de backup |
| Tokens do rclone para Google Drive e OneDrive | Arquivo de configuração do rclone **criptografado** pelo próprio rclone, com a senha no armazenamento protegido | Tarefa de backup |
| Chave de envio de erros (Sentry ou similar) | Configuração; não dá acesso a dados | Monitoramento |

**Armazenamento protegido** = `Mercado.Platform.ISecretStore`: DPAPI com escopo da máquina no Windows; no Linux, arquivo com permissão `0600` do usuário do serviço (ou credenciais do `systemd`). Nenhum segredo vai para variável de ambiente, log, mensagem de erro, banco de dados ou repositório.

**Limite declarado:** DPAPI de máquina e `0600` protegem contra outro usuário comum e contra cópia casual do arquivo; **não** protegem contra quem é administrador ou root na máquina. Por isso operadores usam conta comum do Windows, sem administração.

## 5. Usuários e permissões

- Senha: PBKDF2-HMAC-SHA256 com sal por usuário e iterações calibradas (USR-002); parâmetros gravados com o hash, para poder aumentar depois sem trocar todas as senhas.
- **Sem rede no caixa** [ADR-0010]: o caixa guarda a réplica **só dos usuários de caixa** (Operador e Supervisor), com o hash da **credencial de caixa**. A credencial de gestão nunca sai do servidor; quem tem gestão e também vende tem senha de caixa separada (USR-010) **[DECISÃO: D3]**.
- **Risco declarado (não garantia):** quem roubar o disco de um caixa pode tentar descobrir as senhas de caixa por força bruta, sem o limite de 5 tentativas da tela. Mitigações: hash lento; Supervisor com 10+ caracteres; Operador com 6+ caracteres (D6, `REQUIREMENTS.md`, REG-05); recusa de senhas triviais (USR-009); criptografia de disco exigida, ou a ausência documentada por caixa (USR-011) **[PENDENTE: edição do Windows dos caixas, F4]**; troca de senhas ao perder um caixa.
- Revogação de usuário vale no caixa na próxima sincronização; o servidor marca para revisão as ações feitas depois da revogação por quem já estava revogado.
- **Terminal revogado e conectado** bloqueia venda nova e emissão, preservando os dados para exportação (`SYNC_PROTOCOL.md` §2.6). **Off-line, não há como bloquear:** o caixa não sabe que foi revogado; o controle é físico (retirar o PC).
- **Credencial de terminal perdida:** recuperação só por readoção autenticada e auditada (`SYNC_PROTOCOL.md` §4.4). Readoção não reativa credencial revogada, usuário nem permissão.
- Sessões da gestão: token opaco aleatório, guardado como hash, expira em 12 horas sem uso, revogável.
- Permissões por papel; o v1 cria os papéis `Operador`, `Supervisor`, `Gerente` e `Administrador`, editáveis.
- **Agentes de IA externos** [ADR-0025]: não existem no v1. A permissão é conferida sobre quem age (`Actor`), não sobre uma tela, para que uma credencial de integração possa existir depois, ligada a um usuário responsável e só pela API, sem acesso ao banco e sem porta aberta.

## 6. Rede

- API em HTTPS mesmo na rede local. Certificado próprio gerado na instalação do servidor; o caixa grava a impressão digital dele no cadastro e recusa outro (**certificado fixado**). Não há PKI.
- **Cadastro do caixa, uma das duas formas, escolhida na hora:**
  1. **Arquivo de cadastro em pendrive**, gerado na gestão: endereço do servidor, impressão digital SHA-256 **completa** e código de uso único.
  2. **Código digitado**: 20 caracteres base32 da impressão digital (100 bits), em grupos de 4, mais o código de uso único.
  
  (A v0.1 previa 6 caracteres hexadecimais, só 24 bits: retirado.)
- **Rotação:** o servidor anuncia a impressão digital seguinte pela sincronização, já autenticada; o caixa fixa a atual e a seguinte. Depois da perda do servidor sem o certificado, novo pin só por recadastro (ou readoção) presencial.
- Nenhuma porta aberta no roteador. Acesso de fora da loja, quando existir, por túnel (Tailscale ou Cloudflare Tunnel) **[REV54]**.
- O caixa fala só com a API da loja e com a SEFAZ.

## 7. Auditoria

- O que entra: ver `MODULES.md` §2.9.
- Só acréscimo; cada entrada guarda o resumo da anterior da mesma origem (caixa ou servidor), formando uma corrente. Uma verificação diária recalcula a corrente e alerta se houver quebra.
- **O que a corrente prova e o que não prova:** detecta alteração casual ou acidental no banco. **Não** é prova contra um administrador que reescreva a corrente inteira.
- **Âncora:** a cabeça da corrente de cada origem vai no manifesto externo de cada backup (`BACKUP_RECOVERY.md` §2), em destinos diferentes e na cópia desconectada. O manifesto não é assinado; vale por estar em cópias que o servidor não consegue apagar. Reescrever a corrente passa a exigir também alterar cópias fora da loja.
- Cada entrada grava o canal de origem (caixa, gestão, sincronização, sistema e, no futuro, integração) e a pessoa responsável [ADR-0025].
- A auditoria não guarda senha, CSC, token nem dados de cartão.

## 8. Privacidade (LGPD)

- **Mínimo necessário:** CPF/CNPJ do consumidor só quando ele pede na nota; cadastro de cliente só com o que a nota e o fiado usam; sem nascimento, cônjuge, referências **[REV54]**.
- **Finalidade:** os dados servem à emissão fiscal e, se ativado, ao fiado.
- **Retenção:** dados fiscais pelo prazo legal (5 anos) e além, porque fazem parte do histórico de vendas; cadastro de cliente sem movimento há N anos pode ser anonimizado, sem tocar nos documentos fiscais **[PENDENTE: prazo com o usuário, U7]**.
- **Dados brutos do legado:** as cópias brutas `legacy.*` com CPF, endereço e outros dados pessoais **saem do banco de produção depois do aceite da virada** e ficam só no arquivo cifrado da migração, com as mesmas chaves do backup. O `legacy_archive` guarda o histórico com ligações por id no lugar dos dados pessoais (`MIGRATION_SPEC.md` §5.2).
- **Manifesto externo do backup:** sem nenhum dado pessoal (só contagens, resumos e marcas).
- **Erros enviados para fora** (Sentry ou similar): só tipo do erro, pilha, versão e identificador do caixa. Filtro obrigatório remove CPF, CNPJ, nomes, valores de configuração e o corpo de pedidos. Teste automático confere o filtro.
- **Logs locais:** sem CPF completo (mascarado), sem segredos.

## 9. Regras para agentes de IA e para o repositório

- Nenhum dado real no repositório, nos testes, nos prompts ou em ferramentas externas: nem backup, nem cópia de banco, nem XML fiscal da loja, nem CPF. Testes usam dados sintéticos e CPFs de teste gerados.
- O repositório é público (`REQUIREMENTS.md`, REG-06): nome, cidade, endereço e documentos da loja, assim como dados de clientes e de fornecedores, nunca entram nele. Nos documentos, a loja é só "o mercado".
- Agentes não recebem acesso ao banco de produção, ao certificado, ao CSC ou às contas de backup.
- Varredura de segredos e de padrões de CPF/CNPJ reais em cada PR; arquivos `.pfx`, `.p12`, `.bak`, `.bkp`, `.mdf`, `.ldf` e `.ini` do legado bloqueados no `.gitignore` e na verificação.
- Dependências: versões travadas; verificação de vulnerabilidades conhecidas (`dotnet list package --vulnerable`) na verificação; pacote novo só com justificativa no PR.
