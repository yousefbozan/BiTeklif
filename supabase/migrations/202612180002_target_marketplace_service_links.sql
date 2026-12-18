-- Additive marketplace model. Partner tables from the earlier migrations are
-- extended in place; no duplicate generic partner/valet tables are created.

create table if not exists public.service_categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  description text,
  is_active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.service_requests (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references auth.users(id) on delete cascade,
  vehicle_id uuid not null references public.vehicles(id) on delete restrict,
  category_id uuid not null references public.service_categories(id) on delete restrict,
  description text not null,
  preferred_at timestamptz,
  delivery_preference text not null default 'self_drop_off'
    check (delivery_preference in ('self_drop_off', 'valet')),
  status text not null default 'draft'
    check (status in ('draft', 'submitted', 'quotes_received', 'accepted', 'cancelled', 'completed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists service_requests_customer_created_idx
  on public.service_requests(customer_id, created_at desc);
create index if not exists service_requests_vehicle_idx
  on public.service_requests(vehicle_id, created_at desc);

create table if not exists public.service_request_photos (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.service_requests(id) on delete cascade,
  storage_bucket text not null default 'sanai360-service-request-media',
  storage_path text not null unique,
  content_type text not null,
  size_bytes bigint not null check (size_bytes > 0),
  uploaded_by uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now()
);

-- Backend-generated visibility grants let a matched business see request data
-- without making every submitted request public to every mechanic.
create table if not exists public.service_request_business_matches (
  request_id uuid not null references public.service_requests(id) on delete cascade,
  business_id uuid not null references public.businesses(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (request_id, business_id)
);

create table if not exists public.service_quotes (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.service_requests(id) on delete cascade,
  business_id uuid not null references public.businesses(id) on delete restrict,
  mechanic_id uuid not null references public.mechanic_profiles(id) on delete restrict,
  amount numeric(12,2) not null check (amount >= 0),
  currency char(3) not null default 'TRY',
  duration_minutes integer check (duration_minutes is null or duration_minutes > 0),
  description text not null default '',
  valid_until timestamptz,
  status text not null default 'offered'
    check (status in ('offered', 'accepted', 'rejected', 'withdrawn', 'expired')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists service_quotes_request_idx
  on public.service_quotes(request_id, created_at desc);
create index if not exists service_quotes_business_idx
  on public.service_quotes(business_id, created_at desc);

create or replace function public.mark_request_quotes_received()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
begin
  update public.service_requests
    set status = 'quotes_received', updated_at = now()
    where id = new.request_id and status = 'submitted';
  return new;
end;
$$;
drop trigger if exists service_quote_marks_request on public.service_quotes;
create trigger service_quote_marks_request
  after insert on public.service_quotes
  for each row execute function public.mark_request_quotes_received();

create table if not exists public.service_job_approvals (
  id uuid primary key default gen_random_uuid(),
  service_job_id uuid not null references public.service_jobs(id) on delete cascade,
  requested_by uuid not null references auth.users(id) on delete restrict,
  description text not null,
  additional_cost numeric(12,2) not null default 0 check (additional_cost >= 0),
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  decided_by uuid references auth.users(id),
  requested_at timestamptz not null default now(),
  decided_at timestamptz
);

-- service_jobs and its event/child tables already exist in the local legacy
-- migration. Extend those tables; do not create a second service-job model.
alter table public.service_jobs
  add column if not exists service_request_id uuid,
  add column if not exists service_quote_id uuid,
  add column if not exists mechanic_profile_id uuid;

do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'service_jobs_request_fk' and conrelid = 'public.service_jobs'::regclass) then
    alter table public.service_jobs add constraint service_jobs_request_fk
      foreign key (service_request_id) references public.service_requests(id) on delete set null not valid;
  end if;
  if not exists (select 1 from pg_constraint where conname = 'service_jobs_quote_fk' and conrelid = 'public.service_jobs'::regclass) then
    alter table public.service_jobs add constraint service_jobs_quote_fk
      foreign key (service_quote_id) references public.service_quotes(id) on delete set null not valid;
  end if;
  if not exists (select 1 from pg_constraint where conname = 'service_jobs_mechanic_profile_fk' and conrelid = 'public.service_jobs'::regclass) then
    alter table public.service_jobs add constraint service_jobs_mechanic_profile_fk
      foreign key (mechanic_profile_id) references public.mechanic_profiles(id) on delete set null not valid;
  end if;
  if not exists (select 1 from pg_constraint where conname = 'service_jobs_vehicle_fk' and conrelid = 'public.service_jobs'::regclass) then
    alter table public.service_jobs add constraint service_jobs_vehicle_fk
      foreign key (vehicle_id) references public.vehicles(id) on delete restrict not valid;
  end if;
  if not exists (select 1 from pg_constraint where conname = 'service_jobs_business_fk' and conrelid = 'public.service_jobs'::regclass) then
    alter table public.service_jobs add constraint service_jobs_business_fk
      foreign key (business_id) references public.businesses(id) on delete restrict not valid;
  end if;
end $$;
create unique index if not exists service_jobs_request_uidx
  on public.service_jobs(service_request_id) where service_request_id is not null;
create unique index if not exists service_jobs_quote_uidx
  on public.service_jobs(service_quote_id) where service_quote_id is not null;

-- Existing partner/valet tables remain canonical. These nullable links allow
-- old records to remain intact while new records point to the unified models.
alter table public.towing_providers add column if not exists business_id uuid;
alter table public.car_wash_businesses add column if not exists business_id uuid;
do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'towing_providers_business_fk' and conrelid = 'public.towing_providers'::regclass) then
    alter table public.towing_providers add constraint towing_providers_business_fk
      foreign key (business_id) references public.businesses(id) on delete set null not valid;
  end if;
  if not exists (select 1 from pg_constraint where conname = 'car_wash_businesses_business_fk' and conrelid = 'public.car_wash_businesses'::regclass) then
    alter table public.car_wash_businesses add constraint car_wash_businesses_business_fk
      foreign key (business_id) references public.businesses(id) on delete set null not valid;
  end if;
  if not exists (select 1 from pg_constraint where conname = 'towing_requests_vehicle_fk' and conrelid = 'public.towing_requests'::regclass) then
    alter table public.towing_requests add constraint towing_requests_vehicle_fk
      foreign key (vehicle_id) references public.vehicles(id) on delete set null not valid;
  end if;
  if not exists (select 1 from pg_constraint where conname = 'car_wash_reservations_vehicle_fk' and conrelid = 'public.car_wash_reservations'::regclass) then
    alter table public.car_wash_reservations add constraint car_wash_reservations_vehicle_fk
      foreign key (vehicle_id) references public.vehicles(id) on delete set null not valid;
  end if;
  if not exists (select 1 from pg_constraint where conname = 'inspection_valet_requests_vehicle_fk' and conrelid = 'public.inspection_valet_requests'::regclass) then
    alter table public.inspection_valet_requests add constraint inspection_valet_requests_vehicle_fk
      foreign key (vehicle_id) references public.vehicles(id) on delete set null not valid;
  end if;
end $$;

create or replace function public.submit_service_request(p_request_id uuid)
returns void
language plpgsql security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  update public.service_requests
    set status = 'submitted', updated_at = now()
    where id = p_request_id and customer_id = auth.uid() and status = 'draft';
  if not found then raise exception 'Request cannot be submitted'; end if;
end;
$$;

create or replace function public.accept_service_quote(p_quote_id uuid)
returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare
  v_quote public.service_quotes%rowtype;
  v_request public.service_requests%rowtype;
  v_vehicle_label text;
  v_business_name text;
  v_job_id uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select q.* into v_quote from public.service_quotes q
    where q.id = p_quote_id for update;
  if not found or v_quote.status <> 'offered'
    or (v_quote.valid_until is not null and v_quote.valid_until <= now()) then
    raise exception 'Quote is not available';
  end if;
  select r.* into v_request from public.service_requests r
    where r.id = v_quote.request_id for update;
  if not found or v_request.customer_id <> auth.uid()
    or v_request.status not in ('submitted', 'quotes_received') then
    raise exception 'Request is not owned by this user or cannot be accepted';
  end if;
  select concat_ws(' ', v.brand, v.model) into v_vehicle_label
    from public.vehicles v where v.id = v_request.vehicle_id;
  select b.display_name into v_business_name
    from public.businesses b where b.id = v_quote.business_id;

  update public.service_quotes
    set status = case when id = p_quote_id then 'accepted' else 'rejected' end,
        updated_at = now()
    where request_id = v_request.id and status = 'offered';
  update public.service_requests set status = 'accepted', updated_at = now()
    where id = v_request.id;
  insert into public.service_jobs(
    customer_id, vehicle_id, business_id, service_offer_id,
    vehicle_label, business_name, accepted_price,
    service_request_id, service_quote_id, mechanic_profile_id
  ) values (
    v_request.customer_id, v_request.vehicle_id, v_quote.business_id, v_quote.id,
    v_vehicle_label, v_business_name, v_quote.amount,
    v_request.id, v_quote.id, v_quote.mechanic_id
  ) returning id into v_job_id;
  insert into public.service_job_status_history(service_job_id, status, description, actor_id)
    values (v_job_id, 'service_approved', 'Quote accepted; service job created.', auth.uid());
  return v_job_id;
end;
$$;

create or replace function public.advance_service_job(
  p_job_id uuid,
  p_new_status text,
  p_description text default ''
) returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  v_job public.service_jobs%rowtype;
  v_allowed boolean := false;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select j.* into v_job from public.service_jobs j where j.id = p_job_id for update;
  if not found or not public.is_business_member(v_job.business_id, array['owner', 'admin', 'mechanic', 'staff']) then
    raise exception 'Business membership required';
  end if;
  if v_job.status = 'approval_required' and p_new_status = 'repair_started'
    and coalesce((
      select a.status from public.service_job_approvals a
      where a.service_job_id = p_job_id
      order by a.requested_at desc, a.id desc limit 1
    ), '') <> 'approved' then
    raise exception 'Customer approval is required before repair';
  end if;
  if v_job.status = 'approval_required' and p_new_status = 'repair_complete'
    and coalesce((
      select a.status from public.service_job_approvals a
      where a.service_job_id = p_job_id
      order by a.requested_at desc, a.id desc limit 1
    ), '') <> 'rejected' then
    raise exception 'Customer rejection must be recorded before closing the extra-work request';
  end if;
  v_allowed := case v_job.status
    when 'service_approved' then p_new_status in ('arrived_at_service')
    when 'arrived_at_service' then p_new_status in ('vehicle_checked_in')
    when 'vehicle_checked_in' then p_new_status in ('initial_inspection')
    when 'initial_inspection' then p_new_status in ('diagnosis_complete')
    when 'diagnosis_complete' then p_new_status in ('approval_required', 'repair_started')
    when 'approval_required' then p_new_status in ('repair_started', 'repair_complete')
    when 'repair_started' then p_new_status in ('parts_waiting', 'repair_complete')
    when 'parts_waiting' then p_new_status in ('repair_started')
    when 'repair_complete' then p_new_status in ('final_check')
    when 'final_check' then p_new_status in ('ready_for_delivery')
    when 'ready_for_delivery' then p_new_status in ('delivered_to_customer')
    else false
  end;
  if not v_allowed then raise exception 'Invalid service-job status transition'; end if;
  update public.service_jobs set status = p_new_status, updated_at = now() where id = p_job_id;
  insert into public.service_job_status_history(service_job_id, status, description, actor_id, actor_name)
    values (
      p_job_id, p_new_status, coalesce(p_description, ''), auth.uid(),
      (select concat_ws(' ', p.first_name, p.last_name) from public.profiles p where p.id = auth.uid())
    );
  if p_new_status = 'ready_for_delivery' then
    insert into public.service_delivery_records(service_job_id, customer_id)
      values (p_job_id, v_job.customer_id)
      on conflict (service_job_id) do nothing;
  end if;
end;
$$;

create unique index if not exists service_delivery_records_job_uidx
  on public.service_delivery_records(service_job_id);

create or replace function public.confirm_service_delivery(p_job_id uuid)
returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  v_job public.service_jobs%rowtype;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select j.* into v_job from public.service_jobs j where j.id = p_job_id for update;
  if not found or v_job.customer_id <> auth.uid() or v_job.status <> 'ready_for_delivery' then
    raise exception 'Delivery cannot be confirmed by this user';
  end if;
  update public.service_delivery_records set customer_confirmed = true, confirmed_at = now()
    where service_job_id = p_job_id and customer_id = auth.uid();
  if not found then raise exception 'Delivery record not found'; end if;
  update public.service_jobs set status = 'delivered_to_customer', updated_at = now() where id = p_job_id;
  insert into public.service_job_status_history(service_job_id, status, description, actor_id)
    values (p_job_id, 'delivered_to_customer', 'Customer confirmed delivery.', auth.uid());
end;
$$;

create or replace function public.decide_service_job_approval(
  p_approval_id uuid,
  p_approve boolean
) returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  v_customer_id uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select j.customer_id into v_customer_id
    from public.service_job_approvals a
    join public.service_jobs j on j.id = a.service_job_id
    where a.id = p_approval_id and a.status = 'pending'
    for update of a;
  if not found or v_customer_id <> auth.uid() then
    raise exception 'Approval is not pending for this customer';
  end if;
  update public.service_job_approvals
    set status = case when p_approve then 'approved' else 'rejected' end,
        decided_by = auth.uid(), decided_at = now()
    where id = p_approval_id;
end;
$$;

revoke all on function public.submit_service_request(uuid) from public, anon;
revoke all on function public.accept_service_quote(uuid) from public, anon;
revoke all on function public.advance_service_job(uuid, text, text) from public, anon;
revoke all on function public.decide_service_job_approval(uuid, boolean) from public, anon;
revoke all on function public.confirm_service_delivery(uuid) from public, anon;
grant execute on function public.submit_service_request(uuid) to authenticated;
grant execute on function public.accept_service_quote(uuid) to authenticated;
grant execute on function public.advance_service_job(uuid, text, text) to authenticated;
grant execute on function public.decide_service_job_approval(uuid, boolean) to authenticated;
grant execute on function public.confirm_service_delivery(uuid) to authenticated;

alter table public.service_categories enable row level security;
alter table public.service_requests enable row level security;
alter table public.service_request_photos enable row level security;
alter table public.service_request_business_matches enable row level security;
alter table public.service_quotes enable row level security;
alter table public.service_jobs enable row level security;
alter table public.service_job_status_history enable row level security;
alter table public.service_job_notes enable row level security;
alter table public.service_job_photos enable row level security;
alter table public.service_job_tasks enable row level security;
alter table public.service_diagnosis_reports enable row level security;
alter table public.service_job_assignments enable row level security;
alter table public.service_delivery_records enable row level security;
alter table public.service_job_approvals enable row level security;

drop policy if exists service_categories_active_read on public.service_categories;
create policy service_categories_active_read on public.service_categories for select to anon, authenticated
  using (is_active);

drop policy if exists service_requests_customer_access on public.service_requests;
create policy service_requests_customer_access on public.service_requests for select to authenticated
  using (customer_id = auth.uid());
drop policy if exists service_requests_matched_business_read on public.service_requests;
create policy service_requests_matched_business_read on public.service_requests for select to authenticated
  using (exists (
    select 1 from public.service_request_business_matches m
    where m.request_id = id and public.is_business_member(m.business_id, array['owner', 'admin', 'mechanic'])
  ));
drop policy if exists service_requests_customer_create on public.service_requests;
create policy service_requests_customer_create on public.service_requests for insert to authenticated
  with check (customer_id = auth.uid() and status = 'draft'
    and exists (select 1 from public.vehicles v where v.id = vehicle_id and v.owner_id = auth.uid())
    and exists (select 1 from public.service_categories c where c.id = category_id and c.is_active));
drop policy if exists service_requests_customer_edit_draft on public.service_requests;
create policy service_requests_customer_edit_draft on public.service_requests for update to authenticated
  using (customer_id = auth.uid() and status = 'draft')
  with check (customer_id = auth.uid() and status = 'draft'
    and exists (select 1 from public.vehicles v where v.id = vehicle_id and v.owner_id = auth.uid())
    and exists (select 1 from public.service_categories c where c.id = category_id and c.is_active));
revoke delete on public.service_requests from anon, authenticated;

drop policy if exists service_request_photos_customer_access on public.service_request_photos;
create policy service_request_photos_customer_access on public.service_request_photos for all to authenticated
  using (uploaded_by = auth.uid() and exists (select 1 from public.service_requests r where r.id = request_id and r.customer_id = auth.uid()))
  with check (uploaded_by = auth.uid() and exists (select 1 from public.service_requests r where r.id = request_id and r.customer_id = auth.uid()));
drop policy if exists service_request_photos_matched_business_read on public.service_request_photos;
create policy service_request_photos_matched_business_read on public.service_request_photos for select to authenticated
  using (exists (
    select 1 from public.service_request_business_matches m
    where m.request_id = request_id and public.is_business_member(m.business_id, array['owner', 'admin', 'mechanic'])
  ));

drop policy if exists service_request_matches_related_read on public.service_request_business_matches;
create policy service_request_matches_related_read on public.service_request_business_matches for select to authenticated
  using (public.is_business_member(business_id, array['owner', 'admin', 'mechanic']));
revoke insert, update, delete on public.service_request_business_matches from anon, authenticated;

drop policy if exists service_quotes_customer_read on public.service_quotes;
create policy service_quotes_customer_read on public.service_quotes for select to authenticated
  using (exists (select 1 from public.service_requests r where r.id = request_id and r.customer_id = auth.uid()));
drop policy if exists service_quotes_business_read on public.service_quotes;
create policy service_quotes_business_read on public.service_quotes for select to authenticated
  using (public.is_business_member(business_id, array['owner', 'admin', 'mechanic', 'staff']));
drop policy if exists service_quotes_business_create on public.service_quotes;
create policy service_quotes_business_create on public.service_quotes for insert to authenticated
  with check (
    status = 'offered'
    and public.is_business_member(business_id, array['owner', 'admin', 'mechanic'])
    and exists (
      select 1 from public.mechanic_profiles m
      join public.business_members bm on bm.user_id = m.user_id
      where m.id = mechanic_id and m.is_active and bm.business_id = service_quotes.business_id
        and bm.status = 'active' and bm.role = 'mechanic'
    )
    and exists (select 1 from public.service_requests r where r.id = request_id and r.status in ('submitted', 'quotes_received'))
  );
revoke update, delete on public.service_quotes from anon, authenticated;

drop policy if exists service_jobs_customer_read on public.service_jobs;
create policy service_jobs_customer_read on public.service_jobs for select to authenticated
  using (customer_id = auth.uid());
drop policy if exists service_jobs_business_read on public.service_jobs;
create policy service_jobs_business_read on public.service_jobs for select to authenticated
  using (public.is_business_member(business_id, array['owner', 'admin', 'mechanic', 'staff']));
drop policy if exists service_jobs_business_update on public.service_jobs;
revoke insert, update, delete on public.service_jobs from anon, authenticated;

drop policy if exists status_history_customer_read on public.service_job_status_history;
create policy status_history_customer_read on public.service_job_status_history for select to authenticated
  using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.customer_id = auth.uid()));
drop policy if exists status_history_business_read on public.service_job_status_history;
create policy status_history_business_read on public.service_job_status_history for select to authenticated
  using (exists (select 1 from public.service_jobs j where j.id = service_job_id and public.is_business_member(j.business_id, array['owner', 'admin', 'mechanic', 'staff'])));
drop policy if exists status_history_business_insert on public.service_job_status_history;
revoke insert, update, delete on public.service_job_status_history from anon, authenticated;

drop policy if exists notes_customer_read on public.service_job_notes;
create policy notes_customer_read on public.service_job_notes for select to authenticated
  using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.customer_id = auth.uid()));
