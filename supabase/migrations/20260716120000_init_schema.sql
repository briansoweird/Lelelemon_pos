-- LELELEMON POS initial schema
-- Employees, catalog, and order tables with role-based RLS.

create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------------
-- employees (1:1 with auth.users)
-- ---------------------------------------------------------------------------
create table public.employees (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null,
  email text not null,
  role text not null default 'cashier' check (role in ('admin', 'manager', 'cashier')),
  phone text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.employees is 'App-level profile for each authenticated staff member.';

-- Returns the role of the currently authenticated employee, or null if none.
create or replace function public.current_employee_role()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select role from public.employees where id = auth.uid();
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(public.current_employee_role() = 'admin', false);
$$;

create or replace function public.is_manager_or_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(public.current_employee_role() in ('admin', 'manager'), false);
$$;

-- ---------------------------------------------------------------------------
-- categories
-- ---------------------------------------------------------------------------
create table public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- products
-- ---------------------------------------------------------------------------
create table public.products (
  id uuid primary key default gen_random_uuid(),
  category_id uuid references public.categories (id) on delete set null,
  name text not null,
  description text,
  sku text unique,
  barcode text unique,
  price numeric(10, 2) not null check (price >= 0),
  cost numeric(10, 2) check (cost is null or cost >= 0),
  image_url text,
  stock_quantity int not null default 0,
  track_inventory boolean not null default true,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index products_category_id_idx on public.products (category_id);
create index products_is_active_idx on public.products (is_active);

-- ---------------------------------------------------------------------------
-- orders / order_items
-- ---------------------------------------------------------------------------
create sequence public.order_number_seq;

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  order_number text not null unique,
  employee_id uuid not null references public.employees (id),
  status text not null default 'completed' check (status in ('completed', 'voided', 'refunded')),
  subtotal numeric(10, 2) not null default 0,
  discount_amount numeric(10, 2) not null default 0,
  tax_amount numeric(10, 2) not null default 0,
  total numeric(10, 2) not null default 0,
  payment_method text not null check (payment_method in ('cash', 'card', 'other')),
  amount_tendered numeric(10, 2),
  change_due numeric(10, 2),
  notes text,
  created_at timestamptz not null default now()
);

create index orders_employee_id_idx on public.orders (employee_id);
create index orders_created_at_idx on public.orders (created_at);
create index orders_status_idx on public.orders (status);

create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  product_id uuid references public.products (id) on delete set null,
  product_name text not null,
  unit_price numeric(10, 2) not null,
  quantity int not null check (quantity > 0),
  subtotal numeric(10, 2) not null
);

create index order_items_order_id_idx on public.order_items (order_id);
create index order_items_product_id_idx on public.order_items (product_id);

-- ---------------------------------------------------------------------------
-- triggers: updated_at
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger set_employees_updated_at
  before update on public.employees
  for each row execute function public.set_updated_at();

create trigger set_products_updated_at
  before update on public.products
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- trigger: assign human-readable order_number before insert
-- ---------------------------------------------------------------------------
create or replace function public.set_order_number()
returns trigger
language plpgsql
as $$
begin
  if new.order_number is null then
    new.order_number := 'ORD-' || to_char(now(), 'YYYYMMDD') || '-' ||
      lpad(nextval('public.order_number_seq')::text, 5, '0');
  end if;
  return new;
end;
$$;

create trigger orders_set_order_number
  before insert on public.orders
  for each row execute function public.set_order_number();

-- ---------------------------------------------------------------------------
-- trigger: decrement stock when a completed order's items are inserted
-- ---------------------------------------------------------------------------
create or replace function public.apply_order_item_stock()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.products
  set stock_quantity = stock_quantity - new.quantity
  where id = new.product_id
    and track_inventory = true;
  return new;
end;
$$;

create trigger order_items_apply_stock
  after insert on public.order_items
  for each row execute function public.apply_order_item_stock();

-- ---------------------------------------------------------------------------
-- row level security
-- ---------------------------------------------------------------------------
alter table public.employees enable row level security;
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;

-- employees: everyone signed in can see the staff directory (for attributing
-- sales); only admins can create/update/deactivate staff.
create policy "employees_select_authenticated" on public.employees
  for select to authenticated using (true);

create policy "employees_update_admin" on public.employees
  for update to authenticated using (public.is_admin());

create policy "employees_insert_admin" on public.employees
  for insert to authenticated with check (public.is_admin());

create policy "employees_delete_admin" on public.employees
  for delete to authenticated using (public.is_admin());

-- categories: readable by any staff, writable by manager/admin.
create policy "categories_select_authenticated" on public.categories
  for select to authenticated using (true);

create policy "categories_write_manager" on public.categories
  for all to authenticated
  using (public.is_manager_or_admin())
  with check (public.is_manager_or_admin());

-- products: readable by any staff, writable by manager/admin.
create policy "products_select_authenticated" on public.products
  for select to authenticated using (true);

create policy "products_write_manager" on public.products
  for all to authenticated
  using (public.is_manager_or_admin())
  with check (public.is_manager_or_admin());

-- orders: any staff can ring up a sale; everyone can read (for reports);
-- only manager/admin can void/refund via update.
create policy "orders_select_authenticated" on public.orders
  for select to authenticated using (true);

create policy "orders_insert_self" on public.orders
  for insert to authenticated with check (employee_id = auth.uid());

create policy "orders_update_manager" on public.orders
  for update to authenticated using (public.is_manager_or_admin());

-- order_items: follow the parent order's visibility; insert allowed when the
-- caller owns the parent order.
create policy "order_items_select_authenticated" on public.order_items
  for select to authenticated using (true);

create policy "order_items_insert_owner" on public.order_items
  for insert to authenticated with check (
    exists (
      select 1 from public.orders
      where orders.id = order_items.order_id
        and orders.employee_id = auth.uid()
    )
  );
