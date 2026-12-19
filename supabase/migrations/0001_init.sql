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
  status text not null check (status in ('active','revoked')), source text default 'kirvano', updated_at timestamptz default now());
create table orders(id uuid primary key default gen_random_uuid(), provider text default 'kirvano', external_id text unique,
  email text not null, status text not null, raw jsonb, created_at timestamptz default now());
create table webhook_events(id uuid primary key default gen_random_uuid(), provider text default 'kirvano',
  event_key text unique not null, payload jsonb, processed boolean default false, error text, received_at timestamptz default now());
create table audit_log(id bigserial primary key, actor uuid, action text not null, entity text, entity_id text, at timestamptz default now());

create function is_admin() returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from profiles where id=auth.uid() and role='admin') $$;
create function has_access() returns boolean language sql stable security definer set search_path=public
as $$ select is_admin() or exists(select 1 from entitlements where user_id=auth.uid() and status='active') $$;
create function user_id_by_email(p_email text) returns uuid language sql security definer set search_path=public,auth
as $$ select id from auth.users where lower(email)=lower(p_email) limit 1 $$;
revoke all on function user_id_by_email(text) from public, anon, authenticated;

create function handle_new_user() returns trigger language plpgsql security definer set search_path=public
as $$ begin insert into profiles(id,full_name) values(new.id,new.raw_user_meta_data->>'full_name') on conflict do nothing; return new; end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function handle_new_user();

-- RLS em tudo
do $$ declare t text; begin foreach t in array array['profiles','disciplines','modules','lessons','materials','exercises','favorites','progress','lesson_views','entitlements','orders','webhook_events','audit_log']
loop execute format('alter table %I enable row level security',t); end loop; end $$;

create policy "perfil: ler o proprio" on profiles for select using (id=auth.uid() or is_admin());
create policy "perfil: nome proprio" on profiles for update using (id=auth.uid()) with check (id=auth.uid() and role=(select role from profiles where id=auth.uid()));
create policy "perfil: admin" on profiles for all using (is_admin()) with check (is_admin());

create policy "conteudo: aluno le publicado" on disciplines for select using (has_access() and status='publicado');
create policy "conteudo: admin" on disciplines for all using (is_admin()) with check (is_admin());
create policy "conteudo: aluno le publicado" on modules for select using (has_access() and status='publicado');
create policy "conteudo: admin" on modules for all using (is_admin()) with check (is_admin());
create policy "conteudo: aluno le publicado" on lessons for select using (has_access() and status='publicado');
create policy "conteudo: admin" on lessons for all using (is_admin()) with check (is_admin());
create policy "material: aluno" on materials for select using (has_access() and exists(select 1 from lessons l where l.id=lesson_id and l.status='publicado'));
create policy "material: admin" on materials for all using (is_admin()) with check (is_admin());
create policy "exercicio: aluno" on exercises for select using (has_access() and exists(select 1 from lessons l where l.id=lesson_id and l.status='publicado'));
create policy "exercicio: admin" on exercises for all using (is_admin()) with check (is_admin());

create policy "favoritos: proprios" on favorites for all using (user_id=auth.uid() and has_access()) with check (user_id=auth.uid() and has_access());
create policy "progresso: proprio" on progress for all using (user_id=auth.uid() and has_access()) with check (user_id=auth.uid() and has_access());
create policy "historico: proprio" on lesson_views for all using (user_id=auth.uid() and has_access()) with check (user_id=auth.uid() and has_access());
create policy "acesso: ver o proprio" on entitlements for select using (user_id=auth.uid() or is_admin());
create policy "pedidos: admin le" on orders for select using (is_admin());
create policy "auditoria: admin le" on audit_log for select using (is_admin());
-- webhook_events: sem policy = só service role (servidor) acessa.
