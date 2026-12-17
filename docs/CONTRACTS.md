# Contratos internos e externos

Versão 0.2.7 · 17/12/2026 · Corrigida na revisão de coerência R4; na v0.2.6, idempotência em toda escrita e OpenAPI descrito (ADR-0025); na v0.2.7, `Pct4` e `Actor` no §3 (`CHANGELOG.md`) · Consolidada após a revisão independente (rodadas R1 a R3).

Um contrato é tudo o que uma parte do sistema promete a outra. Este documento diz quais contratos existem, como são versionados e como uma mudança é feita sem quebrar quem depende deles.

## 1. Tipos de contrato

| Contrato | Forma | Versão | Regra de compatibilidade | Teste que garante |
|---|---|---|---|---|
| Entre módulos, no mesmo processo | Interfaces e DTOs nos projetos `*.Contracts` | A do repositório (compilam juntos) | Mudança no `Contracts` exige atualizar este documento e os testes no mesmo PR | Arquitetura + unidade |
| Sincronização caixa ↔ servidor | JSON sobre HTTPS, `contracts/sync/v1` | `protocol` (inteiro) + versão por tipo de mensagem (`sale.completed@1`) | O servidor **lê** toda versão já publicada (por *upcasters*); o caixa **emite** a versão combinada no aperto de mão | Amostras douradas de **todas** as versões publicadas, desserializadas, convertidas e aplicadas |
| API de gestão | HTTP/JSON, `/api/v1`, OpenAPI em `contracts/openapi/v1.json` | Caminho `/api/vN` | Dentro de `v1` só mudanças aditivas | Diferença do OpenAPI gerado contra o versionado |
| Porta fiscal | Interface `Mercado.Fiscal.Gateway` | A do repositório | Tipos próprios, nunca tipos da Unimake | Mesma bateria de cenários contra o simulador e contra cada adaptador |
| Portas de aparelhos | Interface `Mercado.Devices` | A do repositório | Idem | Testes com aparelho simulado; teste manual na loja |
| Banco do caixa (SQLite) | Migrações EF Core | `schema_version` + `min_app_version` gravados no banco | Só mudanças aditivas [ADR-0011] | Teste: versão anterior do app abre o banco migrado |
| Banco do servidor (PostgreSQL) | Migrações EF Core | Histórico de migrações | Expandir e depois contrair, em versões separadas | Teste: API anterior roda sobre o esquema novo |
| Leitura para relatórios | Visões do esquema `reporting` | Nome da visão com sufixo de versão quando quebrar (`v_sales_daily_v2`) | Visões antigas mantidas até nenhum relatório usar | Testes de relatório |
| Arquivo de backup | Pacote `.tar.age` com manifesto interno + manifesto externo encadeado (não assinado) | `backup_format` no manifesto | Restauração lê o formato atual e o anterior | Teste de restauração semiautomático + teste automatizado |
| Matriz normativa | `contracts/fiscal/normative/sp.v1.json` + esquema | Versão do arquivo | Muda só por versão do sistema, com o aceite do contador registrado [ADR-0021] | Validação do esquema; testes que leem a matriz |
| Manifesto de versão do sistema | JSON assinado com Ed25519 | Versão do app | Contém versão, resumos dos pacotes, `min_app_version`, versões de mensagem emitidas e se a versão abre ou encerra a janela de volta | Conferência da assinatura antes de instalar [ADR-0018] |

## 2. Contratos entre módulos

- **O que pode estar num `Contracts`:** interfaces de consulta e de comando, DTOs imutáveis (`record`), eventos, enums de domínio públicos, códigos de erro.
- **O que não pode:** entidades de domínio, tipos do EF Core, `IQueryable`, tipos de bibliotecas externas, lógica.
- **Imutabilidade:** todo DTO é `sealed record` com propriedades `init`. Coleções expostas como `IReadOnlyList<T>`.
- **Erros esperados não são exceções.** Toda operação que pode falhar por regra de negócio devolve `Result<T>` com `Error(Code, Message, Details)`. Exceção é só para defeito ou falha de infraestrutura.
- **Assíncrono:** métodos que fazem entrada e saída terminam em `Async` e recebem `CancellationToken`.

