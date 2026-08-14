-- Bootstraps the first admin account so create-employee has a caller who is
-- allowed to invoke it. Run this once in the Supabase SQL editor, then
-- rotate/change the password from within the app.
--
-- admin email:    admin@lelelemon.com
-- admin password: LeleLemon#2026

with new_user as (
  insert into auth.users (
    instance_id,
    id,
    aud,
    role,
    email,
    encrypted_password,
    email_confirmed_at,
    raw_app_meta_data,
    raw_user_meta_data,
    created_at,
    updated_at,
    confirmation_token,
    recovery_token,
    email_change_token_new,
    email_change
  )
  values (
    '00000000-0000-0000-0000-000000000000',
    gen_random_uuid(),
    'authenticated',
    'authenticated',
    'admin@lelelemon.com',
    crypt('LeleLemon#2026', gen_salt('bf')),
    now(),
    '{"provider":"email","providers":["email"]}',
    '{}',
    now(),
    now(),
    '',
    '',
    '',
    ''
  )
  returning id, email
),
new_identity as (
  insert into auth.identities (
    id,
    provider_id,
    user_id,
    identity_data,
    provider,
    last_sign_in_at,
    created_at,
    updated_at
  )
  select
    gen_random_uuid(),
    new_user.id::text,
    new_user.id,
    jsonb_build_object('sub', new_user.id::text, 'email', new_user.email),
    'email',
    now(),
    now(),
    now()
  from new_user
)
insert into public.employees (id, full_name, email, role)
select id, 'Admin', email, 'admin' from new_user;
