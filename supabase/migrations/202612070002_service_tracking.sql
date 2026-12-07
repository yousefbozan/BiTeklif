create table if not exists public.service_jobs (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references auth.users(id) on delete cascade,
  vehicle_id uuid not null,
  business_id uuid not null,
  service_offer_id uuid,
  vehicle_label text,
  business_name text,
  status text not null default 'service_approved' check (status in ('service_approved','arrived_at_service','vehicle_checked_in','initial_inspection','diagnosis_complete','approval_required','repair_started','parts_waiting','repair_complete','final_check','ready_for_delivery','delivered_to_customer')),
  accepted_price numeric(10,2),
  estimated_delivery_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.service_job_status_history (
  id uuid primary key default gen_random_uuid(),
  service_job_id uuid not null references public.service_jobs(id) on delete cascade,
  status text not null,
  description text not null default '',
  actor_id uuid not null references auth.users(id),
  actor_name text,
  photo_urls text[] not null default '{}',
  created_at timestamptz not null default now()
);

create table if not exists public.service_job_notes (
  id uuid primary key default gen_random_uuid(),
  service_job_id uuid not null references public.service_jobs(id) on delete cascade,
  author_id uuid not null references auth.users(id),
  note text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.service_job_photos (
  id uuid primary key default gen_random_uuid(),
  service_job_id uuid not null references public.service_jobs(id) on delete cascade,
  uploaded_by uuid not null references auth.users(id),
  storage_path text not null,
  caption text,
  created_at timestamptz not null default now()
);

create table if not exists public.service_job_tasks (
  id uuid primary key default gen_random_uuid(),
  service_job_id uuid not null references public.service_jobs(id) on delete cascade,
  title text not null,
  description text,
  is_completed boolean not null default false,
  completed_at timestamptz,
  completed_by uuid references auth.users(id)
);

create table if not exists public.service_diagnosis_reports (
  id uuid primary key default gen_random_uuid(),
  service_job_id uuid not null references public.service_jobs(id) on delete cascade,
  author_id uuid not null references auth.users(id),
  report text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.service_job_assignments (
  id uuid primary key default gen_random_uuid(),
  service_job_id uuid not null references public.service_jobs(id) on delete cascade,
  staff_id uuid not null references auth.users(id),
  assigned_at timestamptz not null default now(),
  unassigned_at timestamptz
);

alter table public.vehicle_handover_records add column if not exists service_job_id uuid references public.service_jobs(id) on delete cascade;
alter table public.vehicle_handover_records add column if not exists customer_id uuid references auth.users(id) on delete cascade;
alter table public.vehicle_handover_records add column if not exists fuel_level text;
alter table public.vehicle_handover_records add column if not exists damage_notes text;
alter table public.vehicle_handover_records add column if not exists staff_name text;
alter table public.vehicle_handover_records add column if not exists customer_confirmed boolean not null default false;
alter table public.vehicle_handover_records add column if not exists confirmed_at timestamptz;

create table if not exists public.service_delivery_records (
  id uuid primary key default gen_random_uuid(),
  service_job_id uuid not null references public.service_jobs(id) on delete cascade,
  customer_id uuid not null references auth.users(id) on delete cascade,
  delivery_address text,
  customer_confirmed boolean not null default false,
  confirmed_at timestamptz,
  created_at timestamptz not null default now()
);

alter table public.partner_service_notifications add column if not exists service_job_id uuid references public.service_jobs(id) on delete cascade;
alter table public.partner_service_notifications add column if not exists type text;

alter table public.service_jobs enable row level security;
alter table public.service_job_status_history enable row level security;
alter table public.service_job_notes enable row level security;
alter table public.service_job_photos enable row level security;
alter table public.service_job_tasks enable row level security;
alter table public.service_diagnosis_reports enable row level security;
alter table public.service_job_assignments enable row level security;
alter table public.vehicle_handover_records enable row level security;
alter table public.service_delivery_records enable row level security;
alter table public.partner_service_notifications enable row level security;

create policy service_jobs_customer_read on public.service_jobs for select using (customer_id = auth.uid());
create policy service_jobs_business_read on public.service_jobs for select using (business_id::text = (auth.jwt() ->> 'business_id'));
create policy service_jobs_business_update on public.service_jobs for update using (business_id::text = (auth.jwt() ->> 'business_id')) with check (business_id::text = (auth.jwt() ->> 'business_id'));
create policy status_history_customer_read on public.service_job_status_history for select using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.customer_id = auth.uid()));
create policy status_history_business_insert on public.service_job_status_history for insert with check (actor_id = auth.uid() and exists (select 1 from public.service_jobs j where j.id = service_job_id and j.business_id::text = (auth.jwt() ->> 'business_id')));
create policy notes_customer_read on public.service_job_notes for select using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.customer_id = auth.uid()));
create policy notes_business_access on public.service_job_notes for all using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.business_id::text = (auth.jwt() ->> 'business_id'))) with check (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.business_id::text = (auth.jwt() ->> 'business_id')));
create policy photos_customer_read on public.service_job_photos for select using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.customer_id = auth.uid()));
create policy photos_business_access on public.service_job_photos for all using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.business_id::text = (auth.jwt() ->> 'business_id'))) with check (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.business_id::text = (auth.jwt() ->> 'business_id')));
create policy tasks_customer_read on public.service_job_tasks for select using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.customer_id = auth.uid()));
create policy tasks_business_access on public.service_job_tasks for all using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.business_id::text = (auth.jwt() ->> 'business_id'))) with check (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.business_id::text = (auth.jwt() ->> 'business_id')));
create policy diagnosis_customer_read on public.service_diagnosis_reports for select using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.customer_id = auth.uid()));
create policy diagnosis_business_access on public.service_diagnosis_reports for all using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.business_id::text = (auth.jwt() ->> 'business_id'))) with check (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.business_id::text = (auth.jwt() ->> 'business_id')));
create policy assignments_customer_read on public.service_job_assignments for select using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.customer_id = auth.uid()));
create policy assignments_business_access on public.service_job_assignments for all using (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.business_id::text = (auth.jwt() ->> 'business_id'))) with check (exists (select 1 from public.service_jobs j where j.id = service_job_id and j.business_id::text = (auth.jwt() ->> 'business_id')));
create policy handover_customer_access on public.vehicle_handover_records for all using (customer_id = auth.uid()) with check (customer_id = auth.uid());
create policy delivery_customer_access on public.service_delivery_records for all using (customer_id = auth.uid()) with check (customer_id = auth.uid());
create policy notifications_customer_access on public.partner_service_notifications for all using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Status history intentionally has no update/delete policy: events are append-only.
alter publication supabase_realtime add table public.service_jobs;
alter publication supabase_realtime add table public.service_job_status_history;
