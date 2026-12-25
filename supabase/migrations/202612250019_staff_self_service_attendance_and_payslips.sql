-- Allow lawyers to view only their own finalized payroll statements.
drop policy if exists "Staff read own finalized payroll" on public.staff_payroll;
create policy "Staff read own finalized payroll" on public.staff_payroll for select to authenticated
using (staff_id=(select auth.uid()) and status in ('approved','paid') and exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='lawyer'));
