# Instalação, atualização e volta de versão

Versão 0.2 · 17/12/2026 · Consolidada após a revisão independente (rodadas R1 a R3). Decisões em [ADR-0011], [ADR-0018] e [ADR-0019].

## 1. Ambientes

| Ambiente | Onde | Para quê | SEFAZ |
|---|---|---|---|
| Desenvolvimento | PC do usuário e CI | Código e testes | Simulador |
| Homologação fiscal | PC de caixa **de teste** (reserva do mesmo modelo, ou o hardware novo antes de entrar em produção), nunca um PC que roda o legado | Teste da biblioteca, dos aparelhos e de corte de energia | Homologação |
| Sombra | Servidor de teste | Migração diária e comparação com o legado | Nenhuma |
| Produção | Servidor e caixas da loja | Operação | Produção |

O ambiente fiscal (homologação ou produção) é uma configuração do servidor e de cada caixa, com séries e CSC próprios. O caixa mostra uma faixa visível quando está em homologação.

## 2. Servidor

- **Sistema:** Windows 11 ou Linux **[PENDENTE: U2 — PC atual ou mini PC novo; sistema]**. O código não depende de um ou de outro. O PC servidor de hoje também é o caixa 2, o de maior movimento **[FATO, R3]**; se continuar assim, as metas de desempenho são medidas com as duas funções juntas.
- **PostgreSQL:** versão major fixada na instalação, escolhida entre as suportadas pela Supabase naquele momento, para a ida à nuvem ser uma restauração simples **[ADR-0002]**. Escuta só em `localhost`; autenticação integrada (`SECURITY.md` §3).
- **Mercado.Server:** publicado como executável autocontido do .NET 10; roda como serviço do Windows (`UseWindowsService`) ou unidade do `systemd` (`UseSystemd`), com reinício automático.
- **Ferramentas externas:** `pg_dump`/`pg_restore` (da instalação do PostgreSQL), `age` e `rclone`, em versões fixadas e conferidas por resumo no instalador.
- **Nobreak** com desligamento ordenado configurado **[REV54]**.
- Roteiro: `deploy/server/README.md` (instalação do zero) e `deploy/runbooks/restaurar-servidor.md`.

## 3. Caixa

1. Instalar o app (pacote do servidor da loja).
2. Instalar o certificado A1 no repositório da máquina e informar o CSC na tela de administração, que grava no armazenamento protegido.
3. Cadastrar o caixa com o **arquivo de cadastro em pendrive** ou com o **código digitado de 20 caracteres + código de uso único** (`SECURITY.md` §6). O servidor grava o cadastro e a série no diário de provisionamento, confirma a cópia externa e só então entrega: identidade, encarnação, número, **série de NFC-e própria** e o pin completo do certificado TLS.
4. Registrar no cadastro do caixa se o disco tem criptografia; se não tiver, a ausência fica documentada (USR-011).
5. Configurar e testar aparelhos (porta da balança, impressora, gaveta) pela tela de diagnóstico; impressão de teste.
6. Baixar a cópia completa dos cadastros.
7. Venda de teste em homologação, quando for o caso.

**Troca de PC ou banco do caixa corrompido:** sempre **terminal novo e série nova**; o banco antigo (ou a cópia local) serve só de fonte de importação dos fatos que não subiram (`BACKUP_RECOVERY.md` §8) [ADR-0019]. O PC antigo é aposentado na gestão e retirado fisicamente.

O mesmo app instalado no escritório roda em modo gestão; o modo é escolhido na instalação e só muda com permissão de administrador.

## 4. Atualização automática [ADR-0018]

**Requisitos (decididos):**

- O pacote vem do servidor da loja, não da internet, para os caixas não dependerem de serviço externo; o servidor busca as versões publicadas.
- Pacotes **assinados** e **manifesto de versão assinado com Ed25519** (versão, resumos dos pacotes, `min_app_version`, versões de mensagem emitidas, se a versão abre a janela de volta). O app confere a assinatura antes de instalar; pacote adulterado é recusado e gera alerta.
- **A chave privada de assinatura fica só com o usuário**, no papel de quem publica as versões, com cópia própria fora de linha. Não fica no servidor, no CI sem proteção, nem no kit de recuperação da loja. A chave pública vai embutida no app.
- **Anéis:** cada caixa pertence a um anel (`piloto` ou `estavel`). Versão nova vai para o piloto; o estável recebe só depois de aprovação na gestão.
- Atualização só com o caixa ocioso (sem venda aberta e com a fila fiscal sem incertos), de preferência na abertura do dia.
- Volta de versão = reinstalar o pacote anterior, que continua guardado. **Nunca** restaura o banco do caixa (o esquema é aditivo, `CONTRACTS.md` §6).
- Antes de atualizar, o caixa faz uma cópia local do SQLite **pela API de backup**, marcada `backup_copy` (nunca volta a ser banco de produção).
- Uma atualização interrompida no meio volta à versão instalada antes; o banco só é migrado depois de o pacote novo estar íntegro (prova F6).

