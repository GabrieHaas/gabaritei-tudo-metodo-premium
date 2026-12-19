\set ON_ERROR_STOP on
insert into auth.users(id,email) values ('00000000-0000-0000-0000-00000000000a','admin@t'),('00000000-0000-0000-0000-0000000000b1','ativo1@t'),('00000000-0000-0000-0000-0000000000b2','ativo2@t'),('00000000-0000-0000-0000-0000000000c0','semacesso@t');
update profiles set role='admin' where id='00000000-0000-0000-0000-00000000000a';
insert into entitlements(user_id,status) values('00000000-0000-0000-0000-0000000000b1','active'),('00000000-0000-0000-0000-0000000000b2','active'),('00000000-0000-0000-0000-0000000000c0','revoked');
insert into lessons(module_id,slug,title,status) select m.id,'rascunho-x','Rascunho secreto','rascunho' from modules m join disciplines d on d.id=m.discipline_id where d.slug='redacao' and m.sort=0;
insert into modules(discipline_id,title,status) select id,'Modulo rascunho','rascunho' from disciplines where slug='matematica';
insert into lessons(module_id,slug,title,status,approved_at,body_html) select id,'pub-em-rascunho','Publicada em modulo rascunho','publicado',now(),'x' from modules where title='Modulo rascunho';
insert into disciplines(slug,name,status) values('disc-rascunho','Disc rascunho','rascunho');
insert into modules(discipline_id,title,status) select id,'Modulo pub em disc rascunho','rascunho' from disciplines where slug='disc-rascunho';
insert into lessons(module_id,slug,title,status,approved_at,body_html) select id,'l-d','Aula em disc rascunho','publicado',now(),'x' from modules where title='Modulo pub em disc rascunho';
update modules set status='publicado' where title='Modulo pub em disc rascunho';
insert into modules(discipline_id,title,status) select id,'Modulo rascunho em disc publicada','rascunho' from disciplines where slug='redacao';
insert into lessons(module_id,slug,title,status,approved_at,body_html) select id,'l-m','Aula publicada em modulo rascunho','publicado',now(),'x' from modules where title='Modulo rascunho em disc publicada';
insert into materials(lesson_id,title,storage_path) select id,'m','lessons/'||id||'/f.pdf' from lessons;
insert into exercises(lesson_id,level,prompt,options,answer_index,explanation) select id,'basico','p','["a","b"]'::jsonb,0,'e' from lessons;
insert into storage.objects(bucket_id,name) select 'lesson-files','lessons/'||id||'/f.pdf' from lessons;
create function t_hid_m() returns uuid language sql security definer as $$ select id from public.modules where title='Modulo rascunho' $$;
create function t_hid_l() returns uuid language sql security definer as $$ select id from public.lessons where slug='pub-em-rascunho' $$;
grant execute on function t_hid_m(), t_hid_l() to authenticated;
create function t_zero(q text) returns boolean language plpgsql as $$ begin return t_cnt(q)=0; exception when others then return true; end $$;
grant execute on function t_zero(text) to anon;
create function t_as(u text) returns void language plpgsql as $$ begin perform set_config('request.jwt.claim.sub',u,true); end $$;
create function t_cnt(q text) returns int language plpgsql as $$ declare n int; begin execute 'select count(*) from ('||q||') s' into n; return n; end $$;
create function t_fails(q text) returns boolean language plpgsql as $$ begin execute q; return false; exception when others then return true; end $$;
create function t_rows(q text) returns int language plpgsql as $$ declare n int; begin execute q; get diagnostics n = row_count; return n; end $$;
grant execute on function t_as(text), t_cnt(text), t_fails(text), t_rows(text) to authenticated, anon, service_role;

-- 0. Estado inicial e preservação
do $$ begin
 assert (select md5(body_html) from lessons where slug='texto-dissertativo-argumentativo')='8ab06da5f685250bd149d9ecd9bd0133', 'Fundamentos igual ao aprovado';
 assert (select count(*) from disciplines where status='publicado')=1 and (select count(*) from modules where status='publicado' and title not like 'Modulo%')=1, 'so Redacao/Fundamentos publicados';
 assert (select body_html from lessons where slug='texto-dissertativo-argumentativo') not like '%aguardando revis%', 'nota de rascunho removida da aula publicada';
 assert (select status from lessons where slug='texto-dissertativo-argumentativo')='publicado' and (select approved_at from lessons where slug='texto-dissertativo-argumentativo') is not null, 'Fundamentos publicada e aprovada';
 assert (select count(*) from disciplines where status='rascunho')=11, 'demais disciplinas em rascunho';
 assert (select count(*) from information_schema.columns where column_default ilike '%kirvano%')=0 and (select count(*) from information_schema.columns where column_default ilike '%cakto%')=3, 'padroes Cakto';
 assert (select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.prosecdef and p.proname not like 't\_%' and not coalesce(p.proconfig,'{}')::text[] @> array['search_path=""'])=0, 'definer com search_path vazio';
