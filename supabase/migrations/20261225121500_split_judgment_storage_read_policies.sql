drop policy if exists "Published judgment PDFs and admins can read" on storage.objects;
drop policy if exists "Public can read published judgment PDFs" on storage.objects;
drop policy if exists "Authenticated can read published judgment PDFs and admins" on storage.objects;
create policy "Public can read published judgment PDFs" on storage.objects for select to anon using (bucket_id='judgments' and exists (select 1 from public.judgments j where j.file_path=name and j.status='published'));
create policy "Authenticated can read published judgment PDFs and admins" on storage.objects for select to authenticated using (bucket_id='judgments' and ((select private.is_portal_admin()) or exists (select 1 from public.judgments j where j.file_path=name and j.status='published')));
