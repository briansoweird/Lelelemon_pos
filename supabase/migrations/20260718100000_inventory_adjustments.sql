-- Records every manual stock change (restock, correction, damage/loss) so
-- admins have a full audit trail, not just the current stock_quantity.

create table public.inventory_adjustments (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products (id),
  employee_id uuid not null references public.employees (id),
  quantity_change int not null check (quantity_change <> 0),
  reason text not null,
  created_at timestamptz not null default now()
);

create index inventory_adjustments_product_id_idx on public.inventory_adjustments (product_id);
create index inventory_adjustments_created_at_idx on public.inventory_adjustments (created_at);

-- Keep products.stock_quantity in sync whenever an adjustment is logged.
create or replace function public.apply_inventory_adjustment()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.products
  set stock_quantity = stock_quantity + new.quantity_change
  where id = new.product_id;
  return new;
end;
$$;

create trigger inventory_adjustments_apply
  after insert on public.inventory_adjustments
  for each row execute function public.apply_inventory_adjustment();

alter table public.inventory_adjustments enable row level security;

create policy "inventory_adjustments_select_authenticated" on public.inventory_adjustments
  for select to authenticated using (true);

create policy "inventory_adjustments_insert_admin" on public.inventory_adjustments
  for insert to authenticated with check (public.is_admin() and employee_id = auth.uid());
