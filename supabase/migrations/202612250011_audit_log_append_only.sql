drop policy if exists "Admins manage portal_audit_log" on public.portal_audit_log;
create policy "Admins read portal audit log" on public.portal_audit_log
for select to authenticated using ((select private.is_portal_admin()));
revoke insert,update,delete,truncate on public.portal_audit_log from anon,authenticated;
grant select on public.portal_audit_log to authenticated;
