-- Only lawyer/staff portal accounts may submit self-service leave requests.
drop policy if exists "Staff and admins submit leave requests" on public.staff_leave_requests;
create policy "Staff and admins submit leave requests" on public.staff_leave_requests for insert to authenticated
with check(
 private.is_portal_admin()
 or (
  staff_id=(select auth.uid()) and status='pending' and reviewed_by is null and reviewed_at is null
  and exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='lawyer')
 )
);