drop policy if exists notes_business_access on public.service_job_notes;
create policy notes_business_access on public.service_job_notes for select to authenticated
  using (exists (select 1 from public.service_jobs j where j.id = service_job_id and public.is_business_member(j.business_id, array['owner', 'admin', 'mechanic', 'staff'])));
drop policy if exists notes_business_insert on public.service_job_notes;
create policy notes_business_insert on public.service_job_notes for insert to authenticated
  with check (author_id = auth.uid() and exists (select 1 from public.service_jobs j where j.id = service_job_id and public.is_business_member(j.business_id, array['owner', 'admin', 'mechanic', 'staff'])));
revoke update, delete on public.service_job_notes from anon, authenticated;
drop policy if exists notes_customer_insert on public.service_job_notes;
create policy notes_customer_insert on public.service_job_notes for insert to authenticated
  with check (author_id = auth.uid() and exists (select 1 from public.service_jobs j where j.id = service_job_id and j.customer_id = auth.uid()));

drop policy if exists photos_customer_read on public.service_job_photos;
create policy photos_customer_read on public.service_job_photos for select to authenticated
  using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.customer_id = auth.uid()));
drop policy if exists photos_business_access on public.service_job_photos;
create policy photos_business_access on public.service_job_photos for select to authenticated
  using (exists (select 1 from public.service_jobs j where j.id = service_job_id and public.is_business_member(j.business_id, array['owner', 'admin', 'mechanic', 'staff'])))
  ;
