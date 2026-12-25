-- Hearing and appointment reminders, plus event-driven in-app alerts.
create schema if not exists private;
alter table public.appointments add column if not exists reminder_sent_at timestamptz;

-- Private trigger functions run only as part of trusted database writes.
create or replace function private.notify_hearing_created()
returns trigger language plpgsql security definer set search_path = '' as $$
declare c record;
begin
 select case_number,case_title,created_by into c from public.cases where id=new.case_id;
 insert into public.portal_notifications(recipient_id,title,body,category,created_by)
 select distinct recipient_id,'New court hearing scheduled',
 'A hearing has been scheduled for '||coalesce(c.case_number,'your case')||' on '||
 to_char(new.hearing_at at time zone 'Asia/Karachi','DD Mon YYYY HH12:MI AM')||
 coalesce(' at '||new.court,'')||'.','hearing',new.created_by
 from (select la.lawyer_id recipient_id from public.lawyer_assignments la where la.case_id=new.case_id and la.active
       union select c.created_by where c.created_by is not null) recipients
 where recipient_id is not null;
 return new;
end $$;

create or replace function private.notify_lawyer_assigned()
returns trigger language plpgsql security definer set search_path = '' as $$
declare c record;
begin
 if new.active and (tg_op='INSERT' or old.active is distinct from new.active) then
  select case_number,case_title into c from public.cases where id=new.case_id;
  insert into public.portal_notifications(recipient_id,title,body,category,created_by)
  values(new.lawyer_id,'New case assigned','You have been assigned to '||
  coalesce(c.case_number,'a case')||coalesce(' — '||c.case_title,'')||'.','assignment',new.assigned_by);
 end if;
 return new;
end $$;

create or replace function private.notify_appointment_created()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
 insert into public.portal_notifications(recipient_id,title,body,category,created_by)
 select p.id,'New appointment booked',new.client_name||' has an appointment on '||
 to_char(new.appointment_date at time zone 'Asia/Karachi','DD Mon YYYY HH12:MI AM')||'.',
 'appointment',new.created_by from public.profiles p where lower(p.role)='admin';
 return new;
end $$;

create or replace function private.notify_chat_message()
returns trigger language plpgsql security definer set search_path = '' as $$
declare t record;
begin
 select client_id,lawyer_id,subject into t from public.chat_threads where id=new.thread_id;
 insert into public.portal_notifications(recipient_id,title,body,category,created_by)
 select recipient_id,'New secure message','You have a new message in "'||
 coalesce(t.subject,'your conversation')||'".','message',new.sender_id
 from (select t.client_id recipient_id where t.client_id is not null and t.client_id<>new.sender_id
       union select t.lawyer_id where t.lawyer_id is not null and t.lawyer_id<>new.sender_id) recipients;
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
  from (select la.lawyer_id recipient_id from public.lawyer_assignments la where la.case_id=r.case_id and la.active
        union select c.created_by from public.cases c where c.id=r.case_id and c.created_by is not null) recipients
  where recipient_id is not null;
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
  from (select p.id recipient_id from public.profiles p where lower(p.role)='admin'
        union select p.id from public.profiles p where r.client_email is not null and lower(p.email)=lower(r.client_email)) recipients
  where recipient_id is not null;
  get diagnostics n=row_count; total_sent:=total_sent+n;
 end loop;
 return total_sent;
end $$;

drop trigger if exists trg_notify_hearing_created on public.case_hearings;
create trigger trg_notify_hearing_created after insert on public.case_hearings for each row execute function private.notify_hearing_created();
drop trigger if exists trg_notify_lawyer_assigned on public.lawyer_assignments;
create trigger trg_notify_lawyer_assigned after insert or update of active on public.lawyer_assignments for each row execute function private.notify_lawyer_assigned();
drop trigger if exists trg_notify_appointment_created on public.appointments;
create trigger trg_notify_appointment_created after insert on public.appointments for each row execute function private.notify_appointment_created();
drop trigger if exists trg_notify_chat_message on public.chat_thread_messages;
create trigger trg_notify_chat_message after insert on public.chat_thread_messages for each row execute function private.notify_chat_message();

revoke all on function private.notify_hearing_created() from public,anon,authenticated;
revoke all on function private.notify_lawyer_assigned() from public,anon,authenticated;
revoke all on function private.notify_appointment_created() from public,anon,authenticated;
revoke all on function private.notify_chat_message() from public,anon,authenticated;
revoke all on function private.process_due_reminders() from public,anon,authenticated;

create extension if not exists pg_cron with schema pg_catalog;
select cron.unschedule(jobid) from cron.job where jobname='the-legal-choice-daily-reminders';
select cron.schedule('the-legal-choice-daily-reminders','0 3 * * *','select private.process_due_reminders();');
