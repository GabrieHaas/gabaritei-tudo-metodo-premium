-- Gabaritei Tudo: banco, PARTE 1 de 2 (v4 revisada). Rode UMA vez, em projeto novo.
begin;
do $$ begin
  if to_regclass('public.lessons') is not null or to_regclass('public.profiles') is not null then
    raise exception 'Este banco já foi criado. Não execute este arquivo novamente.';
  end if;
end $$;

-- ===== 0001_init =====
-- Gabaritei Tudo: schema inicial. Execute no SQL Editor do Supabase.
create type app_role as enum ('aluno','admin');
create type content_status as enum ('rascunho','em_revisao','publicado');

create table profiles(id uuid primary key references auth.users on delete cascade,
  full_name text, role app_role not null default 'aluno', created_at timestamptz default now());
create table disciplines(id uuid primary key default gen_random_uuid(), slug text unique not null, name text not null,
  sort int default 0, cover_path text, status content_status default 'rascunho');
create table modules(id uuid primary key default gen_random_uuid(), discipline_id uuid not null references disciplines on delete cascade,
  title text not null, sort int default 0, status content_status default 'rascunho');
create table lessons(id uuid primary key default gen_random_uuid(), module_id uuid not null references modules on delete cascade,
  slug text not null, title text not null, body_md text not null default '', reading_min int, sort int default 0,
  status content_status default 'rascunho', updated_at timestamptz default now(), unique(module_id,slug));
create table materials(id uuid primary key default gen_random_uuid(), lesson_id uuid not null references lessons on delete cascade,
  title text not null, storage_path text not null, kind text default 'pdf');
create table exercises(id uuid primary key default gen_random_uuid(), lesson_id uuid not null references lessons on delete cascade,
  level text check (level in ('fundamental','intermediario','avancado')), prompt text not null, options jsonb not null,
  answer_index int not null, explanation text not null, sort int default 0);
create table favorites(user_id uuid references auth.users on delete cascade, module_id uuid references modules on delete cascade, primary key(user_id,module_id));
create table progress(user_id uuid references auth.users on delete cascade, lesson_id uuid references lessons on delete cascade,
  completed_at timestamptz default now(), primary key(user_id,lesson_id));
create table lesson_views(id bigserial primary key, user_id uuid not null references auth.users on delete cascade,
  lesson_id uuid not null references lessons on delete cascade, viewed_at timestamptz default now());
create table entitlements(user_id uuid primary key references auth.users on delete cascade,
  status text not null check (status in ('active','revoked')), source text default 'cakto', updated_at timestamptz default now());
create table orders(id uuid primary key default gen_random_uuid(), provider text default 'cakto', external_id text unique,
  email text not null, status text not null, raw jsonb, created_at timestamptz default now());
create table webhook_events(id uuid primary key default gen_random_uuid(), provider text default 'cakto',
  event_key text unique not null, payload jsonb, processed boolean default false, error text, received_at timestamptz default now());
create table audit_log(id bigserial primary key, actor uuid, action text not null, entity text, entity_id text, at timestamptz default now());

create function is_admin() returns boolean language sql stable security definer set search_path=''
as $$ select exists(select 1 from public.profiles where id=auth.uid() and role='admin') $$;
create function has_access() returns boolean language sql stable security definer set search_path=''
as $$ select public.is_admin() or exists(select 1 from public.entitlements where user_id=auth.uid() and status='active') $$;
create function user_id_by_email(p_email text) returns uuid language sql security definer set search_path=''
as $$ select id from auth.users where lower(email)=lower(p_email) limit 1 $$;
revoke all on function user_id_by_email(text) from public, anon, authenticated;

create function handle_new_user() returns trigger language plpgsql security definer set search_path=''
as $$ begin insert into public.profiles(id,full_name) values(new.id,new.raw_user_meta_data->>'full_name') on conflict do nothing; return new; end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function handle_new_user();