## 3. Tipos básicos do `Mercado.Kernel`

| Tipo | Definição | Motivo |
|---|---|---|
| `Money` | `long` em centavos; operações com arredondamento explícito | Sem erro de ponto flutuante; igual no SQLite e no PostgreSQL [ADR-0004] |
| `Quantity` | `long` em milésimos (3 casas), com a unidade | O legado usa 3 casas; balança em kg com grama de resolução [ADR-0004] |
| `Pct4` | `long` em percentual com 4 casas (1% = 10.000) | Alíquotas exatas, sem ponto flutuante [ADR-0004] |
| `UnitPrice` | `long` em centavos por unidade | O preço de venda da loja tem 2 casas **[FATO]** |
| Identificadores | `readonly record struct` por entidade (`SaleId`, `ProductId`…) envolvendo um `Guid` UUIDv7 | Gerados no caixa sem consultar o servidor; ordenáveis no tempo; um tipo por entidade evita trocar um id por outro [ADR-0003] |
| `TerminalSequence` | `long`, contígua por caixa, começando em 1 | Detecta buraco e reenvio na sincronização [ADR-0006] |
| `Result<T>`, `Error` | Resultado com código estável | Testável e legível por agentes |
| `IClock` | Hora UTC + fuso `America/Sao_Paulo` | Testes controlam o tempo; nada usa `DateTime.Now` |
| `Actor` | Quem age: tipo (`User`, `Terminal`, `System`; `Integration` reservado), identificador, usuário responsável, canal e identificador de correlação | Todo comando e toda conferência de permissão recebem quem pediu; nenhum caso de uso lê sessão ou tela [ADR-0025] |
| `IDomainEvent` | Marcador de evento | Despacho pela unidade de trabalho [ADR-0014] |

## 4. API de gestão `/api/v1`

### 4.1 Convenções

- JSON com nomes em `camelCase`; datas em ISO 8601 com fuso; dinheiro como inteiro em centavos, em campos com sufixo `Cents`; quantidade com sufixo `Milli`.
- **Erros:** RFC 9457 (*Problem Details*) com o campo extra `code` estável (o mesmo código de `DOMAIN_RULES.md`).
- **Concorrência:** toda edição envia a versão que leu (`If-Match` com a `rowVersion`); versão desatualizada devolve 409. Duas pessoas nunca sobrescrevem uma à outra sem saber.
- **Repetição segura:** toda escrita (`POST`, `PUT`, `DELETE` e ações) aceita o cabeçalho `Idempotency-Key` [ADR-0025]. A chave vale **por credencial + método + rota**, fica guardada 24 horas com o resumo do corpo e a resposta; repetir com a mesma chave e o mesmo corpo devolve a mesma resposta; mesma chave com **corpo diferente** devolve **422** (`IDEMPOTENCY_KEY_REUSED`). Para ações fiscais, a chave é só a proteção do pedido HTTP: a proteção do efeito externo é a ação fiscal (`FISCAL_SPEC.md` §5.2).
- **Paginação** por cursor (`?after=…&limit=…`), limite máximo de 500. Exceção: `GET /api/v1/sync/changes`, cujo limite conta linhas examinadas e vai até 1.000 (`SYNC_PROTOCOL.md` §3.2).
- **Autenticação:** usuário entra com login e senha e recebe um token opaco de sessão (guardado como hash no servidor, expira em 12 horas de inatividade, revogável). Caixas usam a própria credencial (§5). Credencial de integração para agentes externos: reservada, não existe no v1 [ADR-0025]. Detalhes em `SECURITY.md`.
- **Descrição das operações:** no OpenAPI, cada operação tem `operationId` estável, resumo, permissão exigida e códigos de erro possíveis [ADR-0025].

