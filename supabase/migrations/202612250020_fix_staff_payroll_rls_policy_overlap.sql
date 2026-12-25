drop policy if exists "Admins manage staff payroll" on public.staff_payroll;
drop policy if exists "Staff read own finalized payroll" on public.staff_payroll;
create policy "Admins read staff payroll" on public.staff_payroll for select to authenticated
using (private.is_portal_admin() or (
 staff_id=(select auth.uid())
 and status in ('approved','paid')
 and exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='lawyer')
));
create policy "Admins insert staff payroll" on public.staff_payroll for insert to authenticated
with check (private.is_portal_admin());
create policy "Admins update staff payroll" on public.staff_payroll for update to authenticated
using (private.is_portal_admin()) with check (private.is_portal_admin());
create policy "Admins delete staff payroll" on public.staff_payroll for delete to authenticated
using (private.is_portal_admin());