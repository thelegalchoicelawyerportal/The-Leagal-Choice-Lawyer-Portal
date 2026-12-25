
drop policy if exists "Assigned lawyers update hearing outcomes" on public.case_hearings;
create policy "Assigned lawyers update hearing outcomes" on public.case_hearings
for update to authenticated
using (exists(select 1 from public.lawyer_assignments a where a.case_id=case_hearings.case_id and a.lawyer_id=(select auth.uid()) and a.active=true))
with check (exists(select 1 from public.lawyer_assignments a where a.case_id=case_hearings.case_id and a.lawyer_id=(select auth.uid()) and a.active=true));
grant update(status,outcome,next_steps,updated_at) on public.case_hearings to authenticated;
