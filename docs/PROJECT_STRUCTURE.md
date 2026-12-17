# Estrutura do repositório

Versão 0.2.8 · 17/12/2026 · Consolidada após a revisão independente (rodadas R1 a R3); §1 e §2 ajustados à governança (`GOVERNANCE.md`); na v0.2.5, plano do GitHub no §1; na v0.2.6, projetos criados quando necessários (§2, PI-01); na v0.2.7, U3, G4 e G5 decididas no §1 (REG-05); na v0.2.8, repositório público (§1, REG-06).

Este documento diz onde cada coisa fica e o que cada projeto pode referenciar. As fronteiras são conferidas por testes de arquitetura (`TESTING.md` §5); um agente que precise quebrar uma delas para de trabalhar e pede um ADR.

## 1. Repositório

- **Um repositório Git**, com uma solução .NET 10 (`Mercado.slnx`), hospedado no GitHub (`REQUIREMENTS.md`, REG-03). Repositório **público**, com CI no GitHub Actions e proteção do ramo principal, sem custo no GitHub Free (U3, G4 e G5; público pelo REG-06). Nada que identifique a loja ou seus clientes entra nele (`SECURITY.md` §9).
- **Ramo principal protegido:** só entra por pull request com a verificação completa passando no SHA da cabeça e com a revisão e a integração que a classe de risco exige (`GOVERNANCE.md` §4.3 e §6). Processo de trabalho: `GOVERNANCE.md`.
- **Nada de dado real no repositório:** nem backup, nem cópia de banco, nem XML fiscal da loja, nem certificado. Os testes usam dados sintéticos (`AGENTS.md`).

## 2. Árvore

A árvore é o destino. Cada projeto nasce no primeiro PR que precisa dele, a partir do módulo modelo; o E0-01 cria só o que a etapa 0 usa (`IMPLEMENTATION_PLAN.md`, E0-01).