drop policy if exists photos_business_insert on public.service_job_photos;
create policy photos_business_insert on public.service_job_photos for insert to authenticated
  with check (uploaded_by = auth.uid() and exists (select 1 from public.service_jobs j where j.id = service_job_id and public.is_business_member(j.business_id, array['owner', 'admin', 'mechanic', 'staff'])));
revoke update, delete on public.service_job_photos from anon, authenticated;

drop policy if exists tasks_customer_read on public.service_job_tasks;
create policy tasks_customer_read on public.service_job_tasks for select to authenticated
  using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.customer_id = auth.uid()));
drop policy if exists tasks_business_access on public.service_job_tasks;
create policy tasks_business_access on public.service_job_tasks for all to authenticated
  using (exists (select 1 from public.service_jobs j where j.id = service_job_id and public.is_business_member(j.business_id, array['owner', 'admin', 'mechanic', 'staff'])))
  with check ((completed_by is null or completed_by = auth.uid())
    and exists (select 1 from public.service_jobs j where j.id = service_job_id and public.is_business_member(j.business_id, array['owner', 'admin', 'mechanic', 'staff'])));

drop policy if exists diagnosis_customer_read on public.service_diagnosis_reports;
create policy diagnosis_customer_read on public.service_diagnosis_reports for select to authenticated
  using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.customer_id = auth.uid()));