-- RLS em tudo
do $$ declare t text; begin foreach t in array array['profiles','disciplines','modules','lessons','materials','exercises','favorites','progress','lesson_views','entitlements','orders','webhook_events','audit_log']
loop execute format('alter table %I enable row level security',t); end loop; end $$;

create policy "perfil: ler o proprio" on profiles for select using (id=auth.uid() or is_admin());
create policy "perfil: nome proprio" on profiles for update using (id=auth.uid()) with check (id=auth.uid());
create policy "perfil: admin" on profiles for all using (is_admin()) with check (is_admin());

create policy "conteudo: aluno le publicado" on disciplines for select using (has_access() and status='publicado');
create policy "conteudo: admin" on disciplines for all using (is_admin()) with check (is_admin());
create policy "conteudo: aluno le publicado" on modules for select using (has_access() and status='publicado' and exists(select 1 from disciplines d where d.id=discipline_id));
create policy "conteudo: admin" on modules for all using (is_admin()) with check (is_admin());
create policy "conteudo: aluno le publicado" on lessons for select using (has_access() and status='publicado' and exists(select 1 from modules m where m.id=module_id));
create policy "conteudo: admin" on lessons for all using (is_admin()) with check (is_admin());
create policy "material: aluno" on materials for select using (has_access() and exists(select 1 from lessons l join modules m on m.id=l.module_id join disciplines d on d.id=m.discipline_id where l.id=materials.lesson_id and l.status='publicado' and m.status='publicado' and d.status='publicado'));
create policy "material: admin" on materials for all using (is_admin()) with check (is_admin());
create policy "exercicio: aluno" on exercises for select using (has_access() and exists(select 1 from lessons l join modules m on m.id=l.module_id join disciplines d on d.id=m.discipline_id where l.id=exercises.lesson_id and l.status='publicado' and m.status='publicado' and d.status='publicado'));
create policy "exercicio: admin" on exercises for all using (is_admin()) with check (is_admin());

create policy "favoritos: proprios" on favorites for all using (user_id=auth.uid() and has_access()) with check (user_id=auth.uid() and has_access() and exists(select 1 from modules x where x.id=module_id));
create policy "progresso: proprio" on progress for all using (user_id=auth.uid() and has_access()) with check (user_id=auth.uid() and has_access() and exists(select 1 from lessons x where x.id=lesson_id));
create policy "historico: proprio" on lesson_views for all using (user_id=auth.uid() and has_access()) with check (user_id=auth.uid() and has_access() and exists(select 1 from lessons x where x.id=lesson_id));
create policy "acesso: ver o proprio" on entitlements for select using (user_id=auth.uid() or is_admin());
create policy "pedidos: admin le" on orders for select using (is_admin());
create policy "auditoria: admin le" on audit_log for select using (is_admin());
-- webhook_events: sem policy = só service role (servidor) acessa.

