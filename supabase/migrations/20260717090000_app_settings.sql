-- Single-row table for store-wide settings editable by admins (e.g. tax rate).

create table public.app_settings (
  id smallint primary key default 1,
  tax_rate numeric(5, 4) not null default 0.12 check (tax_rate >= 0 and tax_rate <= 1),
  updated_at timestamptz not null default now(),
  constraint app_settings_singleton check (id = 1)
);

insert into public.app_settings (id, tax_rate) values (1, 0.12);

create trigger set_app_settings_updated_at
  before update on public.app_settings
  for each row execute function public.set_updated_at();

alter table public.app_settings enable row level security;

create policy "app_settings_select_authenticated" on public.app_settings
  for select to authenticated using (true);

create policy "app_settings_update_admin" on public.app_settings
  for update to authenticated using (public.is_admin()) with check (public.is_admin());
