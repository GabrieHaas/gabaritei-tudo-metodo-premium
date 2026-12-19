# Privacidade e menores: rascunho de trabalho (NÃO é texto jurídico)
Nada aqui declara conformidade legal. As páginas /privacidade e /termos mostram "em elaboração" até haver texto revisado por advogado.

## Dados tratados hoje
E-mail e nome (se vierem da compra), dados de acesso (login), favoritos, progresso e histórico de aulas, pedido e status de pagamento (Cakto), registro de ações do admin. Não coletamos idade, CPF, telefone nem endereço. Mantenha assim (coleta mínima).

## Já implementado
Acesso restrito por conta, isolamento dos dados de cada aluno no banco (testado localmente), exclusão de conta e dados pelo painel (Alunos > Excluir), chaves privadas só no servidor, arquivos privados.

## Decisões que dependem de advogado
1. Texto da política de privacidade e dos termos de uso.
2. Como tratar alunos menores: a LGPD tem regra específica para dados de crianças e adolescentes. Se a interpretação exigir consentimento de responsável, será preciso definir como obter e registrar. O comprador costuma ser o responsável, mas isso precisa de validação jurídica.
3. Base legal, prazo de guarda, encarregado de dados (contato), compartilhamento com Supabase, hospedagem e Cakto (operadores), transferência internacional.
4. Procedimento para pedidos de titulares (acesso, correção, exclusão) e para incidentes.

## Próximo passo técnico depois do texto aprovado
Aceite dos termos no primeiro acesso, com data registrada, e campo opcional de confirmação do responsável.
