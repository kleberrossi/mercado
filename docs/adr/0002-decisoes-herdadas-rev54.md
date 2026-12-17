# ADR-0002: Decisões herdadas da proposta, revisão 54

- **Situação:** Aceita (07/11/2026 e 08/11/2026, seção 14 do handoff)
- **Data do registro:** 17/12/2026

## Contexto

Estas decisões foram tomadas antes desta especificação e não estão em revisão. Ficam registradas aqui para que nenhum agente as trate como opcionais.

## Decisão

| Data | Decisão |
|---|---|
| 07/11/2026 | Servidor na loja, não na nuvem; backup no disco local, no Google Drive e no OneDrive, como cópia criptografada e não sincronização; desenho pronto para a nuvem (Supabase + Vercel) |
| 07/11/2026 | C# com .NET 10, Avalonia e ASP.NET Core; banco central PostgreSQL; caixa com SQLite |
| 08/11/2026 | NFC-e e NF-e com Unimake.DFe; aparelhos com OpenAC.Net; ACBrLib como plano B; APIs fiscais fora do caminho principal; escolha confirmada no teste do começo da etapa 3 |
| rev 54 | Módulo tributário separado do cadastro comercial; série de NFC-e por caixa; só o caixa cria dados sem conexão; identificação das vendas do legado por caixa + número original; conciliação das duplicidades; saneamento fiscal como condição para a produção |

**Complemento desta especificação:** a versão major do PostgreSQL é escolhida, na instalação, entre as suportadas pela Supabase naquele momento, para manter a ida à nuvem como uma restauração simples.

## Consequências

Mudar qualquer item acima exige ADR novo e aprovação explícita do usuário.
