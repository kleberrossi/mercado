# AGENTS.md — regras obrigatórias para agentes de desenvolvimento

Versão 0.3.3 · 17/12/2026 · Ajustada à governança (`docs/GOVERNANCE.md` v1.2, em vigor desde 17/12/2026); na v0.3.3, sem a cidade da loja (repositório público, REG-06).

Este arquivo vale para qualquer agente de IA e para pessoas que escrevem no repositório. O executor padrão é o **IAexec** (OpenCode com DeepSeek); o IAlead (Claude) segue as mesmas regras quando executa. Papéis, fluxo, revisão e integração estão em `docs/GOVERNANCE.md`; aqui ficam as regras de quem escreve. Para o código, este arquivo e os ADRs aceitos prevalecem sobre os outros documentos; se o conflito for real, pare e reporte (§5).

## 1. O que é este sistema

Sistema de caixa (PDV com NFC-e) e gestão de um mercado de bairro no estado de São Paulo. Um app Avalonia (modos caixa e gestão), um servidor ASP.NET Core com PostgreSQL na loja, SQLite em cada caixa. **Vender sem rede e nunca perder venda é a prioridade número um.** Visão geral em `docs/ARCHITECTURE.md`.

## 2. O que ler

1. Este arquivo.
2. A sua ficha em `docs/tasks/LOTE-NN.md`: ela diz exatamente o que ler.
3. Só as seções e regras listadas em "Ler", os ADRs que elas citam e `docs/GLOSSARY.md` para os nomes.

Não leia a especificação inteira para uma tarefa: gasta contexto e não ajuda. Para situar-se, `docs/ARCHITECTURE.md` §2 a §5, `docs/MODULES.md` e `docs/PROJECT_STRUCTURE.md`.

## 3. Proibido (sem exceção)

1. Colocar no repositório, em teste, em log, em prompt ou em ferramenta externa: dados reais da loja (backups, cópias de banco, XML fiscal, CPF, nomes de clientes), certificado digital, CSC, senhas, tokens.
2. Ler, copiar ou usar as senhas dos arquivos `.ini` do sistema antigo; conectar no SQL Server da loja.
3. Alterar arquivos originais do sistema antigo ou seus backups.
4. Apagar ou alterar o **conteúdo de um fato**: vendas, itens, pagamentos, estornos, documentos fiscais, versões de XML, tentativas de ação fiscal, auditoria, movimentos de caixa. Correção é sempre um registro novo. **Estado corrente ou projeção** (situação fiscal, situação de cancelamento, conciliação) pode mudar, mas só por evento auditado do caso de uso dono, nunca por `UPDATE` avulso. Exemplo: a venda não muda; o seu estado fiscal muda pelo evento do reconciliador. As colunas congeladas de cada tabela estão em `DATA_MODEL.md` §4.
5. Editar uma migração de banco já aplicada; fazer mudança destrutiva no SQLite do caixa.
6. Mudar numeração ou séries fiscais, as máquinas de estados fiscal e de ação externa, o protocolo de sincronização, o arredondamento, o motor tributário ou a matriz normativa **sem ADR aprovado pelo usuário**.
6a. Fazer um banco de caixa restaurado, copiado ou marcado `backup_copy` voltar a emitir [ADR-0019].
7. Usar `double` ou `float` para dinheiro ou quantidade; usar `DateTime.Now`/`UtcNow` fora do `IClock`.
8. Desligar, pular ou enfraquecer teste, teste de arquitetura, analisador ou aviso; marcar teste como ignorado para fazer a verificação passar.
9. Aceitar em lote fotos de tela alteradas sem examiná-las.
10. Adicionar pacote NuGet sem justificar no PR (licença, manutenção, alternativa sem pacote). Pacotes com licença comercial ou restritiva exigem ADR.
11. Fazer push direto no ramo principal; publicar versão; atualizar caixa ou servidor da loja.
12. Confundir três coisas diferentes:
    - **hipótese operacional** (marcada **[HIPÓTESE]** ou **[PENDENTE]**): vira configuração com o valor padrão do documento, até a decisão ser registrada; nunca vira regra fixa;
    - **exigência legal** (prazo, código, leiaute, tolerância): vem da matriz normativa (`contracts/fiscal/normative`), com a referência legal; **não** é configuração do operador;
    - **função não implementada**: não tem chave de configuração que prometa ligá-la; entra implementada ou fica de fora pela matriz de escopo (`ARCHITECTURE.md` §9).