drop policy if exists diagnosis_business_access on public.service_diagnosis_reports;
create policy diagnosis_business_read on public.service_diagnosis_reports for select to authenticated
  using (exists (select 1 from public.service_jobs j where j.id = service_job_id and public.is_business_member(j.business_id, array['owner', 'admin', 'mechanic', 'staff'])))
  ;
drop policy if exists diagnosis_business_insert on public.service_diagnosis_reports;
create policy diagnosis_business_insert on public.service_diagnosis_reports for insert to authenticated
  with check (author_id = auth.uid() and exists (select 1 from public.service_jobs j where j.id = service_job_id and public.is_business_member(j.business_id, array['owner', 'admin', 'mechanic', 'staff'])));
revoke update, delete on public.service_diagnosis_reports from anon, authenticated;

drop policy if exists assignments_customer_read on public.service_job_assignments;
create policy assignments_customer_read on public.service_job_assignments for select to authenticated
  using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.customer_id = auth.uid()));
drop policy if exists assignments_business_access on public.service_job_assignments;
create policy assignments_business_access on public.service_job_assignments for all to authenticated
  using (exists (select 1 from public.service_jobs j where j.id = service_job_id and public.is_business_member(j.business_id, array['owner', 'admin'])))
  with check (
    exists (select 1 from public.service_jobs j where j.id = service_job_id and public.is_business_member(j.business_id, array['owner', 'admin']))
    and exists (select 1 from public.service_jobs j join public.business_members bm on bm.business_id = j.business_id
      where j.id = service_job_id and bm.user_id = staff_id and bm.status = 'active' and bm.role in ('mechanic', 'staff'))
  );

