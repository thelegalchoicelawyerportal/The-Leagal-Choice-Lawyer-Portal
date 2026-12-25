
create or replace function private.notify_hearing_created()
returns trigger language plpgsql security definer set search_path = '' as $$
declare c record;
begin
 select case_number,case_title,client_email,created_by into c from public.cases where id=new.case_id;
 insert into public.portal_notifications(recipient_id,title,body,category,created_by)
 select distinct recipient_id,'New court hearing scheduled',
 'A hearing has been scheduled for '||coalesce(c.case_number,'your case')||' on '||
 to_char(new.hearing_at at time zone 'Asia/Karachi','DD Mon YYYY HH12:MI AM')||
 coalesce(' at '||new.court,'')||'.','hearing',new.created_by
 from (
  select la.lawyer_id recipient_id from public.lawyer_assignments la where la.case_id=new.case_id and la.active
  union select c.created_by where c.created_by is not null
  union select p.id from public.profiles p where c.client_email is not null and lower(p.email)=lower(c.client_email)
 ) recipients where recipient_id is not null;
 return new;
end $$;

create or replace function private.process_due_reminders()
returns integer language plpgsql security definer set search_path = '' as $$
declare total_sent integer:=0; n integer:=0; r record;
begin
 for r in update public.case_hearings h set reminder_sent_at=now()
  where h.reminder_sent_at is null and h.hearing_at>now()
  and h.hearing_at<=now()+interval '24 hours'
  and lower(coalesce(h.status,'')) not in ('cancelled','completed')
  returning h.id,h.case_id,h.hearing_at,h.court,h.created_by
 loop
  insert into public.portal_notifications(recipient_id,title,body,category,created_by)
  select distinct recipient_id,'Hearing reminder','Reminder: hearing scheduled for '||
   to_char(r.hearing_at at time zone 'Asia/Karachi','DD Mon YYYY HH12:MI AM')||
   coalesce(' at '||r.court,'')||'.','hearing_reminder',r.created_by
  from (
   select la.lawyer_id recipient_id from public.lawyer_assignments la where la.case_id=r.case_id and la.active
   union select c.created_by from public.cases c where c.id=r.case_id and c.created_by is not null
   union select p.id from public.profiles p join public.cases c on c.id=r.case_id
    where c.client_email is not null and lower(p.email)=lower(c.client_email)
  ) recipients where recipient_id is not null;
  get diagnostics n=row_count; total_sent:=total_sent+n;
 end loop;
 for r in update public.appointments a set reminder_sent_at=now()
  where a.reminder_sent_at is null and a.appointment_date>now()
  and a.appointment_date<=now()+interval '24 hours'
  and lower(coalesce(a.status,'')) not in ('cancelled','canceled','completed')
  returning a.id,a.client_name,a.client_email,a.appointment_date,a.created_by
 loop
  insert into public.portal_notifications(recipient_id,title,body,category,created_by)
  select distinct recipient_id,'Appointment reminder','Reminder: appointment with '||
   r.client_name||' is scheduled for '||
   to_char(r.appointment_date at time zone 'Asia/Karachi','DD Mon YYYY HH12:MI AM')||'.',
   'appointment_reminder',r.created_by
  from (
   select p.id recipient_id from public.profiles p where lower(p.role)='admin'
   union select p.id from public.profiles p where r.client_email is not null and lower(p.email)=lower(r.client_email)
  ) recipients where recipient_id is not null;
  get diagnostics n=row_count; total_sent:=total_sent+n;
 end loop;
 return total_sent;
end $$;
revoke all on function private.notify_hearing_created() from public,anon,authenticated;
revoke all on function private.process_due_reminders() from public,anon,authenticated;
