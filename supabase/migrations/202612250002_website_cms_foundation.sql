-- Website CMS foundation. Additive only: does not alter existing portal tables.
create table if not exists public.website_content (
  id uuid primary key default gen_random_uuid(),
  content_type text not null check (content_type in ('page','service','lawyer','article','faq','testimonial')),
  slug text not null,
  title text not null,
  summary text,
  body text,
  image_url text,
  status text not null default 'draft' check (status in ('draft','published','archived')),
  sort_order integer not null default 0,
  seo_title text,
  seo_description text,
  metadata jsonb not null default '{}'::jsonb,
  published_at timestamptz,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(content_type, slug)
);
create index if not exists website_content_public_idx on public.website_content(content_type,status,sort_order,published_at desc);
create index if not exists website_content_updated_idx on public.website_content(updated_at desc);
create table if not exists public.website_settings (
  setting_key text primary key,
  setting_value jsonb not null default '{}'::jsonb,
  updated_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now()
);
alter table public.website_content enable row level security;
alter table public.website_settings enable row level security;
create policy "Public can read published website content" on public.website_content for select to anon using (status = 'published');
create policy "Admins manage website content" on public.website_content for all to authenticated using ((select private.is_portal_admin())) with check ((select private.is_portal_admin()));
create policy "Public can read website settings" on public.website_settings for select to anon using (true);
create policy "Admins manage website settings" on public.website_settings for all to authenticated using ((select private.is_portal_admin())) with check ((select private.is_portal_admin()));
grant select on public.website_content, public.website_settings to anon, authenticated;
grant insert, update, delete on public.website_content, public.website_settings to authenticated;
