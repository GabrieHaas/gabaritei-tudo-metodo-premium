-- Testes de regras de acesso. Cada "assert" falha o script se a regra estiver errada.
\set ON_ERROR_STOP on
insert into auth.users(id,email) values
 ('00000000-0000-0000-0000-00000000000a','admin@t'),('00000000-0000-0000-0000-0000000000b1','ativo1@t'),
 ('00000000-0000-0000-0000-0000000000b2','ativo2@t'),('00000000-0000-0000-0000-0000000000c0','semacesso@t');
update profiles set role='admin' where id='00000000-0000-0000-0000-00000000000a';
insert into entitlements(user_id,status) values('00000000-0000-0000-0000-0000000000b1','active'),('00000000-0000-0000-0000-0000000000b2','active'),('00000000-0000-0000-0000-0000000000c0','revoked');
insert into lessons(module_id,slug,title,status) select id,'rascunho-x','Rascunho secreto','rascunho' from modules limit 1;
insert into storage.objects(bucket_id,name) select 'lesson-files','lessons/'||id||'/a.pdf' from lessons where status='publicado';
insert into storage.objects(bucket_id,name) select 'lesson-files','lessons/'||id||'/rascunho.pdf' from lessons where status='rascunho';
create function t_as(u text) returns void language plpgsql as $$ begin perform set_config('request.jwt.claim.sub',u,true); end $$;
create function t_cnt(q text) returns int language plpgsql as $$ declare n int; begin execute 'select count(*) from ('||q||') s' into n; return n; end $$;
grant execute on function t_as(text), t_cnt(text) to authenticated, anon;

begin; set local role authenticated; select t_as('00000000-0000-0000-0000-0000000000c0');
 do $$ begin assert t_cnt('select 1 from lessons')=0, 'sem acesso NAO pode ler aulas'; assert t_cnt('select 1 from disciplines')=0, 'sem acesso NAO le disciplinas';
 assert t_cnt('select 1 from storage.objects')=0, 'sem acesso NAO le arquivos'; end $$; rollback;

begin; set local role authenticated; select t_as('00000000-0000-0000-0000-0000000000b1');
 do $$ begin assert t_cnt('select 1 from lessons')=1, 'aluno ativo ve so a aula publicada';
 assert t_cnt($q$select 1 from lessons where title='Rascunho secreto'$q$)=0, 'rascunho invisivel';
 assert t_cnt('select 1 from storage.objects')=1, 'aluno le so arquivo de aula publicada';
 assert t_cnt('select 1 from stages')=2, 'aluno le etapas';
 assert t_cnt('select 1 from orders')=0 and t_cnt('select 1 from audit_log')=0, 'aluno NAO ve tabelas internas';
 insert into favorites(user_id,module_id) select '00000000-0000-0000-0000-0000000000b1',id from modules limit 1;
 insert into progress(user_id,lesson_id) select '00000000-0000-0000-0000-0000000000b1',id from lessons where status='publicado';
 insert into lesson_views(user_id,lesson_id) select '00000000-0000-0000-0000-0000000000b1',id from lessons where status='publicado';
 assert t_cnt('select 1 from favorites')=1 and t_cnt('select 1 from progress')=1 and t_cnt('select 1 from lesson_views')=1, 'aluno grava os proprios dados'; end $$; commit;

begin; set local role authenticated; select t_as('00000000-0000-0000-0000-0000000000b2');
 do $$ declare ok boolean := false; begin
 assert t_cnt('select 1 from favorites')=0 and t_cnt('select 1 from progress')=0 and t_cnt('select 1 from lesson_views')=0, 'aluno 2 NAO ve dados do aluno 1';
 begin insert into favorites(user_id,module_id) select '00000000-0000-0000-0000-0000000000b1',id from modules limit 1 on conflict do nothing; exception when others then ok:=true; end;
 assert ok, 'aluno NAO grava favorito em nome de outro';
 ok:=false; begin insert into lessons(module_id,slug,title) select id,'h','Hack' from modules limit 1; exception when others then ok:=true; end; assert ok, 'aluno NAO cria aula';
 ok:=false; begin insert into storage.objects(bucket_id,name) values('lesson-files','h.pdf'); exception when others then ok:=true; end; assert ok, 'aluno NAO envia arquivo';
 ok:=false; begin update profiles set role='admin' where id='00000000-0000-0000-0000-0000000000b2'; exception when others then ok:=true; end;
 assert ok and not is_admin(), 'aluno NAO vira admin'; assert t_cnt('select 1 from entitlements')=1, 'aluno ve so o proprio acesso';
 begin update entitlements set status='revoked'; exception when insufficient_privilege then null; end; assert (select status from entitlements where user_id='00000000-0000-0000-0000-0000000000b2')='active', 'aluno NAO muda o proprio acesso'; end $$; rollback;

