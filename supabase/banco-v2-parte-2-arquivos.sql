-- Gabaritei Tudo: PARTE 2 de 2 (arquivos). Rode depois da parte 1.
-- Bucket privado. Aluno só lê arquivo de aula PUBLICADA (caminho lessons/<id-da-aula>/...). Só admin grava.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('lesson-files','lesson-files',false,20971520,array['image/png','image/jpeg','image/webp','application/pdf']) on conflict (id) do nothing;
create policy "arquivos: aluno le publicado" on storage.objects for select
  using (bucket_id='lesson-files' and has_access() and split_part(name,'/',1)='lessons'
         and exists(select 1 from public.lessons l where l.status='publicado' and l.id::text=split_part(name,'/',2)));
create policy "arquivos: admin" on storage.objects for all
  using (bucket_id='lesson-files' and is_admin()) with check (bucket_id='lesson-files' and is_admin());
