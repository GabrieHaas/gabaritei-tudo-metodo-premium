-- Testes de regras de acesso. Cada "assert" falha o script se a regra estiver errada.
\set ON_ERROR_STOP on
insert into auth.users(id,email) values
 ('00000000-0000-0000-0000-00000000000a','admin@t'),('00000000-0000-0000-0000-0000000000b1','ativo1@t'),
 ('00000000-0000-0000-0000-0000000000b2','ativo2@t'),('00000000-0000-0000-0000-0000000000c0','semacesso@t');
update profiles set role='admin' where id='00000000-0000-0000-0000-00000000000a';
insert into entitlements(user_id,status) values('00000000-0000-0000-0000-0000000000b1','active'),('00000000-0000-0000-0000-0000000000b2','active'),('00000000-0000-0000-0000-0000000000c0','revoked');
insert into lessons(module_id,slug,title,status) select id,'rascunho-x','Rascunho secreto','rascunho' from modules limit 1;
insert into storage.objects(bucket_id,name) values('lesson-files','a.pdf');
create function t_as(u text) returns void language plpgsql as $$ begin perform set_config('request.jwt.claim.sub',u,true); end $$;
create function t_cnt(q text) returns int language plpgsql as $$ declare n int; begin execute 'select count(*) from ('||q||') s' into n; return n; end $$;
grant execute on function t_as(text), t_cnt(text) to authenticated, anon;

begin; set local role authenticated; select t_as('00000000-0000-0000-0000-0000000000c0');
 do $$ begin assert t_cnt('select 1 from lessons')=0, 'sem acesso NAO pode ler aulas'; assert t_cnt('select 1 from disciplines')=0, 'sem acesso NAO le disciplinas';
 assert t_cnt('select 1 from storage.objects')=0, 'sem acesso NAO le arquivos'; end $$; rollback;

begin; set local role authenticated; select t_as('00000000-0000-0000-0000-0000000000b1');
 do $$ begin assert t_cnt('select 1 from lessons')=1, 'aluno ativo ve so a aula publicada';
 assert t_cnt($q$select 1 from lessons where title='Rascunho secreto'$q$)=0, 'rascunho invisivel';
 assert t_cnt('select 1 from storage.objects')=1, 'aluno ativo le arquivos';
 assert t_cnt('select 1 from stages')=2, 'aluno le etapas';
 assert t_cnt('select 1 from webhook_events')=0 and t_cnt('select 1 from orders')=0 and t_cnt('select 1 from audit_log')=0, 'aluno NAO ve tabelas internas';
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
 update entitlements set status='revoked'; assert (select status from entitlements where user_id='00000000-0000-0000-0000-0000000000b2')='active', 'aluno NAO muda o proprio acesso'; end $$; rollback;

begin; set local role authenticated; select t_as('00000000-0000-0000-0000-00000000000a');
 do $$ begin assert t_cnt('select 1 from lessons')=2, 'admin ve rascunhos';
 update lessons set status='publicado', approved_at=now() where title='Rascunho secreto';
 assert t_cnt('select 1 from entitlements')=3 and t_cnt('select 1 from audit_log')>=0, 'admin le acessos';
 insert into storage.objects(bucket_id,name) values('lesson-files','b.pdf'); end $$; rollback;

begin; do $$ declare ok boolean:=false; begin
 begin update lessons set status='publicado' where title='Rascunho secreto'; exception when check_violation then ok:=true; end;
 assert ok, 'publicar exige aprovacao registrada'; end $$; rollback;
select 'TODOS OS TESTES DE ACESSO PASSARAM' as resultado;
