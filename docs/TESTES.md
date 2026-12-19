# Roteiro de testes no seu Supabase real
Marque cada item só depois de executar. Nunca me envie senhas ou chaves; envie só o resultado (passou/falhou) e a mensagem de erro, se houver.
Preparação: siga o README.md até o passo 8 e rode `npm run dev` (ou publique). Crie 2 contas de aluno de teste com e-mails seus (ex.: voce+aluno1@gmail.com).

| # | Teste | Como fazer | Resultado esperado |
|---|---|---|---|
| 1 | Banco criado | SQL Editor: rodar 0001, 0002, 0003 | sem erro; tabela `lessons` com 1 linha |
| 2 | Cadastro público bloqueado | Tente `SEU_SITE/login`: não existe "criar conta". No painel Supabase, Sign Up desligado | nenhuma forma de se cadastrar |
| 3 | Sem login | Abrir `/`, `/admin`, `/aula/qualquer` deslogado | redireciona para /login |
| 4 | Criar conta de aluno | Admin do Supabase: Authentication > Users > Invite user (e-mail do aluno 1) | e-mail de convite chega |
| 5 | Definir senha | Abrir o link do e-mail | abre "Defina sua senha"; salvar com 8+ caracteres entra no sistema |
| 6 | Aluno sem acesso | Ainda sem liberar: entrar com aluno 1 | tela "Acesso não liberado" |
| 7 | Liberar acesso | Entrar como admin > Administração > Alunos > Liberar aluno 1 | aluno 1 passa a ver o dashboard |
| 8 | Login e logout | Sair e entrar de novo; senha errada | senha errada mostra aviso, sem detalhes |
| 9 | Recuperar senha | /esqueci-senha com e-mail do aluno 1 e com um e-mail inexistente | mesma mensagem nos dois; e-mail chega só ao existente; link leva a "Defina sua senha" |
| 10 | E-mails | Conferir remetente, links (devem apontar para o SEU site), spam | links corretos; se cair em spam, configurar e-mail próprio (SMTP) |
| 11 | Favoritos | Aluno 1 favorita um módulo, atualiza a página, sai e entra | continua favoritado |
| 12 | Progresso e histórico | Aluno 1 abre a aula e marca como concluída | % no início sobe; "Continuar estudando" mostra a aula |
| 13 | Separação de dados | Entrar com aluno 2 (liberado) | não vê favoritos nem progresso do aluno 1 |
| 14 | Aluno não vira admin | Com aluno logado, abrir `/admin` | volta para o início |
| 15 | Rascunho invisível | Admin cria aula e salva como rascunho; aluno procura | aluno não vê |
| 16 | Criar/editar aula | Admin: criar aula, usar barra de ferramentas (título, lista, tabela, fórmula, imagem) | prévia ao lado mostra tudo; imagem aparece |
| 17 | PDF | Admin envia PDF; aluno abre a aula publicada e baixa | download funciona; link não funciona deslogado |
| 18 | Exercício | Admin cadastra exercício; aluno responde | mostra correto/errado e o comentário |
| 19 | Publicar | "Aprovar e publicar" | aluno passa a ver; Fundamentos da Redação continua igual |
| 20 | Revogar acesso | Admin revoga aluno 2 | aluno 2 cai na tela "Acesso não liberado" |
| 21 | Auditoria | SQL: `select * from audit_log order by at desc limit 20;` | ações do admin registradas |
| 22 | Celular | Abrir no celular: dashboard, biblioteca, aula, editor | sem rolagem lateral; botões tocáveis |
