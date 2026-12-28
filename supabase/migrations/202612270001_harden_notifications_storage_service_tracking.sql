-- Stage 1.7: narrow notification ACLs, refresh private bucket metadata,
-- and keep service-tracking writes behind the existing SECURITY DEFINER RPCs.
-- This file is not applied to production by being committed.
-- Storage object RLS policies are intentionally left unchanged.
-- Valet/driver cardinality stays unconstrained: the business rule is not settled.

-- Drop every existing policy so an older FOR ALL policy cannot OR with the
-- narrower rules below. Policy names are not assumed.
do $$
declare
  v_policy record;
begin
  for v_policy in
    select tablename, policyname
    from pg_policies
    where schemaname = 'public'
      and tablename in ('notifications', 'partner_service_notifications')
  loop
    execute format(
      'drop policy if exists %I on public.%I',
      v_policy.policyname,
      v_policy.tablename
    );
  end loop;
end;
$$;

alter table public.notifications enable row level security;
alter table public.partner_service_notifications enable row level security;

revoke all on table public.notifications from public, anon, authenticated;
revoke all on table public.partner_service_notifications from public, anon, authenticated;

grant select on table public.notifications to authenticated;
grant update (read_at) on table public.notifications to authenticated;
grant select on table public.partner_service_notifications to authenticated;
grant update (read_at) on table public.partner_service_notifications to authenticated;

do $$
begin
  if exists (select 1 from pg_roles where rolname = 'service_role') then
    execute 'grant all on table public.notifications to service_role';
    execute 'grant all on table public.partner_service_notifications to service_role';
  end if;
end;
$$;

create policy notifications_read_self on public.notifications
  for select to authenticated
  using (user_id = auth.uid());
create policy notifications_mark_read_self on public.notifications
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create policy partner_notifications_read_self on public.partner_service_notifications
  for select to authenticated
  using (user_id = auth.uid());
create policy partner_notifications_mark_read_self on public.partner_service_notifications
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create index if not exists partner_service_notifications_user_unread_idx
  on public.partner_service_notifications(user_id, created_at desc)
  where read_at is null;
create index if not exists service_jobs_customer_updated_idx
  on public.service_jobs(customer_id, updated_at desc);
create index if not exists service_jobs_business_status_idx
  on public.service_jobs(business_id, status);
create index if not exists service_job_status_history_job_created_idx
  on public.service_job_status_history(service_job_id, created_at);
create index if not exists service_job_approvals_job_status_idx
  on public.service_job_approvals(service_job_id, status);
create index if not exists service_delivery_records_customer_idx
  on public.service_delivery_records(customer_id);

-- Empty ranges are rejected for new and updated rows. NOT VALID leaves
-- existing rows unchecked until an explicit VALIDATE CONSTRAINT.
alter table public.car_wash_reservations
  drop constraint if exists car_wash_reservations_slot_nonempty;
alter table public.car_wash_reservations
  add constraint car_wash_reservations_slot_nonempty
  check (not isempty(scheduled_slot)) not valid;

-- Refresh bucket metadata in place. Object rows and object policies stay.
insert into storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
values
  ('sanai360-vehicle-documents', 'sanai360-vehicle-documents', false, 15728640, array['application/pdf', 'image/jpeg', 'image/png', 'image/webp']),
  ('sanai360-service-request-media', 'sanai360-service-request-media', false, 26214400, array['image/jpeg', 'image/png', 'image/webp', 'video/mp4']),
  ('sanai360-service-media', 'sanai360-service-media', false, 26214400, array['application/pdf', 'image/jpeg', 'image/png', 'image/webp', 'video/mp4']),
  ('sanai360-business-documents', 'sanai360-business-documents', false, 15728640, array['application/pdf', 'image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set
  name = excluded.name,
  public = false,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- Client writes to job state, history, and delivery stay revoked.
-- The functions below already enforce membership, status, and ownership.
revoke insert, update, delete on table public.service_jobs from public, anon, authenticated;
revoke insert, update, delete on table public.service_job_status_history from public, anon, authenticated;
revoke insert, update, delete on table public.service_delivery_records from public, anon, authenticated;

revoke all on function public.advance_service_job(uuid, text, text) from public, anon;
revoke all on function public.confirm_service_delivery(uuid) from public, anon;
revoke all on function public.decide_service_job_approval(uuid, boolean) from public, anon;
grant execute on function public.advance_service_job(uuid, text, text) to authenticated;
grant execute on function public.confirm_service_delivery(uuid) to authenticated;
grant execute on function public.decide_service_job_approval(uuid, boolean) to authenticated;
