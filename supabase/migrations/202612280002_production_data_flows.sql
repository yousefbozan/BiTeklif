-- Production data flows: closes the server-side gaps that kept the Flutter
-- client on prototype screens. This file is not applied to production by being
-- committed; review it and apply it with the normal migration process.
--
-- Contents
--   1. Additional columns, reference categories and integrity checks
--   2. Mechanic reviews, discovery and quote read models
--   3. Request submission, quote rejection
--   4. Vehicle documents
--   5. Valet assignment and handover (confirm_pickup / confirm_return)
--   6. Towing offers and progress, car-wash reservations
--   7. Messaging read models
--   8. Notifications produced by real events
--   9. Realtime publication and grants
--
-- Every SECURITY DEFINER function uses search_path = '' and checks auth.uid()
-- together with ownership, assignment or active business membership.

-- ---------------------------------------------------------------------------
-- 1. Columns, reference data, integrity
-- ---------------------------------------------------------------------------

-- Shape: {"mon": {"open": "09:00", "close": "18:00"}, ...}. A missing day is
-- closed; an empty object means the business has not published its hours.
create or replace function public.is_valid_working_hours(p_hours jsonb)
returns boolean
language plpgsql immutable
set search_path = ''
as $$
declare
  v_day record;
  v_time constant text := '^([01][0-9]|2[0-3]):[0-5][0-9]$';
begin
  if p_hours is null or jsonb_typeof(p_hours) <> 'object' then return false; end if;
  for v_day in select e.key, e.value from jsonb_each(p_hours) e loop
    if v_day.key not in ('mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun')
      or jsonb_typeof(v_day.value) <> 'object'
      or coalesce(v_day.value ->> 'open', '') !~ v_time
      or coalesce(v_day.value ->> 'close', '') !~ v_time
      or (v_day.value ->> 'open') collate "C" >= (v_day.value ->> 'close') collate "C" then
      return false;
    end if;
  end loop;
  return true;
end;
$$;

-- NULL means unknown, so the client never shows a made-up open/closed badge.
create or replace function public.is_open_at(p_hours jsonb, p_at timestamptz)
returns boolean
language sql stable
set search_path = ''
as $$
  select case
    when p_hours is null or p_hours = '{}'::jsonb then null
    else coalesce((
      select to_char(l.local_at, 'HH24:MI') collate "C" >= (d.slot ->> 'open') collate "C"
        and to_char(l.local_at, 'HH24:MI') collate "C" < (d.slot ->> 'close') collate "C"
      from (select p_at at time zone 'Europe/Istanbul' as local_at) l
      cross join lateral (
        select p_hours -> (array['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'])[
          extract(isodow from l.local_at)::integer] as slot
      ) d
    ), false)
  end;
$$;

alter table public.businesses
  add column if not exists working_hours jsonb not null default '{}'::jsonb;
alter table public.mechanic_profiles
  add column if not exists starting_price numeric(12,2);
alter table public.towing_requests
  add column if not exists scheduled_at timestamptz;
alter table public.inspection_valet_requests
  add column if not exists scheduled_at timestamptz,
  add column if not exists contact_phone text,
  add column if not exists pickup_note text,
  add column if not exists service_request_id uuid references public.service_requests(id) on delete set null;
alter table public.vehicle_documents
  add column if not exists maintenance_record_id uuid references public.maintenance_records(id) on delete set null;

alter table public.businesses drop constraint if exists businesses_working_hours_valid;
alter table public.businesses add constraint businesses_working_hours_valid
  check (public.is_valid_working_hours(working_hours));
alter table public.mechanic_profiles drop constraint if exists mechanic_profiles_starting_price_valid;
alter table public.mechanic_profiles add constraint mechanic_profiles_starting_price_valid
  check (starting_price is null or starting_price >= 0);

do $$
declare
  v_constraint record;
begin
  for v_constraint in
    select conname from pg_constraint
    where conrelid = 'public.vehicle_documents'::regclass
      and contype = 'c'
      and pg_get_constraintdef(oid) ilike '%document_type%'
  loop
    execute format('alter table public.vehicle_documents drop constraint %I', v_constraint.conname);
  end loop;
end;
$$;
alter table public.vehicle_documents add constraint vehicle_documents_document_type_check
  check (document_type in ('invoice', 'inspection', 'insurance', 'casco', 'registration', 'photo', 'other'));

create index if not exists vehicle_documents_maintenance_idx
  on public.vehicle_documents(maintenance_record_id) where maintenance_record_id is not null;
create index if not exists valet_assignments_driver_idx
  on public.valet_assignments(driver_id, created_at desc);
create index if not exists valet_assignments_inspection_idx
  on public.valet_assignments(inspection_request_id);
create index if not exists towing_offers_request_idx
  on public.towing_offers(request_id, created_at desc);

-- Reference taxonomy used by the request form. An existing row is untouched,
-- so an operator may rename, reorder or deactivate categories.
insert into public.service_categories(name, description, sort_order) values
  ('Periyodik bakım', 'Yağ, filtre ve kilometre bakımları', 10),
  ('Motor arızası', 'Motor performansı, ses ve uyarı lambaları', 20),
  ('Fren sistemi', 'Balata, disk ve hidrolik kontrolü', 30),
  ('Lastik ve jant', 'Lastik değişimi, balans ve rot', 40),
  ('Elektrik ve elektronik', 'Akü, şarj sistemi ve elektronik arızalar', 50),
  ('Klima', 'Klima gazı, kompresör ve filtre', 60),
  ('Kaporta ve boya', 'Göçük, çizik ve boya onarımı', 70),
  ('Şanzıman', 'Manuel ve otomatik şanzıman', 80),
  ('Ekspertiz', 'Genel araç kontrolü ve raporlama', 90),
  ('Diğer', 'Diğer servis ihtiyaçları', 100)
on conflict (name) do nothing;

-- ---------------------------------------------------------------------------
-- 2. Reviews, discovery and quote read models
-- ---------------------------------------------------------------------------