### 4.2 Recursos iniciais

| Grupo | Rotas | Permissão |
|---|---|---|
| Sessão | `POST /auth/login`, `POST /auth/logout`, `POST /auth/password` | — |
| Produtos | `GET/POST /catalog/products`, `GET/PUT /catalog/products/{id}`, `POST /catalog/products/{id}/prices`, `GET /catalog/groups` | `catalog.read`, `catalog.write`, `price.change` |
| Fiscal do produto | `GET/PUT /tax/products/{id}/profile`, `GET /tax/pending-review` | `tax.read`, `tax.write` |
| Regras fiscais | `GET /tax/rule-sets`, `POST /tax/rule-sets` (rascunho), `POST /tax/rule-sets/{id}/approve`, `POST /tax/rule-sets/{id}/publish`, `POST /tax/rule-sets/{id}/simulate` | `tax.rules.edit`, `tax.rules.approve` |
| Tabelas oficiais | `POST /tax/reference/{ncm|cest|ibpt}/import` | `tax.reference.import` |
| Clientes | `GET/POST /customers`, `GET/PUT /customers/{id}` | `customer.read`, `customer.write` |
| Usuários | `GET/POST /identity/users`, `PUT /identity/users/{id}/roles`, `POST /identity/users/{id}/reset-password` | `user.admin` |
| Caixas | `GET /terminals`, `POST /terminals/enrollment-codes` (cadastro ou readoção; gera também o arquivo de cadastro), `POST /terminals/{id}/revoke`, `POST /terminals/{id}/readopt`, `POST /terminals/{id}/retire` (aposentar: toma as séries) | `terminal.admin`, `terminal.retire` |
| Vendas | `GET /sales`, `GET /sales/{id}` | `sales.read` |
| Fiscal | `GET /fiscal/documents`, `POST /fiscal/nfe` (NF-e modelo 55), `POST /fiscal/documents/{id}/cancel` (**só NF-e e documentos de séries tomadas pelo servidor**; NFC-e de série de caixa é cancelada no caixa dono, `FISCAL_SPEC.md` §4.3), `GET /fiscal/pending`, `GET /fiscal/series` | `fiscal.read`, `fiscal.nfe.issue`, `fiscal.cancel` |
| Vendas: pendências | `GET /sales/paid-fiscal-pending`, `GET /sales/reconciliation` | `sales.read` |
| Sincronização (administração) | `GET /sync/quarantine`, `POST /sync/quarantine/{id}/replay`, `POST /sync/import-package`, `GET /sync/recovered-references`, `POST /sync/recovered-references/{id}/apply`, `POST /sync/incarnations/{id}/resolve` | `sync.admin` |
| Versões | `POST /admin/release/activate-incompatible` (encerra a volta simples; `DEPLOYMENT.md` §6) | `release.admin` |
| Relatórios | `GET /reports/{nome}?…` | `reports.read` |
| Configurações | `GET/PUT /settings/store`, `GET/PUT /settings/terminals/{id}` | `settings.admin` |
| Saúde | `GET /health` (sem autenticação, sem dado sensível), `GET /admin/health/details` | `admin` |

A sincronização usa rotas próprias (`/api/v1/sync/*`), descritas em `SYNC_PROTOCOL.md`.

## 5. Credencial do caixa

- Cada caixa é cadastrado com um código de uso único gerado na gestão (válido por 30 minutos), entregue por **arquivo em pendrive** ou **digitado com o pin de 100 bits** (`SECURITY.md` §6).
- O servidor grava o cadastro no **diário de provisionamento** e só responde depois da cópia externa confirmada (`FISCAL_SPEC.md` §4.2). Devolve `terminalId`, `terminalNumber`, `incarnationId`, a série de NFC-e e um segredo aleatório de 256 bits. O servidor guarda só o hash do segredo.
- O caixa guarda o segredo no armazenamento protegido (`SECURITY.md` §4) e o envia em cada pedido (`Authorization: Terminal <id>:<segredo>`), sempre sobre TLS com certificado fixado.
- **Encarnação [ADR-0019]:** o banco do caixa guarda `incarnationId` e o vínculo com a máquina (MachineGuid no Windows, `machine-id` no Linux). Banco em outra máquina, banco marcado `backup_copy`, ou contadores locais atrás do que o servidor já recebeu = o caixa **não emite** e pede reprovisionamento.
- **Caixa revogado (v0.1 corrigida):** conectado, recebe `revoked` no aperto de mão e **bloqueia venda nova e emissão**, preservando os dados para exportação. Off-line, continua vendendo, porque não sabe da revogação; o controle é físico. Nada se perde em nenhum dos casos **[P4]**.

