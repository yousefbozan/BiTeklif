-- Business member actions and platform-admin partner application review.
-- SECURITY DEFINER functions perform their own authorization checks; callers
-- receive execute permission only through the authenticated role.

create or replace function public.suspend_business_member(
  p_business_id uuid,
  p_member_user_id uuid
) returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_member_role text;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  perform 1 from public.business_members bm
  where bm.business_id = p_business_id
    and bm.user_id = v_uid
    and bm.status = 'active'
    and bm.role in ('owner', 'admin')
  for update;
  if not found then
    raise exception 'Business administrator access required';
  end if;

  select bm.role into v_member_role
  from public.business_members bm
  where bm.business_id = p_business_id
    and bm.user_id = p_member_user_id
  for update;

  if not found then
    raise exception 'Business member not found';
  end if;
  if p_member_user_id = v_uid then
    raise exception 'You cannot suspend your own membership';
  end if;
  if v_member_role = 'owner' then
    raise exception 'Business owners cannot be suspended here';
  end if;

  update public.business_members
  set status = 'suspended', updated_at = now()
  where business_id = p_business_id and user_id = p_member_user_id;
end;
$$;

create or replace function public.remove_business_member(
  p_business_id uuid,
  p_member_user_id uuid
) returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_member_role text;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  perform 1 from public.business_members bm
  where bm.business_id = p_business_id
    and bm.user_id = v_uid
    and bm.status = 'active'
    and bm.role in ('owner', 'admin')
  for update;
  if not found then
    raise exception 'Business administrator access required';
  end if;

  select bm.role into v_member_role
  from public.business_members bm
  where bm.business_id = p_business_id
    and bm.user_id = p_member_user_id
  for update;

  if not found then
    raise exception 'Business member not found';
  end if;
  if p_member_user_id = v_uid then
    raise exception 'You cannot remove your own membership';
  end if;
  if v_member_role = 'owner' then
    raise exception 'Business owners cannot be removed here';
  end if;

  delete from public.business_members
  where business_id = p_business_id and user_id = p_member_user_id;
end;
$$;

create or replace function public.list_business_members(p_business_id uuid)
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null or not exists (
    select 1 from public.business_members bm
    where bm.business_id = p_business_id
      and bm.user_id = v_uid
      and bm.status = 'active'
      and bm.role in ('owner', 'admin')
  ) then
    raise exception 'Business administrator access required';
  end if;

  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'user_id', bm.user_id,
      'email', p.email,
      'role', bm.role,
      'status', bm.status,
      'created_at', bm.created_at
    ) order by bm.created_at)
    from public.business_members bm
    left join public.profiles p on p.id = bm.user_id
    where bm.business_id = p_business_id
  ), '[]'::jsonb);
end;
$$;

create or replace function public.list_pending_partner_role_applications()
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null or not exists (
    select 1 from public.user_roles ur
    where ur.user_id = v_uid and ur.role = 'platform_admin'
  ) then
    raise exception 'Platform administrator access required';
  end if;

  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', pra.id,
      'user_id', pra.user_id,
      'email', p.email,
      'requested_role', pra.requested_role,
      'business_id', pra.business_id,
      'business_name', b.display_name,
      'note', pra.note,
      'created_at', pra.created_at
    ) order by pra.created_at)
    from public.partner_role_applications pra
    left join public.profiles p on p.id = pra.user_id
    left join public.businesses b on b.id = pra.business_id
    where pra.status = 'pending'
  ), '[]'::jsonb);
end;
$$;

create or replace function public.decide_partner_role_application(
  p_application_id uuid,
  p_decision text
) returns void
language plpgsql security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_application public.partner_role_applications%rowtype;
begin
  if v_uid is null or not exists (
    select 1 from public.user_roles ur
    where ur.user_id = v_uid and ur.role = 'platform_admin'
  ) then
    raise exception 'Platform administrator access required';
  end if;
  if p_decision is null or p_decision not in ('approved', 'rejected') then
    raise exception 'Decision must be approved or rejected';
  end if;

  select * into v_application
  from public.partner_role_applications pra
  where pra.id = p_application_id and pra.status = 'pending'
  for update;
  if not found then
    raise exception 'Pending application not found';
  end if;

  update public.partner_role_applications
  set status = p_decision, reviewed_by = v_uid, reviewed_at = now()
  where id = p_application_id;

  if p_decision = 'approved' then
    insert into public.user_roles(user_id, role, granted_by)
    values (v_application.user_id, v_application.requested_role, v_uid)
    on conflict (user_id, role) do nothing;
  end if;
end;
$$;

revoke all on function public.suspend_business_member(uuid, uuid) from public, anon;
revoke all on function public.remove_business_member(uuid, uuid) from public, anon;
revoke all on function public.list_business_members(uuid) from public, anon;
revoke all on function public.list_pending_partner_role_applications() from public, anon;
revoke all on function public.decide_partner_role_application(uuid, text) from public, anon;
grant execute on function public.suspend_business_member(uuid, uuid) to authenticated;
grant execute on function public.remove_business_member(uuid, uuid) to authenticated;
grant execute on function public.list_business_members(uuid) to authenticated;
grant execute on function public.list_pending_partner_role_applications() to authenticated;
grant execute on function public.decide_partner_role_application(uuid, text) to authenticated;
