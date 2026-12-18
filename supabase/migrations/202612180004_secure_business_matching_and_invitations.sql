-- Forward-only security hardening for business/request matching and invitations.
-- Apply only in a disposable development Supabase stack until reviewed there.

-- Existing accepted/suspended memberships are not altered. Legacy pending
-- invitations receive a fresh, bounded window from rollout rather than being
-- unexpectedly expired based on historical timestamps whose delivery state
-- is unknown. Re-running this migration does not extend them again.
alter table public.business_members
  add column if not exists expires_at timestamptz,
  add column if not exists invitation_cancelled_at timestamptz;

create table if not exists public.business_invitation_settings (
  singleton boolean primary key default true check (singleton),
  validity interval not null default interval '7 days'
    check (validity > interval '0 seconds' and validity <= interval '90 days')
);
insert into public.business_invitation_settings(singleton, validity)
values (true, interval '7 days')
on conflict (singleton) do nothing;
alter table public.business_invitation_settings enable row level security;
revoke all on public.business_invitation_settings from public, anon, authenticated, service_role;

update public.business_members bm
set expires_at = statement_timestamp() + cfg.validity
from public.business_invitation_settings cfg
where cfg.singleton
  and bm.status = 'invited'
  and bm.expires_at is null
  and bm.invitation_cancelled_at is null;

create index if not exists business_members_pending_expiry_idx
  on public.business_members(expires_at)
  where status = 'invited' and expires_at is not null and invitation_cancelled_at is null;

create or replace function public.invite_business_member(
  p_business_id uuid,
  p_user_id uuid,
  p_role text
) returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  v_validity interval;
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

  select validity into v_validity
  from public.business_invitation_settings where singleton;
  if v_validity is null then raise exception 'Business invitation settings are missing'; end if;

  insert into public.business_members(
    business_id, user_id, role, status, invited_by, expires_at, invitation_cancelled_at, updated_at
  ) values (
    p_business_id, p_user_id, p_role, 'invited', auth.uid(),
    statement_timestamp() + v_validity, null, statement_timestamp()
  )
  on conflict (business_id, user_id) do update
    set role = excluded.role,
        status = 'invited',
        invited_by = auth.uid(),
        expires_at = excluded.expires_at,
        invitation_cancelled_at = null,
        updated_at = statement_timestamp()
    where public.business_members.status <> 'active';

  if not found then raise exception 'User is already an active business member'; end if;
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
    set status = 'active', updated_at = statement_timestamp()
    where business_id = p_business_id
      and user_id = auth.uid()
      and status = 'invited'
      and invitation_cancelled_at is null
      and expires_at > statement_timestamp();
  if not found then raise exception 'No pending invitation'; end if;
end;
$$;

create or replace function public.cancel_business_invitation(
  p_business_id uuid,
  p_user_id uuid
) returns void
language plpgsql security definer
set search_path = ''
as $$
begin
  if auth.uid() is null
    or not public.is_business_member(p_business_id, array['owner', 'admin']) then
    raise exception 'Business administrator access required';
  end if;
  update public.business_members
    set invitation_cancelled_at = statement_timestamp(), updated_at = statement_timestamp()
    where business_id = p_business_id
      and user_id = p_user_id
      and status = 'invited'
      and invitation_cancelled_at is null;
  if not found then raise exception 'No pending invitation'; end if;
end;
$$;

revoke all on function public.invite_business_member(uuid, uuid, text) from public, anon;
revoke all on function public.accept_business_invitation(uuid) from public, anon;
revoke all on function public.cancel_business_invitation(uuid, uuid) from public, anon;
grant execute on function public.invite_business_member(uuid, uuid, text) to authenticated;
grant execute on function public.accept_business_invitation(uuid) to authenticated;
grant execute on function public.cancel_business_invitation(uuid, uuid) to authenticated;

-- Only a trusted server holding a service-role JWT may create matches. The
-- function validates both records and locks them while checking eligibility.
create or replace function public.create_service_request_match(
  p_request_id uuid,
  p_business_id uuid
) returns boolean
language plpgsql security definer
set search_path = ''
as $$
declare
  v_request_status text;
  v_business_status text;
  v_rows integer;
begin
  if auth.role() is distinct from 'service_role' then
    raise exception 'Trusted service role required' using errcode = '42501';
  end if;

  select r.status into v_request_status
  from public.service_requests r
  where r.id = p_request_id
  for update;
  if not found or v_request_status not in ('submitted', 'quotes_received') then
    raise exception 'Service request is not eligible for matching';
  end if;

  select b.status into v_business_status
  from public.businesses b
  where b.id = p_business_id
  for share;
  if not found or v_business_status <> 'active' then
    raise exception 'Business is not eligible for matching';
  end if;

  insert into public.service_request_business_matches(request_id, business_id)
  values (p_request_id, p_business_id)
  on conflict (request_id, business_id) do nothing;
  get diagnostics v_rows = row_count;
  return v_rows = 1;
end;
$$;
revoke all on function public.create_service_request_match(uuid, uuid) from public, anon, authenticated;
grant execute on function public.create_service_request_match(uuid, uuid) to service_role;

-- The composite FK makes the pair an invariant for new quotes even if a
-- concurrent match deletion races the RLS check. NOT VALID preserves legacy
-- quotes for later audit; new inserts are still checked immediately.
do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'service_quotes_business_match_fk'
      and conrelid = 'public.service_quotes'::regclass
  ) then
    alter table public.service_quotes
      add constraint service_quotes_business_match_fk
      foreign key (request_id, business_id)
      references public.service_request_business_matches(request_id, business_id)
      on delete restrict not valid;
  end if;
end;
$$;

-- Serialize quote insertion with request state changes. RLS still checks the
-- caller, role and match; this lock prevents a concurrent close from racing
-- the statement-snapshot status predicate.
create or replace function public.lock_open_request_before_quote()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
declare
  v_request_status text;
begin
  select r.status into v_request_status
  from public.service_requests r
  where r.id = new.request_id
  for update;
  if not found or v_request_status not in ('submitted', 'quotes_received') then
    raise exception 'Service request is not accepting quotes';
  end if;
  return new;
end;
$$;
revoke all on function public.lock_open_request_before_quote() from public, anon, authenticated, service_role;
drop trigger if exists service_quote_locks_open_request on public.service_quotes;
create trigger service_quote_locks_open_request
  before insert on public.service_quotes
  for each row execute function public.lock_open_request_before_quote();

drop policy if exists service_quotes_business_create on public.service_quotes;
create policy service_quotes_business_create on public.service_quotes for insert to authenticated
  with check (
    status = 'offered'
    and public.is_business_member(business_id, array['owner', 'admin', 'mechanic'])
    and exists (
      select 1 from public.businesses b
      where b.id = service_quotes.business_id and b.status = 'active'
    )
    and exists (
      select 1 from public.mechanic_profiles m
      join public.business_members bm on bm.user_id = m.user_id
      where m.id = service_quotes.mechanic_id
        and m.is_active
        and bm.business_id = service_quotes.business_id
        and bm.status = 'active'
        and bm.role = 'mechanic'
    )
    and exists (
      select 1 from public.service_requests r
      where r.id = service_quotes.request_id
        and r.status in ('submitted', 'quotes_received')
    )
    and exists (
      select 1 from public.service_request_business_matches m
      where m.request_id = service_quotes.request_id
        and m.business_id = service_quotes.business_id
    )
  );