## 6. Compatibilidade de versões entre servidor e caixas

Responde ao ponto crítico "compatibilidade entre versões diferentes do servidor e dos caixas". Decisão em [ADR-0011].

### 6.1 O que tem versão

| Item | Formato | Exemplo |
|---|---|---|
| App e servidor | SemVer | `1.4.2` |
| Protocolo de sincronização | inteiro | `1` |
| Cada tipo de mensagem | `tipo@versão` | `sale.completed@1` |
| API de gestão | no caminho | `/api/v1` |
| Esquema do SQLite do caixa | inteiro + `min_app_version` | `7`, `1.3.0` |

### 6.2 Regras

1. **O servidor lê toda versão já publicada** de cada tipo de mensagem, por *upcasters* (funções puras `@1 → @2 → …`) testados com as amostras de cada versão. A `inbox` guarda os bytes originais. Isso permite reenviar mensagens antigas depois de restaurar o servidor. Protocolo de transporte incompatível: o servidor responde 426; o caixa mostra "atualização obrigatória", **continua vendendo** e acumula.
2. **Ordem de atualização:** servidor primeiro (depois do backup), depois um caixa piloto, depois os demais no dia útil seguinte (`DEPLOYMENT.md`).
3. **Aperto de mão (`/sync/handshake`):** o caixa informa versão do app, protocolos e versões de mensagem que entende; o servidor responde, por tipo, a versão que o caixa deve **emitir** (a mais nova que os dois entendem), a época, o `session_id` e a situação do terminal (`SYNC_PROTOCOL.md` §2.2). Se o servidor voltar de versão, o caixa volta a emitir a versão anterior nas mensagens novas.
4. **Evolução de mensagem:** campo novo é opcional e tem valor padrão; quem lê ignora campo desconhecido; campo nunca muda de significado nem de tipo; remover ou tornar obrigatório exige versão nova da mensagem (`@2`), e o servidor passa a aceitar `@1` e `@2` até todos os caixas atualizarem.
5. **Banco do servidor:** mudança destrutiva (remover ou renomear coluna, mudar tipo) é feita em duas versões: a primeira adiciona e passa a gravar nos dois lugares; a segunda (contração) só depois de fechada a **janela de volta** (uma versão + 14 dias). Voltar a versão do servidor é reinstalar o executável anterior; **nunca restaurar o banco**.
   - **Durante a janela de volta**, a versão nova grava só formatos e estados que a anterior entende. Ativar algo incompatível é ação administrativa explícita (`release.admin`), auditada, com o aviso "isto encerra a volta simples para a versão anterior" (`DEPLOYMENT.md` §6).
6. **Banco do caixa:** só mudanças aditivas (tabela nova, coluna nova que aceita nulo ou tem padrão, índice). O banco grava `min_app_version`; a versão anterior do app abre o banco se for igual ou maior que esse mínimo. Isso permite voltar a versão de um caixa **sem restaurar o SQLite**, e portanto sem perder vendas feitas depois da atualização.
7. **Mensagens na fila sobrevivem à atualização:** a fila guarda os bytes, o tipo e a versão de cada mensagem; o servidor aplica conforme a versão gravada (convertida pelos *upcasters*), não conforme a versão atual do caixa.

## 7. Porta fiscal (`Mercado.Fiscal.Gateway`)