drop policy if exists job_approvals_customer_read on public.service_job_approvals;
create policy job_approvals_customer_read on public.service_job_approvals for select to authenticated
  using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.customer_id = auth.uid()));
drop policy if exists job_approvals_business_read on public.service_job_approvals;
create policy job_approvals_business_read on public.service_job_approvals for select to authenticated
  using (exists (select 1 from public.service_jobs j where j.id = service_job_id and public.is_business_member(j.business_id, array['owner', 'admin', 'mechanic', 'staff'])));
drop policy if exists job_approvals_business_insert on public.service_job_approvals;
create policy job_approvals_business_insert on public.service_job_approvals for insert to authenticated
  with check (requested_by = auth.uid() and status = 'pending'
    and exists (select 1 from public.service_jobs j where j.id = service_job_id and j.status = 'approval_required'
      and public.is_business_member(j.business_id, array['owner', 'admin', 'mechanic'])));
revoke update, delete on public.service_job_approvals from anon, authenticated;

drop policy if exists towing_requests_owner on public.towing_requests;
drop policy if exists partner_towing_requests_owner on public.towing_requests;
create policy partner_towing_requests_owner on public.towing_requests for select to authenticated
  using (user_id = auth.uid());
drop policy if exists partner_towing_requests_create on public.towing_requests;
create policy partner_towing_requests_create on public.towing_requests for insert to authenticated
  with check (user_id = auth.uid() and (vehicle_id is null or exists (select 1 from public.vehicles v where v.id = vehicle_id and v.owner_id = auth.uid())));
