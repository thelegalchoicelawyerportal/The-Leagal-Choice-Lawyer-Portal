
-- Correct lawyer case visibility: assignment.case_id must match cases.id.
drop policy if exists "Lawyers read assigned cases" on public.cases;
create policy "Lawyers read assigned cases" on public.cases
for select to authenticated
using (exists (
 select 1 from public.lawyer_assignments a
 where a.case_id = cases.id and a.lawyer_id = (select auth.uid()) and a.active = true
));

-- Scoped access to case documents for assigned lawyers and the matching client account.
drop policy if exists "Assigned lawyers read case documents" on public.documents;
create policy "Assigned lawyers read case documents" on public.documents
for select to authenticated
using (
 exists (
  select 1 from public.cases c
  join public.lawyer_assignments a on a.case_id=c.id
  where c.case_number=documents.case_number
    and a.lawyer_id=(select auth.uid()) and a.active=true
 )
);
drop policy if exists "Clients read own case documents" on public.documents;
create policy "Clients read own case documents" on public.documents
for select to authenticated
using (
 exists (
  select 1 from public.cases c
  where c.case_number=documents.case_number
    and lower(coalesce(c.client_email,''))=lower(coalesce(((select auth.jwt())->>'email'),''))
 )
);

-- Private Storage bucket: only uploader/admin or the matching case participants can download.
drop policy if exists "Case participants download case documents" on storage.objects;
create policy "Case participants download case documents" on storage.objects
for select to authenticated
using (
 bucket_id='documents' and (
  exists (select 1 from public.documents d
          where d.file_path=name
            and (d.uploaded_by=(select auth.uid()) or (select private.is_portal_admin())))
  or exists (
    select 1 from public.documents d
    join public.cases c on c.case_number=d.case_number
    join public.lawyer_assignments a on a.case_id=c.id
    where d.file_path=name and a.lawyer_id=(select auth.uid()) and a.active=true
  )
  or exists (
    select 1 from public.documents d
    join public.cases c on c.case_number=d.case_number
    where d.file_path=name
      and lower(coalesce(c.client_email,''))=lower(coalesce(((select auth.jwt())->>'email'),''))
  )
 )
);