begin; set local role authenticated; select t_as('00000000-0000-0000-0000-00000000000a');
 do $$ begin assert t_cnt('select 1 from lessons')=2, 'admin ve rascunhos';
 update lessons set status='publicado', approved_at=now(), body_html='x' where title='Rascunho secreto';
 assert t_cnt('select 1 from entitlements')=3 and t_cnt('select 1 from audit_log')>=0, 'admin le acessos';
 insert into storage.objects(bucket_id,name) values('lesson-files','b.pdf'); end $$; rollback;

begin; do $$ declare ok boolean:=false; begin
 begin update lessons set status='publicado' where title='Rascunho secreto'; exception when check_violation then ok:=true; end;
 assert ok, 'publicar exige aprovacao registrada'; end $$; rollback;

-- NOVOS (v2)
begin; do $$ declare ok boolean:=false; begin begin update lessons set status='publicado', approved_at=now() where title='Rascunho secreto'; exception when check_violation then ok:=true; end;
 assert ok, 'publicar aula vazia e bloqueado'; end $$; rollback;
begin; update modules set status='rascunho' where id=(select module_id from lessons where status='publicado');
 set local role authenticated; select t_as('00000000-0000-0000-0000-0000000000b1');
 do $$ begin assert t_cnt('select 1 from lessons')=0, 'aula publicada em modulo rascunho some'; assert t_cnt('select 1 from storage.objects')=0, 'arquivo some junto'; end $$; rollback;
begin; set local role authenticated; select t_as('00000000-0000-0000-0000-00000000000a');
 do $$ declare ok boolean:=false; begin insert into audit_log(actor,action) values('00000000-0000-0000-0000-00000000000a','teste');
 assert t_cnt('select 1 from audit_log')=1, 'admin grava e le auditoria';
 begin insert into audit_log(actor,action) values('00000000-0000-0000-0000-0000000000b1','forjado'); exception when others then ok:=true; end; assert ok, 'admin nao forja autor'; end $$; rollback;
begin; set local role authenticated; select t_as('00000000-0000-0000-0000-0000000000b1');
 do $$ declare ok boolean:=false; begin begin insert into audit_log(actor,action) values('00000000-0000-0000-0000-0000000000b1','x'); exception when others then ok:=true; end; assert ok, 'aluno NAO grava auditoria';
 ok:=false; begin perform user_id_by_email('admin@t'); exception when insufficient_privilege then ok:=true; end; assert ok, 'aluno NAO consulta e-mails';
 ok:=false; begin perform 1 from webhook_events; exception when insufficient_privilege then ok:=true; end; assert ok, 'aluno sem permissao em webhook_events'; end $$; rollback;
begin; set local role anon; do $$ declare ok boolean:=false; begin begin perform 1 from lessons; exception when insufficient_privilege then ok:=true; end; assert ok, 'anonimo NAO le nada'; end $$; rollback;
begin; set local role service_role; do $$ begin assert user_id_by_email('ativo1@t') is not null, 'servidor acha usuario por e-mail';
 insert into webhook_events(event_key,payload) values('k1','{}'); insert into orders(external_id,email,status) values('o1','a@b','grant');
 insert into entitlements(user_id,status) values(gen_random_uuid(),'active') on conflict do nothing; exception when foreign_key_violation then null; end $$; rollback;
begin; set local role service_role; do $$ begin assert (select count(*) from entitlements)=3, 'servidor le acessos'; insert into webhook_events(event_key,payload) values('k1','{}'); end $$; rollback;
select 'TODOS OS TESTES DE ACESSO PASSARAM' as resultado;