-- ===== 0002_seed =====
alter table lessons rename column body_md to body_html;
insert into disciplines(slug,name,sort,cover_path,status) values('matematica','Matemática',0,'/img/mat.jpg','rascunho');
insert into modules(discipline_id,title,sort,status) select id,'Álgebra',0,'rascunho' from disciplines where slug='matematica';
insert into modules(discipline_id,title,sort,status) select id,'Geometria',1,'rascunho' from disciplines where slug='matematica';
insert into modules(discipline_id,title,sort,status) select id,'Funções',2,'rascunho' from disciplines where slug='matematica';
insert into modules(discipline_id,title,sort,status) select id,'Trigonometria',3,'rascunho' from disciplines where slug='matematica';
insert into modules(discipline_id,title,sort,status) select id,'Estatística',4,'rascunho' from disciplines where slug='matematica';
insert into disciplines(slug,name,sort,cover_path,status) values('portugues','Português',1,'/img/por.jpg','rascunho');
insert into modules(discipline_id,title,sort,status) select id,'Interpretação de texto',0,'rascunho' from disciplines where slug='portugues';
insert into modules(discipline_id,title,sort,status) select id,'Gramática',1,'rascunho' from disciplines where slug='portugues';
insert into modules(discipline_id,title,sort,status) select id,'Morfologia e sintaxe',2,'rascunho' from disciplines where slug='portugues';
insert into modules(discipline_id,title,sort,status) select id,'Literatura brasileira',3,'rascunho' from disciplines where slug='portugues';
insert into modules(discipline_id,title,sort,status) select id,'Semântica e figuras de linguagem',4,'rascunho' from disciplines where slug='portugues';
insert into disciplines(slug,name,sort,cover_path,status) values('redacao','Redação',2,'/img/red.jpg','rascunho');
insert into modules(discipline_id,title,sort,status) select id,'Fundamentos da Redação',0,'rascunho' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Introdução e tese',1,'rascunho' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Desenvolvimento e argumentação',2,'rascunho' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Conclusão',3,'rascunho' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Coesão e coerência',4,'rascunho' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Repertório sociocultural',5,'rascunho' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Temas sociais e repertórios por assunto',6,'rascunho' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Erros que prejudicam uma redação',7,'rascunho' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Redação para ENEM e vestibulares',8,'rascunho' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Prática de Redação',9,'rascunho' from disciplines where slug='redacao';
insert into disciplines(slug,name,sort,cover_path,status) values('historia','História',3,'/img/his.jpg','rascunho');
insert into modules(discipline_id,title,sort,status) select id,'Antiguidade',0,'rascunho' from disciplines where slug='historia';
insert into modules(discipline_id,title,sort,status) select id,'Idade Média e Moderna',1,'rascunho' from disciplines where slug='historia';
insert into modules(discipline_id,title,sort,status) select id,'Brasil Colônia e Império',2,'rascunho' from disciplines where slug='historia';
insert into modules(discipline_id,title,sort,status) select id,'Brasil República',3,'rascunho' from disciplines where slug='historia';
insert into modules(discipline_id,title,sort,status) select id,'História Contemporânea',4,'rascunho' from disciplines where slug='historia';
insert into disciplines(slug,name,sort,cover_path,status) values('geografia','Geografia',4,'/img/geo.jpg','rascunho');
insert into modules(discipline_id,title,sort,status) select id,'Cartografia',0,'rascunho' from disciplines where slug='geografia';
insert into modules(discipline_id,title,sort,status) select id,'Geografia física',1,'rascunho' from disciplines where slug='geografia';
insert into modules(discipline_id,title,sort,status) select id,'Geografia humana',2,'rascunho' from disciplines where slug='geografia';
insert into modules(discipline_id,title,sort,status) select id,'Geopolítica',3,'rascunho' from disciplines where slug='geografia';
insert into modules(discipline_id,title,sort,status) select id,'Meio ambiente',4,'rascunho' from disciplines where slug='geografia';
insert into disciplines(slug,name,sort,cover_path,status) values('biologia','Biologia',5,'/img/bio.jpg','rascunho');
insert into modules(discipline_id,title,sort,status) select id,'Citologia',0,'rascunho' from disciplines where slug='biologia';
insert into modules(discipline_id,title,sort,status) select id,'Genética',1,'rascunho' from disciplines where slug='biologia';
insert into modules(discipline_id,title,sort,status) select id,'Ecologia',2,'rascunho' from disciplines where slug='biologia';
insert into modules(discipline_id,title,sort,status) select id,'Fisiologia humana',3,'rascunho' from disciplines where slug='biologia';
insert into modules(discipline_id,title,sort,status) select id,'Evolução',4,'rascunho' from disciplines where slug='biologia';
insert into disciplines(slug,name,sort,cover_path,status) values('fisica','Física',6,'/img/fis.jpg','rascunho');
insert into modules(discipline_id,title,sort,status) select id,'Cinemática',0,'rascunho' from disciplines where slug='fisica';
insert into modules(discipline_id,title,sort,status) select id,'Dinâmica',1,'rascunho' from disciplines where slug='fisica';
insert into modules(discipline_id,title,sort,status) select id,'Energia',2,'rascunho' from disciplines where slug='fisica';
insert into modules(discipline_id,title,sort,status) select id,'Ondulatória',3,'rascunho' from disciplines where slug='fisica';
insert into modules(discipline_id,title,sort,status) select id,'Eletricidade',4,'rascunho' from disciplines where slug='fisica';
insert into disciplines(slug,name,sort,cover_path,status) values('quimica','Química',7,'/img/qui.jpg','rascunho');
insert into modules(discipline_id,title,sort,status) select id,'Estrutura atômica',0,'rascunho' from disciplines where slug='quimica';
insert into modules(discipline_id,title,sort,status) select id,'Ligações químicas',1,'rascunho' from disciplines where slug='quimica';
insert into modules(discipline_id,title,sort,status) select id,'Funções orgânicas',2,'rascunho' from disciplines where slug='quimica';
insert into modules(discipline_id,title,sort,status) select id,'Estequiometria',3,'rascunho' from disciplines where slug='quimica';
insert into modules(discipline_id,title,sort,status) select id,'Soluções',4,'rascunho' from disciplines where slug='quimica';
insert into disciplines(slug,name,sort,cover_path,status) values('ingles','Inglês',8,'/img/ing.jpg','rascunho');
insert into modules(discipline_id,title,sort,status) select id,'Grammar essentials',0,'rascunho' from disciplines where slug='ingles';
insert into modules(discipline_id,title,sort,status) select id,'Vocabulary',1,'rascunho' from disciplines where slug='ingles';
insert into modules(discipline_id,title,sort,status) select id,'Reading strategies',2,'rascunho' from disciplines where slug='ingles';
insert into modules(discipline_id,title,sort,status) select id,'Verb tenses',3,'rascunho' from disciplines where slug='ingles';
insert into disciplines(slug,name,sort,cover_path,status) values('espanhol','Espanhol',9,'/img/esp.jpg','rascunho');
insert into modules(discipline_id,title,sort,status) select id,'Gramática básica',0,'rascunho' from disciplines where slug='espanhol';
insert into modules(discipline_id,title,sort,status) select id,'Vocabulário',1,'rascunho' from disciplines where slug='espanhol';
insert into modules(discipline_id,title,sort,status) select id,'Leitura e interpretação',2,'rascunho' from disciplines where slug='espanhol';
insert into modules(discipline_id,title,sort,status) select id,'Falsos cognatos',3,'rascunho' from disciplines where slug='espanhol';
insert into disciplines(slug,name,sort,cover_path,status) values('artes','Artes',10,'/img/art.jpg','rascunho');
insert into modules(discipline_id,title,sort,status) select id,'Linguagens visuais',0,'rascunho' from disciplines where slug='artes';
insert into modules(discipline_id,title,sort,status) select id,'Arte brasileira',1,'rascunho' from disciplines where slug='artes';
insert into modules(discipline_id,title,sort,status) select id,'Movimentos artísticos',2,'rascunho' from disciplines where slug='artes';
insert into modules(discipline_id,title,sort,status) select id,'Arte contemporânea',3,'rascunho' from disciplines where slug='artes';
-- Aula Fundamentos da Redação: texto aprovado, sem alterações didáticas. Única diferença: removida a nota
-- de status "Material em rascunho, aguardando revisão do administrador." (a aula está publicada).
insert into lessons(module_id,slug,title,body_html,reading_min,sort,status)
select m.id,'texto-dissertativo-argumentativo','Texto dissertativo-argumentativo',$body$<span class="meta">Redação · Fundamentos da Redação · 8 min de leitura</span><h1>Texto dissertativo-argumentativo</h1>
<div class="obj"><b>Ao final desta aula, você será capaz de</b><ul><li>Explicar o que caracteriza um texto dissertativo-argumentativo.</li><li>Diferenciar tema, recorte e tese.</li><li>Identificar a estrutura básica de uma redação.</li></ul></div>
<p>Quando alguém pede que você “defenda um ponto de vista”, está pedindo exatamente isto: um texto em que você apresenta uma posição sobre um problema e a sustenta com razões. É o gênero cobrado na redação do ENEM e em muitos vestibulares.</p>
<h3>Dissertar e argumentar</h3>
<p>Dissertar é expor e explicar uma ideia. Argumentar é defendê-la, tentando convencer o leitor. Na prática, os dois andam juntos: você escolhe uma posição (a tese) e a desenvolve com causas, consequências, exemplos e comparações.</p>
<h3>Tema e recorte</h3>
<p>O tema é o assunto amplo da proposta, como “o uso do celular na escola”. O recorte é a parte específica que a proposta pede que você discuta. Escrever sobre o assunto em geral, ignorando o recorte, é a causa mais comum de perda de nota por tangenciamento.</p>
<h3>A estrutura básica</h3>
<p>Uma redação costuma ter quatro parágrafos: introdução (contexto, tema e tese), dois de desenvolvimento (um argumento aprofundado em cada) e conclusão (retomada da tese e proposta de intervenção, quando a prova exigir). Os módulos seguintes detalham cada parte.</p>
<h3>Erros comuns</h3>
<p>Copiar trechos dos textos motivadores, usar a primeira pessoa sem necessidade, defender duas teses opostas e deixar a tese vaga demais.</p>
<div class="ex"><b>Exercício 1 · fundamental</b><p>Qual item apresenta uma tese, e não apenas um tema?</p>
<label><input type="radio" name="e1"> A violência nas escolas brasileiras</label>
<label><input type="radio" name="e1"> A violência escolar persiste porque falta diálogo entre família e escola</label>
<label><input type="radio" name="e1"> Escolas e violência</label>
<details><summary>Ver gabarito comentado</summary><p>A segunda alternativa. Ela afirma uma posição e já indica uma causa. As outras apenas nomeiam o assunto, sem dizer o que se defende sobre ele.</p></details></div>
$body$,8,0,'publicado'
from modules m join disciplines d on d.id=m.discipline_id where d.slug='redacao' and m.sort=0;

