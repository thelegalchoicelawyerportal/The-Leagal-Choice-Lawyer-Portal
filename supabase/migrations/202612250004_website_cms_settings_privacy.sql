drop policy if exists "Public can read website settings" on public.website_settings;
create policy "Public can read website settings" on public.website_settings for select to anon using (setting_key = 'public_profile');
