# LOTE-01 — Fundação: repositório, verificação, CI, Kernel e ferramenta de arquitetura

Etapa 0 · publicado pelo IAlead em 17/12/2026 · autorização da etapa: `REQUIREMENTS.md`, REG-05 · plano v1.7, §3 · corrigido com as duas rodadas de revisão do IAreview antes de iniciar (v0.2.9 e v0.2.10), com o adendo PR1-R2-03 (v0.2.11) e com as notas PR4-R2-01 e PR4-R2-02 do E0-01 (v0.2.12), antes de o E0-02a começar · **Cada ficha é imutável depois de iniciada** (`GOVERNANCE.md` §11, item 6); uma ficha ainda não iniciada só muda por PR do IAlead, com a classe dela.

## Cabeçalho

**Objetivo.** Ao fim deste lote:
- o repositório compila e se verifica com um único comando, igual em Windows e Linux;
- todo PR passa pelo CI e o `main` está protegido;
- a catraca de rastreabilidade e o verificador de documentos funcionam;
- o Kernel tem os tipos básicos, com testes de propriedade;
- a ferramenta dos testes de arquitetura está escolhida por prova.

É o ponto de replanejar. O LOTE-02 traz o E0-04 (testes de arquitetura), o E0-05 (módulo modelo, executado pelo IAlead, `GOVERNANCE.md` §14, item 1), o E0-06b (CI completo) e as demais provas técnicas.

**Tarefas e ordem.**

| Ordem | Ficha | Classe | Executor | Depende de |
|---|---|---|---|---|
| 1 | E0-01 — Repositório e esqueleto | C | IAexec | — |
| 2 | E0-06a — CI básico | C | IAexec | E0-01 |
| 3 | E0-02a — Rastreabilidade e catraca | C | IAexec | E0-01 |
| 3 | E0-P9 — Ferramenta dos testes de arquitetura | B | IAexec | E0-01 |
| 4 | E0-02b — Verificador de documentos e varredura | C | IAexec | E0-02a |
| 4 | E0-03a — Kernel: números | C | IAexec | E0-02a (o atributo `[Rule]`) |
| 5 | E0-03b — Kernel: identificadores, resultado, relógio, `Actor` e eventos | C | IAexec | E0-03a (o projeto `tests/Mercado.Kernel.Tests`) |

**Paralelismo.**
- E0-01 e E0-06a andam em sequência.
- As fichas da ordem 3 podem começar com o E0-01 integrado, mas só são integradas depois do E0-06a, com CI.
- No máximo 3 PRs B ou C esperam revisão ao mesmo tempo (`GOVERNANCE.md` §6, item 6); as fichas seguintes entram quando abrir vaga.
- E0-02a e E0-02b mexem na mesma ferramenta e na `verify.ps1`, por isso vão em sequência.
- O E0-03a usa o atributo `[Rule]`, que nasce no E0-02a; o E0-03b usa o projeto `tests/Mercado.Kernel.Tests`, que nasce no E0-03a. Cada uma começa com a anterior integrada.

**Partida, antes de existir CI** (plano §3.1, "Partida"; `GOVERNANCE.md` §17):
1. A especificação aprovada já está no `main` pelo commit inicial do IAlead.
2. O IAreview confere as fichas C deste lote numa rodada (`GOVERNANCE.md` §5.1, item 2), e o IAlead integra o PR do lote.
3. O E0-01 também entra sem CI: o IAreview revisa, e o IAlead roda a `verify.ps1` uma vez e integra.
4. Do E0-06a em diante, nada entra sem CI verde no SHA da cabeça.

**Ambiente do executor, que o PO prepara antes do E0-01:**
- SDK do .NET 10 e PowerShell 7 (`pwsh`), no Windows e no Ubuntu do WSL. O E0-01 prova a `verify.ps1` nos dois.
- Git e `gh` autenticados só com o token fino do OpenCode (`GOVERNANCE.md` §17, item 2):
  - acesso só a este repositório;
  - leitura e escrita em Contents, Pull requests, Issues e Workflows;
  - leitura em Metadata;
  - **sem Administration**.
- A conta do PO não fica autenticada no `gh` nem no gerenciador de credenciais do Git desse ambiente.
- A chave da API do modelo fica no ambiente do OpenCode, nunca no `opencode.json` nem no repositório.