-- ===== 0003_pedagogia =====
-- Estrutura pedagógica, editor de aulas e arquivos.
create type learning_level as enum ('basico','intermediario','avancado');
create table stages(id uuid primary key default gen_random_uuid(), slug text unique not null, name text not null, sort int default 0);
create table grades(id uuid primary key default gen_random_uuid(), stage_id uuid not null references stages on delete cascade, name text not null, sort int default 0, unique(stage_id,name));
alter table modules add column grade_id uuid references grades on delete set null;  -- null = vale para todos os anos
alter table lessons
  add column level learning_level not null default 'basico',
  add column format text not null default 'html' check (format in ('html','markdown')),
  add column body_md text not null default '',
  add column references_md text not null default '',
  add column approved_by uuid references auth.users,
  add column approved_at timestamptz;
alter table exercises drop constraint exercises_level_check;
alter table exercises alter column level type learning_level using (case level when 'intermediario' then 'intermediario' when 'avancado' then 'avancado' else 'basico' end)::learning_level;
alter table exercises alter column level set default 'basico';
update lessons set approved_at = now() where status = 'publicado';
alter table lessons add constraint lessons_published_needs_approval check (status <> 'publicado' or (approved_at is not null and ((format='html' and length(trim(body_html))>0) or (format='markdown' and length(trim(body_md))>0))));

