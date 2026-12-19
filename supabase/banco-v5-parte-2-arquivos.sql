-- Gabaritei Tudo: PARTE 2 de 2 (arquivos), v5. Pode ser executada mais de uma vez sem duplicar nada.
-- Pré-requisito: Parte 1 já executada. Bucket privado; aluno só lê arquivo de aula publicada
-- (caminho lessons/<id-da-aula>/...); só admin grava.
begin;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('lesson-files','lesson-files',false,20971520,array['image/png','image/jpeg','image/webp','application/pdf'])
on conflict (id) do update set public=false, file_size_limit=excluded.file_size_limit, allowed_mime_types=excluded.allowed_mime_types;
drop policy if exists "arquivos: aluno le publicado" on storage.objects;
drop policy if exists "arquivos: admin" on storage.objects;
create policy "arquivos: aluno le publicado" on storage.objects for select
  using (
    bucket_id='lesson-files'
    and public.has_access()                                   -- acesso ativo
    and split_part(objects.name,'/',1)='lessons'
    and exists(select 1 from public.lessons l
               join public.modules m on m.id=l.module_id
               join public.disciplines d on d.id=m.discipline_id
               where l.id::text=split_part(objects.name,'/',2)   -- objects.name: evita confundir com disciplines.name
                 and l.status='publicado' and m.status='publicado' and d.status='publicado'));
create policy "arquivos: admin" on storage.objects for all
  using (bucket_id='lesson-files' and public.is_admin()) with check (bucket_id='lesson-files' and public.is_admin());
commit;