**Comum a todas as fichas:**
- Seguir o `AGENTS.md` inteiro: proibições (§3), quando parar (§5), fluxo (§6), qualidade dos testes (§8) e relatório (§9).
- Pôr no PR o rótulo da classe e justificar no PR cada pacote novo (`AGENTS.md` §3, item 10). As versões ficam no `Directory.Packages.props`.
- Usar as ferramentas de teste do `TESTING.md` §1: xUnit v3 em todo projeto de teste e FsCheck para propriedade. Os testes rodam no modo Microsoft.Testing.Platform (`global.json`), e cada projeto de teste declara `<IsTestProject>true</IsTestProject>` no próprio `.csproj`; o projeto de apoio `tests/Mercado.Testing` não declara.
- Nomes dos testes ligados a AC-R: os que este lote cria já estão em `TESTING.md` §10, nas linhas AC-R14, AC-R24 e AC-R25, como manda o plano §9.3. Use exatamente esses nomes; pode haver teste a mais. Se um nome precisar mudar, a matriz muda no mesmo PR. Nenhuma ficha deste lote cita AC-R em `[Rule]`: cada uma cobre só parte do critério, que continua na catraca.
- Exemplos de teste da verificação (documentos, listas da catraca, segredos, CPF e CNPJ, arquivos proibidos) são montados pelo próprio teste numa pasta temporária e nunca versionados. O padrão barrado também não aparece literal no código do teste: o teste o compõe na execução (por exemplo, calcula os dígitos do CPF). A varredura e o verificador não ganham exclusão de caminho para acomodar testes.
- O mesmo vale para os `[Rule]` de exemplo: ficam fora dos assemblies que a verificação lê. A lógica da catraca é testada com entradas em memória (IDs definidos, citações dos testes, lista e base); onde for preciso um assembly com `[Rule]`, o próprio teste o compila numa pasta temporária. Nenhum exemplo cita ID real, para nenhuma regra sair da catraca sem teste de verdade. A verificação lê todos os assemblies de teste da solução, sem exclusão: os dos projetos com `IsTestProject=true`, os mesmos que o passo `tests` roda.
- `CHANGELOG.md`: nenhuma ficha deste lote muda algo para quem usa o sistema. Basta uma linha por ficha na seção `## Sistema — em desenvolvimento`, que o E0-01 cria no topo.

**Fechamento:** o IAlead fecha este lote no cabeçalho do LOTE-02 (`GOVERNANCE.md` §5.5).

---

## E0-01 — Repositório e esqueleto

Classe: C · Executor: IAexec · Branch: `feat/E0-01-esqueleto` · Depende de: —

**Objetivo:** o repositório compila e se verifica com um único comando, `pwsh tools/verify.ps1`, igual em Windows e Linux, ainda sem código de produto.

**Ler:**
- `IMPLEMENTATION_PLAN.md` §3.1 (linha E0-01 e o parágrafo "Partida") e §9.1;
- `PROJECT_STRUCTURE.md` §1 e §2;
- `ARCHITECTURE.md` §3 (P1, P9 e P10);
- ADR-0001 e ADR-0013;
- `SECURITY.md` §9;
- `TESTING.md` §1 e §11;
- `AGENTS.md` §6 e §7.

**Fazer:**
1. `global.json` com a versão do SDK do .NET 10 fixada; só correção de patch pode variar.
2. `Directory.Build.props`: `net10.0`, `Nullable` ativo, avisos como erro, analisadores do SDK ligados e travamento de pacotes (`RestorePackagesWithLockFile`).
3. `Directory.Packages.props` com gestão central de versões. Sem pacote, se nenhum projeto precisar ainda.
4. `.editorconfig` com estilo e severidade dos analisadores, e `.gitattributes` com fim de linha coerente com ele. O `.gitattributes` inicial do commit zero só normaliza o texto.
5. `Mercado.slnx` com um único projeto: `src/Kernel/Mercado.Kernel`, biblioteca vazia. Os demais projetos nascem nas fichas que precisam deles (PI-01).
6. `tools/verify.ps1` v1, em PowerShell 7:
   - passos nomeados: restauração com travamento (`--locked-mode`), compilação com avisos como erro, formatação sem mudança (`dotnet format --verify-no-changes`) e testes;
   - resumo curto no fim, com passo, resultado e duração;
   - código de saída diferente de zero se qualquer passo falhar;
   - estrutura que permita ao E0-02a e ao E0-02b acrescentar passos.
7. Completar o `.gitignore` do commit inicial com saídas de compilação, resultados de teste e `artifacts/`, sem retirar nenhum bloqueio de `SECURITY.md` §9.
8. `opencode.json` só com modelo e permissões. O OpenCode fica sem permissão para push forçado e para push no `main`. Nenhuma regra de código, que fica no `AGENTS.md`, e nenhuma chave.
9. `README.md`: seção curta "Compilar e verificar", com os pré-requisitos e o comando.
10. `CHANGELOG.md`: criar a seção `## Sistema — em desenvolvimento` no topo, com a linha desta ficha.