13. Escrever teste que confere o texto do código-fonte (nomes, comentários, trechos) em vez de comportamento. Só são exceção os testes de arquitetura (tipos e IL), o verificador de documentos e a varredura de segredos.
14. Fixar como esperado um comportamento sabidamente errado.
15. Declarar tarefa pronta sem PR publicado e CI verde no SHA da cabeça; relatar resultado de teste que não rodou.
16. Encerrar a sessão com commit não publicado; fazer push forçado em branch com PR aberto.
17. Integrar PR fora das regras da classe (`GOVERNANCE.md` §4.3); integrar PR de classe C; integrar SHA diferente do que o parecer aprovou (`GOVERNANCE.md` §7.3, item 3).
18. Alterar ficha de lote, `docs/GOVERNANCE.md`, `docs/CHATGPT_ROLE.md` ou este arquivo, salvo quando a ficha mandar.

## 4. Obrigatório

1. **Uma mudança, um assunto.** PRs pequenos; uma ficha, um PR.
2. **Regra de negócio nova ou alterada:** primeiro o documento (`DOMAIN_RULES.md` com ID), depois o teste com `[Rule("ID")]`, depois o código.
3. **Fronteiras:** um módulo só usa outro pelo `Contracts` e só se a dependência estiver em `MODULES.md` §3. Precisa de outra? Pare e reporte (§5).
4. **Contratos:** mudança em `*.Contracts`, mensagens de sincronização, API ou banco segue `CONTRACTS.md` §9, no mesmo PR.
5. **Banco:** toda mudança de tabela é migração nova (EF Core), com teste. No servidor, mudança destrutiva em duas versões. No caixa, só aditiva.
6. **Erros esperados** retornam `Result` com código estável; exceção só para defeito.
7. **Nomes:** código em inglês, textos de tela, documentos, commits e PRs em português, termos pelo `GLOSSARY.md`.
8. **Documentos** afetados atualizados no mesmo PR; decisão arquitetural vira ADR (modelo em `docs/adr/0000-modelo.md`), escrito pelo IAlead.
9. **Antes de dizer que terminou:** rodar `pwsh tools/verify.ps1` uma vez, publicar e esperar o CI do SHA da cabeça. Relatar o resultado real; se algo falhou ou não foi testado, dizer isso.
10. **`CHANGELOG.md`** com o que muda para quem usa, em português simples.
11. **Ficar no escopo da ficha.** O que estiver fora vira nota no PR para o IAlead, nunca código a mais.

## 5. Pare e reporte quando

- a tarefa tocar em regra fiscal, numeração, série, contingência, cancelamento ou inutilização além do que a ficha manda;
- a tarefa exigir apagar ou corrigir dado existente;
- a tarefa mudar segurança, permissões, armazenamento de segredos ou backup além do que a ficha manda;
- dois documentos se contradisserem, ou a ficha contradisser a especificação;
- uma regra marcada [PENDENTE], [DECISÃO], [LOJA], [CONTADOR] ou [HOMOLOGAÇÃO] precisar de uma decisão para seguir (lista em `docs/OPEN_QUESTIONS.md`);
- a mudança pedida violar um princípio de `ARCHITECTURE.md` §3;
- a tarefa exigir mudar algo fora do módulo dono ou fora da ficha;
- o teste só passar enfraquecendo um teste ou uma regra;
- a tarefa exigir mudar a verificação, o CI, a catraca, analisadores, limites ou permissões de agente além do que a ficha manda (`GOVERNANCE.md` §4.2);
- duas abordagens diferentes falharem no mesmo obstáculo;
- for preciso dado real, certificado, segredo ou acesso à loja.

**Como:** PR em rascunho com a seção BLOQUEIO (o quê, por quê, opções com prós e contras), push e a linha de entrega com `próximo: bloqueio` (`GOVERNANCE.md` §12.1). Não espere resposta na mesma sessão. Adaptação pequena que preserva a intenção da ficha não é bloqueio: siga e registre como `DV-n` no PR (`GOVERNANCE.md` §13, item 1).

## 6. Fluxo de uma tarefa