end $$;

-- 1. Sem acesso
begin; set local role authenticated; select t_as('00000000-0000-0000-0000-0000000000c0');
 do $$ begin assert t_cnt('select 1 from lessons')+t_cnt('select 1 from modules')+t_cnt('select 1 from disciplines')+t_cnt('select 1 from storage.objects')+t_cnt('select 1 from materials')+t_cnt('select 1 from exercises')=0, 'sem acesso nao le nada'; end $$; rollback;

-- 2. Aluno ativo: so conteudo publicado de cadeia publicada
begin; set local role authenticated; select t_as('00000000-0000-0000-0000-0000000000b1');
 do $$ begin
 assert t_cnt('select 1 from disciplines')=1 and t_cnt('select 1 from modules')=1 and t_cnt('select 1 from lessons')=1, 've so Redacao/Fundamentos';
 assert t_cnt('select 1 from materials')=1 and t_cnt('select 1 from exercises')=1 and t_cnt('select 1 from storage.objects')=1, 'material, exercicio e arquivo so do publicado';
 assert t_cnt('select 1 from stages')=2, 've etapas';
 assert t_cnt('select 1 from orders')=0 and t_cnt('select 1 from audit_log')=0, 'sem pedidos/auditoria';
 assert t_fails('select 1 from webhook_events'), 'webhook_events negado';
 assert t_fails('select public.user_id_by_email(''admin@t'')'), 'nao consulta e-mails';
 insert into favorites(user_id,module_id) select '00000000-0000-0000-0000-0000000000b1',id from modules;
 insert into progress(user_id,lesson_id) select '00000000-0000-0000-0000-0000000000b1',id from lessons;
 insert into lesson_views(user_id,lesson_id) select '00000000-0000-0000-0000-0000000000b1',id from lessons;
 assert t_cnt('select 1 from favorites')=1 and t_cnt('select 1 from progress')=1 and t_cnt('select 1 from lesson_views')=1, 'grava os proprios dados';
 assert t_fails(format('insert into favorites(user_id,module_id) values(%L,%L)','00000000-0000-0000-0000-0000000000b1',t_hid_m())), 'NAO favorita modulo oculto';
 assert t_fails(format('insert into progress(user_id,lesson_id) values(%L,%L)','00000000-0000-0000-0000-0000000000b1',t_hid_l())), 'NAO marca progresso em aula oculta';
 assert t_fails(format('insert into lesson_views(user_id,lesson_id) values(%L,%L)','00000000-0000-0000-0000-0000000000b1',t_hid_l())), 'NAO registra historico de aula oculta';
 assert t_cnt(format('select 1 from lessons where id=%L',t_hid_l()))=0, 'aula oculta nao aparece por id';
 end $$; commit;

-- 3. Aluno 2: isolamento e papel
begin; set local role authenticated; select t_as('00000000-0000-0000-0000-0000000000b2');
 do $$ begin
 assert t_cnt('select 1 from favorites')=0 and t_cnt('select 1 from progress')=0 and t_cnt('select 1 from lesson_views')=0, 'nao ve dados do aluno 1';
 assert t_cnt('select 1 from profiles')=1 and t_cnt('select 1 from entitlements')=1, 've so o proprio perfil e acesso';
 assert t_fails(format('insert into favorites(user_id,module_id) select %L,id from modules','00000000-0000-0000-0000-0000000000b1')), 'nao grava em nome de outro';
 assert t_fails('insert into lessons(module_id,slug,title) select id,''h'',''Hack'' from modules limit 1'), 'nao cria aula';
 assert t_fails('insert into storage.objects(bucket_id,name) values(''lesson-files'',''h.pdf'')'), 'nao envia arquivo';
 assert t_fails(format('update profiles set role=''admin'' where id=%L','00000000-0000-0000-0000-0000000000b2')), 'NAO altera o proprio papel';
 assert t_fails('update profiles set role=''admin'''), 'NAO altera papel de ninguem';
 assert t_fails('update entitlements set status=''revoked'''), 'NAO altera acesso';
 assert t_rows(format('update profiles set full_name=''Hack'' where id=%L','00000000-0000-0000-0000-0000000000b1'))=0, 'NAO altera perfil de outro';
 assert t_rows(format('update profiles set full_name=''Novo nome'' where id=%L','00000000-0000-0000-0000-0000000000b2'))=1, 'altera o proprio nome';
 assert not public.is_admin(), 'continua aluno';
 end $$; rollback;