revoke update, delete on public.towing_requests from anon, authenticated;

drop policy if exists car_wash_reservations_owner on public.car_wash_reservations;
drop policy if exists partner_car_wash_reservations_owner on public.car_wash_reservations;
create policy partner_car_wash_reservations_owner on public.car_wash_reservations for select to authenticated
  using (user_id = auth.uid());
drop policy if exists partner_car_wash_reservations_create on public.car_wash_reservations;
create policy partner_car_wash_reservations_create on public.car_wash_reservations for insert to authenticated
  with check (user_id = auth.uid() and (vehicle_id is null or exists (select 1 from public.vehicles v where v.id = vehicle_id and v.owner_id = auth.uid())));
revoke update, delete on public.car_wash_reservations from anon, authenticated;

drop policy if exists inspection_owner on public.inspection_valet_requests;
drop policy if exists partner_inspection_requests_owner on public.inspection_valet_requests;
create policy partner_inspection_requests_owner on public.inspection_valet_requests for select to authenticated
  using (user_id = auth.uid());
drop policy if exists partner_inspection_requests_create on public.inspection_valet_requests;
create policy partner_inspection_requests_create on public.inspection_valet_requests for insert to authenticated
  with check (user_id = auth.uid() and (vehicle_id is null or exists (select 1 from public.vehicles v where v.id = vehicle_id and v.owner_id = auth.uid())));