**Não fazer:**
- CI (E0-06a);
- rastreabilidade, catraca, verificador de documentos e varredura (E0-02a e E0-02b);
- qualquer tipo no Kernel (E0-03a e E0-03b);
- outros projetos;
- mudar `docs/`, `AGENTS.md` ou `CLAUDE.md`.

**Aceite:**
- `pwsh tools/verify.ps1` passa no Windows e no Ubuntu do WSL, a partir de um clone limpo. O PR traz o resumo das duas execuções: sistema, versões do SDK e do `pwsh`, e duração.
- A verificação **falha** em cada caso abaixo, mostrado no PR com a saída resumida:
  - um arquivo mal formatado;
  - um aviso de compilação;
  - um `packages.lock.json` divergente do `Directory.Packages.props`;
  - um passo que dá erro no meio da execução, sem que o script siga adiante como se tivesse passado.
- Revisão do IAreview antes da integração. O IAlead roda a `verify.ps1` uma vez e integra (partida).

**Invariantes e bordas:**
- O código de saída de todo comando externo é conferido e nenhum erro é engolido, inclusive na forma como o PowerShell trata o código de saída de programas nativos.
- A `verify.ps1` roda de qualquer pasta, achando a raiz pelo caminho do próprio script. Não altera arquivo versionado e só precisa do SDK fixado e do `pwsh`.
- Sem projeto de teste na solução, o passo de testes diz isso e passa. Um projeto de teste sem nenhum teste faz a verificação falhar.
- Os passos são os mesmos nos dois sistemas, sem caminho com `\` e sem depender de maiúsculas e minúsculas.

**Pendências:** nenhuma.

**Parar se:**
- o SDK do .NET 10 ou o `pwsh` faltarem no Windows ou no WSL;
- um analisador ou uma regra de estilo exigir decisão de arquitetura;
- o `opencode.json` precisar de algo além de modelo e permissões.

---

## E0-06a — CI básico

Classe: C · Executor: IAexec · Branch: `feat/E0-06a-ci` · Depende de: E0-01; o PO acrescenta as verificações obrigatórias durante a ficha

**Objetivo:** todo PR roda a `verify.ps1` no GitHub Actions e o `main` só recebe PR verde. Nenhuma credencial de agente consegue desligar isso.

**Ler:**
- `IMPLEMENTATION_PLAN.md` §3.1 (linha E0-06a) e §9.2;
- `GOVERNANCE.md` §6 (itens 1, 5, 6 e 8), §10.2, §10.3 e §17 (item 2).

**Fazer:**
1. Um fluxo em `.github/workflows/` para os PRs e para os pushes no `main`:
   - Linux em todo PR; Windows nos PRs com rótulo `classe-B` ou `classe-C` e em todo push no `main` (`GOVERNANCE.md` §10.2);
   - PR em rascunho roda só compilação e testes de unidade; PR pronto roda a verificação completa;
   - PR só de documentos: todos os arquivos mudados são `*.md`, nenhum é fonte de IDs da catraca (`DOMAIN_RULES.md`, `FISCAL_SPEC.md`, `SYNC_PROTOCOL.md`, `MIGRATION_SPEC.md` e `TESTING.md`) e nenhum fica em `src/`, `tests/` ou `tools/`, onde um `.md` pode ser lido por código ou teste. Ele roda a `verify.ps1` no modo "documentos" (item 2), só no Linux;
   - execução superada por push novo é cancelada;
   - o SDK vem do `global.json`, as ações de terceiros ficam fixadas por SHA, as `permissions` são mínimas (leitura do conteúdo) e nenhum segredo é usado.
2. A `verify.ps1` ganha os modos "rascunho" e "documentos"; o modo completo continua o padrão. Nenhum passo de verificação existe só no CI. Os passos de documentos (verificador de referências e varredura) só chegam com o E0-02b. Até lá, o modo "documentos" roda a verificação completa e diz isso no resumo; o E0-02b troca esse comportamento pelos passos dele.
3. Nomes de verificação estáveis, para o PO marcá-los como obrigatórios.
4. Registrar no PR o tempo e os minutos de cada execução em Linux e em Windows (G4).

**Passo do PO, no meio da ficha:** depois da primeira execução do CI, o executor pede no PR e para até o PO confirmar. A proteção do `main` já está ligada desde a partida: PR obrigatório, histórico linear, sem push forçado e sem exceção para administrador (`GOVERNANCE.md` §6, item 1, e §17, item 2; `REQUIREMENTS.md`, REG-06). O PO acrescenta a ela as verificações obrigatórias, pelos nomes do item 3.

**Aceite:**
- CI verde em Linux e em Windows num PR de teste; pode ser este mesmo, com o rótulo `classe-C`.
- **Integração recusada com CI vermelho:** um commit que quebra a formatação deixa o CI vermelho e o `gh pr merge` é recusado. Depois o commit é desfeito por um commit novo e o PR volta ao verde. O PR traz as saídas resumidas.
- Com o token do OpenCode, `gh api repos/<dono>/<repo>/branches/main/protection` responde 403, e o PR traz a resposta. O IAlead faz a mesma conferência com o token dele e comenta no PR antes de integrar.
- A verificação obrigatória sempre informa um resultado: nenhum PR fica parado esperando uma verificação que um filtro de caminho deixou de rodar.
- Um PR só de documentos fica verde rodando a verificação completa no Linux, e o resumo diz que o modo "documentos" ainda não tem passos próprios. Um PR que muda só o `docs/DOMAIN_RULES.md` não conta como só de documentos e roda como PR comum; um PR que muda só um `.md` em `tests/` também roda como PR comum. O PR traz as três saídas resumidas.

**Invariantes e bordas:**
- O fluxo não tem permissão de escrita nem acesso a segredo, e não usa `pull_request_target`.
- O rótulo de classe é lido no evento do PR; mudar o rótulo dispara uma execução nova.
- O CI roda exatamente a `verify.ps1`.
- Nenhum modo passa sem rodar ao menos um passo. Um PR que mistura `*.md` com outro arquivo, que mexe numa fonte de IDs ou que mexe em qualquer arquivo de `src/`, `tests/` ou `tools/` nunca usa o modo "documentos".

**Pendências:** G4 (o custo é medido aqui; se o plano do GitHub apertar, vale `GOVERNANCE.md` §10.3).

**Parar se:**
- as verificações obrigatórias não puderem ser acrescentadas à proteção do `main`;
- o token do OpenCode conseguir ler ou mudar a proteção, isto é, a resposta não for 403;
- o fluxo precisar de segredo ou de permissão de escrita.

---

## E0-02a — Rastreabilidade e catraca

Classe: C · Executor: IAexec · Branch: `feat/E0-02a-rastreabilidade` · Depende de: E0-01 (integra depois do E0-06a)

**Objetivo:** a verificação sabe quais regras existem e quais testes as citam. Ela falha quando uma regra fica sem teste fora da catraca e quando a catraca cresce.

**Ler:**
- `TESTING.md` §1 (execução dos testes) e §2, e §10 só para o formato das linhas;
- `IMPLEMENTATION_PLAN.md` §3.1 (linha E0-02) e §9.3;
- `GOVERNANCE.md` §4.2;
- as tabelas que definem os IDs: `DOMAIN_RULES.md`; `FISCAL_SPEC.md` (FIS-INV); `SYNC_PROTOCOL.md` §1 (SYN-G); `MIGRATION_SPEC.md` (MIG, e C1 a C13); `TESTING.md` §10 (AC-R).

**Fazer:**
1. Projeto `tests/Mercado.Testing`, de apoio e referenciado só por projetos de teste, com o atributo `[Rule("ID")]`. Um teste pode ter mais de um atributo.
2. Ferramenta `tools/Mercado.Verification`, um console .NET fora do produto, chamada pela `verify.ps1`, que:
   - lê os IDs **definidos** nas fontes acima. Um ID existe quando abre uma linha de tabela no seu documento de origem; menção em outro lugar não define;
   - lê os `[Rule]` dos assemblies de teste compilados, pelos metadados e não pelo texto do código, de modo que um atributo comentado não conta. **Assemblies de teste são os dos projetos com `IsTestProject=true`, o mesmo conjunto que o passo `tests` roda** (`TESTING.md` §1). A `verify.ps1` descobre esse conjunto uma vez e passa à ferramenta os caminhos desses assemblies; a ferramenta lê só o que recebe e nunca procura assembly por pasta ou por nome. Assim, um projeto sem a declaração não conta cobertura, e a condição (a) reprova a retirada do ID da lista;
   - gera `artifacts/rules-matrix.md`, com regra × testes;
   - aplica a catraca `tests/rules-without-tests.txt` com as condições (a) a (e) do plano §9.3, inclusive a partida da catraca, recebendo a base do PR por parâmetro: no CI, o SHA base; na máquina, `git merge-base HEAD origin/main`.
3. No fluxo do CI, passar o SHA base do PR à `verify.ps1` e buscar o histórico necessário para o `merge-base`.
4. `tests/rules-without-tests.txt` inicial com todos os IDs definidos, porque ainda não há teste: um por linha, em ordem. Este PR é a partida da catraca (plano §9.3): a base ainda não tem o arquivo, e só por isso a condição (d) não se aplica a ele. A lista inicial passa só se for exatamente a dos IDs definidos sem teste, conferida por (a), (b) e (e).
5. Testes da própria ferramenta em `tests/Mercado.Verification.Tests`, com documentos e listas de exemplo montados pelo próprio teste numa pasta temporária, nunca versionados (regra comum do lote). As condições (a) a (e) são testadas com entradas em memória. A leitura dos `[Rule]` pelos metadados, inclusive o atributo comentado que não conta, é testada com um assembly que o próprio teste compila numa pasta temporária. Nenhum `[Rule]` de exemplo fica em projeto da solução, e nenhum cita ID real:
   - cada condição, de (a) a (e), reprova o caso errado e aprova o caso certo;
   - a exceção de (d), regra nova no mesmo PR, aprova;
   - a partida: base sem o arquivo e lista inicial exata aprova; a mesma lista com uma entrada que não é ID definido reprova;
   - base indisponível reprova;
   - a ferramenta lê só os assemblies que recebe: com dois assemblies compilados pelo teste na mesma pasta temporária, cada um com `[Rule]` de um ID de exemplo diferente, e só um deles passado à ferramenta, o ID do outro continua sem teste e a retirada dele da lista reprova por (a).

   Os nomes desses testes são os registrados em `TESTING.md` §10, linha AC-R24.

   O `.csproj` de `tests/Mercado.Verification.Tests` declara `<IsTestProject>true</IsTestProject>`, sem depender de pacote para isso (`TESTING.md` §1). O de `tests/Mercado.Testing` não declara, e a `verify.ps1` não roda testes nele.
6. Pôr os três projetos novos na árvore do `PROJECT_STRUCTURE.md` §2. No `TESTING.md` §2, dizer onde fica o atributo e como gerar a matriz.

**Não fazer:**
- verificador de referências, varredura de segredos e consulta de vulnerabilidades (E0-02b);
- testes de regra de negócio;
- mudar IDs ou documentos de regra;
- citar AC-R24 em `[Rule]`: esta ficha entrega só o mecanismo, e o resto do critério (corte de energia e métricas) vem depois. O AC-R24 fica na catraca.

**Aceite:** AC-R24 (mecanismo). O PR mostra o passo `tests` da `verify.ps1` rodando `tests/Mercado.Verification.Tests` e não rodando `tests/Mercado.Testing`, e cada caso abaixo, com a saída resumida:
- ID sem teste e fora da lista: falha;
- ID da lista que já tem teste: falha;
- teste citando ID inexistente: falha;
- ID acrescentado à lista em relação à base: falha;
- o mesmo acréscimo, com a regra nova no PR: passa;
- entrada da lista que não é ID definido: falha;
- num clone descartável, um projeto de teste sem `IsTestProject=true` com `[Rule]` de um ID retirado da lista: o passo `tests` não o roda, a catraca não lê o assembly dele e a verificação falha por (a);
- a lista inicial, com a base sem o arquivo: passa.

Além disso, a `verify.ps1` fica verde com a lista inicial.

**Invariantes e bordas:**
- A lista só encolhe, salvo regra nova no mesmo PR. Mexer nela é sempre classe C (`GOVERNANCE.md` §4.2).
- A exceção da partida vale só quando o arquivo não existe na base. Com o arquivo na base, (d) vale sempre; apagar a lista num PR faz (a) falhar para todo ID sem teste.
- Um ID definido duas vezes, na mesma fonte ou em duas, falha com a indicação dos dois lugares.
- Sem base disponível (clone raso no CI, ou sem `origin/main` na máquina), a condição (d) **falha**; nunca passa por omissão.
- O resultado é o mesmo em Windows e Linux: fim de linha, UTF-8 e ordem estável na matriz e na lista.
- C1 a C13 vêm só do `MIGRATION_SPEC.md` e não se confundem com as pendências C do contador, no `OPEN_QUESTIONS.md`.
- Nenhum documento ou lista de exemplo fica versionado: o verificador do E0-02b confere todo `.md` do repositório e reprovaria um exemplo com ID inexistente.
- A ferramenta lê os `[Rule]` de todos os assemblies de teste da solução, sem lista de exclusão: os dos projetos com `IsTestProject=true`, o mesmo conjunto que o passo `tests` roda, nem mais nem menos. Um `[Rule]` em projeto que a verificação não roda nunca tira regra da catraca. `tests/Mercado.Verification.Tests` não tem `[Rule]` compilado: um exemplo com ID inexistente reprovaria o repositório por (c), e um com ID real tiraria a regra da catraca sem teste.

**Pendências:** nenhuma.

**Parar se:**
- uma fonte de IDs tiver um formato que obrigue a mudar o documento;
- uma regra precisar sair da lista para a verificação passar.

---

## E0-02b — Verificador de documentos e varredura

Classe: C · Executor: IAexec · Branch: `feat/E0-02b-documentos` · Depende de: E0-02a

**Objetivo:** a verificação falha nestes casos:
- um documento aponta para algo que não existe;
- aparece segredo, dado pessoal ou arquivo proibido;
- um pacote tem vulnerabilidade conhecida.

**Ler:**
- `TESTING.md` §10 (AC-R25);
- `IMPLEMENTATION_PLAN.md` §3.1 (linha E0-02) e §9.2 (PR só de documentos);
- `SECURITY.md` §9;
- `AGENTS.md` §3, itens 1 a 3;
- `README.md` §1 (o que fica fora do repositório).

**Fazer:**
1. Verificador de referências em todos os `.md` do repositório, dentro da `tools/Mercado.Verification`:
   - os IDs citados existem: regras (as fontes do E0-02a), pendências (`OPEN_QUESTIONS.md`), entregáveis e provas (`IMPLEMENTATION_PLAN.md`), RQ e REG (`REQUIREMENTS.md`);
   - cada `ADR-nnnn` citado tem arquivo em `docs/adr/`;
   - cada `§n` ou `§n.m` existe no documento citado, ou no próprio documento quando nenhum é citado;
   - cada link relativo aponta para um arquivo existente;
   - referências a material fora do repositório não são conferidas: `revisao/`, o handoff (H), os Anexos A a E, a REV54 e os IDs da revisão (R01 a R28, CD01 a CD10, GOV-nn, PI-nn);
   - exemplos que não são IDs reais (como `E3-08a` no `GOVERNANCE.md` §3) entram numa lista curta de exceções na configuração, cada um com o motivo.
2. Varredura de segredos e de arquivos proibidos em todo arquivo versionado. Ela barra:
   - as extensões de `SECURITY.md` §9;
   - chaves privadas e tokens com forma conhecida;
   - CPF e CNPJ com dígito verificador válido, salvo os números sintéticos de uma lista curta na configuração da varredura. Essa configuração é classe C.
3. `dotnet list package --vulnerable --include-transitive`: qualquer vulnerabilidade faz a verificação falhar.
4. Os passos novos entram na `verify.ps1`. O modo "documentos" passa a rodar só o verificador de referências e a varredura, no lugar da verificação completa que o E0-06a deixou provisoriamente.
5. Testes da ferramenta, com um exemplo que passa e outro que falha para cada conferência. Os exemplos (documentos, segredos, chave privada, CPF e CNPJ válidos, arquivo `.pfx`) são montados pelo próprio teste numa pasta temporária e nunca versionados; o padrão barrado não aparece literal no código do teste (regra comum do lote). Os do verificador de referências têm os nomes registrados em `TESTING.md` §10, linha AC-R25.
6. Corrigir as referências quebradas que o verificador achar nos documentos, **sem mudar regra**. Se a correção exigir mudar regra ou decisão, listar no PR e parar.

**Não fazer:**
- mudar regra, ID ou decisão;
- revisar a coerência do conteúdo, que é a auditoria do IAreview no fim da etapa (AC-R25);
- citar AC-R25 em `[Rule]`: esta ficha cobre só a parte automática, e a revisão humana continua pendente. O AC-R25 fica na catraca.

**Aceite:** AC-R25, na parte automática. O PR mostra uma falha de cada tipo e a verificação verde no fim. Os tipos são: ID, ADR, seção, link, segredo, CPF válido, arquivo `.pfx` e pacote vulnerável.

**Invariantes e bordas:**
- A varredura olha todo o conteúdo versionado, inclusive testes e documentos; só `.git/` fica de fora. Nem a varredura nem o verificador ganham exclusão de caminho; um exemplo de teste que só passa com exclusão está no lugar errado.
- O CPF ou CNPJ de um teste nunca entra na lista de números sintéticos para a verificação ficar verde: a lista serve a dados sintéticos usados como dado, não a exemplos que devem falhar.
- A lista de números sintéticos aceita só números exatos, nunca padrões, e cada entrada diz de onde veio.
- Falha de rede na consulta de vulnerabilidades faz a verificação falhar; nunca passa.
- A mensagem de erro traz arquivo e linha, sem repetir na saída o segredo encontrado.

**Pendências:** nenhuma.

**Parar se:**
- uma referência só se resolver mudando regra ou decisão;
- a verificação só ficar verde com exclusão de caminho, ou com um exemplo de teste na lista de sintéticos;
- a varredura achar algo que pareça dado real. Nesse caso, pare sem copiar o dado para o PR nem para o log, e avise o IAlead.

---

## E0-03a — Kernel: números

Classe: C · Executor: IAexec · Branch: `feat/E0-03a-numeros` · Depende de: E0-02a (o atributo `[Rule]`)

**Objetivo:** dinheiro, quantidade, preço unitário e percentual exatos, com um único ponto de arredondamento e rateio pelos maiores restos, provados por testes de propriedade.

**Ler:**
- `CONTRACTS.md` §3 (linhas `Money`, `Quantity`, `Pct4` e `UnitPrice`);
- ADR-0004;
- `DOMAIN_RULES.md` ITM-009, VEN-008 e VEN-010;
- `TESTING.md` §1 (propriedade e mutação) e §10 (AC-R14);
- `AGENTS.md` §3 (item 7) e §8.

**Fazer:**
1. Em `src/Kernel/Mercado.Kernel`, os tipos `Money`, `Quantity`, `UnitPrice` e `Pct4`, como tipos de valor sobre `long`. Só as operações que ITM-009, VEN-008 e VEN-010 usam.
2. O arredondamento de ITM-009, num único lugar do Kernel.
3. Contexto `checked` em toda aritmética com `long` do Kernel. Estouro é defeito: lança exceção, nunca devolve valor errado.
4. O rateio pelos maiores restos de VEN-010, com o desempate da regra.
5. Os limites de valor que o ADR-0004 manda documentar, escritos no `CONTRACTS.md` §3 e testados.
6. Projeto `tests/Mercado.Kernel.Tests`, com unidade e propriedade, que o E0-03b também usa. Os testes de ITM-009 e VEN-010 levam `[Rule]`, e esses dois IDs saem da catraca neste PR. Os testes ligados ao AC-R14 têm os nomes registrados em `TESTING.md` §10.
7. Rodar o Stryker.NET uma vez no Kernel e registrar no PR a nota e os mutantes sobreviventes, com o porquê de cada um. A configuração do noturno é do E0-06b.

**Não fazer:**
- Não citar VEN-008 nem AC-R14 em `[Rule]`. O Kernel dá a aritmética exata, mas a regra dos totais e pagamentos é da venda (E3-07), e a parte de etiqueta do AC-R14 (ITM-002) também. Os dois continuam na catraca.
- Nenhum tipo além dos quatro.
- Nenhuma operação que nenhuma regra usa.

**Aceite:**
- ITM-009 e VEN-010 com testes de unidade e de propriedade que falhariam se a regra fosse violada. O PR diz, para cada regra, que mudança no código faria o teste falhar.
- A nota de mutação fica registrada (plano, linha E0-03).

**Invariantes e bordas:**
- `decimal` só em intermediário; nada de `double` ou `float` (ADR-0004; `AGENTS.md` §3, item 7).
- O arredondamento é metade afastando do zero, conferido com valores positivos e negativos.
- Rateio:
  - a soma das cotas é exata;
  - cada cota fica entre 0 e o valor do item, inclusive;
  - bordas: desconto zero, desconto igual ao total, itens de 1 centavo, um único item e empate completo;
  - um desconto negativo, ou maior que a soma, é recusado com erro e nunca distribuído.
- Valores no limite documentado e um acima dele: o de cima estoura com exceção.

**Pendências:** ITM-009 tem o modo de arredondamento "a confirmar na homologação" (ADR-0004). Até lá vale o da regra, testado como está.

**Parar se:**
- ITM-009 ou VEN-010 forem ambíguas em algum caso; não escolha, reporte;
- for preciso um tipo que não está no `CONTRACTS.md` §3.

---

## E0-03b — Kernel: identificadores, resultado, relógio, `Actor` e eventos

Classe: C · Executor: IAexec · Branch: `feat/E0-03b-base` · Depende de: E0-03a (o projeto `tests/Mercado.Kernel.Tests`)

**Objetivo:** os tipos de identidade, erro esperado, tempo, quem age e eventos que todo módulo usa, sem dependência de infraestrutura.

**Ler:**
- `CONTRACTS.md` §3 (identificadores, `TerminalSequence`, `Result<T>` e `Error`, `IClock`, `Actor`, `IDomainEvent`) e §4.1 (código de erro estável);
- ADR-0003;
- ADR-0014 (Decisão);
- ADR-0025 (Decisão, itens 1 e 2);
- `AGENTS.md` §3 (item 7) e §4 (item 6).

**Fazer:**
1. A base para os identificadores por entidade, um `readonly record struct` sobre `Guid` UUIDv7 (ADR-0003), e o gerador. Nenhum id de entidade concreta: cada módulo cria os seus.
2. `TerminalSequence`.
3. `Result<T>` e `Error`, com código estável.
4. `IClock`, com hora UTC e fuso `America/Sao_Paulo`, e um relógio controlável para os testes.
5. `Actor`, conforme o ADR-0025, item 1: tipos `User`, `Terminal` e `System`, mais `Integration` reservado; o canal usa os valores do item 2.
6. Os contratos `IDomainEvent`, `IDomainEventHandler<T>`, `ICommandHandler<TCommand, TResult>` e `IQueryHandler<TQuery, TResult>`, e o contrato da unidade de trabalho que despacha os eventos antes do commit (ADR-0014). Só contratos, sem persistência.
7. Testes de unidade em `tests/Mercado.Kernel.Tests`, o projeto criado pelo E0-03a.

**Não fazer:**
- a implementação da unidade de trabalho, que vem com a persistência (E2-01 e E3-01);
- permissões: o `IPermissionChecker` é do `Identity` (E2-07);
- ids de entidade;
- qualquer coisa que leia sessão, tela ou HTTP.

**Aceite:**
- Testes de unidade dos tipos.
- Ids gerados em sequência ficam em ordem de tempo.
- Um `Actor` do tipo `Integration` sem usuário responsável é recusado.
- O relógio de teste controla todo uso de tempo do Kernel.
- Nenhuma regra de `DOMAIN_RULES.md` sai da catraca nesta ficha, porque são tipos de apoio.

**Invariantes e bordas:**
- Nada de `DateTime.Now` ou `UtcNow` fora da implementação de sistema do `IClock` (`AGENTS.md` §3, item 7).
- O `Error` sempre tem código; o `Result` não esconde exceção de defeito.
- O fuso de São Paulo vem de um identificador que funciona em Windows e Linux.
- O Kernel não referencia nenhum pacote externo.

**Pendências:** nenhuma.

**Parar se:** um contrato do ADR-0014 ou do ADR-0025 exigir algo que os documentos não dizem. Reporte com as opções.

---

## E0-P9 — Ferramenta dos testes de arquitetura

Classe: B · Executor: IAexec · Branch: `feat/E0-P9-ferramenta-arquitetura` · Depende de: E0-01 (integra depois do E0-06a)

**Objetivo:** provar que a ferramenta detecta cada um dos 9 itens do `TESTING.md` §5, antes de o E0-04 escrever os testes de verdade.

**Ler:**
- `IMPLEMENTATION_PLAN.md` §3.2 (linha E0-P9 e a regra comum das provas) e §1 ("Identificadores");
- `TESTING.md` §5;
- ADR-0005 (item 7) e ADR-0014 (item 9);
- `PROJECT_STRUCTURE.md` §3 e `MODULES.md` §3, só para o item 1.

**Fazer:**
1. Projeto `tests/Mercado.Architecture.Tests`, com as conferências dos 9 itens escritas como funções reutilizáveis que recebem o conjunto de assemblies a conferir. O E0-04 as aplica só aos assemblies do produto, nunca ao laboratório.
2. Projetos de laboratório em `tests/ArchitectureLab/`, fora do produto e referenciados só pelos testes: um esqueleto limpo e uma violação de cada item. Tipos do Kernel que ainda não existam, como `Actor` e `IDomainEventHandler<T>`, podem ser imitados no laboratório.
3. Testes: cada conferência acusa a violação do seu item no laboratório e não acusa nada no esqueleto limpo.
4. Começar pelo NetArchTest. Para um item que ele não detectar, usar a alternativa do plano, só para esse item.
5. Registrar o resultado no PR: ambiente, versões, cada item com detectado ou não, e os falsos positivos. Registrar também numa linha nova do `OPEN_QUESTIONS.md` §6, com o próximo F livre.

**Não fazer:**
- aplicar as conferências à solução real (E0-04);
- escrever o ADR-0024, que o IAlead escreve com o resultado.

**Aceite:**
- 9 de 9 itens detectados;
- nenhum falso positivo no esqueleto limpo;
- o item 7 detectado pelo IL.

**Pendências:** nenhuma.

**Parar se:**
- um item não for detectável nem pela alternativa;
- a ferramenta exigir pacote com licença restritiva (`AGENTS.md` §3, item 10).
