-- Audit HR and lead changes and notify administrators about incoming website inquiries.
drop trigger if exists audit_lead_inquiries on public.lead_inquiries;
create trigger audit_lead_inquiries after insert or update or delete on public.lead_inquiries
for each row execute function private.write_portal_audit_event();
drop trigger if exists audit_staff_attendance on public.staff_attendance;
create trigger audit_staff_attendance after insert or update or delete on public.staff_attendance
for each row execute function private.write_portal_audit_event();
drop trigger if exists audit_staff_leave_requests on public.staff_leave_requests;
create trigger audit_staff_leave_requests after insert or update or delete on public.staff_leave_requests
for each row execute function private.write_portal_audit_event();
drop trigger if exists audit_staff_payroll on public.staff_payroll;
create trigger audit_staff_payroll after insert or update or delete on public.staff_payroll
for each row execute function private.write_portal_audit_event();

create or replace function private.notify_admins_new_lead()
returns trigger
language plpgsql
security definer
set search_path = public, private
as $$
begin
 insert into public.portal_notifications(recipient_id,title,body,category,created_by)
 select p.id,'New website inquiry','A new consultation inquiry has been received. Open Lead Management to review it.','lead',null
 from public.profiles p where p.role='admin';
 return new;
end;
$$;
revoke all on function private.notify_admins_new_lead() from public, anon, authenticated;
drop trigger if exists notify_admins_new_lead on public.lead_inquiries;
create trigger notify_admins_new_lead after insert on public.lead_inquiries
for each row execute function private.notify_admins_new_lead();
