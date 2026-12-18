create table if not exists public.business_documents (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.businesses(id) on delete cascade,
  document_type text not null,
  storage_bucket text not null default 'sanai360-business-documents',
  storage_path text not null unique,
  file_name text not null,
  content_type text not null,
  size_bytes bigint not null check (size_bytes > 0),
  uploaded_by uuid not null references auth.users(id) on delete restrict,
  review_status text not null default 'pending'
    check (review_status in ('pending', 'approved', 'rejected')),
  created_at timestamptz not null default now()
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  notification_type text not null,
  title text not null,
  body text not null,
  payload jsonb not null default '{}'::jsonb,
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists notifications_user_unread_idx
  on public.notifications(user_id, created_at desc) where read_at is null;

create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  service_job_id uuid unique references public.service_jobs(id) on delete cascade,
  created_by uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now(),
  check (service_job_id is not null)
);

create table if not exists public.conversation_members (
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  last_read_at timestamptz,
  primary key (conversation_id, user_id)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete restrict,
  body text not null check (length(body) between 1 and 10000),
  created_at timestamptz not null default now()
);
create index if not exists messages_conversation_created_idx
  on public.messages(conversation_id, created_at);

create or replace function public.create_service_conversation(p_service_job_id uuid)
returns uuid
language plpgsql security definer
set search_path = ''
as $$
declare
  v_job public.service_jobs%rowtype;
  v_mechanic_user_id uuid;
  v_conversation_id uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select j.* into v_job from public.service_jobs j where j.id = p_service_job_id;
  if not found then raise exception 'Service job not found'; end if;
  select m.user_id into v_mechanic_user_id
    from public.mechanic_profiles m where m.id = v_job.mechanic_profile_id;
  if auth.uid() <> v_job.customer_id
    and not public.is_business_member(v_job.business_id, array['owner', 'admin', 'mechanic', 'staff']) then
    raise exception 'Service-job membership required';
  end if;
  if v_mechanic_user_id is null then raise exception 'Assigned mechanic is not configured'; end if;

  insert into public.conversations(service_job_id, created_by)
    values (p_service_job_id, auth.uid())
    on conflict (service_job_id) do update set service_job_id = excluded.service_job_id
    returning id into v_conversation_id;
  insert into public.conversation_members(conversation_id, user_id)
    values (v_conversation_id, v_job.customer_id), (v_conversation_id, v_mechanic_user_id),
      (v_conversation_id, auth.uid())
    on conflict do nothing;
  return v_conversation_id;
end;
$$;

revoke all on function public.create_service_conversation(uuid) from public, anon;
grant execute on function public.create_service_conversation(uuid) to authenticated;

alter table public.business_documents enable row level security;
alter table public.notifications enable row level security;
alter table public.conversations enable row level security;
alter table public.conversation_members enable row level security;
alter table public.messages enable row level security;

drop policy if exists business_documents_admin_access on public.business_documents;
create policy business_documents_admin_access on public.business_documents for all to authenticated
  using (public.is_business_member(business_id, array['owner', 'admin']))
  with check (uploaded_by = auth.uid() and public.is_business_member(business_id, array['owner', 'admin']));
drop policy if exists notifications_read_self on public.notifications;
create policy notifications_read_self on public.notifications for select to authenticated
  using (user_id = auth.uid());
drop policy if exists notifications_mark_read_self on public.notifications;
create policy notifications_mark_read_self on public.notifications for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists conversations_member_read on public.conversations;
create policy conversations_member_read on public.conversations for select to authenticated
  using (exists (select 1 from public.conversation_members cm where cm.conversation_id = id and cm.user_id = auth.uid()));
drop policy if exists conversation_members_self_read on public.conversation_members;
create policy conversation_members_self_read on public.conversation_members for select to authenticated
  using (user_id = auth.uid());
drop policy if exists messages_member_read on public.messages;
create policy messages_member_read on public.messages for select to authenticated
  using (exists (select 1 from public.conversation_members cm where cm.conversation_id = conversation_id and cm.user_id = auth.uid()));
drop policy if exists messages_member_insert on public.messages;
create policy messages_member_insert on public.messages for insert to authenticated
  with check (sender_id = auth.uid() and exists (
    select 1 from public.conversation_members cm
    where cm.conversation_id = conversation_id and cm.user_id = auth.uid()
  ));

revoke insert, delete on public.notifications from anon, authenticated;
revoke update on public.notifications from anon, authenticated;
grant select on public.notifications to authenticated;
grant update (read_at) on public.notifications to authenticated;
revoke insert, update, delete on public.conversations, public.conversation_members,
  public.messages, public.business_documents from anon, authenticated;
grant select on public.conversations, public.conversation_members to authenticated;
grant select, insert on public.messages to authenticated;
grant select, insert on public.business_documents to authenticated;

