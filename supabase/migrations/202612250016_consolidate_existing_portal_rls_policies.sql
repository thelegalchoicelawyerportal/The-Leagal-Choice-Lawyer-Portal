-- Consolidate legacy read policies without broadening the underlying access rules.
-- Appointments
drop policy if exists "appointments owner or admin" on public.appointments;
drop policy if exists "Clients read own appointments" on public.appointments;
create policy "Appointments scoped read" on public.appointments for select to authenticated
using(created_by=(select auth.uid()) or (select private.is_portal_admin()) or lower(coalesce(client_email,''))=lower(coalesce((select auth.jwt())->>'email','')));
create policy "Appointments owner or admin insert" on public.appointments for insert to authenticated
with check(created_by=(select auth.uid()) or (select private.is_portal_admin()));
create policy "Appointments owner or admin update" on public.appointments for update to authenticated
using(created_by=(select auth.uid()) or (select private.is_portal_admin()))
with check(created_by=(select auth.uid()) or (select private.is_portal_admin()));
create policy "Appointments owner or admin delete" on public.appointments for delete to authenticated
using(created_by=(select auth.uid()) or (select private.is_portal_admin()));

-- Cases
drop policy if exists "cases owner or admin" on public.cases;
drop policy if exists "Clients read cases matching account email" on public.cases;
drop policy if exists "Lawyers read assigned cases" on public.cases;
create policy "Cases scoped read" on public.cases for select to authenticated
using(created_by=(select auth.uid()) or (select private.is_portal_admin())
 or lower(coalesce(client_email,''))=lower(coalesce((select auth.jwt())->>'email',''))
 or exists(select 1 from public.lawyer_assignments a where a.case_id=cases.id and a.lawyer_id=(select auth.uid()) and a.active=true));
create policy "Cases owner or admin insert" on public.cases for insert to authenticated
with check(created_by=(select auth.uid()) or (select private.is_portal_admin()));
create policy "Cases owner or admin update" on public.cases for update to authenticated
using(created_by=(select auth.uid()) or (select private.is_portal_admin()))
with check(created_by=(select auth.uid()) or (select private.is_portal_admin()));
create policy "Cases owner or admin delete" on public.cases for delete to authenticated
using(created_by=(select auth.uid()) or (select private.is_portal_admin()));

-- Clients
drop policy if exists "clients owner or admin" on public.clients;
drop policy if exists "Clients read own client profile" on public.clients;
create policy "Clients scoped read" on public.clients for select to authenticated
using(created_by=(select auth.uid()) or (select private.is_portal_admin())
 or lower(coalesce(email,''))=lower(coalesce((select auth.jwt())->>'email','')));
create policy "Clients owner or admin insert" on public.clients for insert to authenticated
with check(created_by=(select auth.uid()) or (select private.is_portal_admin()));
create policy "Clients owner or admin update" on public.clients for update to authenticated
using(created_by=(select auth.uid()) or (select private.is_portal_admin()))
with check(created_by=(select auth.uid()) or (select private.is_portal_admin()));
create policy "Clients owner or admin delete" on public.clients for delete to authenticated
using(created_by=(select auth.uid()) or (select private.is_portal_admin()));

-- Case hearings
drop policy if exists "Admins manage case_hearings" on public.case_hearings;
drop policy if exists "Assigned lawyers read case hearings" on public.case_hearings;
drop policy if exists "Case clients read case hearings" on public.case_hearings;
drop policy if exists "Assigned lawyers update hearing outcomes" on public.case_hearings;
create policy "Case hearings scoped read" on public.case_hearings for select to authenticated
using((select private.is_portal_admin())
 or exists(select 1 from public.lawyer_assignments a where a.case_id=case_hearings.case_id and a.lawyer_id=(select auth.uid()) and a.active=true)
 or exists(select 1 from public.cases c where c.id=case_hearings.case_id and lower(coalesce(c.client_email,''))=lower(coalesce((select auth.jwt())->>'email',''))));