**Ferramenta:** Velopack é a candidata (código aberto, funciona com Avalonia em Windows e Linux, atualização por diferença). **[A VALIDAR no início da implementação:** assinatura, servidor local de pacotes, anéis e instalação de versão anterior.] Se não atender, um atualizador próprio simples, com os mesmos requisitos.

## 5. Processo de versão

1. Mudanças entram no ramo principal só por PR com verificação completa, revisão e integração conforme a classe de risco (`GOVERNANCE.md` §4.3 e §6). A aprovação do usuário é por **versão** (item 4) **[REV54]**, não por PR.
2. Versão candidata: verificação completa + testes de desempenho + roteiro de aceitação reduzido no ambiente de homologação.
3. `CHANGELOG.md` em português simples, com o que muda para quem usa.
4. O usuário aprova a versão.
5. Ordem de implantação:
   1. backup do servidor;
   2. servidor (migrações do PostgreSQL rodam antes de a API nova subir; se falharem, a API anterior continua);
   3. caixa piloto, num dia de movimento normal;
   4. demais caixas no dia útil seguinte, se o piloto não tiver problema.

## 6. Volta de versão

**Janela de volta:** a partir da instalação de uma versão, por **uma versão + 14 dias**. Enquanto a janela estiver aberta:

- a versão nova **grava só formatos e estados que a anterior entende** (mensagens na versão combinada no aperto de mão, colunas que a anterior lê, estados que a anterior conhece);
- ativar algo incompatível é **ação administrativa explícita** (`release.admin`), que avisa "isto encerra a volta simples para a versão anterior" e fica auditada. Depois dela, voltar a versão deixa de ser só reinstalar.

| Parte | Como | Por que é seguro |
|---|---|---|
| Servidor | Reinstalar o executável anterior. **Nunca restaurar o banco para voltar de versão** | Migrações em duas fases; dentro da janela, a anterior funciona sobre o esquema e os dados novos [ADR-0011] |
| Caixa | Reinstalar o pacote anterior | Esquema do SQLite só aditivo; o banco guarda `min_app_version`; a fila guarda os bytes e a versão de cada mensagem; o servidor lê todas as versões publicadas |
| Migração destrutiva do servidor (fase de contração) | Só depois de fechada a janela e de a versão anterior estar fora de uso em todos os caixas; com backup imediatamente antes | Nunca no mesmo pacote de uma mudança funcional |

## 7. Monitoramento e rotina

- **Painel de saúde** (gestão): caixas (versão, última sincronização, fila pendente, contingências, espaço em disco, diferença de relógio), backups (último sucesso por destino), certificado (dias para vencer), IBPT (versão e vigência), erros recentes.
- **Alertas** **[REV54]:** erro num caixa, caixa sem sincronizar há mais de 1 hora, backup que falhou, disco enchendo, cota de nuvem acima de 80%, certificado vencendo em 30 dias, contingência pendente perto do prazo, quarentena ou conflito de encarnação na sincronização, documento fiscal em conflito, NF-e sem cópia externa confirmada, caixa sem a última regra publicada, teste de restauração atrasado, menos de 10 séries livres na faixa, quebra da corrente de auditoria. **[PENDENTE: U4 — canal: e-mail, Telegram ou ntfy]**.
- **Rotina [REV54]:** atualizar sistema operacional e PostgreSQL uma vez por mês, depois do fechamento e depois de um backup; atualizar tabelas fiscais (NCM, CEST, IBPT) por script; olhar o painel uma vez por semana; teste de restauração semiautomático uma vez por mês, com a chave do usuário fora do servidor **[DECISÃO: D7]**; cópia desconectada semanal **[DECISÃO: D2]**.

## 8. Virada e volta ao legado

Passo a passo em `MIGRATION_SPEC.md` §9 e nos roteiros `deploy/runbooks/virada.md` e `deploy/runbooks/voltar-ao-legado.md`.