```
/
├─ AGENTS.md                      regras obrigatórias para agentes (lido primeiro; o OpenCode lê sozinho)
├─ CLAUDE.md                      importa AGENTS.md e resume o papel do IAlead
├─ README.md                      como compilar, testar e rodar
├─ CHANGELOG.md                   mudanças por versão, em português
├─ opencode.json                  configuração do OpenCode (modelo e permissões; sem regras)
├─ .github/
│  ├─ pull_request_template.md    relatório de cada tarefa (AGENTS.md §9)
│  └─ workflows/                  CI (GOVERNANCE.md §10.2)
├─ Directory.Build.props          opções comuns de compilação
├─ Directory.Packages.props       versões de todos os pacotes (gestão central)
├─ global.json                    versão fixa do SDK do .NET 10
├─ .editorconfig                  estilo e analisadores
├─ Mercado.slnx
│
├─ docs/                          especificação (este conjunto), mais GOVERNANCE.md, REQUIREMENTS.md
│  │                              e CHATGPT_ROLE.md (processo, requisitos do proprietário, papel do revisor)
│  ├─ adr/                        decisões de arquitetura
│  └─ tasks/                      lotes de fichas de trabalho (LOTE-NN.md), imutáveis depois de iniciados
│
├─ contracts/                     contratos que cruzam processo
│  ├─ openapi/v1.json             API gerada e conferida no build
│  ├─ sync/v1/*.schema.json       mensagens de sincronização (todas as versões publicadas)
│  ├─ sync/v1/samples/*.json      exemplos "dourados" de cada versão, usados nos testes
│  ├─ fiscal/normative/sp.v1.json matriz normativa fiscal + esquema [ADR-0021]
│  └─ release/manifest.schema.json manifesto de versão assinado [ADR-0018]
│
├─ src/
│  ├─ Kernel/
│  │  └─ Mercado.Kernel           tipos básicos: Money, Quantity, ids, Result, erros, relógio, eventos
│  │
│  ├─ Modules/
│  │  ├─ Catalog/   Mercado.Catalog + Mercado.Catalog.Contracts
│  │  ├─ Tax/       Mercado.Tax + Mercado.Tax.Contracts
│  │  ├─ Sales/     Mercado.Sales + Mercado.Sales.Contracts
│  │  ├─ Payments/  Mercado.Payments + Mercado.Payments.Contracts
│  │  ├─ FiscalDocuments/  Mercado.FiscalDocuments + .Contracts
│  │  ├─ Identity/  Mercado.Identity + Mercado.Identity.Contracts
│  │  ├─ Customers/ Mercado.Customers + Mercado.Customers.Contracts
│  │  ├─ Tills/     Mercado.Tills + Mercado.Tills.Contracts
│  │  ├─ Audit/     Mercado.Audit + Mercado.Audit.Contracts
│  │  ├─ Settings/  Mercado.Settings + Mercado.Settings.Contracts
│  │  └─ Reporting/ Mercado.Reporting + Mercado.Reporting.Contracts   (só no servidor)
│  │
│  ├─ Ports/                      interfaces de integrações externas (sem implementação)
│  │  ├─ Mercado.Fiscal.Gateway   porta fiscal: preparar, assinar, transmitir, consultar, eventos
│  │  └─ Mercado.Devices          portas de aparelhos: balança, impressora, gaveta
│  │
│  ├─ Adapters/
│  │  ├─ Mercado.Fiscal.Unimake           implementação da porta fiscal com Unimake.DFe
│  │  ├─ Mercado.Fiscal.Simulator         SEFAZ simulada, para testes e treino
│  │  ├─ Mercado.Devices.OpenAC           balança e ESC/POS com OpenAC.Net
│  │  ├─ Mercado.Devices.Simulated        aparelhos simulados (testes e PC sem aparelho)
│  │  ├─ Mercado.Printing                 desenho do cupom (DANFCe) e relatórios impressos, neutro
│  │  ├─ Mercado.Persistence.Terminal     EF Core + SQLite: contexto, migrações, repositórios do caixa
│  │  ├─ Mercado.Persistence.Server       EF Core + PostgreSQL: contexto, migrações, repositórios
│  │  ├─ Mercado.Sync.Terminal            fila de saída, aplicação de alterações, handshake
│  │  ├─ Mercado.Sync.Server              recebimento idempotente, registro de alterações, épocas
│  │  ├─ Mercado.Platform                 segredos protegidos, serviço do SO, caminhos, relógio
│  │  ├─ Mercado.Backup                   pg_dump, age, rclone, retenção, teste de restauração
│  │  └─ Mercado.Monitoring               saúde, alertas, envio de erros (Sentry ou similar)
│  │
│  ├─ Hosts/
│  │  ├─ Mercado.App                      executável Avalonia; escolhe o modo; injeção de dependências
│  │  ├─ Mercado.Ui.Shared                tema, controles, formatação pt-BR
│  │  ├─ Mercado.Ui.Pdv                   telas do caixa (ViewModels + Views)
│  │  ├─ Mercado.Ui.Management            telas de gestão (ViewModels + Views)
│  │  ├─ Mercado.ApiClient                cliente tipado da API, usado pelo modo gestão
│  │  └─ Mercado.Server                   executável ASP.NET Core + tarefas em segundo plano
│  │
│  └─ Tools/
│     ├─ Mercado.Tools.LegacyMigration    SQL Server (cópias) → PostgreSQL
│     └─ Mercado.Tools.Admin              linha de comando: cadastrar e readotar caixa, restaurar (gira época,
│                                         congela séries), exportar pendências, conferir backup, ler o diário de provisionamento
│
├─ tests/
│  ├─ Mercado.<Módulo>.Tests              unidade, um por módulo
│  ├─ Mercado.Architecture.Tests          fronteiras e convenções
│  ├─ Mercado.Contracts.Tests             amostras douradas de todas as versões, OpenAPI
│  ├─ Mercado.Persistence.Terminal.Tests  SQLite real em arquivo, simulação de queda
│  ├─ Mercado.Persistence.Server.Tests    PostgreSQL real (Testcontainers)
│  ├─ Mercado.Sync.Tests                  servidor + 2 caixas em processo, falhas injetadas
│  ├─ Mercado.FiscalDocuments.Scenario.Tests   máquina de estados contra o simulador
│  ├─ Mercado.Ui.Tests                    Avalonia.Headless: fluxos de teclado e fotos de tela
│  ├─ Mercado.Migration.Tests             banco sintético com as anomalias do Anexo D; fixture por regra MIG
│  ├─ Mercado.Performance.Tests           medições (não rodam em todo PR)
│  └─ Mercado.Fiscal.Homologation.Tests   SEFAZ de homologação; manual, nunca no CI
│
├─ tools/                         scripts do repositório (não do produto)
│  └─ verify.ps1                  ÚNICO comando de verificação (PowerShell 7, roda em Windows e Linux)
│
└─ deploy/
   ├─ server/                     instalação, serviço, pg_hba de exemplo, tarefas
   ├─ terminal/                   instalação do caixa, cadastro, primeiro teste de impressão
   └─ runbooks/                   procedimentos: restaurar, trocar PC de caixa, voltar ao legado
```

## 3. O que cada projeto pode referenciar

