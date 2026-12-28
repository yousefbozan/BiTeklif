-- Stage 1.9: multi-role profile context, partner onboarding applications,
-- private avatar storage, and server-validated role switching RPCs.
-- This file is not applied to production by being committed.
-- Open risks intentionally left for separate business-rule sign-off:
--   1. valet_assignments.driver_id cardinality stays unconstrained.
--   2. reject_service_quote and confirm_pickup / confirm_return RPCs remain open.

do $$
declare
  v_constraint record;
begin
  for v_constraint in
    select conname
    from pg_constraint
    where conrelid = 'public.user_roles'::regclass
      and contype = 'c'
      and pg_get_constraintdef(oid) ilike '%role%'
  loop
    execute format('alter table public.user_roles drop constraint if exists %I', v_constraint.conname);
  end loop;
end;
$$;

alter table public.user_roles
  add constraint user_roles_role_check
  check (role in ('customer', 'mechanic', 'valet', 'business', 'tow_truck', 'support', 'platform_admin'));

alter table public.profiles
  add column if not exists active_role text not null default 'customer',
  add column if not exists active_business_id uuid references public.businesses(id) on delete set null,
  add column if not exists notification_preferences jsonb not null default
    '{"service_updates": true, "quote_offers": true, "maintenance_reminders": true, "marketing": false}'::jsonb;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.profiles'::regclass
      and conname = 'profiles_active_role_check'
  ) then
    alter table public.profiles
      add constraint profiles_active_role_check
      check (active_role in ('customer', 'mechanic', 'valet', 'business', 'tow_truck'));
  end if;
end;
$$;

-- Keep active_role and active_business_id non-updatable by clients directly.
revoke insert, update, delete on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;
grant update (first_name, last_name, phone, avatar_path, notification_preferences)
  on public.profiles to authenticated;

create table if not exists public.partner_role_applications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  requested_role text not null
    check (requested_role in ('mechanic', 'valet', 'business', 'tow_truck')),
  business_id uuid references public.businesses(id) on delete set null,
  note text not null default '',
  status text not null default 'pending'
    check (status in ('pending', 'approved', 'rejected', 'cancelled')),
  reviewed_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  reviewed_at timestamptz
);

create unique index if not exists partner_role_applications_pending_uidx
  on public.partner_role_applications(user_id, requested_role)
  where status = 'pending';

alter table public.partner_role_applications enable row level security;
revoke all on table public.partner_role_applications from public, anon, authenticated;
grant select on table public.partner_role_applications to authenticated;

drop policy if exists partner_role_applications_read_self on public.partner_role_applications;
create policy partner_role_applications_read_self
  on public.partner_role_applications
  for select to authenticated
  using (user_id = auth.uid());

-- Private avatar bucket (5 MiB limit, images only, owner folder boundary).
insert into storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
values (
  'sanai360-avatars',
  'sanai360-avatars',
  false,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update set
  name = excluded.name,
  public = false,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists sanai360_avatars_owner_read on storage.objects;
create policy sanai360_avatars_owner_read
  on storage.objects for select to authenticated
  using (
    bucket_id = 'sanai360-avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists sanai360_avatars_owner_insert on storage.objects;
create policy sanai360_avatars_owner_insert
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'sanai360-avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists sanai360_avatars_owner_update on storage.objects;
create policy sanai360_avatars_owner_update
  on storage.objects for update to authenticated
  using (
    bucket_id = 'sanai360-avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'sanai360-avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists sanai360_avatars_owner_delete on storage.objects;
create policy sanai360_avatars_owner_delete
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'sanai360-avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create or replace function public.switch_active_role(
  p_role text,
  p_business_id uuid default null
) returns jsonb
language plpgsql security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_business_id uuid := p_business_id;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  if p_role not in ('customer', 'mechanic', 'valet', 'business', 'tow_truck') then
    raise exception 'Invalid role';
  end if;

  if p_role = 'customer' then
    if not exists (
      select 1 from public.user_roles ur
      where ur.user_id = v_uid and ur.role = 'customer'
    ) then
      raise exception 'Role is not assigned to this user';
    end if;
    v_business_id := null;
  elsif p_role = 'business' then
    if v_business_id is null
      or not exists (
        select 1 from public.businesses b
        where b.id = v_business_id and b.status = 'active'
      )
      or not public.is_business_member(
        v_business_id,
        array['owner', 'admin', 'mechanic', 'staff']
      ) then
      raise exception 'Active business membership required';
    end if;
  else
    if not exists (
      select 1 from public.user_roles ur
      where ur.user_id = v_uid and ur.role = p_role
    ) then
      raise exception 'Role is not assigned to this user';
    end if;
    if v_business_id is not null and not public.is_business_member(
      v_business_id,
      array['owner', 'admin', 'mechanic', 'staff']
    ) then
      raise exception 'Active business membership required';
    end if;
  end if;

  update public.profiles
  set active_role = p_role,
      active_business_id = v_business_id,
      updated_at = now()
  where id = v_uid;

  if not found then
    raise exception 'Profile not found';
  end if;

  return jsonb_build_object(
    'active_role', p_role,
    'active_business_id', v_business_id
  );
end;
$$;

create or replace function public.get_my_role_contexts()
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_active_role text;
  v_active_business_id uuid;
  v_roles jsonb;
  v_memberships jsonb;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select p.active_role, p.active_business_id
    into v_active_role, v_active_business_id
  from public.profiles p
  where p.id = v_uid;

  select coalesce(jsonb_agg(ur.role order by ur.role), '[]'::jsonb)
    into v_roles
  from public.user_roles ur
  where ur.user_id = v_uid;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'business_id', bm.business_id,
        'business_name', b.display_name,
        'business_status', b.status,
        'member_role', bm.role
      )
      order by b.display_name
    ),
    '[]'::jsonb
  )
    into v_memberships
  from public.business_members bm
  join public.businesses b on b.id = bm.business_id
  where bm.user_id = v_uid
    and bm.status = 'active';

  return jsonb_build_object(
    'active_role', coalesce(v_active_role, 'customer'),
    'active_business_id', v_active_business_id,
    'roles', v_roles,
    'business_memberships', v_memberships
  );
end;
$$;

create or replace function public.request_partner_role_onboarding(
  p_role text,
  p_business_id uuid default null,
  p_note text default ''
) returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_id uuid;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  if p_role not in ('mechanic', 'valet', 'business', 'tow_truck') then
    raise exception 'Invalid partner role';
  end if;

  if p_business_id is not null and not public.is_business_member(
    p_business_id,
    array['owner', 'admin']
  ) then
    raise exception 'Business administrator access required';
  end if;

  insert into public.partner_role_applications(
    user_id,
    requested_role,
    business_id,
    note,
    status
  )
  values (
    v_uid,
    p_role,
    p_business_id,
    coalesce(trim(p_note), ''),
    'pending'
  )
  returning id into v_id;

  return v_id;
end;
$$;

revoke all on function public.switch_active_role(text, uuid) from public, anon;
revoke all on function public.get_my_role_contexts() from public, anon;
revoke all on function public.request_partner_role_onboarding(text, uuid, text) from public, anon;
grant execute on function public.switch_active_role(text, uuid) to authenticated;
grant execute on function public.get_my_role_contexts() to authenticated;
grant execute on function public.request_partner_role_onboarding(text, uuid, text) to authenticated;
