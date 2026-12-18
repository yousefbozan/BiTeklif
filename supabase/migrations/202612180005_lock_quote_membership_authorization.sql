-- Serialize quote authorization against concurrent business-membership changes.
-- The existing quote trigger already locks the service request. Keep that lock
-- first, then lock all membership rows used by the quote authorization in a
-- deterministic user_id order. A concurrent UPDATE/DELETE of those rows must
-- wait for the quote transaction to finish; if revocation commits first, the
-- FOR SHARE query rechecks the updated row and the insert is rejected.

create or replace function public.lock_open_request_before_quote()
returns trigger
language plpgsql security definer
set search_path = ''
as $$
declare
  v_request_status text;
  v_actor_id uuid := auth.uid();
  v_mechanic_user_id uuid;
  v_member record;
  v_actor_authorized boolean := false;
  v_mechanic_authorized boolean := false;
begin
  select r.status into v_request_status
  from public.service_requests r
  where r.id = new.request_id
  for update;
  if not found or v_request_status not in ('submitted', 'quotes_received') then
    raise exception 'Service request is not accepting quotes';
  end if;

  if v_actor_id is null then
    raise exception 'Authentication required' using errcode = '42501';
  end if;

  select mp.user_id into v_mechanic_user_id
  from public.mechanic_profiles mp
  where mp.id = new.mechanic_id
    and mp.is_active;
  if not found then
    raise exception 'Active mechanic profile required' using errcode = '42501';
  end if;

  -- FOR SHARE conflicts with UPDATE/DELETE row locks, unlike FOR KEY SHARE
  -- when only non-key membership fields (such as status or role) change.
  -- Ordering both rows by user_id gives concurrent quotes a consistent lock
  -- order when the caller and assigned mechanic are different users.
  for v_member in
    select bm.user_id, bm.role
    from public.business_members bm
    where bm.business_id = new.business_id
      and bm.user_id in (v_actor_id, v_mechanic_user_id)
      and bm.status = 'active'
    order by bm.user_id
    for share
  loop
    if v_member.user_id = v_actor_id
      and v_member.role in ('owner', 'admin', 'mechanic') then
      v_actor_authorized := true;
    end if;
    if v_member.user_id = v_mechanic_user_id
      and v_member.role = 'mechanic' then
      v_mechanic_authorized := true;
    end if;
  end loop;

  if not v_actor_authorized then
    raise exception 'Active quote-authorized business membership required' using errcode = '42501';
  end if;
  if not v_mechanic_authorized then
    raise exception 'Active mechanic business membership required' using errcode = '42501';
  end if;

  return new;
end;
$$;

revoke all on function public.lock_open_request_before_quote() from public, anon, authenticated, service_role;
