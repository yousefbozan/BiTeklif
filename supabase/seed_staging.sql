-- STAGING ONLY. NEVER RUN THIS FILE AGAINST PRODUCTION.
-- Before running, create a dedicated, confirmed Auth test user with the exact
-- email staging-seed@example.test in the staging project. No password or real
-- customer information is stored in this seed.
-- Re-running this file updates the same fixed demo records.

do $$
declare
  v_seed_user_id uuid;
  v_business_id constant uuid := 'd2000000-0000-0000-0000-000000000001';
  v_mechanic_id constant uuid := 'd3000000-0000-0000-0000-000000000001';
  v_towing_provider_id constant uuid := 'd4000000-0000-0000-0000-000000000001';
  v_car_wash_id constant uuid := 'd5000000-0000-0000-0000-000000000001';
  v_car_wash_service_id constant uuid := 'd6000000-0000-0000-0000-000000000001';
  v_valet_request_id constant uuid := 'd7000000-0000-0000-0000-000000000001';
  v_valet_assignment_id constant uuid := 'd8000000-0000-0000-0000-000000000001';
begin
  select u.id into v_seed_user_id
  from auth.users u
  where lower(u.email) = 'staging-seed@example.test'
  limit 1;

  if v_seed_user_id is null then
    raise exception 'Create the dedicated staging-seed@example.test Auth user before running this seed.';
  end if;

  insert into public.user_roles(user_id, role, granted_by)
  values
    (v_seed_user_id, 'business', v_seed_user_id),
    (v_seed_user_id, 'mechanic', v_seed_user_id),
    (v_seed_user_id, 'valet', v_seed_user_id),
    (v_seed_user_id, 'tow_truck', v_seed_user_id)
  on conflict (user_id, role) do nothing;

  insert into public.businesses(
    id, display_name, address, status, created_by, working_hours
  ) values (
    v_business_id,
    'SanAİ360 Staging Oto Servis',
    'Örnek Mahallesi, Ankara (staging demo)',
    'active',
    v_seed_user_id,
    '{"mon":{"open":"09:00","close":"18:00"},"tue":{"open":"09:00","close":"18:00"},"wed":{"open":"09:00","close":"18:00"},"thu":{"open":"09:00","close":"18:00"},"fri":{"open":"09:00","close":"18:00"}}'::jsonb
  ) on conflict (id) do update set
    display_name = excluded.display_name,
    address = excluded.address,
    status = excluded.status,
    created_by = excluded.created_by,
    working_hours = excluded.working_hours,
    updated_at = now();

  insert into public.business_members(business_id, user_id, role, status)
  values (v_business_id, v_seed_user_id, 'owner', 'active')
  on conflict (business_id, user_id) do update set
    role = excluded.role,
    status = excluded.status,
    updated_at = now();

  insert into public.mechanic_profiles(
    id, user_id, display_name, bio, specializations, years_experience,
    is_active, is_verified, starting_price
  ) values (
    v_mechanic_id,
    v_seed_user_id,
    'Staging Demo Ustası',
    'Yalnızca staging ortamında kullanılan örnek usta profili.',
    array['Genel bakım', 'Fren sistemi'],
    8,
    true,
    false,
    1250
  ) on conflict (user_id) do update set
    display_name = excluded.display_name,
    bio = excluded.bio,
    specializations = excluded.specializations,
    years_experience = excluded.years_experience,
    is_active = excluded.is_active,
    is_verified = excluded.is_verified,
    starting_price = excluded.starting_price,
    updated_at = now();

  insert into public.towing_providers(
    id, business_name, phone, is_active, business_id
  ) values (
    v_towing_provider_id,
    'Staging Demo Çekici',
    null,
    true,
    v_business_id
  ) on conflict (id) do update set
    business_name = excluded.business_name,
    phone = excluded.phone,
    is_active = excluded.is_active,
    business_id = excluded.business_id;

  insert into public.inspection_valet_requests(
    id, user_id, pickup_address, inspection_center,
    inspection_fee, valet_fee, extra_fee, status, scheduled_at,
    contact_phone, pickup_note
  ) values (
    v_valet_request_id,
    v_seed_user_id,
    'Örnek teslim noktası, Ankara (staging demo)',
    'Staging Örnek Muayene Merkezi',
    0,
    0,
    0,
    'assigned',
    null,
    null,
    'Gerçek araç veya müşteri bilgisi içermez.'
  ) on conflict (id) do update set
    pickup_address = excluded.pickup_address,
    inspection_center = excluded.inspection_center,
    status = excluded.status,
    pickup_note = excluded.pickup_note;

  insert into public.valet_assignments(
    id, user_id, inspection_request_id, driver_id, status
  ) values (
    v_valet_assignment_id,
    v_seed_user_id,
    v_valet_request_id,
    v_seed_user_id,
    'assigned'
  ) on conflict (id) do update set
    user_id = excluded.user_id,
    inspection_request_id = excluded.inspection_request_id,
    driver_id = excluded.driver_id,
    status = excluded.status;

  insert into public.car_wash_businesses(
    id, business_name, address, is_active, business_id
  ) values (
    v_car_wash_id,
    'Staging Demo Oto Yıkama',
    'Örnek Cadde, Ankara (staging demo)',
    true,
    v_business_id
  ) on conflict (id) do update set
    business_name = excluded.business_name,
    address = excluded.address,
    is_active = excluded.is_active,
    business_id = excluded.business_id;

  insert into public.car_wash_services(
    id, business_id, name, description, vehicle_type, price, duration_minutes,
    is_active
  ) values (
    v_car_wash_service_id,
    v_car_wash_id,
    'Staging Demo Dış Yıkama',
    'Sentetik staging test hizmetidir.',
    'all',
    300,
    30,
    true
  ) on conflict (id) do update set
    business_id = excluded.business_id,
    name = excluded.name,
    description = excluded.description,
    vehicle_type = excluded.vehicle_type,
    price = excluded.price,
    duration_minutes = excluded.duration_minutes,
    is_active = excluded.is_active;
end;
$$;