1. `git switch main`, `git pull`, `git switch -c <branch da ficha>`.
2. Ler a ficha e só o que ela manda ler; localizar o módulo dono (`MODULES.md`).
3. Escrever os testes e vê-los falhar. Em classe C, sempre antes do código.
4. Implementar no módulo dono, respeitando as camadas (`Domain/` sem entrada e saída; `Application/` com casos de uso e portas).
5. Commit pequeno a cada passo que compila, e push. No primeiro push, `gh pr create --draft` com o modelo do PR e o rótulo da classe.
6. Durante o trabalho, rodar só os testes do projeto afetado; no fim, `pwsh tools/verify.ps1` uma vez.
7. Atualizar os documentos afetados, o `CHANGELOG.md`, a catraca (`tests/rules-without-tests.txt`) e `TESTING.md` §10 quando houver AC-R.
8. Preencher o corpo do PR, `gh pr ready` e esperar o CI (`gh pr checks --watch`).
9. CI vermelho: corrigir e publicar. Não reexecutar sem mudança; uma reexecução por falha de infraestrutura, anotada no PR.
10. Integração (`gh pr merge --squash --delete-branch`): classe A, com CI verde; classe B, só com parecer APROVADO ou APROVADO COM NOTAS colado no PR, cada IMPORTANTE aberto como issue, o rótulo `revisao-aprovada` e a cabeça do PR igual ao SHA do parecer; classe C, nunca. Depois de um parecer que aprova, não publique mais nada no PR: commit novo invalida a aprovação.
11. Ao receber um parecer: colar como comentário (`gh pr comment`); responder cada BLOQUEANTE e IMPORTANTE com CORRIGIDO (e o commit), CONTESTADO (e a evidência), ESCLARECIDO ou ISSUE #n (só IMPORTANTE); publicar; devolver a linha de entrega.
12. Para atualizar com o `main`: `git merge origin/main`; depois de aprovado, só se o GitHub acusar conflito (`GOVERNANCE.md` §7.3, item 3). Nunca rebase nem push forçado com PR aberto.
13. Terminar a sessão com `git status` limpo, nada a publicar (`git log @{u}..` vazio) e a linha de entrega.

## 7. Comandos

| Comando | Para quê |
|---|---|
| `pwsh tools/verify.ps1` | Verificação completa (uma vez, antes de tirar o PR do rascunho) |
| `dotnet test tests/Mercado.<X>.Tests` | Testes de um projeto durante o trabalho |
| `dotnet ef migrations add <Nome> -p src/Adapters/Mercado.Persistence.Server` | Nova migração do servidor |
| `dotnet ef migrations add <Nome> -p src/Adapters/Mercado.Persistence.Terminal` | Nova migração do caixa (só aditiva) |
| `gh pr create --draft`, `gh pr ready`, `gh pr checks --watch` | Abrir o PR, tirá-lo do rascunho, acompanhar o CI |
| `gh pr comment <n> --body-file <arquivo>` | Colar parecer ou resposta no PR |
| `gh pr merge <n> --squash --delete-branch` | Integrar, quando a classe permite |

## 8. Testes: qualidade

1. O teste verifica **comportamento observável** pela API pública do módulo ou do caso de uso.
2. Teste de regra leva `[Rule("ID")]` e **falharia se a regra fosse violada**. O PR diz, para cada regra, que mudança no código faria o teste falhar (conferência semântica, `TESTING.md` §2).
3. **Correção de defeito:** primeiro o teste que falha sem a correção; o PR mostra o comando e a falha, resumidos.
4. Antes de criar um teste, procure um que já cubra o mesmo comportamento; estenda em vez de duplicar.
5. Dados só sintéticos, com a forma real quando o tamanho importa (por exemplo, a venda de 169 itens).
6. Determinístico: relógio pelo `IClock`, nada de `Thread.Sleep` nem espera por tempo. Teste instável é defeito.
7. Não teste o framework (mapeamento trivial, propriedade sem lógica).
8. Foto de tela só muda quando a ficha prevê mudança naquela tela; o PR lista cada foto alterada.

## 9. Relatório no PR

O corpo do PR segue `.github/pull_request_template.md`. O relatório **aponta** para as provas (SHA, CI, testes nomeados, números medidos); não substitui nenhuma. O que não foi testado vai escrito na seção "Não testado".
