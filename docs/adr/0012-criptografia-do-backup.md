# ADR-0012: Backup criptografado com chave pública, manifesto externo e cópia desconectada

- **Situação:** Proposta, aguarda usuário (D1: cópia horária na nuvem; D2: cópia desconectada semanal; D7: teste semiautomático). A parte técnica está aceita pelo arquiteto, pendente de teste
- **Data:** 17/12/2026 · **Revisada na v0.2:** 17/12/2026 (revisões R16 e R17) · **Ajustada na v0.2.1:** coerência documental R4 (`CHANGELOG.md`)

## Contexto

A proposta prevê backup criptografado "com uma senha forte, guardada fora do servidor" **[REV54]**. Com senha simétrica, o backup automático precisaria da senha no servidor. A revisão mostrou que o manifesto dentro do pacote cifrado não serve para conferir sem decifrar, que dump e XML precisam sair da mesma foto, e que uma credencial do servidor capaz de apagar todos os destinos é um ponto único contra ransomware.

## Decisão

- Criptografar com `age` para duas chaves públicas (dona da loja e usuário). O servidor só tem as chaves públicas.
- Dump, XML e manifesto **da mesma foto** (`pg_export_snapshot` + `pg_dump --snapshot`).
- **Manifesto externo encadeado, sem dados pessoais**, com época, `change_seq`, marcas d'água, cabeça da corrente de auditoria, maior série alocada e o resumo do manifesto anterior. **Não é assinado** (v0.2.1): uma chave no servidor não protege contra quem controla o servidor; o valor vem das cópias fora do alcance dele (`BACKUP_RECOVERY.md` §2).
- Diário de provisionamento e cópias extraordinárias de NF-e seguem a mesma política (cifragem, confirmação, retenção, cópia desconectada, ensaio).
- RPO declarado **por cenário**.
- Cópia horária na nuvem com retenção curta (D1); cópia desconectada semanal fora da loja (D2); credencial de nuvem sem poder de apagar, onde o provedor permitir; alerta de cota.
- Teste de restauração semiautomático: conferência sem decifrar no servidor (prova integridade, não restauração); decifração e comparação mensal com a chave do usuário fora do servidor (D7). Nenhuma chave que decifre backup real fica no servidor; se D7 for recusada, a solução é reavaliada, sem alternativa com chave no servidor.
- **Kit de recuperação** fora da loja; a chave de assinatura de versões fica separada dele.
- `age`, `rclone` e `pg_dump` fixados por versão e resumo.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Senha simétrica no servidor | O servidor invadido revela os backups |
| Criptografia própria do rclone (`crypt`) | Também simétrica |
| Teste de restauração 100% automático | Exige chave privada no servidor |
| Só destinos na nuvem | Uma credencial comprometida alcança todos |

## Consequências

Perder as duas chaves privadas = perder acesso aos backups; mitigado com duas chaves e teste na entrega. Cotas dos drives podem exigir plano pago (decisão do usuário). Aceite: AC-R16, AC-R17.