-- 3b. Trava de trigger mesmo se alguem conceder UPDATE amplo por engano
begin; grant update on profiles to authenticated; set local role authenticated; select t_as('00000000-0000-0000-0000-0000000000b2');
 do $$ begin assert t_fails(format('update profiles set role=''admin'' where id=%L','00000000-0000-0000-0000-0000000000b2')), 'trigger bloqueia aluno'; end $$; rollback;
begin; grant update on profiles to authenticated; set local role authenticated; select t_as('00000000-0000-0000-0000-00000000000a');
 do $$ begin assert t_rows(format('update profiles set role=''admin'' where id=%L','00000000-0000-0000-0000-0000000000b2'))=1, 'admin pode promover'; end $$; rollback;

-- 4. Admin
begin; set local role authenticated; select t_as('00000000-0000-0000-0000-00000000000a');
 do $$ begin
 assert t_cnt('select 1 from lessons')=5 and t_cnt('select 1 from modules')>=50 and t_cnt('select 1 from storage.objects')=5, 'admin ve tudo';
 assert t_cnt('select 1 from entitlements')=3, 'admin le acessos';
 insert into audit_log(actor,action) values('00000000-0000-0000-0000-00000000000a','teste'); assert t_cnt('select 1 from audit_log')=1, 'admin grava auditoria';
 assert t_fails(format('insert into audit_log(actor,action) values(%L,''forjado'')','00000000-0000-0000-0000-0000000000b1')), 'nao forja autor';
 assert t_fails('update lessons set status=''publicado'', approved_at=now() where title=''Rascunho secreto'''), 'nao publica aula vazia';
 assert not t_fails('update lessons set status=''publicado'', approved_at=now(), body_html=''x'' where title=''Rascunho secreto'''), 'publica aula com conteudo';
 assert t_fails('update modules set status=''publicado'' where title=''Algebra'' or title=''Álgebra'''), 'nao publica modulo sem aula';
 assert t_fails('update disciplines set status=''publicado'' where slug=''historia'''), 'nao publica disciplina sem modulo publicado';
 assert not t_fails('insert into storage.objects(bucket_id,name) values(''lesson-files'',''lessons/x/b.pdf'')'), 'admin envia arquivo';
 end $$; rollback;

-- 5. Anonimo e servidor
begin; set local role anon; do $$ begin assert t_zero('select 1 from lessons') and t_zero('select 1 from profiles') and t_zero('select 1 from entitlements') and t_zero('select 1 from storage.objects'), 'anonimo nao le nada'; end $$; rollback;
begin; set local role service_role; do $$ begin
 assert public.user_id_by_email('ativo1@t') is not null, 'servidor acha usuario';
 insert into webhook_events(event_key,payload) values('k1','{}'); insert into orders(external_id,email,status) values('o1','a@b','grant');
 assert (select count(*) from entitlements)=3, 'servidor le acessos'; end $$; rollback;
-- 6. materials/exercises protegem sozinhos: enfraquece as regras de aulas/modulos/disciplinas e confere
begin;
drop policy "conteudo: aluno le publicado" on lessons; create policy "fraca" on lessons for select using (public.has_access());
drop policy "conteudo: aluno le publicado" on modules; create policy "fraca" on modules for select using (public.has_access());
drop policy "conteudo: aluno le publicado" on disciplines; create policy "fraca" on disciplines for select using (public.has_access());
set local role authenticated; select t_as('00000000-0000-0000-0000-0000000000b1');
do $$ begin
 assert t_cnt('select 1 from lessons')=5, 'controle: com regras fracas o aluno enxergaria as 5 aulas';
 assert t_cnt('select 1 from materials')=1 and t_cnt('select 1 from exercises')=1, 'materials/exercises exigem aula+modulo+disciplina publicados por conta propria';
end $$; rollback;
-- 7. Arquivos: cada condicao explicita (v5)
create function t_lid(s text) returns uuid language sql security definer as $$ select id from public.lessons where slug=s $$;
grant execute on function t_lid(text) to authenticated;
begin;
insert into auth.users(id,email) values('00000000-0000-0000-0000-0000000000d0','semlinha@t');
insert into storage.objects(bucket_id,name) values
 ('other','lessons/'||t_lid('texto-dissertativo-argumentativo')||'/x.pdf'),
 ('lesson-files','tmp/'||t_lid('texto-dissertativo-argumentativo')||'/y.pdf'),
 ('lesson-files','lessons/not-a-uuid/z.pdf'),
 ('lesson-files','lessons/'||t_lid('texto-dissertativo-argumentativo')||'/outro.pdf');
