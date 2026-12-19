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
alter table lessons add constraint lessons_published_needs_approval check (status <> 'publicado' or approved_at is not null);

insert into stages(slug,name,sort) values('fundamental2','Ensino Fundamental II',1),('medio','Ensino Médio',2);
insert into grades(stage_id,name,sort) select id,g,o from stages s, (values ('6º ano',1),('7º ano',2),('8º ano',3),('9º ano',4)) v(g,o) where s.slug='fundamental2';
insert into grades(stage_id,name,sort) select id,g,o from stages s, (values ('1º ano',1),('2º ano',2),('3º ano',3)) v(g,o) where s.slug='medio';

alter table stages enable row level security; alter table grades enable row level security;
create policy "etapas: aluno" on stages for select using (has_access());
create policy "etapas: admin" on stages for all using (is_admin()) with check (is_admin());
create policy "anos: aluno" on grades for select using (has_access());
create policy "anos: admin" on grades for all using (is_admin()) with check (is_admin());

-- Arquivos (PDFs e imagens): bucket privado, só quem tem acesso lê, só admin grava.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('lesson-files','lesson-files',false,20971520,array['image/png','image/jpeg','image/webp','application/pdf']) on conflict (id) do nothing;
create policy "arquivos: aluno le" on storage.objects for select using (bucket_id='lesson-files' and has_access());
create policy "arquivos: admin" on storage.objects for all using (bucket_id='lesson-files' and is_admin()) with check (bucket_id='lesson-files' and is_admin());
