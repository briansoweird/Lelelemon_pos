-- Tracks employee clock-in/clock-out so admins can see daily attendance
-- alongside sales.

create table public.shifts (
  id uuid primary key default gen_random_uuid(),
  employee_id uuid not null references public.employees (id),
  clock_in timestamptz not null default now(),
  clock_out timestamptz,
  created_at timestamptz not null default now()
);

create index shifts_employee_id_idx on public.shifts (employee_id);
create index shifts_clock_in_idx on public.shifts (clock_in);

alter table public.shifts enable row level security;

-- Everyone can see the shift log (admins review it, staff can see their own
-- history); only the owning employee can clock themselves in/out.
create policy "shifts_select_authenticated" on public.shifts
  for select to authenticated using (true);

create policy "shifts_insert_self" on public.shifts
  for insert to authenticated with check (employee_id = auth.uid());

create policy "shifts_update_self" on public.shifts
  for update to authenticated using (employee_id = auth.uid()) with check (employee_id = auth.uid());
