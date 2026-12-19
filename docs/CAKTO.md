# Integração Cakto (checkout) → Gabaritei Tudo (plataforma própria)
A Cakto é só o checkout (compra única de R$ 19,90). Não usamos a área de membros dela.

## Fluxo
1. Cliente paga na Cakto. 2. A Cakto envia `purchase_approved` para `SEU_SITE/api/webhooks/cakto`.
3. Validamos a assinatura, guardamos o evento (versão minimizada) e criamos a conta, que recebe por e-mail o link para definir a senha.
4. `refund` ou `chargeback` confirmado: o acesso é revogado automaticamente (se o aluno não tiver outra compra ativa).

## Regras implementadas (conforme docs.cakto.com.br/conceitos/webhooks)
- **Autenticidade**: assinatura `X-Cakto-Signature` (`v1=` + HMAC-SHA256 de `{X-Cakto-Timestamp}.{corpo cru}` com o segredo). Se não vier a assinatura, aceita o campo `secret` do corpo. Assinatura presente e errada = recusa.
- **Janela do horário**: 3600 s por padrão (`CAKTO_TOLERANCE_SECONDS`). A documentação cita 5 min como exemplo, mas as novas tentativas podem chegar até 30 min depois. A repetição do mesmo evento é bloqueada de qualquer forma pela chave de deduplicação. **A confirmar no primeiro evento real**: se o horário é renovado nas novas tentativas.
- **Concede acesso**: `purchase_approved` com `data.status = paid`.
- **Revoga**: `refund`; `chargeback` somente com `data.status = chargedback` (confirmado). Pré-chargeback/MED chegam com outro status e são **ignorados e anotados** em "Eventos" para você decidir.
- **Ignora (anotado)**: `purchase_refused`, `pix_gerado`, `boleto_gerado`, `refund_requested`, abandono de checkout, assinaturas etc.
- **Duplicidade**: chave = evento + id do pedido + situação + datas. Repetição não cria nada de novo.
- **Falha ao processar**: o evento fica guardado, a resposta é 2xx (a Cakto não reenvia respostas de erro) e o painel mostra "FALHOU" com o botão **Reprocessar**. Se nem o armazenamento estiver disponível, responde 503; nesse caso reenvie pela Cakto ("Reenviar Evento").
- **Privacidade**: só gravamos pedido, situação, datas, nome e e-mail. Não gravamos CPF, telefone, endereço, cartão nem Pix.
- **Produto**: se `CAKTO_PRODUCT_IDS` estiver preenchido, só esse produto concede ou revoga acesso.
- **Limite conhecido**: eventos são aplicados na ordem em que chegam.

## Configurar no painel da Cakto (depois da hospedagem)
Integrações > Webhooks > criar. URL: `https://SEU_SITE/api/webhooks/cakto`. Produto: o de R$ 19,90. Eventos: `purchase_approved`, `refund`, `chargeback`. A Cakto gera o segredo; copie-o direto para a variável `CAKTO_WEBHOOK_SECRET` da hospedagem (nunca no chat).

## O que não foi testado
Tudo o que depende da Cakto real (envio, cabeçalhos reais, segredo) e do Supabase real (convite, e-mails). Os testes locais usam eventos sintéticos montados a partir da documentação.
