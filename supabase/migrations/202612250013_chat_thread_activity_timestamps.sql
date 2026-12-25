
create or replace function private.touch_chat_thread_updated_at()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
 update public.chat_threads set updated_at=now() where id=new.thread_id;
 return new;
end $$;
drop trigger if exists trg_touch_chat_thread_updated_at on public.chat_thread_messages;
create trigger trg_touch_chat_thread_updated_at after insert on public.chat_thread_messages
for each row execute function private.touch_chat_thread_updated_at();
revoke all on function private.touch_chat_thread_updated_at() from public,anon,authenticated;
