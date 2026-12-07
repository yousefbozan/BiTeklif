-- King Auto 7. aşama: partner hizmetleri
create extension if not exists btree_gist;

create table if not exists public.towing_providers (
  id uuid primary key default gen_random_uuid(),
  business_name text not null,
  phone text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.towing_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  vehicle_id uuid,
  current_address text not null,
  target_address text not null,
  current_lat double precision,
  current_lng double precision,
  target_lat double precision,
  target_lng double precision,
  reason text,
  description text,
  status text not null default 'created' check (status in ('created','searching','offer_received','offer_accepted','on_the_way','picked_up','arrived','completed','cancelled')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.towing_offers (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.towing_requests(id) on delete cascade,
  provider_id uuid not null references public.towing_providers(id),
  price numeric(10,2) not null check (price >= 0),
  eta_minutes integer not null check (eta_minutes > 0),
  status text not null default 'pending' check (status in ('pending','accepted','rejected','expired')),
  created_at timestamptz not null default now()
);

create table if not exists public.car_wash_businesses (
  id uuid primary key default gen_random_uuid(),
  business_name text not null,
  address text,
  latitude double precision,
  longitude double precision,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.car_wash_services (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.car_wash_businesses(id) on delete cascade,
  name text not null,
  description text,
  vehicle_type text,
  price numeric(10,2) not null check (price >= 0),
  duration_minutes integer not null check (duration_minutes > 0),
  is_active boolean not null default true
);

create table if not exists public.car_wash_reservations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  vehicle_id uuid,
  business_id uuid not null references public.car_wash_businesses(id),
  service_id uuid not null references public.car_wash_services(id),
  scheduled_slot tstzrange not null,
  status text not null default 'pending' check (status in ('pending','confirmed','rejected','started','completed','cancelled')),
  total_price numeric(10,2) not null check (total_price >= 0),
  created_at timestamptz not null default now()
);
alter table public.car_wash_reservations drop constraint if exists car_wash_reservations_no_overlap;
alter table public.car_wash_reservations add constraint car_wash_reservations_no_overlap exclude using gist (business_id with =, scheduled_slot with &&) where (status in ('pending','confirmed','started'));

create table if not exists public.inspection_valet_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  vehicle_id uuid,
  pickup_address text not null,
  inspection_center text not null,
  inspection_fee numeric(10,2) not null default 0 check (inspection_fee >= 0),
  valet_fee numeric(10,2) not null default 0 check (valet_fee >= 0),
  extra_fee numeric(10,2) not null default 0 check (extra_fee >= 0),
  status text not null default 'created' check (status in ('created','assigned','picked_up','inspection_started','passed','failed','returning','delivered','cancelled')),
  created_at timestamptz not null default now()
);

create table if not exists public.valet_assignments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  towing_request_id uuid references public.towing_requests(id) on delete cascade,
  inspection_request_id uuid references public.inspection_valet_requests(id) on delete cascade,
  driver_id uuid,
  status text not null default 'assigned',
  created_at timestamptz not null default now()
);

create table if not exists public.vehicle_handover_records (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  valet_assignment_id uuid references public.valet_assignments(id) on delete cascade,
  handover_type text not null check (handover_type in ('pickup','return')),
  mileage integer check (mileage >= 0),
  fuel_level text,
  damage_notes text,
  key_handed_over boolean not null default false,
  staff_name text,
  customer_confirmed boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.partner_service_photos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  handover_id uuid references public.vehicle_handover_records(id) on delete cascade,
  storage_path text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.partner_service_notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  body text not null,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

alter table public.towing_requests enable row level security;
alter table public.towing_offers enable row level security;
alter table public.car_wash_businesses enable row level security;
alter table public.car_wash_services enable row level security;
alter table public.car_wash_reservations enable row level security;
alter table public.inspection_valet_requests enable row level security;
alter table public.valet_assignments enable row level security;
alter table public.vehicle_handover_records enable row level security;
alter table public.partner_service_photos enable row level security;
alter table public.partner_service_notifications enable row level security;

create policy towing_requests_owner on public.towing_requests for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy towing_offers_owner_read on public.towing_offers for select using (exists (select 1 from public.towing_requests r where r.id = request_id and r.user_id = auth.uid()));
create policy car_wash_businesses_public_read on public.car_wash_businesses for select using (is_active);
create policy car_wash_services_public_read on public.car_wash_services for select using (is_active and exists (select 1 from public.car_wash_businesses b where b.id = business_id and b.is_active));
create policy car_wash_reservations_owner on public.car_wash_reservations for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy inspection_owner on public.inspection_valet_requests for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy assignments_owner on public.valet_assignments for select using (user_id = auth.uid());
create policy handover_owner on public.vehicle_handover_records for select using (user_id = auth.uid());
create policy photos_owner on public.partner_service_photos for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy notifications_owner on public.partner_service_notifications for all using (user_id = auth.uid()) with check (user_id = auth.uid());
