# ADR-0010: Autenticação no caixa sem rede, credencial do caixa e TLS fixado

- **Situação:** Proposta, aguarda usuário (D3: senha de gestão separada). D6 (senha de 6 caracteres do Operador) aprovada pelo usuário em 17/12/2026 (`REQUIREMENTS.md`, REG-05). A parte técnica está aceita pelo arquiteto, pendente de teste
- **Data:** 17/12/2026 · **Revisada na v0.2:** 17/12/2026 (revisão R18 e réplica R3 §3.7) · **Ajustada na v0.2.1:** coerência documental R4 (`CHANGELOG.md`)

## Contexto

O operador precisa entrar e o supervisor precisa liberar ações com o caixa sem rede. As senhas do legado ficavam em texto **[FATO]** e não migram **[REV54]**. A revisão mostrou que replicar o hash de gestão expõe a gestão num disco roubado, que 6 caracteres hexadecimais de pin TLS dão só 24 bits, e que a v0.1 dizia que um caixa revogado continuava vendendo mesmo conectado.

## Decisão

- **Só usuários de caixa** (Operador, Supervisor) são replicados, com o hash da **credencial de caixa** (PBKDF2-HMAC-SHA256, sal por usuário, iterações calibradas). **A credencial de gestão nunca sai do servidor**; quem tem gestão e vende tem senha de caixa separada (D3).
- Supervisor: 10+ caracteres. **Operador: 6+ caracteres** (D6, aprovada em 17/12/2026), com funções mínimas, recusa de senhas triviais e criptografia de disco exigida ou ausência documentada. Até a aprovação, valia o mínimo de 10.
- **Fundamentos que não dependem de D3:** o hash de gestão nunca é replicado. Se o usuário recusar a senha separada (D3), a solução é reavaliada (por exemplo, quem administra não opera caixa); a replicação do hash de gestão não é alternativa.
- Sem rede, valem as permissões da última versão recebida; cada ação sensível grava a versão usada.
- Primeira senha só com o servidor no ar.
- Cada caixa tem credencial própria; o servidor guarda só o hash; o caixa guarda no armazenamento protegido do SO.
- **Cadastro com pin completo:** arquivo em pendrive com a impressão digital SHA-256 inteira, ou código digitado de 20 caracteres base32 (100 bits) + código de uso único. Rotação pelo pin seguinte, anunciado no canal já confiável. Sem PKI.
- **Terminal revogado:** conectado, bloqueia venda e emissão; off-line, o controle é físico. Readoção autenticada não reativa credencial, usuário nem permissão.
- Sessão da gestão por token opaco revogável.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Login só com o servidor no ar | Impede vender sem rede |
| Replicar todos os usuários com a mesma senha (v0.1) | Expõe a gestão num disco roubado |
| Pin de 6 caracteres hexadecimais (v0.1) | 24 bits; fraco |
| PKI própria | Desproporcional para 2 caixas |
| Expirar o login off-line depois de N horas | Para a loja numa queda de rede |
| Argon2id | Exige pacote externo; PBKDF2 está no .NET |

## Consequências

Duas senhas para quem vende e administra. Risco declarado: força bruta off-line nas senhas de caixa de um disco roubado. Aceite: AC-R18.
