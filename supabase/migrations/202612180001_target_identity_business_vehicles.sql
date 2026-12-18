-- Target Supabase foundation. Apply only to a disposable/local Supabase stack
-- until the remote schema and migration history have been reviewed.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  first_name text,
  last_name text,
  phone text,
  phone_verified_at timestamptz,
  avatar_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.user_roles (
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('customer', 'support', 'platform_admin')),
  granted_by uuid references auth.users(id),
  granted_at timestamptz not null default now(),
  primary key (user_id, role)
);

-- This table is for a separately approved migration only. It deliberately has
-- no client policy and never treats a Firebase UID as an auth.users UID.
create table if not exists public.legacy_identity_mappings (
  id uuid primary key default gen_random_uuid(),
  source_provider text not null check (source_provider = 'firebase'),
  source_project_ref text not null,
  source_uid text not null,
  supabase_user_id uuid not null references auth.users(id) on delete restrict,
  verification_method text not null,
  verified_at timestamptz not null,
  created_at timestamptz not null default now(),
  unique (source_provider, source_project_ref, source_uid),
  unique (supabase_user_id, source_provider, source_project_ref)
);

create table if not exists public.businesses (
  id uuid primary key default gen_random_uuid(),
  display_name text not null,
  address text,
  status text not null default 'pending'
    check (status in ('pending', 'active', 'suspended', 'rejected')),
  created_by uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.business_private_details (
  business_id uuid primary key references public.businesses(id) on delete cascade,
  legal_name text not null,
  phone text,
  email text,
  registration_number text,
  updated_at timestamptz not null default now()
);

create table if not exists public.business_members (
  business_id uuid not null references public.businesses(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('owner', 'admin', 'mechanic', 'staff')),
  status text not null default 'invited'
    check (status in ('invited', 'active', 'suspended')),
  invited_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (business_id, user_id)
);

create table if not exists public.mechanic_profiles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  display_name text not null,
  bio text,
  specializations text[] not null default '{}',
  years_experience smallint check (years_experience is null or years_experience between 0 and 80),
  is_active boolean not null default false,
  is_verified boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.mechanic_favorites (
  user_id uuid not null references auth.users(id) on delete cascade,
  mechanic_id uuid not null references public.mechanic_profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, mechanic_id)
);

create table if not exists public.vehicles (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  brand text not null,
  model text not null,
  model_year smallint check (model_year is null or model_year between 1886 and 2200),
  plate text,
  fuel_type text,
  transmission text,
  engine text,
  mileage integer not null default 0 check (mileage >= 0),
  is_default boolean not null default false,
  last_maintenance_at timestamptz,
  last_maintenance_mileage integer check (last_maintenance_mileage is null or last_maintenance_mileage >= 0),
  next_maintenance_at timestamptz,
  next_maintenance_mileage integer check (next_maintenance_mileage is null or next_maintenance_mileage >= 0),
  inspection_due_at timestamptz,
  insurance_due_at timestamptz,
  casco_due_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists vehicles_one_default_per_owner
  on public.vehicles(owner_id) where is_default;
create index if not exists vehicles_owner_updated_idx
  on public.vehicles(owner_id, updated_at desc);

create table if not exists public.maintenance_records (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles(id) on delete cascade,
  category text not null,
  serviced_at timestamptz not null,
  mileage integer not null check (mileage >= 0),
  description text not null default '',
  service_provider_name text,
  cost numeric(12,2) check (cost is null or cost >= 0),
  currency char(3) not null default 'TRY',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists maintenance_records_vehicle_date_idx
  on public.maintenance_records(vehicle_id, serviced_at desc);
create index if not exists maintenance_records_vehicle_mileage_idx
  on public.maintenance_records(vehicle_id, mileage desc);

create table if not exists public.maintenance_reminders (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles(id) on delete cascade,
  category text not null,
  title text not null,
  due_at timestamptz,
  due_mileage integer check (due_mileage is null or due_mileage >= 0),
  status text not null default 'scheduled'
    check (status in ('scheduled', 'completed', 'dismissed')),
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (due_at is not null or due_mileage is not null)
);
create index if not exists maintenance_reminders_vehicle_due_idx
  on public.maintenance_reminders(vehicle_id, due_at, due_mileage)
  where status = 'scheduled';

create table if not exists public.vehicle_documents (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles(id) on delete cascade,
  document_type text not null
    check (document_type in ('invoice', 'inspection', 'insurance', 'casco', 'registration', 'other')),
  storage_bucket text not null default 'sanai360-vehicle-documents',
  storage_path text not null unique,
  file_name text not null,
  content_type text not null,
  size_bytes bigint not null check (size_bytes > 0),
  uploaded_by uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now()
);
create index if not exists vehicle_documents_vehicle_idx
  on public.vehicle_documents(vehicle_id, created_at desc);

create or replace function public.is_business_member(
  p_business_id uuid,
  p_roles text[]
) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.business_members bm
    where bm.business_id = p_business_id
      and bm.user_id = auth.uid()
      and bm.status = 'active'
      and bm.role = any(p_roles)
  );
$$;

create or replace function public.has_app_role(p_role text)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.user_roles ur
    where ur.user_id = auth.uid() and ur.role = p_role
  );