revoke update, delete on public.inspection_valet_requests from anon, authenticated;

drop policy if exists handover_customer_access on public.vehicle_handover_records;
drop policy if exists handover_customer_read on public.vehicle_handover_records;
create policy handover_customer_read on public.vehicle_handover_records for select to authenticated
  using (user_id = auth.uid() or customer_id = auth.uid());
drop policy if exists handover_business_read on public.vehicle_handover_records;
create policy handover_business_read on public.vehicle_handover_records for select to authenticated
  using (service_job_id is not null and exists (
    select 1 from public.service_jobs j where j.id = service_job_id
      and public.is_business_member(j.business_id, array['owner', 'admin', 'mechanic', 'staff'])
  ));
revoke insert, update, delete on public.vehicle_handover_records from anon, authenticated;

drop policy if exists photos_owner on public.partner_service_photos;
drop policy if exists partner_service_photos_owner_read on public.partner_service_photos;
create policy partner_service_photos_owner_read on public.partner_service_photos for select to authenticated
  using (user_id = auth.uid());
revoke insert, update, delete on public.partner_service_photos from anon, authenticated;

drop policy if exists delivery_customer_access on public.service_delivery_records;
create policy delivery_customer_access on public.service_delivery_records for select to authenticated
  using (customer_id = auth.uid());
