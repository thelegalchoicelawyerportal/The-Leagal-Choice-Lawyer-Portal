-- Allow signed-in clients to see only their own appointment, client profile,
-- invoice and payment history using the verified Auth email address.
drop policy if exists "Clients read own appointments" on public.appointments;
create policy "Clients read own appointments" on public.appointments for select to authenticated
using (lower(coalesce(client_email,''))=lower(coalesce((select auth.jwt()->>'email'),'')));

drop policy if exists "Clients read own client profile" on public.clients;
create policy "Clients read own client profile" on public.clients for select to authenticated
using (lower(coalesce(email,''))=lower(coalesce((select auth.jwt()->>'email'),'')));

drop policy if exists "Clients read own invoices" on public.invoices;
create policy "Clients read own invoices" on public.invoices for select to authenticated
using (lower(coalesce(client_email,''))=lower(coalesce((select auth.jwt()->>'email'),'')));

drop policy if exists "Clients read own invoice payments" on public.invoice_payments;
create policy "Clients read own invoice payments" on public.invoice_payments for select to authenticated
using (exists(select 1 from public.invoices i where i.id=invoice_payments.invoice_id
 and lower(coalesce(i.client_email,''))=lower(coalesce((select auth.jwt()->>'email'),''))));