-- Private buckets only. Existing bucket conflicts are not silently made public
-- or modified; mismatched existing settings stop this local migration.
do $$
begin
  insert into storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
  values
    ('sanai360-vehicle-documents', 'sanai360-vehicle-documents', false, 15728640, array['application/pdf', 'image/jpeg', 'image/png', 'image/webp']),
    ('sanai360-service-request-media', 'sanai360-service-request-media', false, 26214400, array['image/jpeg', 'image/png', 'image/webp', 'video/mp4']),
    ('sanai360-service-media', 'sanai360-service-media', false, 26214400, array['application/pdf', 'image/jpeg', 'image/png', 'image/webp', 'video/mp4']),
    ('sanai360-business-documents', 'sanai360-business-documents', false, 15728640, array['application/pdf', 'image/jpeg', 'image/png', 'image/webp'])
  on conflict (id) do nothing;

  if exists (
    select 1 from storage.buckets
    where id in ('sanai360-vehicle-documents', 'sanai360-service-request-media', 'sanai360-service-media', 'sanai360-business-documents')
      and public
  ) then
    raise exception 'A SanAI360 bucket already exists as public; review it before migration.';
  end if;
end;
$$;

drop policy if exists sanai360_vehicle_documents_read on storage.objects;
create policy sanai360_vehicle_documents_read on storage.objects for select to authenticated
  using (
    bucket_id = 'sanai360-vehicle-documents'
    and (storage.foldername(name))[1] = auth.uid()::text
    and exists (select 1 from public.vehicles v where v.id::text = (storage.foldername(name))[2] and v.owner_id = auth.uid())
  );
drop policy if exists sanai360_vehicle_documents_insert on storage.objects;
create policy sanai360_vehicle_documents_insert on storage.objects for insert to authenticated
  with check (
    bucket_id = 'sanai360-vehicle-documents'
    and (storage.foldername(name))[1] = auth.uid()::text
    and exists (select 1 from public.vehicles v where v.id::text = (storage.foldername(name))[2] and v.owner_id = auth.uid())
  );
drop policy if exists sanai360_vehicle_documents_delete on storage.objects;
create policy sanai360_vehicle_documents_delete on storage.objects for delete to authenticated
  using (
    bucket_id = 'sanai360-vehicle-documents'
    and (storage.foldername(name))[1] = auth.uid()::text
    and exists (select 1 from public.vehicles v where v.id::text = (storage.foldername(name))[2] and v.owner_id = auth.uid())
  );

drop policy if exists sanai360_request_media_customer_read on storage.objects;
create policy sanai360_request_media_customer_read on storage.objects for select to authenticated
  using (
    bucket_id = 'sanai360-service-request-media'
    and (storage.foldername(name))[1] = auth.uid()::text
    and exists (select 1 from public.service_requests r where r.id::text = (storage.foldername(name))[2] and r.customer_id = auth.uid())
  );
drop policy if exists sanai360_request_media_customer_insert on storage.objects;
create policy sanai360_request_media_customer_insert on storage.objects for insert to authenticated
  with check (
    bucket_id = 'sanai360-service-request-media'
    and (storage.foldername(name))[1] = auth.uid()::text
    and exists (select 1 from public.service_requests r where r.id::text = (storage.foldername(name))[2] and r.customer_id = auth.uid())
  );
drop policy if exists sanai360_request_media_matched_business_read on storage.objects;
create policy sanai360_request_media_matched_business_read on storage.objects for select to authenticated
  using (
    bucket_id = 'sanai360-service-request-media'
    and exists (
      select 1 from public.service_request_business_matches m
      where m.request_id::text = (storage.foldername(name))[2]
        and public.is_business_member(m.business_id, array['owner', 'admin', 'mechanic'])
    )
  );

drop policy if exists sanai360_service_media_business_read on storage.objects;
create policy sanai360_service_media_business_read on storage.objects for select to authenticated
  using (
    bucket_id = 'sanai360-service-media'
    and exists (
      select 1 from public.service_jobs j
      where j.id::text = (storage.foldername(name))[2]
        and j.business_id::text = (storage.foldername(name))[1]
        and public.is_business_member(j.business_id, array['owner', 'admin', 'mechanic', 'staff'])
    )
  );
drop policy if exists sanai360_service_media_business_insert on storage.objects;
create policy sanai360_service_media_business_insert on storage.objects for insert to authenticated
  with check (
    bucket_id = 'sanai360-service-media'
    and exists (
      select 1 from public.service_jobs j
      where j.id::text = (storage.foldername(name))[2]
        and j.business_id::text = (storage.foldername(name))[1]
        and public.is_business_member(j.business_id, array['owner', 'admin', 'mechanic', 'staff'])
    )
  );
drop policy if exists sanai360_service_media_customer_read on storage.objects;
create policy sanai360_service_media_customer_read on storage.objects for select to authenticated
  using (
    bucket_id = 'sanai360-service-media'
    and exists (select 1 from public.service_jobs j where j.id::text = (storage.foldername(name))[2]
      and j.business_id::text = (storage.foldername(name))[1] and j.customer_id = auth.uid())
  );

drop policy if exists sanai360_business_documents_read on storage.objects;
create policy sanai360_business_documents_read on storage.objects for select to authenticated
  using (bucket_id = 'sanai360-business-documents'
    and exists (select 1 from public.businesses b where b.id::text = (storage.foldername(name))[1]
      and public.is_business_member(b.id, array['owner', 'admin'])));
drop policy if exists sanai360_business_documents_insert on storage.objects;
create policy sanai360_business_documents_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'sanai360-business-documents'
    and exists (select 1 from public.businesses b where b.id::text = (storage.foldername(name))[1]
      and public.is_business_member(b.id, array['owner', 'admin'])));

