-- Lead management, staff attendance, leave requests and confidential payroll
create table if not exists public.lead_inquiries (
 id uuid primary key default gen_random_uuid(),
 full_name text not null check (char_length(btrim(full_name)) between 2 and 120),
 email text, phone text, practice_area text, consultation_method text,
 message text not null check (char_length(btrim(message)) between 3 and 5000),
 source text not null default 'website',
 status text not null default 'new' check (status in ('new','contacted','consultation_booked','converted','closed')),
 assigned_to uuid references auth.users(id) on delete set null,
 follow_up_at timestamptz, created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create index if not exists lead_inquiries_status_created_idx on public.lead_inquiries(status,created_at desc);
create index if not exists lead_inquiries_follow_up_idx on public.lead_inquiries(follow_up_at) where follow_up_at is not null;
alter table public.lead_inquiries enable row level security;
drop policy if exists "Public can submit lead inquiries" on public.lead_inquiries;
create policy "Public can submit lead inquiries" on public.lead_inquiries for insert to anon,authenticated
with check(status='new' and assigned_to is null and source in ('website','consultation','contact'));
drop policy if exists "Admins manage lead inquiries" on public.lead_inquiries;
create policy "Admins manage lead inquiries" on public.lead_inquiries for all to authenticated
using(private.is_portal_admin()) with check(private.is_portal_admin());
grant insert on public.lead_inquiries to anon,authenticated;
grant select,update,delete on public.lead_inquiries to authenticated;

create table if not exists public.staff_attendance (
 id uuid primary key default gen_random_uuid(),
 staff_id uuid not null references auth.users(id) on delete cascade,
 work_date date not null default current_date,
 check_in timestamptz, check_out timestamptz,
 status text not null default 'present' check(status in ('present','late','half_day','absent','leave')),
 notes text, recorded_by uuid references auth.users(id) on delete set null default auth.uid(),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 constraint staff_attendance_checkout_after_checkin check(check_out is null or check_in is null or check_out>=check_in),
 constraint staff_attendance_one_per_day unique(staff_id,work_date)
);
create index if not exists staff_attendance_work_date_idx on public.staff_attendance(work_date desc);
alter table public.staff_attendance enable row level security;
drop policy if exists "Admins manage staff attendance" on public.staff_attendance;
create policy "Admins manage staff attendance" on public.staff_attendance for all to authenticated using(private.is_portal_admin()) with check(private.is_portal_admin());
drop policy if exists "Staff read own attendance" on public.staff_attendance;
create policy "Staff read own attendance" on public.staff_attendance for select to authenticated using(staff_id=(select auth.uid()));
drop policy if exists "Staff check in" on public.staff_attendance;
create policy "Staff check in" on public.staff_attendance for insert to authenticated with check(
 staff_id=(select auth.uid()) and check_in is not null and check_out is null and status in ('present','late')
 and exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='lawyer')
);
drop policy if exists "Staff check out" on public.staff_attendance;
create policy "Staff check out" on public.staff_attendance for update to authenticated using(staff_id=(select auth.uid()))
with check(staff_id=(select auth.uid()) and check_out is not null);

create table if not exists public.staff_leave_requests (
 id uuid primary key default gen_random_uuid(),
 staff_id uuid not null references auth.users(id) on delete cascade,
 leave_type text not null default 'annual' check(leave_type in ('annual','sick','personal','unpaid','other')),
 start_date date not null, end_date date not null,
 reason text not null check(char_length(btrim(reason)) between 3 and 2000),
 status text not null default 'pending' check(status in ('pending','approved','rejected','cancelled')),
 reviewed_by uuid references auth.users(id) on delete set null, reviewed_at timestamptz, review_notes text,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 constraint staff_leave_dates_valid check(end_date>=start_date)
);
create index if not exists staff_leave_status_date_idx on public.staff_leave_requests(status,start_date);
alter table public.staff_leave_requests enable row level security;
drop policy if exists "Admins manage staff leave" on public.staff_leave_requests;
create policy "Admins manage staff leave" on public.staff_leave_requests for all to authenticated using(private.is_portal_admin()) with check(private.is_portal_admin());
drop policy if exists "Staff read own leave requests" on public.staff_leave_requests;
create policy "Staff read own leave requests" on public.staff_leave_requests for select to authenticated using(staff_id=(select auth.uid()));
drop policy if exists "Staff submit own leave requests" on public.staff_leave_requests;
create policy "Staff submit own leave requests" on public.staff_leave_requests for insert to authenticated with check(staff_id=(select auth.uid()) and status='pending' and reviewed_by is null and reviewed_at is null);

create table if not exists public.staff_payroll (
 id uuid primary key default gen_random_uuid(),
 staff_id uuid not null references auth.users(id) on delete cascade,
 period_start date not null, period_end date not null,
 base_salary numeric(12,2) not null default 0 check(base_salary>=0),
 allowances numeric(12,2) not null default 0 check(allowances>=0),
 deductions numeric(12,2) not null default 0 check(deductions>=0),
 net_amount numeric(12,2) generated always as(base_salary+allowances-deductions) stored,
 status text not null default 'draft' check(status in ('draft','approved','paid')),
 paid_at timestamptz, notes text, created_by uuid references auth.users(id) on delete set null default auth.uid(),
 created_at timestamptz not null default now(),
 constraint staff_payroll_period_valid check(period_end>=period_start),
 constraint staff_payroll_nonnegative_net check(base_salary+allowances>=deductions)
);
create index if not exists staff_payroll_staff_period_idx on public.staff_payroll(staff_id,period_start desc);
alter table public.staff_payroll enable row level security;
drop policy if exists "Admins manage staff payroll" on public.staff_payroll;
create policy "Admins manage staff payroll" on public.staff_payroll for all to authenticated using(private.is_portal_admin()) with check(private.is_portal_admin());
grant select,insert,update,delete on public.staff_attendance,public.staff_leave_requests,public.staff_payroll to authenticated;