create table if not exists public.mechanic_reviews (
  id uuid primary key default gen_random_uuid(),
  service_job_id uuid not null unique references public.service_jobs(id) on delete cascade,
  mechanic_id uuid not null references public.mechanic_profiles(id) on delete cascade,
  customer_id uuid not null references auth.users(id) on delete cascade,
  rating smallint not null check (rating between 1 and 5),
  comment text not null default '' check (length(comment) <= 2000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists mechanic_reviews_mechanic_idx
  on public.mechanic_reviews(mechanic_id, created_at desc);
alter table public.mechanic_reviews enable row level security;
revoke all on public.mechanic_reviews from public, anon, authenticated;
grant select on public.mechanic_reviews to authenticated;
drop policy if exists mechanic_reviews_read_own on public.mechanic_reviews;
create policy mechanic_reviews_read_own on public.mechanic_reviews
  for select to authenticated using (customer_id = auth.uid());

-- Public listing data only: no user id, e-mail, phone or private details.
create or replace function public.discover_mechanics(p_mechanic_id uuid default null)
returns table (
  id uuid,
  display_name text,
  bio text,
  specializations text[],
  years_experience smallint,
  is_verified boolean,
  starting_price numeric,
  rating numeric,
  review_count integer,
  business_id uuid,
  business_name text,
  address text,
  working_hours jsonb,
  is_open boolean
)
language sql stable security definer
set search_path = ''
as $$
  select m.id, m.display_name, m.bio, m.specializations, m.years_experience,
    m.is_verified, m.starting_price, r.rating, coalesce(r.review_count, 0),
    b.id, b.display_name, b.address, coalesce(b.working_hours, '{}'::jsonb),
    public.is_open_at(b.working_hours, now())
  from public.mechanic_profiles m
  left join lateral (
    select round(avg(mr.rating), 1) as rating, count(*)::integer as review_count
    from public.mechanic_reviews mr where mr.mechanic_id = m.id
  ) r on true
  left join lateral (
    select biz.* from public.business_members bm
    join public.businesses biz on biz.id = bm.business_id
    where bm.user_id = m.user_id and bm.status = 'active'
      and bm.role = 'mechanic' and biz.status = 'active'
    order by bm.created_at, biz.id limit 1
  ) b on true
  where m.is_active and (p_mechanic_id is null or m.id = p_mechanic_id)
  order by m.display_name;
$$;

create or replace function public.list_mechanic_reviews(p_mechanic_id uuid)
returns table (
  id uuid, rating smallint, comment text, reviewer_name text,
  vehicle_label text, created_at timestamptz
)
language sql stable security definer
set search_path = ''
as $$
  select r.id, r.rating, r.comment,
    coalesce(nullif(trim(concat_ws(' ', p.first_name,
      case when coalesce(p.last_name, '') <> '' then left(p.last_name, 1) || '.' end)), ''), 'Müşteri'),
    j.vehicle_label, r.created_at
  from public.mechanic_reviews r
  join public.mechanic_profiles m on m.id = r.mechanic_id and m.is_active
  join public.service_jobs j on j.id = r.service_job_id
  left join public.profiles p on p.id = r.customer_id
  where r.mechanic_id = p_mechanic_id
  order by r.created_at desc
  limit 100;
$$;

create or replace function public.submit_mechanic_review(
  p_job_id uuid, p_rating integer, p_comment text default ''
) returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare
  v_job public.service_jobs%rowtype;
  v_id uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  if p_rating is null or p_rating not between 1 and 5 then raise exception 'Rating must be between 1 and 5'; end if;
  select j.* into v_job from public.service_jobs j where j.id = p_job_id;
  if not found or v_job.customer_id <> auth.uid() then
    raise exception 'Service job is not owned by this user' using errcode = '42501';
  end if;
  if v_job.status <> 'delivered_to_customer' or v_job.mechanic_profile_id is null then
    raise exception 'Only delivered service jobs can be reviewed';
  end if;
  insert into public.mechanic_reviews(service_job_id, mechanic_id, customer_id, rating, comment)
  values (p_job_id, v_job.mechanic_profile_id, auth.uid(), p_rating, trim(coalesce(p_comment, '')))
  on conflict (service_job_id) do update
    set rating = excluded.rating, comment = excluded.comment, updated_at = now()
  returning id into v_id;
  return v_id;
end;
$$;

create or replace function public.get_request_quotes(p_request_id uuid)
returns table (
  id uuid, request_id uuid, business_id uuid, mechanic_id uuid,
  amount numeric, currency text, duration_minutes integer, description text,
  valid_until timestamptz, status text, created_at timestamptz,
  mechanic_name text, business_name text, mechanic_rating numeric, review_count integer
)
language plpgsql stable security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  if not exists (
    select 1 from public.service_requests sr
    where sr.id = p_request_id and sr.customer_id = auth.uid()
  ) then
    raise exception 'Request is not owned by this user' using errcode = '42501';
  end if;
  return query
    select q.id, q.request_id, q.business_id, q.mechanic_id, q.amount,
      q.currency::text, q.duration_minutes, q.description, q.valid_until,
      case when q.status = 'offered' and q.valid_until <= now() then 'expired' else q.status end,
      q.created_at, m.display_name, b.display_name, r.rating, coalesce(r.review_count, 0)
    from public.service_quotes q
    join public.mechanic_profiles m on m.id = q.mechanic_id
    join public.businesses b on b.id = q.business_id
    left join lateral (
      select round(avg(mr.rating), 1) as rating, count(*)::integer as review_count
      from public.mechanic_reviews mr where mr.mechanic_id = q.mechanic_id
    ) r on true
    where q.request_id = p_request_id
    order by q.created_at desc;
end;
$$;

create or replace function public.update_my_mechanic_profile(
  p_display_name text, p_bio text, p_specializations text[], p_starting_price numeric
) returns void
language plpgsql security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  if nullif(trim(p_display_name), '') is null then raise exception 'Display name is required'; end if;
  if p_starting_price < 0 then raise exception 'Starting price must not be negative'; end if;
  update public.mechanic_profiles
    set display_name = trim(p_display_name),
        bio = nullif(trim(p_bio), ''),
        specializations = coalesce((
          select array_agg(distinct trim(s)) from unnest(p_specializations) s where trim(s) <> ''
        ), '{}'),
        starting_price = p_starting_price,
        updated_at = now()
    where user_id = auth.uid();
  if not found then raise exception 'Mechanic profile not found' using errcode = '42501'; end if;
end;
$$;

create or replace function public.update_business_listing(
  p_business_id uuid, p_address text, p_working_hours jsonb
) returns void
language plpgsql security definer
set search_path = ''
as $$
begin
  if auth.uid() is null or not public.is_business_member(p_business_id, array['owner', 'admin']) then
    raise exception 'Business administrator access required' using errcode = '42501';
  end if;
  if not public.is_valid_working_hours(coalesce(p_working_hours, '{}'::jsonb)) then
    raise exception 'Working hours are invalid';
  end if;
  update public.businesses
    set address = nullif(trim(p_address), ''),
        working_hours = coalesce(p_working_hours, '{}'::jsonb),
        updated_at = now()
    where id = p_business_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- 3. Request submission and quote rejection
-- ---------------------------------------------------------------------------

-- The customer shares their own draft with the businesses they picked. Clients
-- still cannot write the match table directly, and create_service_request_match
-- stays reserved for service_role.
create or replace function public.submit_service_request_to_businesses(
  p_request_id uuid, p_business_ids uuid[]
) returns integer
language plpgsql security definer
set search_path = ''
as $$
declare
  v_request public.service_requests%rowtype;
  v_ids uuid[];
  v_eligible integer;
begin
  if auth.uid() is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  select array_agg(distinct i) into v_ids from unnest(p_business_ids) i where i is not null;
  if coalesce(cardinality(v_ids), 0) not between 1 and 10 then
    raise exception 'Select between 1 and 10 businesses';
  end if;
  select r.* into v_request from public.service_requests r where r.id = p_request_id for update;
  if not found or v_request.customer_id <> auth.uid() then
    raise exception 'Request is not owned by this user' using errcode = '42501';
  end if;
  if v_request.status <> 'draft' then raise exception 'Request cannot be submitted'; end if;
  select count(*) into v_eligible from public.businesses b
  where b.id = any(v_ids) and b.status = 'active'
    and exists (
      select 1 from public.business_members bm
      join public.mechanic_profiles m on m.user_id = bm.user_id and m.is_active
      where bm.business_id = b.id and bm.status = 'active' and bm.role = 'mechanic'
    );
  if v_eligible <> cardinality(v_ids) then
    raise exception 'Business is not eligible for matching';
  end if;
  update public.service_requests set status = 'submitted', updated_at = now() where id = p_request_id;
  insert into public.service_request_business_matches(request_id, business_id)
    select p_request_id, i from unnest(v_ids) i
    on conflict (request_id, business_id) do nothing;
  return v_eligible;
end;
$$;

create or replace function public.reject_service_quote(p_quote_id uuid)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  v_request public.service_requests%rowtype;
  v_status text;
begin
  if auth.uid() is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  select r.* into v_request from public.service_requests r
    where r.id = (select q.request_id from public.service_quotes q where q.id = p_quote_id)
    for update;
  if not found or v_request.customer_id <> auth.uid() then
    raise exception 'Request is not owned by this user' using errcode = '42501';
  end if;
  if v_request.status not in ('submitted', 'quotes_received') then
    raise exception 'Quote is not available';
  end if;
  select q.status into v_status from public.service_quotes q where q.id = p_quote_id for update;
  if v_status is distinct from 'offered' then raise exception 'Quote is not available'; end if;
  update public.service_quotes set status = 'rejected', updated_at = now() where id = p_quote_id;
  -- With no live offer left the request is waiting for quotes again.
  if not exists (
    select 1 from public.service_quotes q
    where q.request_id = v_request.id and q.status = 'offered'
  ) then
    update public.service_requests set status = 'submitted', updated_at = now()
      where id = v_request.id;
  end if;
end;
$$;

create or replace function public.list_business_service_requests(p_business_id uuid)
returns table (
  id uuid, category_name text, description text, vehicle_label text,
  vehicle_mileage integer, preferred_at timestamptz, delivery_preference text,
  status text, created_at timestamptz, quote_id uuid, quote_status text, quote_amount numeric
)
language plpgsql stable security definer
set search_path = ''
as $$
begin
  if auth.uid() is null
    or not public.is_business_member(p_business_id, array['owner', 'admin', 'mechanic']) then
    raise exception 'Business membership required' using errcode = '42501';
  end if;
  return query
    select r.id, c.name, r.description, concat_ws(' ', v.brand, v.model, v.model_year::text),
      v.mileage, r.preferred_at, r.delivery_preference, r.status, r.created_at,
      q.id, q.status, q.amount
    from public.service_request_business_matches x
    join public.service_requests r on r.id = x.request_id
    join public.service_categories c on c.id = r.category_id
    join public.vehicles v on v.id = r.vehicle_id
    left join lateral (
      select sq.id, sq.status, sq.amount from public.service_quotes sq
      where sq.request_id = r.id and sq.business_id = p_business_id
      order by sq.created_at desc limit 1
    ) q on true
    where x.business_id = p_business_id and r.status <> 'draft'
    order by r.created_at desc
    limit 100;
end;
$$;

-- A delivered job closes the request it came from.
create or replace function public.close_request_on_delivery()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  update public.service_requests set status = 'completed', updated_at = now()
    where id = new.service_request_id and status = 'accepted';
  return new;
end;
$$;
drop trigger if exists service_job_closes_request on public.service_jobs;
create trigger service_job_closes_request
  after update of status on public.service_jobs
  for each row when (new.status = 'delivered_to_customer' and new.service_request_id is not null)
  execute function public.close_request_on_delivery();

-- The previous policy compared m.request_id with itself (the unqualified name
-- resolved to the inner table), so any matched business could read every
-- request photo row. Qualify the outer column.
drop policy if exists service_request_photos_matched_business_read on public.service_request_photos;
create policy service_request_photos_matched_business_read on public.service_request_photos
  for select to authenticated
  using (exists (
    select 1 from public.service_request_business_matches m
    where m.request_id = public.service_request_photos.request_id
      and public.is_business_member(m.business_id, array['owner', 'admin', 'mechanic'])
  ));

-- ---------------------------------------------------------------------------
-- 4. Vehicle documents
-- ---------------------------------------------------------------------------

-- Metadata must point at the caller's own private folder for that vehicle, and
-- a linked maintenance record must belong to the same vehicle.
drop policy if exists vehicle_documents_vehicle_owner on public.vehicle_documents;
create policy vehicle_documents_vehicle_owner on public.vehicle_documents
  for all to authenticated
  using (
    uploaded_by = auth.uid()
    and exists (select 1 from public.vehicles v
      where v.id = public.vehicle_documents.vehicle_id and v.owner_id = auth.uid())
  )
  with check (
    uploaded_by = auth.uid()
    and storage_bucket = 'sanai360-vehicle-documents'
    and storage_path like auth.uid()::text || '/' || vehicle_id::text || '/%'
    and exists (select 1 from public.vehicles v
      where v.id = public.vehicle_documents.vehicle_id and v.owner_id = auth.uid())
    and (maintenance_record_id is null or exists (
      select 1 from public.maintenance_records mr
      where mr.id = public.vehicle_documents.maintenance_record_id
        and mr.vehicle_id = public.vehicle_documents.vehicle_id
    ))
  );

-- ---------------------------------------------------------------------------
-- 5. Valet assignment and handover
-- ---------------------------------------------------------------------------

-- Customers may only open a request; status and fees are set on the server.
drop policy if exists partner_inspection_requests_create on public.inspection_valet_requests;
create policy partner_inspection_requests_create on public.inspection_valet_requests
  for insert to authenticated
  with check (
    user_id = auth.uid()
    and status = 'created'
    and inspection_fee = 0 and valet_fee = 0 and extra_fee = 0
    and (vehicle_id is null or exists (select 1 from public.vehicles v
      where v.id = public.inspection_valet_requests.vehicle_id and v.owner_id = auth.uid()))
    and (service_request_id is null or exists (select 1 from public.service_requests r
      where r.id = public.inspection_valet_requests.service_request_id and r.customer_id = auth.uid()))
  );

drop policy if exists assignments_owner on public.valet_assignments;
drop policy if exists valet_assignments_related_read on public.valet_assignments;
create policy valet_assignments_related_read on public.valet_assignments
  for select to authenticated using (user_id = auth.uid() or driver_id = auth.uid());
revoke insert, update, delete on public.valet_assignments from anon, authenticated;

drop policy if exists handover_driver_read on public.vehicle_handover_records;
create policy handover_driver_read on public.vehicle_handover_records
  for select to authenticated
  using (exists (
    select 1 from public.valet_assignments a
    where a.id = public.vehicle_handover_records.valet_assignment_id
      and a.driver_id = auth.uid()
  ));

-- Open requests plus the caller's own tasks. Contact details, notes and the
-- plate are returned only after the task belongs to the caller.
create or replace function public.list_valet_tasks()
returns table (
  id uuid, status text, pickup_address text, destination text,
  scheduled_at timestamptz, vehicle_label text, is_mine boolean,
  plate text, contact_phone text, pickup_note text, pickup_mileage integer,
  created_at timestamptz
)
language plpgsql stable security definer
set search_path = ''
as $$
begin
  if auth.uid() is null or not public.has_app_role('valet') then
    raise exception 'Valet role required' using errcode = '42501';
  end if;
  return query
    select r.id, r.status, r.pickup_address, r.inspection_center, r.scheduled_at,
      nullif(concat_ws(' ', v.brand, v.model), ''), t.mine,
      case when t.mine then v.plate end,
      case when t.mine then r.contact_phone end,
      case when t.mine then r.pickup_note end,
      case when t.mine then (
        select h.mileage from public.vehicle_handover_records h
        where h.valet_assignment_id = a.id and h.handover_type = 'pickup'
        order by h.created_at desc limit 1
      ) end,
      r.created_at
    from public.inspection_valet_requests r
    left join public.vehicles v on v.id = r.vehicle_id
    left join lateral (
      select va.id from public.valet_assignments va
      where va.inspection_request_id = r.id and va.driver_id = auth.uid()
      order by va.created_at desc limit 1
    ) a on true
    cross join lateral (select a.id is not null as mine) t
    where t.mine or (r.status = 'created' and r.user_id <> auth.uid())
    order by t.mine desc, r.scheduled_at nulls last, r.created_at desc
    limit 100;
end;
$$;

create or replace function public.claim_valet_request(p_request_id uuid)
returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare
  v_request public.inspection_valet_requests%rowtype;
  v_id uuid;
begin
  if auth.uid() is null or not public.has_app_role('valet') then
    raise exception 'Valet role required' using errcode = '42501';
  end if;
  -- The row lock makes concurrent claims serial: the second one sees 'assigned'.
  select r.* into v_request from public.inspection_valet_requests r
    where r.id = p_request_id for update;
  if not found or v_request.status <> 'created' or v_request.user_id = auth.uid() then
    raise exception 'Valet request is not available';
  end if;
  insert into public.valet_assignments(user_id, inspection_request_id, driver_id, status)
    values (v_request.user_id, v_request.id, auth.uid(), 'assigned')
    returning id into v_id;
  update public.inspection_valet_requests set status = 'assigned' where id = v_request.id;
  return v_id;
end;
$$;

-- Internal guard: locks the request and returns the caller's assignment.
create or replace function public.lock_my_valet_assignment(p_request_id uuid)
returns public.valet_assignments
language plpgsql security definer
set search_path = ''
as $$
declare
  v_assignment public.valet_assignments%rowtype;
begin
  if auth.uid() is null or not public.has_app_role('valet') then
    raise exception 'Valet role required' using errcode = '42501';
  end if;
  perform 1 from public.inspection_valet_requests r where r.id = p_request_id for update;
  select a.* into v_assignment from public.valet_assignments a
    where a.inspection_request_id = p_request_id and a.driver_id = auth.uid()
    order by a.created_at desc limit 1 for update;
  if not found then
    raise exception 'Valet assignment required' using errcode = '42501';
  end if;
  return v_assignment;
end;
$$;

create or replace function public.confirm_pickup(
  p_request_id uuid,
  p_mileage integer,
  p_key_handed_over boolean,
  p_fuel_level text default null,
  p_damage_notes text default null
) returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare
  v_assignment public.valet_assignments%rowtype;
  v_id uuid;
begin
  v_assignment := public.lock_my_valet_assignment(p_request_id);
  if (select r.status from public.inspection_valet_requests r where r.id = p_request_id) <> 'assigned' then
    raise exception 'Invalid valet status transition';
  end if;
  if p_mileage is null or p_mileage < 0 then raise exception 'Mileage is invalid'; end if;
  if p_key_handed_over is not true then raise exception 'Key handover is required'; end if;
  insert into public.vehicle_handover_records(
    user_id, customer_id, valet_assignment_id, handover_type, mileage,
    fuel_level, damage_notes, key_handed_over, staff_name
  ) values (
    v_assignment.user_id, v_assignment.user_id, v_assignment.id, 'pickup', p_mileage,
    nullif(trim(p_fuel_level), ''), nullif(trim(p_damage_notes), ''), true,
    (select nullif(concat_ws(' ', p.first_name, p.last_name), '') from public.profiles p where p.id = auth.uid())
  ) returning id into v_id;
  update public.valet_assignments set status = 'picked_up' where id = v_assignment.id;
  update public.inspection_valet_requests set status = 'picked_up' where id = p_request_id;
  return v_id;
end;
$$;

create or replace function public.advance_valet_request(p_request_id uuid, p_new_status text)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  v_status text;
begin
  perform public.lock_my_valet_assignment(p_request_id);
  select r.status into v_status from public.inspection_valet_requests r where r.id = p_request_id;
  if not coalesce(case v_status
    when 'picked_up' then p_new_status in ('inspection_started', 'returning')
    when 'inspection_started' then p_new_status in ('passed', 'failed')
    when 'passed' then p_new_status = 'returning'
    when 'failed' then p_new_status = 'returning'
    else false
  end, false) then
    raise exception 'Invalid valet status transition';
  end if;
  update public.inspection_valet_requests set status = p_new_status where id = p_request_id;
end;
$$;

create or replace function public.confirm_return(
  p_request_id uuid,
  p_mileage integer,
  p_fuel_level text default null,
  p_damage_notes text default null
) returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare
  v_assignment public.valet_assignments%rowtype;
  v_pickup_mileage integer;
  v_id uuid;
begin
  v_assignment := public.lock_my_valet_assignment(p_request_id);
  if (select r.status from public.inspection_valet_requests r where r.id = p_request_id) <> 'returning' then
    raise exception 'Invalid valet status transition';
  end if;
  select h.mileage into v_pickup_mileage from public.vehicle_handover_records h
    where h.valet_assignment_id = v_assignment.id and h.handover_type = 'pickup'
    order by h.created_at desc limit 1;
  if p_mileage is null or p_mileage < coalesce(v_pickup_mileage, 0) then
    raise exception 'Mileage is invalid';
  end if;
  insert into public.vehicle_handover_records(
    user_id, customer_id, valet_assignment_id, handover_type, mileage,
    fuel_level, damage_notes, key_handed_over, staff_name
  ) values (
    v_assignment.user_id, v_assignment.user_id, v_assignment.id, 'return', p_mileage,
    nullif(trim(p_fuel_level), ''), nullif(trim(p_damage_notes), ''), true,
    (select nullif(concat_ws(' ', p.first_name, p.last_name), '') from public.profiles p where p.id = auth.uid())
  ) returning id into v_id;
  update public.valet_assignments set status = 'returned' where id = v_assignment.id;
  update public.inspection_valet_requests set status = 'delivered' where id = p_request_id;
  return v_id;
end;
$$;

-- The vehicle owner countersigns a record written by the driver.
create or replace function public.acknowledge_vehicle_handover(p_handover_id uuid)
returns void
language plpgsql security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  update public.vehicle_handover_records
    set customer_confirmed = true, confirmed_at = now()
    where id = p_handover_id and customer_id = auth.uid() and not customer_confirmed;
  if not found then raise exception 'Handover record is not pending for this customer'; end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- 6. Towing and car wash
-- ---------------------------------------------------------------------------

drop policy if exists partner_towing_requests_create on public.towing_requests;
create policy partner_towing_requests_create on public.towing_requests
  for insert to authenticated
  with check (
    user_id = auth.uid()
    and status = 'created'
    and (vehicle_id is null or exists (select 1 from public.vehicles v
      where v.id = public.towing_requests.vehicle_id and v.owner_id = auth.uid()))
  );

-- Internal: the active towing company the caller operates for, or NULL.
create or replace function public.my_towing_provider_id()
returns uuid
language sql stable security definer
set search_path = ''
as $$
  select p.id from public.towing_providers p
  join public.businesses b on b.id = p.business_id and b.status = 'active'
  where p.is_active and public.has_app_role('tow_truck')
    and public.is_business_member(p.business_id, array['owner', 'admin', 'staff'])
  order by p.created_at, p.id limit 1;
$$;

create or replace function public.list_towing_tasks()
returns table (
  id uuid, status text, current_address text, target_address text,
  reason text, description text, scheduled_at timestamptz, vehicle_label text,
  is_mine boolean, customer_phone text, offer_status text, offer_price numeric,
  created_at timestamptz
)
language plpgsql stable security definer
set search_path = ''
as $$
declare
  v_provider uuid := public.my_towing_provider_id();
begin
  if auth.uid() is null or v_provider is null then
    raise exception 'Towing provider access required' using errcode = '42501';
  end if;
  return query
    select r.id, r.status, r.current_address, r.target_address, r.reason, r.description,
      r.scheduled_at, nullif(concat_ws(' ', v.brand, v.model), ''),
      coalesce(o.status = 'accepted', false),
      case when o.status = 'accepted' then p.phone end,
      o.status, o.price, r.created_at
    from public.towing_requests r
    left join public.vehicles v on v.id = r.vehicle_id
    left join public.profiles p on p.id = r.user_id
    left join lateral (
      select t.status, t.price from public.towing_offers t
      where t.request_id = r.id and t.provider_id = v_provider
      order by t.created_at desc limit 1
    ) o on true
    where r.reason is distinct from 'valet_transport'
      and (o.status = 'accepted' or (
        r.status in ('created', 'searching', 'offer_received') and r.user_id <> auth.uid()))
    order by coalesce(o.status = 'accepted', false) desc, r.created_at desc
    limit 100;
end;
$$;

create or replace function public.submit_towing_offer(
  p_request_id uuid, p_price numeric, p_eta_minutes integer
) returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare
  v_provider uuid := public.my_towing_provider_id();
  v_request public.towing_requests%rowtype;
  v_id uuid;
begin
  if auth.uid() is null or v_provider is null then
    raise exception 'Towing provider access required' using errcode = '42501';
  end if;
  if p_price is null or p_price < 0 or p_eta_minutes is null or p_eta_minutes <= 0 then
    raise exception 'Offer values are invalid';
  end if;
  select r.* into v_request from public.towing_requests r where r.id = p_request_id for update;
  if not found or v_request.user_id = auth.uid()
    or v_request.status not in ('created', 'searching', 'offer_received') then
    raise exception 'Towing request is not available';
  end if;
  if exists (select 1 from public.towing_offers o
    where o.request_id = p_request_id and o.provider_id = v_provider and o.status = 'pending') then
    raise exception 'An offer is already pending';
  end if;
  insert into public.towing_offers(request_id, provider_id, price, eta_minutes)
    values (p_request_id, v_provider, p_price, p_eta_minutes) returning id into v_id;
  update public.towing_requests set status = 'offer_received', updated_at = now() where id = p_request_id;
  return v_id;
end;
$$;

-- The provider phone is disclosed only for the accepted offer.
create or replace function public.get_towing_offers(p_request_id uuid)
returns table (
  id uuid, provider_name text, price numeric, eta_minutes integer,
  status text, provider_phone text, created_at timestamptz
)
language plpgsql stable security definer
set search_path = ''
as $$
begin
  if auth.uid() is null or not exists (
    select 1 from public.towing_requests r where r.id = p_request_id and r.user_id = auth.uid()
  ) then
    raise exception 'Request is not owned by this user' using errcode = '42501';
  end if;
  return query
    select o.id, p.business_name, o.price, o.eta_minutes, o.status,
      case when o.status = 'accepted' then p.phone end, o.created_at
    from public.towing_offers o
    join public.towing_providers p on p.id = o.provider_id
    where o.request_id = p_request_id
    order by o.price, o.created_at;
end;
$$;

create or replace function public.accept_towing_offer(p_offer_id uuid)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  v_request public.towing_requests%rowtype;
begin
  if auth.uid() is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  select r.* into v_request from public.towing_requests r
    where r.id = (select o.request_id from public.towing_offers o where o.id = p_offer_id)
    for update;
  if not found or v_request.user_id <> auth.uid() then
    raise exception 'Request is not owned by this user' using errcode = '42501';
  end if;
  if v_request.status <> 'offer_received' or not exists (
    select 1 from public.towing_offers o where o.id = p_offer_id and o.status = 'pending'
  ) then
    raise exception 'Offer is not available';
  end if;
  update public.towing_offers
    set status = case when id = p_offer_id then 'accepted' else 'rejected' end
    where request_id = v_request.id and status = 'pending';
  update public.towing_requests set status = 'offer_accepted', updated_at = now() where id = v_request.id;
end;
$$;

create or replace function public.advance_towing_request(p_request_id uuid, p_new_status text)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  v_provider uuid := public.my_towing_provider_id();
  v_status text;
begin
  if auth.uid() is null or v_provider is null then
    raise exception 'Towing provider access required' using errcode = '42501';
  end if;
  select r.status into v_status from public.towing_requests r where r.id = p_request_id for update;
  if not exists (select 1 from public.towing_offers o
    where o.request_id = p_request_id and o.provider_id = v_provider and o.status = 'accepted') then
    raise exception 'Accepted towing offer required' using errcode = '42501';
  end if;
  if not coalesce(case v_status
    when 'offer_accepted' then p_new_status = 'on_the_way'
    when 'on_the_way' then p_new_status = 'picked_up'
    when 'picked_up' then p_new_status = 'arrived'
    when 'arrived' then p_new_status = 'completed'
    else false
  end, false) then
    raise exception 'Invalid towing status transition';
  end if;
  update public.towing_requests set status = p_new_status, updated_at = now() where id = p_request_id;
end;
$$;

-- Price and duration come from the service row, never from the client.
create or replace function public.create_car_wash_reservation(
  p_service_id uuid, p_vehicle_id uuid, p_starts_at timestamptz
) returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare
  v_service public.car_wash_services%rowtype;
  v_id uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  if p_starts_at is null or p_starts_at <= now() then raise exception 'Reservation time must be in the future'; end if;
  if not exists (select 1 from public.vehicles v where v.id = p_vehicle_id and v.owner_id = auth.uid()) then
    raise exception 'Vehicle is not owned by this user' using errcode = '42501';
  end if;
  select s.* into v_service from public.car_wash_services s
    join public.car_wash_businesses b on b.id = s.business_id and b.is_active
    where s.id = p_service_id and s.is_active;
  if not found then raise exception 'Car wash service is not available'; end if;
  insert into public.car_wash_reservations(
    user_id, vehicle_id, business_id, service_id, scheduled_slot, total_price
  ) values (
    auth.uid(), p_vehicle_id, v_service.business_id, v_service.id,
    tstzrange(p_starts_at, p_starts_at + make_interval(mins => v_service.duration_minutes)),
    v_service.price
  ) returning id into v_id;
  return v_id;
exception when exclusion_violation then
  raise exception 'Reservation slot is not available';
end;
$$;
drop policy if exists partner_car_wash_reservations_create on public.car_wash_reservations;
revoke insert on public.car_wash_reservations from anon, authenticated;

-- ---------------------------------------------------------------------------
-- 7. Messaging
-- ---------------------------------------------------------------------------

create or replace function public.list_my_conversations()
returns table (
  id uuid, service_job_id uuid, title text, subtitle text,
  last_message text, last_message_at timestamptz, unread_count integer
)
language sql stable security definer
set search_path = ''
as $$
  select c.id, c.service_job_id,
    case when j.customer_id = auth.uid() then coalesce(j.business_name, 'Servis')
      else coalesce(nullif(concat_ws(' ', p.first_name, p.last_name), ''), 'Müşteri') end,
    j.vehicle_label, lm.body, coalesce(lm.created_at, c.created_at),
    (select count(*)::integer from public.messages m
      where m.conversation_id = c.id and m.sender_id <> auth.uid()
        and m.created_at > coalesce(cm.last_read_at, '-infinity'::timestamptz))
  from public.conversation_members cm
  join public.conversations c on c.id = cm.conversation_id
  join public.service_jobs j on j.id = c.service_job_id
  left join public.profiles p on p.id = j.customer_id
  left join lateral (
    select m.body, m.created_at from public.messages m
    where m.conversation_id = c.id order by m.created_at desc limit 1
  ) lm on true
  where cm.user_id = auth.uid()
  order by coalesce(lm.created_at, c.created_at) desc
  limit 100;
$$;

create or replace function public.mark_conversation_read(p_conversation_id uuid)
returns void
language plpgsql security definer
set search_path = ''
as $$
begin
  update public.conversation_members set last_read_at = now()
    where conversation_id = p_conversation_id and user_id = auth.uid();
  if not found then
    raise exception 'Conversation membership required' using errcode = '42501';
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- 8. Notifications from real events
-- ---------------------------------------------------------------------------

-- The client writes preferences only through this RPC, like the role columns:
-- known keys, boolean values, own row. Keys left out keep their saved value.
revoke update (notification_preferences) on public.profiles from anon, authenticated;

create or replace function public.update_my_notification_preferences(p_preferences jsonb)
returns jsonb
language plpgsql security definer
set search_path = ''
as $$
declare
  v_result jsonb;
begin
  if auth.uid() is null then raise exception 'Authentication required' using errcode = '42501'; end if;
  if p_preferences is null or jsonb_typeof(p_preferences) <> 'object' or exists (
    select 1 from jsonb_each(p_preferences) e
    where e.key not in ('service_updates', 'quote_offers', 'maintenance_reminders', 'marketing')
      or jsonb_typeof(e.value) <> 'boolean'
  ) then
    raise exception 'Notification preferences are invalid' using errcode = '22023';
  end if;
  update public.profiles
    set notification_preferences = notification_preferences || p_preferences
    where id = auth.uid()
    returning notification_preferences into v_result;
  if not found then raise exception 'Profile not found' using errcode = '42501'; end if;
  return v_result;
end;
$$;

-- Internal only. Honors the recipient's saved preferences. A legacy data import
-- runs with `set app.skip_notifications = 'on'`, so old records do not notify.
create or replace function public.notify_user(
  p_user_id uuid, p_type text, p_title text, p_body text, p_payload jsonb
) returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  v_preference text := case p_type
    when 'quote' then 'quote_offers'
    when 'service' then 'service_updates'
    when 'valet' then 'service_updates'
    when 'towing' then 'service_updates'
  end;
begin
  if p_user_id is null or current_setting('app.skip_notifications', true) = 'on' then
    return;
  end if;
  if v_preference is not null and exists (
    select 1 from public.profiles p where p.id = p_user_id
      and p.notification_preferences ->> v_preference = 'false'
  ) then
    return;
  end if;
  insert into public.notifications(user_id, notification_type, title, body, payload)
    values (p_user_id, p_type, p_title, p_body, coalesce(p_payload, '{}'::jsonb));
end;
$$;

create or replace function public.notify_on_event()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
declare
  v_user uuid;
  v_label text;
begin
  case tg_table_name
    when 'service_request_business_matches' then
      for v_user in
        select bm.user_id from public.business_members bm
        where bm.business_id = new.business_id and bm.status = 'active'
          and bm.role in ('owner', 'admin', 'mechanic')
      loop
        perform public.notify_user(v_user, 'request', 'Yeni servis talebi',
          'İşletmenize yeni bir servis talebi iletildi.',
          jsonb_build_object('request_id', new.request_id, 'business_id', new.business_id));
      end loop;
    when 'service_quotes' then
      select r.customer_id into v_user from public.service_requests r where r.id = new.request_id;
      select b.display_name into v_label from public.businesses b where b.id = new.business_id;
      perform public.notify_user(v_user, 'quote', 'Yeni teklif geldi',
        coalesce(v_label, 'Bir işletme') || ' talebiniz için teklif gönderdi.',
        jsonb_build_object('request_id', new.request_id, 'quote_id', new.id));
    when 'service_jobs' then
      for v_user in
        select bm.user_id from public.business_members bm
        where bm.business_id = new.business_id and bm.status = 'active'
          and bm.user_id <> new.customer_id
      loop
        perform public.notify_user(v_user, 'service', 'Teklif kabul edildi',
          'Yeni bir servis iş emri oluşturuldu.',
          jsonb_build_object('service_job_id', new.id));
      end loop;
    when 'service_job_status_history' then
      select j.customer_id, j.vehicle_label into v_user, v_label
        from public.service_jobs j where j.id = new.service_job_id;
      if v_user is distinct from new.actor_id then
        perform public.notify_user(v_user, 'service', 'Servis durumu güncellendi',
          coalesce(nullif(v_label, ''), 'Aracınız') || ' için servis aşaması değişti.',
          jsonb_build_object('service_job_id', new.service_job_id, 'status', new.status));
      end if;
    when 'service_job_approvals' then
      select j.customer_id into v_user from public.service_jobs j where j.id = new.service_job_id;
      perform public.notify_user(v_user, 'service', 'Ek işlem onayı bekleniyor',
        'Servis, ek işlem için onayınızı istiyor.',
        jsonb_build_object('service_job_id', new.service_job_id));
    when 'inspection_valet_requests' then
      if new.status is distinct from old.status then
        perform public.notify_user(new.user_id, 'valet', 'Vale durumu güncellendi',
          'Vale talebinizin durumu değişti.',
          jsonb_build_object('valet_request_id', new.id, 'status', new.status));
      end if;
    when 'towing_offers' then
      select r.user_id into v_user from public.towing_requests r where r.id = new.request_id;
      perform public.notify_user(v_user, 'towing', 'Çekici teklifi geldi',
        'Çekici talebiniz için yeni bir teklif var.',
        jsonb_build_object('towing_request_id', new.request_id));
    when 'towing_requests' then
      if new.status is distinct from old.status
        and new.status in ('on_the_way', 'picked_up', 'arrived', 'completed') then
        perform public.notify_user(new.user_id, 'towing', 'Çekici durumu güncellendi',
          'Çekici talebinizin durumu değişti.',
          jsonb_build_object('towing_request_id', new.id, 'status', new.status));
      end if;
    when 'messages' then
      -- One unread notification per conversation, not one per message.
      for v_user in
        select cm.user_id from public.conversation_members cm
        where cm.conversation_id = new.conversation_id and cm.user_id <> new.sender_id
          and not exists (
            select 1 from public.notifications n
            where n.user_id = cm.user_id and n.notification_type = 'message' and n.read_at is null
              and n.payload ->> 'conversation_id' = new.conversation_id::text
          )
      loop
        perform public.notify_user(v_user, 'message', 'Yeni mesaj',
          'Servis görüşmenizde yeni bir mesaj var.',
          jsonb_build_object('conversation_id', new.conversation_id));
      end loop;
  end case;
  return null;
end;
$$;

drop trigger if exists notify_request_match on public.service_request_business_matches;
create trigger notify_request_match after insert on public.service_request_business_matches
  for each row execute function public.notify_on_event();
drop trigger if exists notify_quote on public.service_quotes;
create trigger notify_quote after insert on public.service_quotes
  for each row execute function public.notify_on_event();
drop trigger if exists notify_job_created on public.service_jobs;
create trigger notify_job_created after insert on public.service_jobs
  for each row execute function public.notify_on_event();
drop trigger if exists notify_job_history on public.service_job_status_history;
create trigger notify_job_history after insert on public.service_job_status_history
  for each row execute function public.notify_on_event();
drop trigger if exists notify_job_approval on public.service_job_approvals;
create trigger notify_job_approval after insert on public.service_job_approvals
  for each row execute function public.notify_on_event();
drop trigger if exists notify_valet_status on public.inspection_valet_requests;
create trigger notify_valet_status after update of status on public.inspection_valet_requests
  for each row execute function public.notify_on_event();
drop trigger if exists notify_towing_offer on public.towing_offers;
create trigger notify_towing_offer after insert on public.towing_offers
  for each row execute function public.notify_on_event();
drop trigger if exists notify_towing_status on public.towing_requests;
create trigger notify_towing_status after update of status on public.towing_requests
  for each row execute function public.notify_on_event();
drop trigger if exists notify_message on public.messages;
create trigger notify_message after insert on public.messages
  for each row execute function public.notify_on_event();

-- ---------------------------------------------------------------------------
-- 9. Realtime and function grants
-- ---------------------------------------------------------------------------

-- The Flutter client opens a stream on each of these tables; a table missing
-- from the publication makes the channel fail. RLS still filters every row.
do $$
declare
  v_table text;
begin
  foreach v_table in array array[
    'maintenance_records', 'mechanic_favorites', 'service_requests', 'service_quotes',
    'service_job_approvals', 'inspection_valet_requests', 'towing_requests',
    'towing_offers', 'vehicle_handover_records', 'notifications', 'messages'
  ] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = v_table
    ) then
      execute format('alter publication supabase_realtime add table public.%I', v_table);
    end if;
  end loop;
end;
$$;

do $$
declare
  v_function text;
begin
  -- Internal helpers and trigger functions: no client role may call them.
  foreach v_function in array array[
    'public.close_request_on_delivery()',
    'public.lock_my_valet_assignment(uuid)',
    'public.my_towing_provider_id()',
    'public.notify_user(uuid, text, text, text, jsonb)',
    'public.notify_on_event()'
  ] loop
    execute format('revoke all on function %s from public, anon, authenticated', v_function);
  end loop;

  foreach v_function in array array[
    'public.submit_mechanic_review(uuid, integer, text)',
    'public.get_request_quotes(uuid)',
    'public.update_my_mechanic_profile(text, text, text[], numeric)',
    'public.update_business_listing(uuid, text, jsonb)',
    'public.submit_service_request_to_businesses(uuid, uuid[])',
    'public.reject_service_quote(uuid)',
    'public.list_business_service_requests(uuid)',
    'public.list_valet_tasks()',
    'public.claim_valet_request(uuid)',
    'public.confirm_pickup(uuid, integer, boolean, text, text)',
    'public.advance_valet_request(uuid, text)',
    'public.confirm_return(uuid, integer, text, text)',
    'public.acknowledge_vehicle_handover(uuid)',
    'public.list_towing_tasks()',
    'public.submit_towing_offer(uuid, numeric, integer)',
    'public.get_towing_offers(uuid)',
    'public.accept_towing_offer(uuid)',
    'public.advance_towing_request(uuid, text)',
    'public.create_car_wash_reservation(uuid, uuid, timestamptz)',
    'public.list_my_conversations()',
    'public.mark_conversation_read(uuid)',
    'public.update_my_notification_preferences(jsonb)'
  ] loop
    execute format('revoke all on function %s from public, anon', v_function);
    execute format('grant execute on function %s to authenticated', v_function);
  end loop;
end;
$$;

-- Listings are public, exactly like active mechanic_profiles already are.
revoke all on function public.discover_mechanics(uuid) from public;
revoke all on function public.list_mechanic_reviews(uuid) from public;
grant execute on function public.discover_mechanics(uuid) to anon, authenticated;
grant execute on function public.list_mechanic_reviews(uuid) to anon, authenticated;