| Projeto | Pode referenciar | Não pode |
|---|---|---|
| `Mercado.Kernel` | só a biblioteca padrão do .NET | qualquer outro projeto ou pacote |
| `Mercado.<M>.Contracts` | `Kernel`; outros `*.Contracts` só se listados em `MODULES.md` | domínio de qualquer módulo; EF Core; ASP.NET; Avalonia |
| `Mercado.<M>` (domínio + aplicação) | `Kernel`, o próprio `Contracts`, `Contracts` de módulos permitidos, `Ports/*` permitidos | outro módulo que não seja `Contracts`; EF Core; ASP.NET; Avalonia; Unimake; OpenAC; `System.IO` no domínio |
| `Ports/*` | `Kernel`, `Contracts` necessários | qualquer adaptador ou biblioteca externa |
| `Adapters/*` | portas, módulos, bibliotecas externas | `Hosts/*`; outro adaptador, exceto `Platform` |
| `Ui.*` | `Contracts`, aplicação dos módulos (modo caixa), `ApiClient` (modo gestão), `Ui.Shared` | persistência, adaptadores fiscais e de aparelhos diretamente |
| `Mercado.App`, `Mercado.Server` | tudo, para montar a injeção de dependências | regra de negócio própria (só composição) |
| `Tools/*` | o que precisarem | ser referenciados por `src/` |

**Dentro de cada módulo**, as pastas são `Domain/` (entidades, objetos de valor, invariantes, sem entrada e saída) e `Application/` (casos de uso, portas, transação). Casos de uso que só rodam num lado ficam em `Application/Terminal/` ou `Application/Server/`; os comuns ficam na raiz de `Application/`.

## 4. Padrões de compilação (valem para todos os projetos)

- `Nullable` ligado; `TreatWarningsAsErrors` ligado; analisadores do .NET no nível recomendado.
- `Deterministic` e compilação reprodutível.
- Versões de pacotes só em `Directory.Packages.props`, com arquivo de travamento (`packages.lock.json`) e restauração travada no CI.
- `dotnet format --verify-no-changes` faz parte da verificação.
- Datas e números: código interno em cultura invariante; a interface formata em `pt-BR` explicitamente, nunca pela cultura do Windows.
- Proibido no código de produção: `async void` (exceto eventos de tela), `DateTime.Now` (usar o relógio do `Kernel`), `double`/`float` para dinheiro ou quantidade, `Thread.Sleep`, captura de exceção sem registrar.

## 5. Convenções de nomes

- **Código em inglês, documentação e textos de tela em português** [ADR-0013]. O de-para dos termos do negócio está em `GLOSSARY.md` e é obrigatório: por exemplo, sangria é `CashWithdrawal`, fiado é `StoreCredit`, caixa (PC) é `Terminal`, turno de caixa é `TillSession`.
- Siglas fiscais brasileiras ficam como estão, em PascalCase: `Ncm`, `Cest`, `Cfop`, `Csosn`, `Nfce`, `Nfe`, `Ibpt`, `Csc`.
- Um tipo público por arquivo; nome do arquivo = nome do tipo.
- Casos de uso: `VerboSubstantivo` + `Command`/`Query` e `Handler` (`RegisterSaleItemCommand`, `RegisterSaleItemHandler`).
- Eventos: substantivo + particípio (`SaleCompleted`, `FiscalDocumentAuthorized`).
- Erros de negócio: códigos estáveis em maiúsculas (`SALE_ITEM_TAX_RULE_MISSING`), listados em `DOMAIN_RULES.md`.
- Tabelas e colunas: `snake_case`; um esquema do PostgreSQL por módulo (`catalog`, `tax`, `sales`…).
- Limite orientativo: arquivo com mais de 400 linhas ou método com mais de 60 linhas pede divisão; exceções explicadas no PR.

## 6. Comando único de verificação

`pwsh tools/verify.ps1` roda, nesta ordem: restauração travada, compilação com avisos como erro, formatação, testes de unidade, testes de arquitetura, testes de contrato (amostras de todas as versões, OpenAPI, esquema da matriz normativa), testes de persistência, de queda, de sincronização e de cenários fiscais com o simulador, testes de tela, testes de migração, e a checagem de rastreabilidade (toda regra e todo critério `AC-*` com teste). O CI roda o mesmo comando. Um agente só declara uma tarefa pronta depois de rodá-lo sem falhas.

`pwsh tools/verify.ps1 -Mutation` acrescenta o teste de mutação (Stryker.NET) nos núcleos puros; roda antes de cada versão, não em todo PR (`TESTING.md` §1).