insert into stages(slug,name,sort) values('fundamental2','Ensino Fundamental II',1),('medio','Ensino Médio',2);
insert into grades(stage_id,name,sort) select id,g,o from stages s, (values ('6º ano',1),('7º ano',2),('8º ano',3),('9º ano',4)) v(g,o) where s.slug='fundamental2';
insert into grades(stage_id,name,sort) select id,g,o from stages s, (values ('1º ano',1),('2º ano',2),('3º ano',3)) v(g,o) where s.slug='medio';

alter table stages enable row level security; alter table grades enable row level security;
create policy "etapas: aluno" on stages for select using (has_access());
create policy "etapas: admin" on stages for all using (is_admin()) with check (is_admin());
create policy "anos: aluno" on grades for select using (has_access());
create policy "anos: admin" on grades for all using (is_admin()) with check (is_admin());


alter table exercises add constraint exercises_options_ok check (jsonb_typeof(options)='array' and jsonb_array_length(options) between 2 and 6 and answer_index >= 0 and answer_index < jsonb_array_length(options));

-- Auditoria: o painel precisa conseguir gravar (antes só havia leitura)
create policy "auditoria: admin grava" on audit_log for insert with check (is_admin() and actor=auth.uid());

-- Índices
create index on modules(discipline_id); create index on modules(grade_id); create index on lessons(module_id);
create index on materials(lesson_id); create index on exercises(lesson_id); create index on progress(lesson_id);
create index on lesson_views(user_id, viewed_at desc); create index on favorites(module_id);