Resumo; o comportamento esperado de cada resultado está em `FISCAL_SPEC.md`.

```csharp
public interface IFiscalGateway
{
    // Monta e assina; não transmite. O XML volta para ser gravado antes do envio.
    Task<Result<SignedFiscalDocument>> PrepareAsync(FiscalDocumentPayload payload, EmissionMode mode, CancellationToken ct);
    Task<TransmissionOutcome> TransmitAsync(SignedFiscalDocument document, CancellationToken ct);
    Task<QueryOutcome> QueryByAccessKeyAsync(AccessKey key, CancellationToken ct);
    Task<ServiceStatus> GetServiceStatusAsync(DocumentModel model, CancellationToken ct);
    Task<EventQueryOutcome> QueryEventAsync(AccessKey key, FiscalEventType type, int sequence, CancellationToken ct);
    Task<EventOutcome> CancelAsync(CancelRequest request, CancellationToken ct);
    Task<EventOutcome> CancelBySubstitutionAsync(CancelBySubstitutionRequest request, CancellationToken ct);
    Task<InutilizationOutcome> InutilizeAsync(InutilizationRequest request, CancellationToken ct);
}
```

- `TransmissionOutcome` é uma união fechada: `Authorized(protocolo, xmlProc)`, `Rejected(cStat, motivo)`, `Denied(cStat, motivo)`, `Uncertain(motivo)`. **Tempo esgotado, conexão caída e resposta ilegível são sempre `Uncertain`**, nunca `Rejected`.
- `QueryOutcome`: `Authorized(protocolo, protNFe)`, `NotFound`, `Canceled(...)`, `Unavailable(motivo)`. O `protNFe` permite recompor o `nfeProc` com o XML assinado guardado **[HOMOLOGAÇÃO: HML-1]**.
- `EventOutcome`: `Homologated(protocolo, xml)`, `Rejected(cStat, motivo)`, `Duplicate(cStat)`, `Uncertain(motivo)`. **`Duplicate` não é confirmação:** o chamador faz a consulta correlacionada (`QueryEventAsync`) e só confirma com chave, tipo, sequência, protocolo e resultado conferidos (`FISCAL_SPEC.md` §5.2).
- `InutilizationOutcome`: mesma regra.
- Nenhum tipo da Unimake (ou de qualquer biblioteca) aparece na interface.
- O certificado e o CSC chegam ao adaptador por `ICertificateProvider` e `ICscProvider`, nunca por parâmetro de método nem por configuração em texto.

## 8. Portas de aparelhos (`Mercado.Devices`)

| Porta | Operações | Observação |
|---|---|---|
| `IScale` | `ReadAsync() → ScaleReading(peso, estável, erro)` | Peso instável ou negativo vira erro tratável na tela **[FATO, dossiê]** |
| `IReceiptPrinter` | `PrintAsync(PrintDocument)`, `GetStatusAsync()` | Recebe um documento neutro (linhas, negrito, QR Code, corte) montado por `Mercado.Printing` |
| `ICashDrawer` | `OpenAsync()` | Na loja, pela impressora **[FATO]** |

Falha de aparelho nunca desfaz uma venda gravada. Impressão e gaveta são efeitos **depois do commit**, a partir do `print_job` gravado na transação (`MODULES.md` §1). Resultado incerto: a tela oferece segunda via; a gaveta nunca reabre sozinha (PAG-010).

## 9. Como mudar um contrato

1. Classificar a mudança: aditiva (compatível) ou quebra.
2. Aditiva: atualizar o contrato, este documento, as amostras douradas e os testes no mesmo PR.
3. Quebra: só com ADR. Para sincronização e API, criar a versão nova e manter a anterior pelo período da §6. Para os bancos, seguir as duas fases.
4. A verificação (`tools/verify.ps1`) falha se o OpenAPI gerado, os esquemas JSON ou as amostras mudarem sem o arquivo versionado correspondente ter sido atualizado.