$$;

create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  insert into public.profiles(id, email, first_name, last_name)
  values (
    new.id,
    coalesce(new.email, ''),
    nullif(new.raw_user_meta_data ->> 'first_name', ''),
    nullif(new.raw_user_meta_data ->> 'last_name', '')
  )
  on conflict (id) do update
    set email = excluded.email, updated_at = now();

  insert into public.user_roles(user_id, role)
  values (new.id, 'customer')
  on conflict (user_id, role) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_profile on auth.users;
create trigger on_auth_user_created_profile
  after insert or update of email on auth.users
  for each row execute function public.handle_new_auth_user();

create or replace function public.create_business(
  p_legal_name text,
  p_display_name text,
  p_phone text default null,
  p_email text default null,
  p_address text default null
) returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare
  v_business_id uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if nullif(trim(p_legal_name), '') is null or nullif(trim(p_display_name), '') is null then
    raise exception 'Business name is required';
  end if;
  insert into public.businesses(display_name, address, created_by)
  values (trim(p_display_name), p_address, auth.uid())
  returning id into v_business_id;
  insert into public.business_private_details(business_id, legal_name, phone, email)
  values (v_business_id, trim(p_legal_name), p_phone, p_email);
  insert into public.business_members(business_id, user_id, role, status, invited_by)
  values (v_business_id, auth.uid(), 'owner', 'active', auth.uid());
  return v_business_id;
end;
$$;

create or replace function public.invite_business_member(
  p_business_id uuid,
  p_user_id uuid,
  p_role text
) returns void
language plpgsql security definer
set search_path = ''
as $$
begin
  if auth.uid() is null
    or not public.is_business_member(p_business_id, array['owner', 'admin']) then
    raise exception 'Business administrator access required';
  end if;
  if p_role not in ('admin', 'mechanic', 'staff') then
    raise exception 'Role cannot be assigned through invitation';
  end if;
  if p_role = 'admin'
    and not public.is_business_member(p_business_id, array['owner']) then
    raise exception 'Only an owner may invite an administrator';
  end if;
  insert into public.business_members(business_id, user_id, role, status, invited_by)
  values (p_business_id, p_user_id, p_role, 'invited', auth.uid())
  on conflict (business_id, user_id) do update
    set role = excluded.role, status = 'invited', invited_by = auth.uid(), updated_at = now();
end;
$$;

create or replace function public.accept_business_invitation(p_business_id uuid)
returns void
language plpgsql security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  update public.business_members
    set status = 'active', updated_at = now()
    where business_id = p_business_id and user_id = auth.uid() and status = 'invited';
  if not found then raise exception 'No pending invitation'; end if;
end;
$$;

revoke all on function public.handle_new_auth_user() from public, anon, authenticated;
revoke all on function public.is_business_member(uuid, text[]) from public, anon;
revoke all on function public.has_app_role(text) from public, anon;
revoke all on function public.create_business(text, text, text, text, text) from public, anon;
revoke all on function public.invite_business_member(uuid, uuid, text) from public, anon;
revoke all on function public.accept_business_invitation(uuid) from public, anon;
grant execute on function public.is_business_member(uuid, text[]) to authenticated;
grant execute on function public.has_app_role(text) to authenticated;
grant execute on function public.create_business(text, text, text, text, text) to authenticated;
grant execute on function public.invite_business_member(uuid, uuid, text) to authenticated;
grant execute on function public.accept_business_invitation(uuid) to authenticated;

alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.legacy_identity_mappings enable row level security;
alter table public.businesses enable row level security;
alter table public.business_private_details enable row level security;
alter table public.business_members enable row level security;
alter table public.mechanic_profiles enable row level security;
alter table public.mechanic_favorites enable row level security;
alter table public.vehicles enable row level security;
alter table public.maintenance_records enable row level security;
alter table public.maintenance_reminders enable row level security;
alter table public.vehicle_documents enable row level security;

drop policy if exists profiles_select_self on public.profiles;
create policy profiles_select_self on public.profiles for select to authenticated
  using (id = auth.uid());
drop policy if exists profiles_update_self on public.profiles;
create policy profiles_update_self on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());
revoke insert, update on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;
grant update (first_name, last_name, phone, avatar_path) on public.profiles to authenticated;

drop policy if exists user_roles_select_self on public.user_roles;
create policy user_roles_select_self on public.user_roles for select to authenticated
  using (user_id = auth.uid());
revoke all on public.user_roles from anon, authenticated;
grant select on public.user_roles to authenticated;
revoke all on public.legacy_identity_mappings from anon, authenticated;

drop policy if exists businesses_read_active_or_member on public.businesses;
create policy businesses_read_active_or_member on public.businesses for select to authenticated
  using (status = 'active' or public.is_business_member(id, array['owner', 'admin', 'mechanic', 'staff']));
drop policy if exists businesses_read_active_anon on public.businesses;
create policy businesses_read_active_anon on public.businesses for select to anon
  using (status = 'active');
revoke insert, update, delete on public.businesses from anon, authenticated;
grant select on public.businesses to anon, authenticated;

drop policy if exists business_private_details_admin_read on public.business_private_details;
create policy business_private_details_admin_read on public.business_private_details for select to authenticated
  using (public.is_business_member(business_id, array['owner', 'admin']));
revoke all on public.business_private_details from anon, authenticated;
grant select on public.business_private_details to authenticated;

drop policy if exists business_members_select_related on public.business_members;
create policy business_members_select_related on public.business_members for select to authenticated
  using (
    user_id = auth.uid()
    or public.is_business_member(business_id, array['owner', 'admin'])
  );
revoke insert, update, delete on public.business_members from anon, authenticated;
grant select on public.business_members to authenticated;

drop policy if exists mechanic_profiles_read_active_or_self on public.mechanic_profiles;
create policy mechanic_profiles_read_active_or_self on public.mechanic_profiles for select to authenticated
  using (is_active or user_id = auth.uid());
drop policy if exists mechanic_profiles_read_active_anon on public.mechanic_profiles;
create policy mechanic_profiles_read_active_anon on public.mechanic_profiles for select to anon
  using (is_active);
revoke insert, update, delete on public.mechanic_profiles from anon, authenticated;
grant select on public.mechanic_profiles to anon, authenticated;

drop policy if exists mechanic_favorites_owner on public.mechanic_favorites;
create policy mechanic_favorites_owner on public.mechanic_favorites for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists vehicles_owner_all on public.vehicles;
create policy vehicles_owner_all on public.vehicles for all to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());

drop policy if exists maintenance_records_vehicle_owner on public.maintenance_records;
create policy maintenance_records_vehicle_owner on public.maintenance_records for all to authenticated
  using (exists (select 1 from public.vehicles v where v.id = vehicle_id and v.owner_id = auth.uid()))
  with check (exists (select 1 from public.vehicles v where v.id = vehicle_id and v.owner_id = auth.uid()));

drop policy if exists maintenance_reminders_vehicle_owner on public.maintenance_reminders;
create policy maintenance_reminders_vehicle_owner on public.maintenance_reminders for all to authenticated
  using (exists (select 1 from public.vehicles v where v.id = vehicle_id and v.owner_id = auth.uid()))
  with check (exists (select 1 from public.vehicles v where v.id = vehicle_id and v.owner_id = auth.uid()));

drop policy if exists vehicle_documents_vehicle_owner on public.vehicle_documents;
create policy vehicle_documents_vehicle_owner on public.vehicle_documents for all to authenticated
  using (uploaded_by = auth.uid() and exists (select 1 from public.vehicles v where v.id = vehicle_id and v.owner_id = auth.uid()))
  with check (uploaded_by = auth.uid() and exists (select 1 from public.vehicles v where v.id = vehicle_id and v.owner_id = auth.uid()));

grant select, insert, update, delete on public.mechanic_favorites, public.vehicles,
  public.maintenance_records, public.maintenance_reminders, public.vehicle_documents
  to authenticated;