drop policy if exists delivery_business_read on public.service_delivery_records;
create policy delivery_business_read on public.service_delivery_records for select to authenticated
  using (exists (select 1 from public.service_jobs j where j.id = service_job_id and public.is_business_member(j.business_id, array['owner', 'admin', 'mechanic', 'staff'])));
revoke insert, update, delete on public.service_delivery_records from anon, authenticated;

-- Retain the original owner policies for partner requests, while preventing
-- public reads/writes of provider records and keeping business IDs relational.
drop policy if exists towing_providers_active_read on public.towing_providers;
alter table public.towing_providers enable row level security;
create policy towing_providers_active_read on public.towing_providers for select to anon, authenticated
  using (is_active);
revoke all on public.towing_providers from anon, authenticated;
grant select (id, business_name, is_active, created_at) on public.towing_providers to anon, authenticated;
grant select on public.car_wash_businesses, public.car_wash_services to anon, authenticated;

drop policy if exists notifications_customer_access on public.partner_service_notifications;
create policy notifications_customer_access on public.partner_service_notifications for select to authenticated
  using (user_id = auth.uid());
drop policy if exists notifications_customer_update_read on public.partner_service_notifications;
create policy notifications_customer_update_read on public.partner_service_notifications for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
grant select, update (read_at) on public.partner_service_notifications to authenticated;

grant select on public.service_categories to anon, authenticated;
grant select, insert, update on public.service_requests to authenticated;
grant select, insert on public.service_request_photos to authenticated;
grant select on public.service_request_business_matches to authenticated;
grant select, insert on public.service_quotes to authenticated;
grant select on public.service_jobs, public.service_job_status_history,
  public.service_job_notes, public.service_job_photos, public.service_job_tasks,
  public.service_diagnosis_reports, public.service_job_assignments,
  public.service_delivery_records to authenticated;
grant insert on public.service_job_notes to authenticated;
grant insert, update on public.service_job_photos, public.service_job_tasks,
  public.service_diagnosis_reports, public.service_job_assignments to authenticated;
grant select, insert on public.service_job_approvals to authenticated;
grant select, insert on public.towing_requests, public.car_wash_reservations,
  public.inspection_valet_requests to authenticated;
grant select on public.towing_offers, public.valet_assignments,
  public.vehicle_handover_records, public.partner_service_photos to authenticated;

