
-- Notify the client when their case is created and include client recipients in appointment alerts.
create or replace function private.notify_case_created()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
 insert into public.portal_notifications(recipient_id,title,body,category,created_by)
 select p.id,'New case registered',
 'A case has been registered for you: '||coalesce(new.case_number,'Case')||
 coalesce(' — '||new.case_title,'')||'.','case',new.created_by
 from public.profiles p
 where new.client_email is not null and lower(p.email)=lower(new.client_email);
 return new;
end $$;

create or replace function private.notify_appointment_created()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
 insert into public.portal_notifications(recipient_id,title,body,category,created_by)
 select distinct p.id,'New appointment booked',
 new.client_name||' has an appointment on '||
 to_char(new.appointment_date at time zone 'Asia/Karachi','DD Mon YYYY HH12:MI AM')||'.',
 'appointment',new.created_by
 from public.profiles p
 where lower(p.role)='admin'
    or (new.client_email is not null and lower(p.email)=lower(new.client_email));
 return new;
end $$;

drop trigger if exists trg_notify_case_created on public.cases;
create trigger trg_notify_case_created after insert on public.cases
for each row execute function private.notify_case_created();
revoke all on function private.notify_case_created() from public,anon,authenticated;

-- Append-only audit trail for sensitive record changes; do not copy confidential row contents.
create or replace function private.write_portal_audit_event()
returns trigger language plpgsql security definer set search_path = '' as $$
declare row_id text;
begin
 if tg_op='DELETE' then row_id:=to_jsonb(old)->>'id';
 else row_id:=to_jsonb(new)->>'id';
 end if;
 insert into public.portal_audit_log(actor_id,action,entity_type,entity_id,details)
 values (
   (select auth.uid()),
   lower(tg_op),
   tg_table_name,
   row_id,
   jsonb_build_object('source','database_trigger','operation',tg_op)
 );
 if tg_op='DELETE' then return old; else return new; end if;
end $$;

do $$
declare t text;
begin
 foreach t in array array['cases','clients','appointments','documents','invoices','invoice_payments','office_expenses','case_hearings','lawyer_assignments','chat_threads'] loop
  execute format('drop trigger if exists audit_%I_changes on public.%I',t,t);
  execute format('create trigger audit_%I_changes after insert or update or delete on public.%I for each row execute function private.write_portal_audit_event()',t,t);
 end loop;
end $$;
revoke all on function private.write_portal_audit_event() from public,anon,authenticated;
