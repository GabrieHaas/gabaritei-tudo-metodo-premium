# Gabaritei Tudo: guia de publicação (nada aqui gera custo até você aprovar)

## 1. Criar o projeto no Supabase (plano Free serve para testar)
1. Acesse supabase.com, clique em **Start your project** e entre com e-mail ou GitHub.
2. **New project**: nome `gabaritei-tudo`, escolha uma senha forte para o banco (guarde), região **South America (São Paulo)**.
3. Quando terminar, abra **SQL Editor > New query**. Cole o conteúdo de `supabase/migrations/0001_init.sql` e clique **Run**. Repita com `0002_seed.sql` e `0003_pedagogia.sql` (cria etapas, anos, níveis e o armazenamento privado de arquivos). Testes: veja `docs/TESTES.md`.
4. **Authentication > Sign In / Providers**: desligue **Allow new users to sign up** (sem cadastro público).
5. **Authentication > URL Configuration**: em Site URL coloque o endereço do seu site. Em Redirect URLs adicione `SEU_SITE/auth/confirm`.
6. **Authentication > Email Templates**: nos modelos **Invite user** e **Reset password**, troque o link por:
   - Invite: `{{ .SiteURL }}/auth/confirm?token_hash={{ .TokenHash }}&type=invite&next=/definir-senha`
   - Reset: `{{ .SiteURL }}/auth/confirm?token_hash={{ .TokenHash }}&type=recovery&next=/definir-senha`
7. **Project Settings > API**: copie a **Project URL**, a chave **anon** e a **service_role** (esta é secreta).
8. Seu primeiro administrador: crie seu usuário em **Authentication > Users > Add user**, depois no SQL Editor rode:
   `update profiles set role='admin' where id=(select id from auth.users where email='SEU_EMAIL');`

## 2. Variáveis (copie `.env.example`, ou cadastre na hospedagem)
`NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `CAKTO_WEBHOOK_SECRET` (invente um texto longo e aleatório), `NEXT_PUBLIC_SITE_URL`.

## 3. Cakto
Veja `docs/CAKTO.md`. O segredo do webhook é gerado pela Cakto; cole-o na variável `CAKTO_WEBHOOK_SECRET` da hospedagem, nunca no chat.

## 4. Rodar
`npm install` e `npm run dev`. Para publicar, use a hospedagem de sua escolha (Vercel, por exemplo). Confirme preços antes de contratar.