set local role authenticated; select t_as('00000000-0000-0000-0000-0000000000b1');
do $$ declare f text:='lessons/'||t_lid('texto-dissertativo-argumentativo')||'/%'; begin
 assert t_cnt(format('select 1 from storage.objects where name like %L',f))=2, 'aluno le os arquivos da aula publicada (cadeia toda publicada)';
 assert t_cnt($q$select 1 from storage.objects where bucket_id='other'$q$)=0, 'outro bucket oculto';
 assert t_cnt($q$select 1 from storage.objects where name like 'tmp/%'$q$)=0 and t_cnt($q$select 1 from storage.objects where name like 'lessons/not-a-uuid%'$q$)=0, 'caminho fora do padrao oculto';
 assert t_cnt(format('select 1 from storage.objects where name like %L','lessons/'||t_lid('rascunho-x')||'/%'))=0, 'arquivo de AULA em rascunho oculto';
 assert t_cnt(format('select 1 from storage.objects where name like %L','lessons/'||t_lid('pub-em-rascunho')||'/%'))=0, 'arquivo de aula publicada em MODULO em rascunho oculto';
 assert t_cnt(format('select 1 from storage.objects where name like %L','lessons/'||t_lid('l-m')||'/%'))=0, 'arquivo de aula publicada em MODULO em rascunho (disciplina publicada) oculto';
 assert t_cnt(format('select 1 from storage.objects where name like %L','lessons/'||t_lid('l-d')||'/%'))=0, 'arquivo de aula+modulo publicados em DISCIPLINA em rascunho oculto';
end $$;
select t_as('00000000-0000-0000-0000-0000000000c0'); do $$ begin assert t_cnt('select 1 from storage.objects')=0, 'acesso revogado: nenhum arquivo'; end $$;
select t_as('00000000-0000-0000-0000-0000000000d0'); do $$ begin assert t_cnt('select 1 from storage.objects')=0, 'sem acesso algum: nenhum arquivo'; end $$;
select t_as('00000000-0000-0000-0000-00000000000a'); do $$ begin assert t_cnt(format('select 1 from storage.objects where name like %L','lessons/'||t_lid('rascunho-x')||'/%'))=1, 'admin ve arquivo de rascunho'; end $$;
rollback;
-- 7b. regras de aulas/modulos/disciplinas enfraquecidas: a politica de arquivos continua protegendo sozinha
begin;
drop policy "conteudo: aluno le publicado" on lessons; create policy "fraca" on lessons for select using (public.has_access());
drop policy "conteudo: aluno le publicado" on modules; create policy "fraca" on modules for select using (public.has_access());
drop policy "conteudo: aluno le publicado" on disciplines; create policy "fraca" on disciplines for select using (public.has_access());
set local role authenticated; select t_as('00000000-0000-0000-0000-0000000000b1');
do $$ begin
 assert t_cnt('select 1 from lessons')=5, 'controle: regras fracas deixariam ver as 5 aulas';
 assert t_cnt('select 1 from storage.objects')=1, 'arquivos continuam limitados a aula+modulo+disciplina publicados';
end $$; rollback;
-- 7c. regras de leitura TOTALMENTE abertas (using true): sem acesso ativo, materials/exercises/arquivos continuam fechados
begin;
insert into auth.users(id,email) values('00000000-0000-0000-0000-0000000000d0','semlinha@t');
drop policy "conteudo: aluno le publicado" on lessons; create policy "aberta" on lessons for select using (true);
drop policy "conteudo: aluno le publicado" on modules; create policy "aberta" on modules for select using (true);
drop policy "conteudo: aluno le publicado" on disciplines; create policy "aberta" on disciplines for select using (true);
set local role authenticated; select t_as('00000000-0000-0000-0000-0000000000c0');
do $$ begin assert t_cnt('select 1 from lessons')=5, 'controle: regras abertas'; assert t_cnt('select 1 from materials')=0 and t_cnt('select 1 from exercises')=0 and t_cnt('select 1 from storage.objects')=0, 'acesso revogado: nada, mesmo com regras abertas'; end $$;
select t_as('00000000-0000-0000-0000-0000000000d0');
do $$ begin assert t_cnt('select 1 from materials')=0 and t_cnt('select 1 from exercises')=0 and t_cnt('select 1 from storage.objects')=0, 'sem acesso algum: nada, mesmo com regras abertas'; end $$;
rollback;
select 'TODOS OS TESTES V5 PASSARAM' as resultado;
