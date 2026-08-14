-- Lets admins control the PWD / Senior Citizen discount percentages instead
-- of them being hardcoded in the app.

alter table public.app_settings
  add column pwd_discount_rate numeric(5, 4) not null default 0.20 check (pwd_discount_rate >= 0 and pwd_discount_rate <= 1),
  add column senior_discount_rate numeric(5, 4) not null default 0.20 check (senior_discount_rate >= 0 and senior_discount_rate <= 1);
