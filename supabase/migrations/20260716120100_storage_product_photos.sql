-- Storage bucket for product photos: public read, staff-only writes.

insert into storage.buckets (id, name, public)
values ('product-photos', 'product-photos', true)
on conflict (id) do nothing;

create policy "product_photos_public_read"
  on storage.objects for select
  using (bucket_id = 'product-photos');

create policy "product_photos_manager_write"
  on storage.objects for insert to authenticated
  with check (bucket_id = 'product-photos' and public.is_manager_or_admin());

create policy "product_photos_manager_update"
  on storage.objects for update to authenticated
  using (bucket_id = 'product-photos' and public.is_manager_or_admin());

create policy "product_photos_manager_delete"
  on storage.objects for delete to authenticated
  using (bucket_id = 'product-photos' and public.is_manager_or_admin());
