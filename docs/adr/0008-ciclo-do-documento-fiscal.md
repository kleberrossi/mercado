# ADR-0008: Ciclo do documento fiscal, ação fiscal externa e NF-e no servidor

- **Situação:** Aceita pelo arquiteto, pendente de teste (pontos legais dependem de homologação: HML-1, HML-3, HML-5, HML-6)
- **Data:** 17/12/2026 · **Revisada na v0.2:** 17/12/2026 (revisões R04, R05, R06, R08 e réplica R3 §3.3)

## Contexto

O caixa assina e transmite a NFC-e. A resposta da SEFAZ pode se perder; a energia pode cair no meio. O legado inutilizou 110 números em 2026 **[FATO]**. A revisão mostrou que a v0.1 tinha uma invariante ("no máximo uma NFC-e válida por venda") que o próprio cancelamento por substituição contradiz; que cancelamento, inutilização e correção não tinham estados completos; e que a NF-e emitida pelo servidor não sobrevive à perda do disco.

## Decisão

- **Máquinas separadas:** venda, documento fiscal, ação fiscal externa e impressão.
- **Padrão único de ação fiscal externa** (autorização, cancelamento, cancelamento por substituição, inutilização): `Requested → Sending → Confirmed | Refused | Uncertain`; tentativas só por inserção; início gravado antes do envio.
- Tempo esgotado e erro de conexão são sempre "incerto". **Duplicidade não é confirmação:** exige consulta correlacionada (chave, tipo, sequência, protocolo, resultado).
- Incerto se resolve só por consulta. Sem como consultar e com o cliente esperando: contingência com número novo; depois, cancelamento por substituição do original se ele tiver sido autorizado.
- **Documento canônico:** uma venda nativa concluída tem exatamente um; outro autorizado fica `extra_authorized`, visível e em conciliação (`conflict_status`).
- **Número "não consta":** inutilização como cerca só se a norma e a homologação comprovarem a exclusão mútua (HML-3); senão, pendência explícita. Consultas negativas espaçadas não são prova.
- XML versionado; correção de destinatário só depois de rejeição e com permissão.
- Venda paga e sem documento autorizado fica `paid_fiscal_pending`; não é abandonada sem estorno registrado.
- Impressão como `print_job`, depois do commit.
- Reconciliador único por processo, só nas séries de que é dono.
- Recuperação na inicialização a partir do último estado gravado; nenhum estado desconhecido vira sucesso.
- **NF-e modelo 55 emitida pelo servidor**, mesma máquina; **só transmite depois de cópia externa confirmada** do XML assinado e da chave; `nfeProc` recomposto pela consulta (HML-1).
- Prazos e códigos legais vêm da matriz normativa [ADR-0021].
- A porta `IFiscalGateway` usa só tipos próprios.

## Alternativas consideradas

| Alternativa | Por que não |
|---|---|
| Reemitir com número novo a cada falha | Gera duas notas para a mesma venda |
| Esperar a SEFAZ sem contingência | Para a venda quando a internet cai |
| Emitir NF-e no caixa | Rara, precisa de mais dados e de tela de gestão |
| Diário genérico de NF-e | Para duas notas por ano, cópia confirmada por evento é mais simples |
| Tratar duplicidade como confirmação | Pode confirmar evento diferente do pretendido |

## Consequências

Depende de a biblioteca oferecer consulta por chave e de evento, contingência e o evento de cancelamento por substituição: critérios do teste de homologação. Aceite: AC-R04, AC-R05, AC-R06, AC-R07, AC-R08.
