-- Additive public media library for CMS. Existing tables and user data remain untouched.
create table if not exists public.media_assets (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  alt_text text,
  caption text,
  storage_path text not null unique,
  public_url text not null,
  mime_type text not null check (mime_type in ('image/jpeg','image/png','image/webp','image/gif')),
  file_size bigint not null check (file_size > 0 and file_size <= 10485760),
  status text not null default 'published' check (status in ('draft','published','archived')),
  uploaded_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists media_assets_status_created_idx on public.media_assets(status, created_at desc);
alter table public.media_assets enable row level security;
drop policy if exists "Public can read published media assets" on public.media_assets;
create policy "Public can read published media assets" on public.media_assets
  for select to anon using (status='published');
drop policy if exists "Admins manage media assets" on public.media_assets;
create policy "Admins manage media assets" on public.media_assets
  for all to authenticated
  using ((select private.is_portal_admin()))
  with check ((select private.is_portal_admin()));
grant select on public.media_assets to anon, authenticated;
grant insert, update, delete on public.media_assets to authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('website-media','website-media',true,10485760,array['image/jpeg','image/png','image/webp','image/gif'])
on conflict (id) do update set public=true,file_size_limit=10485760,allowed_mime_types=array['image/jpeg','image/png','image/webp','image/gif'];

drop policy if exists "Admins upload website media" on storage.objects;
create policy "Admins upload website media" on storage.objects
  for insert to authenticated with check (bucket_id='website-media' and (select private.is_portal_admin()));
drop policy if exists "Admins update website media" on storage.objects;
create policy "Admins update website media" on storage.objects
  for update to authenticated using (bucket_id='website-media' and (select private.is_portal_admin()))
  with check (bucket_id='website-media' and (select private.is_portal_admin()));
drop policy if exists "Admins delete website media" on storage.objects;
create policy "Admins delete website media" on storage.objects
  for delete to authenticated using (bucket_id='website-media' and (select private.is_portal_admin()));

create index if not exists judgments_created_by_idx on public.judgments(created_by);
create index if not exists judgments_updated_by_idx on public.judgments(updated_by);