create policy "Admins insert case hearings" on public.case_hearings for insert to authenticated
with check((select private.is_portal_admin()));
create policy "Admins and assigned lawyers update hearings" on public.case_hearings for update to authenticated
using((select private.is_portal_admin()) or exists(select 1 from public.lawyer_assignments a where a.case_id=case_hearings.case_id and a.lawyer_id=(select auth.uid()) and a.active=true))
with check((select private.is_portal_admin()) or exists(select 1 from public.lawyer_assignments a where a.case_id=case_hearings.case_id and a.lawyer_id=(select auth.uid()) and a.active=true));
create policy "Admins delete case hearings" on public.case_hearings for delete to authenticated
using((select private.is_portal_admin()));

-- Documents
drop policy if exists "documents owner or admin" on public.documents;
drop policy if exists "Assigned lawyers read case documents" on public.documents;
drop policy if exists "Clients read own case documents" on public.documents;
create policy "Documents scoped read" on public.documents for select to authenticated
using(uploaded_by=(select auth.uid()) or (select private.is_portal_admin())
 or exists(select 1 from public.cases c join public.lawyer_assignments a on a.case_id=c.id where c.case_number=documents.case_number and a.lawyer_id=(select auth.uid()) and a.active=true)
 or exists(select 1 from public.cases c where c.case_number=documents.case_number and lower(coalesce(c.client_email,''))=lower(coalesce((select auth.jwt())->>'email',''))));
create policy "Documents owner or admin insert" on public.documents for insert to authenticated
with check(uploaded_by=(select auth.uid()) or (select private.is_portal_admin()));
create policy "Documents owner or admin update" on public.documents for update to authenticated
using(uploaded_by=(select auth.uid()) or (select private.is_portal_admin()))
with check(uploaded_by=(select auth.uid()) or (select private.is_portal_admin()));
create policy "Documents owner or admin delete" on public.documents for delete to authenticated
using(uploaded_by=(select auth.uid()) or (select private.is_portal_admin()));

-- Invoice payments
drop policy if exists "Admins manage invoice_payments" on public.invoice_payments;
drop policy if exists "Clients read own invoice payments" on public.invoice_payments;
create policy "Invoice payments scoped read" on public.invoice_payments for select to authenticated
using((select private.is_portal_admin()) or exists(select 1 from public.invoices i where i.id=invoice_payments.invoice_id and lower(coalesce(i.client_email,''))=lower(coalesce((select auth.jwt())->>'email',''))));
create policy "Admins insert invoice payments" on public.invoice_payments for insert to authenticated with check((select private.is_portal_admin()));
create policy "Admins update invoice payments" on public.invoice_payments for update to authenticated using((select private.is_portal_admin())) with check((select private.is_portal_admin()));
create policy "Admins delete invoice payments" on public.invoice_payments for delete to authenticated using((select private.is_portal_admin()));

-- Invoices
drop policy if exists "invoices admin all" on public.invoices;
drop policy if exists "Clients read own invoices" on public.invoices;
create policy "Invoices scoped read" on public.invoices for select to authenticated
using((select private.is_portal_admin()) or lower(coalesce(client_email,''))=lower(coalesce((select auth.jwt())->>'email','')));
create policy "Admins insert invoices" on public.invoices for insert to authenticated with check((select private.is_portal_admin()));
create policy "Admins update invoices" on public.invoices for update to authenticated using((select private.is_portal_admin())) with check((select private.is_portal_admin()));
create policy "Admins delete invoices" on public.invoices for delete to authenticated using((select private.is_portal_admin()));

-- Lawyer assignments
drop policy if exists "Admins manage lawyer_assignments" on public.lawyer_assignments;
drop policy if exists "Lawyers read their own assignments" on public.lawyer_assignments;
create policy "Lawyers and admins read assignments" on public.lawyer_assignments for select to authenticated
using((select private.is_portal_admin()) or lawyer_id=(select auth.uid()));
create policy "Admins insert lawyer assignments" on public.lawyer_assignments for insert to authenticated with check((select private.is_portal_admin()));
create policy "Admins update lawyer assignments" on public.lawyer_assignments for update to authenticated using((select private.is_portal_admin())) with check((select private.is_portal_admin()));
create policy "Admins delete lawyer assignments" on public.lawyer_assignments for delete to authenticated using((select private.is_portal_admin()));
