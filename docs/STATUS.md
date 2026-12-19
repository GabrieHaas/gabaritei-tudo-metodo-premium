# Situação (etapa 1 concluída: integração Cakto, só código e testes locais)

## Implementado e testado (local)
- Banco V5: testes de acesso no Postgres local (simulando o Supabase novo) e 13 testes de controle. Banco e aula Fundamentos não foram alterados nesta etapa.
- Cakto, regras puras: assinatura (HMAC), segredo no corpo, janela de horário, liberar em compra paga, revogar em reembolso e chargeback confirmado, ignorar o resto, filtro por produto, deduplicação, minimização de dados. 41 testes (`npm test`) e 6 controles de mutação que falharam como esperado.
- Fluxo completo com repositório simulado: compra gera conta e acesso, reenvio não duplica, reembolso e chargeback revogam, duas compras mantêm acesso, falha de e-mail fica registrada e o reprocessamento resolve.
- Rota real no servidor Next (compilado): 401 sem assinatura ou com assinatura errada; assinatura certa passa a validação (503 porque o banco estava desligado de propósito); rota antiga removida (404); painel exige login.
- Compilação e tipos passam.

## Implementado, mas ainda não testado
- Tudo que fala com o Supabase real: convite por e-mail, definir senha, recuperação, login, favoritos, progresso, histórico, painel, editor, uploads, exercícios, publicação.
- Camada que grava no Supabase (`cakto-supabase.ts`) e o botão Reprocessar do painel.
- Qualquer entrega real da Cakto (cabeçalhos, segredo, formato real dos campos).

## Não implementado
- Hospedagem e variáveis de ambiente. Textos de privacidade e termos. Mostrar erro de publicação no painel. Conteúdo dos outros módulos.

## Dependente de configuração externa
- Hospedagem com HTTPS, variáveis, Auth do Supabase (cadastro público desligado, URLs, modelos de e-mail), envio de e-mail próprio (SMTP), webhook na Cakto.

## Dependente da sua autorização
- Qualquer serviço pago, compra de teste na Cakto, revisão jurídica.

## Pontos em aberto
- Horário da assinatura nas novas tentativas da Cakto (janela padrão 3600 s, a confirmar no primeiro evento real).
- Pré-chargeback e MED são ignorados e anotados em Administração > Eventos. Decisão sua se quiser revogar nesses casos.
- Eventos são aplicados na ordem em que chegam.
