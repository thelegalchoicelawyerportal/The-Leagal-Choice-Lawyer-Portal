-- Office management module: tasks, billing, case timeline and notifications.
create table if not exists public.case_events (
 id uuid primary key default gen_random_uuid(), case_id uuid not null references public.cases(id) on delete cascade,
 created_by uuid not null references auth.users(id) on delete restrict default auth.uid(),
 event_type text not null default 'note', title text not null, details text,
 event_date timestamptz not null default now(), created_at timestamptz not null default now()
);
create table if not exists public.office_tasks (
 id uuid primary key default gen_random_uuid(), title text not null, details text, due_at timestamptz,
 status text not null default 'pending' check (status in ('pending','in_progress','completed','cancelled')),
 priority text not null default 'normal' check (priority in ('low','normal','high','urgent')),
 assigned_to uuid references auth.users(id) on delete set null,
 created_by uuid not null references auth.users(id) on delete restrict default auth.uid(),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.invoices (
 id uuid primary key default gen_random_uuid(), invoice_number text not null unique, client_name text not null,
 client_email text, description text, amount numeric(12,2) not null check (amount >= 0),
 paid_amount numeric(12,2) not null default 0 check (paid_amount >= 0 and paid_amount <= amount),
 due_date date, status text not null default 'unpaid' check (status in ('unpaid','partial','paid','cancelled')),
 created_by uuid not null references auth.users(id) on delete restrict default auth.uid(),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.portal_notifications (
 id uuid primary key default gen_random_uuid(), recipient_id uuid references auth.users(id) on delete cascade,
 title text not null, body text not null, category text not null default 'general', read_at timestamptz,
 created_by uuid references auth.users(id) on delete set null, created_at timestamptz not null default now()
);
create index if not exists case_events_case_date_idx on public.case_events(case_id,event_date desc);
create index if not exists office_tasks_due_idx on public.office_tasks(due_at,status);
create index if not exists invoices_created_idx on public.invoices(created_at desc);
create index if not exists portal_notifications_recipient_idx on public.portal_notifications(recipient_id,created_at desc);
alter table public.case_events enable row level security;
alter table public.office_tasks enable row level security;
alter table public.invoices enable row level security;
alter table public.portal_notifications enable row level security;
drop policy if exists "case events admin all" on public.case_events;
create policy "case events admin all" on public.case_events for all to authenticated using ((select private.is_portal_admin())) with check ((select private.is_portal_admin()));
drop policy if exists "office tasks admin all" on public.office_tasks;
create policy "office tasks admin all" on public.office_tasks for all to authenticated using ((select private.is_portal_admin())) with check ((select private.is_portal_admin()));
drop policy if exists "invoices admin all" on public.invoices;
create policy "invoices admin all" on public.invoices for all to authenticated using ((select private.is_portal_admin())) with check ((select private.is_portal_admin()));
drop policy if exists "notifications admin all" on public.portal_notifications;
create policy "notifications admin all" on public.portal_notifications for all to authenticated using ((select private.is_portal_admin())) with check ((select private.is_portal_admin()));