-- Permissões explícitas (o Supabase novo não concede mais automaticamente). anon não recebe nada.
grant select on profiles to authenticated;
grant update (full_name) on profiles to authenticated;  -- aluno só altera o nome; o papel (role) fica fora de alcance
grant select, insert, update, delete on disciplines, modules, lessons, materials, exercises, stages, grades, favorites, progress, lesson_views to authenticated;
grant select on entitlements, orders to authenticated;
grant select, insert on audit_log to authenticated;
grant usage, select on sequence audit_log_id_seq, lesson_views_id_seq to authenticated;
grant all on all tables in schema public to service_role;
grant usage, select on all sequences in schema public to service_role;
revoke execute on function is_admin(), has_access(), user_id_by_email(text), handle_new_user() from public, anon, authenticated;
grant execute on function is_admin(), has_access() to authenticated;
grant execute on all functions in schema public to service_role;

-- Trava extra: ninguém além de admin troca papel (mesmo que um dia alguém conceda UPDATE amplo por engano)
create function profiles_guard() returns trigger language plpgsql set search_path='' as $$
begin
  if new.id is distinct from old.id then raise exception 'O id do perfil não pode mudar.' using errcode='42501'; end if;
  if new.role is distinct from old.role and auth.uid() is not null and not public.is_admin() then
    raise exception 'Somente administradores alteram papéis.' using errcode='42501'; end if;
  return new;
end $$;
create trigger profiles_guard_trg before update on profiles for each row execute function profiles_guard();
revoke execute on function profiles_guard() from public, anon, authenticated;

-- Coerência: não publicar módulo sem aula publicada, nem disciplina sem módulo publicado
create function check_module_publish() returns trigger language plpgsql set search_path='' as $$
begin
  if new.status='publicado' and not exists(select 1 from public.lessons l where l.module_id=new.id and l.status='publicado') then
    raise exception 'Publique ao menos uma aula antes de publicar o módulo.' using errcode='23514'; end if;
  return new;
end $$;
create trigger modules_publish_check before insert or update of status on modules for each row execute function check_module_publish();
create function check_discipline_publish() returns trigger language plpgsql set search_path='' as $$
begin
  if new.status='publicado' and not exists(select 1 from public.modules m where m.discipline_id=new.id and m.status='publicado') then
    raise exception 'Publique ao menos um módulo antes de publicar a disciplina.' using errcode='23514'; end if;
  return new;
end $$;
create trigger disciplines_publish_check before insert or update of status on disciplines for each row execute function check_discipline_publish();
revoke execute on function check_module_publish(), check_discipline_publish() from public, anon, authenticated;

-- Só o que tem aula publicada vira publicado (hoje: Redação > Fundamentos da Redação)
update modules set status='publicado' where id in (select module_id from lessons where status='publicado');
update disciplines set status='publicado' where id in (select discipline_id from modules where status='publicado');

commit;
