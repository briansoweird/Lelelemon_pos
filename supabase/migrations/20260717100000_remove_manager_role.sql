-- Drops the "manager" tier: only admin and cashier remain.

alter table public.employees drop constraint employees_role_check;
alter table public.employees add constraint employees_role_check check (role in ('admin', 'cashier'));

-- Manager no longer exists, so "manager or admin" collapses to "admin".
-- Left in place (rather than rewriting every policy that calls it) since
-- policies on categories/products already reference this function name.
create or replace function public.is_manager_or_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.is_admin();
$$;
