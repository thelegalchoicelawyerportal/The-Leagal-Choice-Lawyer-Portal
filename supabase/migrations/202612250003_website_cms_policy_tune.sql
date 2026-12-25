-- Keep public reads anonymous-only; authenticated reads are covered by admin management policy.
drop policy if exists "Public can read published website content" on public.website_content;
create policy "Public can read published website content" on public.website_content for select to anon using (status = 'published');
drop policy if exists "Public can read website settings" on public.website_settings;
create policy "Public can read website settings" on public.website_settings for select to anon using (true);
