create table if not exists public.judgments (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(btrim(title)) between 5 and 240),
  slug text not null unique,
  case_number text,
  citation text,
  court text not null,
  judge text,
  decision_date date,
  case_type text,
  jurisdiction text default 'Pakistan',
  summary text,
  headnotes text,
  keywords text[] not null default '{}',
  file_path text not null,
  original_filename text not null,
  source_url text,
  is_featured boolean not null default false,
  status text not null default 'draft' check (status in ('draft','published','archived')),
  published_at timestamptz,
  created_by uuid not null references auth.users(id),
  updated_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint judgments_file_path_nonempty check (length(btrim(file_path)) > 0)
);
create index if not exists judgments_publication_idx on public.judgments(status, decision_date desc, published_at desc);
create index if not exists judgments_court_idx on public.judgments(court);
create index if not exists judgments_case_number_idx on public.judgments(case_number);
alter table public.judgments enable row level security;
grant select on public.judgments to anon, authenticated;
grant insert, update, delete on public.judgments to authenticated;
create policy "Public can read published judgments" on public.judgments for select to anon, authenticated using (status = 'published');
create policy "Admins manage judgments" on public.judgments for all to authenticated using ((select private.is_portal_admin())) with check ((select private.is_portal_admin()));
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types) values ('judgments','judgments',false,52428800,array['application/pdf']) on conflict (id) do update set public=false,file_size_limit=52428800,allowed_mime_types=array['application/pdf'];
create policy "Admins upload judgment PDFs" on storage.objects for insert to authenticated with check (bucket_id='judgments' and (select private.is_portal_admin()));
create policy "Published judgment PDFs and admins can read" on storage.objects for select to anon,authenticated using (bucket_id='judgments' and ((select private.is_portal_admin()) or exists(select 1 from public.judgments j where j.file_path=name and j.status='published')));
create policy "Admins update judgment PDFs" on storage.objects for update to authenticated using (bucket_id='judgments' and (select private.is_portal_admin())) with check (bucket_id='judgments' and (select private.is_portal_admin()));
create policy "Admins delete judgment PDFs" on storage.objects for delete to authenticated using (bucket_id='judgments' and (select private.is_portal_admin()));
