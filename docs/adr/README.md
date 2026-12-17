# Registro de decisões de arquitetura (ADR)

Versão 0.2.7 · 17/12/2026 · na v0.2.7, situação dos ADRs 0006, 0010 e 0025 (REG-05); na v0.2.6, ADR-0025 e correções no ADR-0006 (PI-05) e no ADR-0009 (PI-07).

Cada decisão de arquitetura tem um arquivo numerado. Decisão aceita só muda com um ADR novo que a substitua; o antigo fica, marcado como "Substituída por ADR-nnnn". Os ADRs revisados na v0.2 ainda não estavam aceitos e foram reescritos no lugar, com a nota "Revisada na v0.2"; a v0.1 está em `revisao/snapshot-v0.1/`.

**Situações:**

- **Aceita** — decidida e aprovada (só a 0002, herdada da revisão 54).
- **Aceita pelo arquiteto, pendente de teste** (ou **de prova**) — consenso técnico na revisão independente; vale como desenho, mas nada está comprovado até o teste ou a prova técnica indicada passar.
- **Proposta, aguarda usuário** — a parte técnica tem consenso, mas há uma decisão do usuário (`OPEN_QUESTIONS.md` §2) que muda o resultado.
- **Proposta condicionada** — só é adotada se uma condição externa (norma, homologação) se cumprir.
- **Substituída** · **Rejeitada**.

Aceite técnico do arquiteto não substitui a aprovação do usuário onde o `AGENTS.md` a exige.

| ADR | Título | Situação | Depende de |
|---|---|---|---|
| [0000](0000-modelo.md) | Modelo | — | — |
| [0001](0001-monolito-modular.md) | Monólito modular em camadas | Aceita pelo arquiteto, pendente de teste | — |
| [0002](0002-decisoes-herdadas-rev54.md) | Decisões herdadas da proposta, revisão 54 | Aceita (07 e 08/11/2026) | — |
| [0003](0003-identificadores.md) | Identificadores UUIDv7 e sequência por caixa | Aceita pelo arquiteto, pendente de teste | — |
| [0004](0004-dinheiro-e-arredondamento.md) | Dinheiro, quantidade e alíquotas como inteiros; arredondamento e rateio | Aceita pelo arquiteto, pendente de teste | Homologação (arredondamento, HML-4) |
| [0005](0005-acesso-a-dados.md) | EF Core como único acesso a dados | Aceita pelo arquiteto, pendente de teste | — |
| [0006](0006-protocolo-de-sincronizacao.md) | Protocolo de sincronização | Aceita pelo arquiteto, pendente de teste; limites da v0.2.6 aprovados pelo usuário (REG-05) | — |
| [0007](0007-series-fiscais.md) | Séries fiscais novas, por modelo e por encarnação | Aceita pelo arquiteto, pendente de teste | Contador (C3: faixa) |
| [0008](0008-ciclo-do-documento-fiscal.md) | Ciclo do documento fiscal, ação fiscal externa e NF-e no servidor | Aceita pelo arquiteto, pendente de teste | Homologação (HML-1, HML-3, HML-5, HML-6) |
| [0009](0009-regras-tributarias-versionadas.md) | Regras tributárias versionadas e tributação congelada no item | Aceita pelo arquiteto, pendente de teste | Contador (C11, C12) |
| [0010](0010-autenticacao-offline.md) | Autenticação no caixa sem rede, credencial do caixa e TLS fixado | **Proposta, aguarda usuário** | D3 (D6 aprovada, REG-05) |
| [0011](0011-compatibilidade-de-versoes.md) | Compatibilidade de versões, janela de volta e banco em duas fases | Aceita pelo arquiteto, pendente de teste | — |
| [0012](0012-criptografia-do-backup.md) | Backup criptografado, manifesto externo e cópia desconectada | **Proposta, aguarda usuário** | D1, D2, D7 |
| [0013](0013-idioma-do-codigo.md) | Código em inglês, documentação em português | Aceita pelo arquiteto | — |
| [0014](0014-eventos-em-processo.md) | Eventos em processo e efeitos depois do commit | Aceita pelo arquiteto, pendente de teste | — |
| [0015](0015-migracao-em-estagios.md) | Migração em estágios, sem descarte, com identidade estável | Aceita pelo arquiteto, pendente de teste | — |
| [0016](0016-volta-ao-legado.md) | Volta ao sistema antigo | **Proposta, aguarda usuário** | D4 |
| [0017](0017-banco-sem-senha.md) | Acesso ao PostgreSQL sem senha em arquivo | Aceita pelo arquiteto, pendente de prova | F7 |
| [0018](0018-atualizacao-automatica.md) | Atualização automática do app | Aceita pelo arquiteto, pendente de prova | F6 |
| [0019](0019-encarnacao-e-diario-de-provisionamento.md) | Encarnação do banco do caixa e diário de provisionamento | Aceita pelo arquiteto, pendente de teste | — |
| [0020](0020-cnf-derivado.md) | cNF derivado por HMAC | **Proposta condicionada** | HML-2 |
| [0021](0021-matriz-normativa.md) | Matriz normativa fiscal versionada | Aceita pelo arquiteto, pendente de teste | Conteúdo: contador e homologação; D5 |
| [0022](0022-fatos-sem-fk-para-cadastro.md) | Fatos sem dependência de cadastro vivo | Aceita pelo arquiteto, pendente de teste | — |
| [0023](0023-restricoes-por-origem-e-carga-por-insercao.md) | Restrições por origem e carga só por inserção | Aceita pelo arquiteto, pendente de teste | — |
| 0024 | Ferramenta dos testes de arquitetura (reservado para o resultado da prova E0-P9) | — | E0-P9 |
| [0025](0025-preparacao-para-agentes-externos.md) | Preparação para agentes de IA externos | Aceita, aprovada pelo usuário (REG-05); pendente de teste | A integração em si: ADR futuro, decisão do usuário |
