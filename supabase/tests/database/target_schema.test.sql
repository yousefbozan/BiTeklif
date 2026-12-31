-- Security-focused integration tests for the target schema.
-- All fixtures live in this transaction and are rolled back at the end.
-- Fixture setup intentionally uses the local test runner's privileged role;
-- every authorization assertion below switches to anon/authenticated and
-- verifies that the effective role does not have BYPASSRLS.
begin;
select plan(349);

-- Catalog/schema checks (one assertion each).
select has_table('public', 'profiles', 'profiles table exists');
select has_table('public', 'user_roles', 'user_roles table exists');
select has_table('public', 'legacy_identity_mappings', 'legacy identity mapping table exists');
select has_table('public', 'businesses', 'businesses table exists');
select has_table('public', 'business_private_details', 'private business details table exists');
select has_table('public', 'business_members', 'business membership table exists');
select has_table('public', 'business_invitation_settings', 'central invitation TTL settings table exists');
select has_table('public', 'vehicles', 'vehicles table exists');
select has_table('public', 'maintenance_records', 'maintenance records table exists');
select has_table('public', 'service_requests', 'service requests table exists');
select has_table('public', 'service_request_business_matches', 'server-managed request matches table exists');
select has_table('public', 'service_quotes', 'service quotes table exists');
select has_table('public', 'service_job_approvals', 'service job approvals table exists');
select has_table('public', 'service_jobs', 'existing service jobs table is reused');
select has_table('public', 'conversations', 'conversations table exists');
select has_table('public', 'messages', 'messages table exists');

select ok((select relrowsecurity from pg_class where oid = 'public.profiles'::regclass), 'profiles RLS is enabled');
select ok((select relrowsecurity from pg_class where oid = 'public.user_roles'::regclass), 'user_roles RLS is enabled');
select ok((select relrowsecurity from pg_class where oid = 'public.legacy_identity_mappings'::regclass), 'legacy mapping RLS is enabled');
select ok((select relrowsecurity from pg_class where oid = 'public.businesses'::regclass), 'businesses RLS is enabled');
select ok((select relrowsecurity from pg_class where oid = 'public.business_private_details'::regclass), 'private business details RLS is enabled');
select ok((select relrowsecurity from pg_class where oid = 'public.business_members'::regclass), 'business membership RLS is enabled');
select ok((select relrowsecurity from pg_class where oid = 'public.business_invitation_settings'::regclass), 'invitation settings RLS is enabled');
select ok((select relrowsecurity from pg_class where oid = 'public.vehicles'::regclass), 'vehicles RLS is enabled');
select ok((select relrowsecurity from pg_class where oid = 'public.maintenance_records'::regclass), 'maintenance records RLS is enabled');
select ok((select relrowsecurity from pg_class where oid = 'public.service_requests'::regclass), 'service requests RLS is enabled');
select ok((select relrowsecurity from pg_class where oid = 'public.service_quotes'::regclass), 'service quotes RLS is enabled');
select ok((select relrowsecurity from pg_class where oid = 'public.service_jobs'::regclass), 'service jobs RLS is enabled');
select ok((select relrowsecurity from pg_class where oid = 'public.conversations'::regclass), 'conversations RLS is enabled');
select ok((select relrowsecurity from pg_class where oid = 'public.messages'::regclass), 'messages RLS is enabled');
select ok((select relrowsecurity from pg_class where oid = 'storage.objects'::regclass), 'Storage object RLS is enabled');
select ok(exists (select 1 from pg_constraint where conrelid = 'public.maintenance_records'::regclass and contype = 'f' and confrelid = 'public.vehicles'::regclass), 'maintenance records reference vehicles');
select ok(exists (select 1 from pg_constraint where conrelid = 'public.service_jobs'::regclass and conname = 'service_jobs_vehicle_fk'), 'legacy service jobs have the target vehicle FK');
select ok(exists (select 1 from pg_trigger where tgrelid = 'public.service_quotes'::regclass and tgname = 'service_quote_locks_open_request' and not tgisinternal and tgfoid = 'public.lock_open_request_before_quote()'::regprocedure), 'quote authorization lock trigger is installed');
select ok((select p.prosecdef and exists (select 1 from unnest(p.proconfig) cfg where cfg like 'search_path=%') and pg_get_functiondef(p.oid) ilike '%for share%' from pg_proc p where p.oid = 'public.lock_open_request_before_quote()'::regprocedure), 'quote authorization lock uses SECURITY DEFINER, fixed search_path, and FOR SHARE membership locks');

-- No client privileges on the old-identity bridge.
select ok(not has_table_privilege('authenticated', 'public.legacy_identity_mappings', 'select'), 'clients cannot read legacy identity mappings');
select ok(not has_table_privilege('authenticated', 'public.legacy_identity_mappings', 'insert'), 'clients cannot insert legacy identity mappings');
select ok(not has_table_privilege('authenticated', 'public.legacy_identity_mappings', 'update'), 'clients cannot update legacy identity mappings');
select ok(not has_table_privilege('authenticated', 'public.legacy_identity_mappings', 'delete'), 'clients cannot delete legacy identity mappings');
select ok(not has_table_privilege('authenticated', 'public.business_invitation_settings', 'select'), 'clients cannot read invitation TTL settings');
select ok(not has_table_privilege('authenticated', 'public.business_invitation_settings', 'update'), 'clients cannot alter invitation TTL settings');

-- Private bucket flags, size caps and MIME allowlists are part of the contract.
select ok(not (select public from storage.buckets where id = 'sanai360-vehicle-documents'), 'vehicle documents bucket is private');
select ok(not (select public from storage.buckets where id = 'sanai360-service-request-media'), 'request media bucket is private');
select ok(not (select public from storage.buckets where id = 'sanai360-service-media'), 'service media bucket is private');
select ok(not (select public from storage.buckets where id = 'sanai360-business-documents'), 'business documents bucket is private');
select is((select file_size_limit::bigint from storage.buckets where id = 'sanai360-vehicle-documents'), 15728640::bigint, 'vehicle bucket has a 15 MiB limit');
select is((select file_size_limit::bigint from storage.buckets where id = 'sanai360-service-request-media'), 26214400::bigint, 'request media bucket has a 25 MiB limit');
select is((select file_size_limit::bigint from storage.buckets where id = 'sanai360-service-media'), 26214400::bigint, 'service media bucket has a 25 MiB limit');
select is((select file_size_limit::bigint from storage.buckets where id = 'sanai360-business-documents'), 15728640::bigint, 'business documents bucket has a 15 MiB limit');
select ok((select allowed_mime_types @> array['application/pdf','image/jpeg','image/png','image/webp'] and cardinality(allowed_mime_types) = 4 from storage.buckets where id = 'sanai360-vehicle-documents'), 'vehicle bucket allows only the intended four MIME types');
select ok((select allowed_mime_types @> array['image/jpeg','image/png','image/webp','video/mp4'] and cardinality(allowed_mime_types) = 4 from storage.buckets where id = 'sanai360-service-request-media'), 'request media bucket has the intended MIME allowlist');
select ok((select allowed_mime_types @> array['application/pdf','image/jpeg','image/png','image/webp','video/mp4'] and cardinality(allowed_mime_types) = 5 from storage.buckets where id = 'sanai360-service-media'), 'service media bucket has the intended MIME allowlist');
select ok((select allowed_mime_types @> array['application/pdf','image/jpeg','image/png','image/webp'] and cardinality(allowed_mime_types) = 4 from storage.buckets where id = 'sanai360-business-documents'), 'business bucket has the intended MIME allowlist');

-- Deterministic fixtures. legal_name belongs to business_private_details,
-- not businesses. Explicit IDs plus this outer rollback make the test rerunnable.
insert into auth.users(id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data)
values
  ('10000000-0000-0000-0000-000000000001', 'authenticated', 'authenticated', 'target-a@example.test', '', now(), '{"provider":"email","providers":["email"]}', '{"first_name":"Test A","last_name":"User","phone":"+905550000001"}'),
  ('10000000-0000-0000-0000-000000000002', 'authenticated', 'authenticated', 'target-b@example.test', '', now(), '{"provider":"email","providers":["email"]}', '{"first_name":"Test B"}'),
  ('10000000-0000-0000-0000-000000000003', 'authenticated', 'authenticated', 'target-c@example.test', '', now(), '{"provider":"email","providers":["email"]}', '{"first_name":"Test C"}'),
  ('10000000-0000-0000-0000-000000000004', 'authenticated', 'authenticated', 'target-d@example.test', '', now(), '{"provider":"email","providers":["email"]}', '{"first_name":"Test D"}')
on conflict (id) do update set email = excluded.email, raw_user_meta_data = excluded.raw_user_meta_data;

insert into public.businesses(id, display_name, address, status, created_by)
values
  ('20000000-0000-0000-0000-000000000001', 'Test Business A', 'Test Address A', 'active', '10000000-0000-0000-0000-000000000001'),
  ('20000000-0000-0000-0000-000000000002', 'Test Business C', 'Test Address C', 'active', '10000000-0000-0000-0000-000000000003'),
  ('20000000-0000-0000-0000-000000000003', 'Test Business D', 'Test Address D', 'active', '10000000-0000-0000-0000-000000000001')
on conflict (id) do update set display_name = excluded.display_name, address = excluded.address, status = excluded.status, created_by = excluded.created_by;
insert into public.business_private_details(business_id, legal_name, phone, email)
values
  ('20000000-0000-0000-0000-000000000001', 'Test Legal A', '5550000001', 'business-a@example.test'),
  ('20000000-0000-0000-0000-000000000002', 'Test Legal C', '5550000003', 'business-c@example.test'),
  ('20000000-0000-0000-0000-000000000003', 'Test Legal D', '5550000004', 'business-d@example.test')
on conflict (business_id) do update set legal_name = excluded.legal_name, phone = excluded.phone, email = excluded.email;
insert into public.business_members(business_id, user_id, role, status, expires_at, invitation_cancelled_at)
values
  ('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'owner', 'active', null, null),
  ('20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000003', 'owner', 'active', null, null),
  ('20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000002', 'mechanic', 'active', now() - interval '1 day', null),
  ('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000004', 'staff', 'active', null, null),
  ('20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000003', 'staff', 'invited', now() - interval '1 second', null),
  ('20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000001', 'owner', 'active', null, null)
on conflict (business_id, user_id) do update set role = excluded.role, status = excluded.status,
  expires_at = excluded.expires_at, invitation_cancelled_at = excluded.invitation_cancelled_at;
select ok(not exists (select 1 from public.business_members where status = 'invited' and invitation_cancelled_at is null and expires_at is null), 'every active pending invitation has an expiry after the legacy backfill');

insert into public.vehicles(id, owner_id, brand, model, mileage)
values
  ('30000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'Test', 'A', 1000),
  ('30000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000002', 'Test', 'B', 2000)
on conflict (id) do update set owner_id = excluded.owner_id, brand = excluded.brand, model = excluded.model, mileage = excluded.mileage;
insert into public.maintenance_records(id, vehicle_id, category, serviced_at, mileage, description)
values
  ('40000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', 'oil', now(), 900, 'A oil change'),
  ('40000000-0000-0000-0000-000000000002', '30000000-0000-0000-0000-000000000002', 'oil', now(), 1800, 'B oil change')
on conflict (id) do update set vehicle_id = excluded.vehicle_id, category = excluded.category, mileage = excluded.mileage, description = excluded.description;
insert into public.vehicle_documents(id, vehicle_id, document_type, storage_path, file_name, content_type, size_bytes, uploaded_by)
values
  ('50000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', 'invoice', '10000000-0000-0000-0000-000000000001/30000000-0000-0000-0000-000000000001/invoice.pdf', 'invoice.pdf', 'application/pdf', 100, '10000000-0000-0000-0000-000000000001'),
  ('50000000-0000-0000-0000-000000000002', '30000000-0000-0000-0000-000000000002', 'invoice', '10000000-0000-0000-0000-000000000002/30000000-0000-0000-0000-000000000002/invoice.pdf', 'invoice.pdf', 'application/pdf', 100, '10000000-0000-0000-0000-000000000002')
on conflict (id) do update set vehicle_id = excluded.vehicle_id, storage_path = excluded.storage_path, uploaded_by = excluded.uploaded_by;

insert into public.service_categories(id, name, description, is_active)
values ('60000000-0000-0000-0000-000000000001', 'Test Category', 'Fixture category', true)
on conflict (id) do update set name = excluded.name, is_active = excluded.is_active;
insert into public.mechanic_profiles(id, user_id, display_name, is_active, is_verified)
values
  ('70000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000002', 'Mechanic B', true, true),
  ('70000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000003', 'Mechanic C', true, true)
on conflict (id) do update set user_id = excluded.user_id, display_name = excluded.display_name, is_active = true, is_verified = true;
insert into public.service_requests(id, customer_id, vehicle_id, category_id, description, status)
values
  ('80000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', '60000000-0000-0000-0000-000000000001', 'A service request', 'submitted'),
  ('80000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000002', '30000000-0000-0000-0000-000000000002', '60000000-0000-0000-0000-000000000001', 'B draft request', 'draft'),
  ('80000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', '60000000-0000-0000-0000-000000000001', 'A request for server match creation', 'submitted'),
  ('80000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', '60000000-0000-0000-0000-000000000001', 'A unmatched request for RLS test', 'submitted')
on conflict (id) do update set customer_id = excluded.customer_id, vehicle_id = excluded.vehicle_id, category_id = excluded.category_id, description = excluded.description, status = excluded.status;
insert into public.service_request_business_matches(request_id, business_id)
values ('80000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001')
on conflict (request_id, business_id) do nothing;
insert into public.service_jobs(id, customer_id, vehicle_id, business_id, vehicle_label, business_name, status, mechanic_profile_id)
values
  ('90000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001', 'Test A', 'Test Business A', 'approval_required', '70000000-0000-0000-0000-000000000002'),
  ('90000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000002', '30000000-0000-0000-0000-000000000002', '20000000-0000-0000-0000-000000000002', 'Test B', 'Test Business C', 'service_approved', '70000000-0000-0000-0000-000000000003')
on conflict (id) do update set customer_id = excluded.customer_id, vehicle_id = excluded.vehicle_id, business_id = excluded.business_id, status = excluded.status, mechanic_profile_id = excluded.mechanic_profile_id;
insert into public.service_job_approvals(id, service_job_id, requested_by, description, additional_cost, status)
values ('91000000-0000-0000-0000-000000000001', '90000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002', 'Additional part', 100, 'pending')
on conflict (id) do update set status = excluded.status, decided_by = null, decided_at = null;
insert into public.conversations(id, service_job_id, created_by)
values
  ('a0000000-0000-0000-0000-000000000001', '90000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001'),
  ('a0000000-0000-0000-0000-000000000002', '90000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000002')
on conflict (id) do update set service_job_id = excluded.service_job_id, created_by = excluded.created_by;
insert into public.conversation_members(conversation_id, user_id)
values
  ('a0000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001'),
  ('a0000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002'),
  ('a0000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000002'),
  ('a0000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000003')
on conflict (conversation_id, user_id) do nothing;
insert into public.messages(id, conversation_id, sender_id, body)
values ('b0000000-0000-0000-0000-000000000001', 'a0000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'A/B private message')
on conflict (id) do update set conversation_id = excluded.conversation_id, sender_id = excluded.sender_id, body = excluded.body;
insert into public.notifications(id, user_id, notification_type, title, body)
values ('b1000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'service', 'A title', 'A body')
on conflict (id) do update set user_id = excluded.user_id, title = excluded.title, body = excluded.body, read_at = null;
insert into public.partner_service_notifications(id, user_id, title, body)
values ('b2000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'Partner title', 'Partner body')
on conflict (id) do update set user_id = excluded.user_id, title = excluded.title, body = excluded.body, read_at = null;
insert into storage.objects(bucket_id, name, owner_id, metadata)
values
  ('sanai360-vehicle-documents', '10000000-0000-0000-0000-000000000001/30000000-0000-0000-0000-000000000001/invoice.pdf', '10000000-0000-0000-0000-000000000001', '{"mimetype":"application/pdf"}'::jsonb),
  ('sanai360-vehicle-documents', '10000000-0000-0000-0000-000000000002/30000000-0000-0000-0000-000000000002/invoice.pdf', '10000000-0000-0000-0000-000000000002', '{"mimetype":"application/pdf"}'::jsonb),
  ('sanai360-business-documents', '20000000-0000-0000-0000-000000000001/license.pdf', '10000000-0000-0000-0000-000000000001', '{"mimetype":"application/pdf"}'::jsonb)
on conflict do nothing;

-- Anonymous role must not see protected rows or private object metadata.
set local role anon;
select set_config('request.jwt.claim.sub', '', true);
select ok(case when has_table_privilege('anon', 'public.vehicles', 'select') then (select count(*) = 0 from public.vehicles) else true end, 'anonymous role cannot read vehicle rows');
select ok(case when has_table_privilege('anon', 'public.profiles', 'select') then (select count(*) = 0 from public.profiles) else true end, 'anonymous role cannot read user profiles');
select ok(case when has_table_privilege('anon', 'storage.objects', 'select') then (select count(*) = 0 from storage.objects where bucket_id in ('sanai360-vehicle-documents','sanai360-service-request-media','sanai360-service-media','sanai360-business-documents')) else true end, 'anonymous role cannot read private Storage objects');
reset role;

-- A's own profile, vehicles, maintenance, documents, business and requests.
set local role authenticated;
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select is(current_user::text, 'authenticated', 'authorization checks execute as authenticated');
select ok(not (select rolsuper or rolbypassrls from pg_roles where rolname = current_user), 'authenticated test role is neither superuser nor BYPASSRLS');
select is((select count(*)::integer from public.profiles where id = auth.uid()), 1, 'A can read their own profile');
select is((select concat_ws('|', first_name, last_name, phone) from public.profiles where id = auth.uid()), 'Test A|User|+905550000001', 'Auth metadata initializes the private profile fields');
update public.profiles set first_name = 'A Updated' where id = auth.uid();
select is((select first_name from public.profiles where id = auth.uid()), 'A Updated', 'A can update allowed fields on their own profile');
select is((select count(*)::integer from public.profiles where id = '10000000-0000-0000-0000-000000000002'), 0, 'A cannot read B profile');
update public.profiles set first_name = 'Unauthorized' where id = '10000000-0000-0000-0000-000000000002';
reset role;
select is((select first_name from public.profiles where id = '10000000-0000-0000-0000-000000000002'), 'Test B', 'A cannot modify B profile');
set local role authenticated;
select is((select count(*)::integer from public.user_roles where user_id = auth.uid()), 1, 'new user has exactly one default role');
select is((select count(*)::integer from public.user_roles where user_id = auth.uid() and role = 'customer'), 1, 'default role is customer');
select throws_ok($$insert into public.user_roles(user_id, role) values (auth.uid(), 'admin')$$, '42501', null, 'A cannot self-assign admin role');
select throws_ok($$insert into public.user_roles(user_id, role) values (auth.uid(), 'mechanic')$$, '42501', null, 'A cannot self-assign mechanic role');
select throws_ok($$insert into public.user_roles(user_id, role) values (auth.uid(), 'business_owner')$$, '42501', null, 'A cannot self-assign business_owner role');
select is((select count(*)::integer from public.vehicles where owner_id = auth.uid()), 1, 'A can read A vehicle');
update public.vehicles set mileage = 1100 where id = '30000000-0000-0000-0000-000000000001';
select is((select mileage from public.vehicles where id = '30000000-0000-0000-0000-000000000001'), 1100, 'A can update A vehicle');
select is((select count(*)::integer from public.vehicles where id = '30000000-0000-0000-0000-000000000002'), 0, 'A cannot read B vehicle');
update public.vehicles set mileage = 1 where id = '30000000-0000-0000-0000-000000000002';
reset role;
select is((select mileage from public.vehicles where id = '30000000-0000-0000-0000-000000000002'), 2000, 'A cannot modify B vehicle');
set local role authenticated;
delete from public.vehicles where id = '30000000-0000-0000-0000-000000000002';
reset role;
select is((select count(*)::integer from public.vehicles where id = '30000000-0000-0000-0000-000000000002'), 1, 'A cannot delete B vehicle');
set local role authenticated;
select is((select count(*)::integer from public.maintenance_records where vehicle_id = '30000000-0000-0000-0000-000000000001'), 1, 'A can read maintenance attached to A vehicle');
select is((select count(*)::integer from public.maintenance_records where vehicle_id = '30000000-0000-0000-0000-000000000002'), 0, 'A cannot read maintenance attached to B vehicle');
select throws_ok($$insert into public.maintenance_records(vehicle_id, category, serviced_at, mileage) values ('30000000-0000-0000-0000-000000000002', 'oil', now(), 1)$$, '42501', null, 'A cannot add maintenance to B vehicle');
update public.maintenance_records set description = 'tampered' where id = '40000000-0000-0000-0000-000000000002';
reset role;
select is((select description from public.maintenance_records where id = '40000000-0000-0000-0000-000000000002'), 'B oil change', 'A cannot modify B maintenance record');
set local role authenticated;
select is((select count(*)::integer from public.vehicle_documents where vehicle_id = '30000000-0000-0000-0000-000000000001'), 1, 'A can read A vehicle document metadata');
select is((select count(*)::integer from public.vehicle_documents where vehicle_id = '30000000-0000-0000-0000-000000000002'), 0, 'A cannot read B vehicle document metadata');
select throws_ok($$insert into public.vehicle_documents(vehicle_id, document_type, storage_path, file_name, content_type, size_bytes, uploaded_by) values ('30000000-0000-0000-0000-000000000002', 'invoice', 'bad/path.pdf', 'bad.pdf', 'application/pdf', 10, auth.uid())$$, '42501', null, 'A cannot attach a document to B vehicle');
select is((select count(*)::integer from storage.objects where bucket_id = 'sanai360-vehicle-documents' and name like '10000000-0000-0000-0000-000000000001/%'), 1, 'A can read A private vehicle object');
select is((select count(*)::integer from storage.objects where bucket_id = 'sanai360-vehicle-documents' and name like '10000000-0000-0000-0000-000000000002/%'), 0, 'A cannot read B private vehicle object');
insert into storage.objects(bucket_id, name, owner_id, metadata)
values ('sanai360-service-request-media', '10000000-0000-0000-0000-000000000001/80000000-0000-0000-0000-000000000001/request.jpg', auth.uid(), '{"mimetype":"image/jpeg"}'::jsonb);
select is((select count(*)::integer from storage.objects where bucket_id = 'sanai360-service-request-media' and name like '10000000-0000-0000-0000-000000000001/80000000-0000-0000-0000-000000000001/%'), 1, 'A may upload request media under its own request path');
update storage.objects set metadata = '{"mimetype":"text/plain"}'::jsonb where bucket_id = 'sanai360-vehicle-documents' and name like '10000000-0000-0000-0000-000000000002/%';
reset role;
select is((select metadata from storage.objects where bucket_id = 'sanai360-vehicle-documents' and name like '10000000-0000-0000-0000-000000000002/%'), '{"mimetype":"application/pdf"}'::jsonb, 'A cannot modify B private object');
set local role authenticated;
select throws_ok($$delete from storage.objects where bucket_id = 'sanai360-vehicle-documents' and name like '10000000-0000-0000-0000-000000000002/%'$$, '42501', 'Direct deletion from storage tables is not allowed. Use the Storage API instead.', 'direct SQL cannot delete a private Storage object');
set local role authenticated;
select throws_ok($$insert into storage.objects(bucket_id, name, owner_id, metadata) values ('sanai360-vehicle-documents', '10000000-0000-0000-0000-000000000001/30000000-0000-0000-0000-000000000002/forbidden.pdf', auth.uid(), '{"mimetype":"application/pdf"}'::jsonb)$$, '42501', null, 'A cannot upload under a vehicle path owned by B');
select is((select count(*)::integer from public.businesses where id = '20000000-0000-0000-0000-000000000001'), 1, 'A can read their member business');
select is((select count(*)::integer from public.business_private_details where business_id = '20000000-0000-0000-0000-000000000001'), 1, 'business owner can read private business details');
select throws_ok($$insert into public.business_members(business_id, user_id, role, status) values ('20000000-0000-0000-0000-000000000001', auth.uid(), 'admin', 'active')$$, '42501', null, 'A cannot directly promote themselves to business admin');
select is((select count(*)::integer from public.service_requests where customer_id = auth.uid()), 3, 'A can read only A service requests');
select throws_ok($$select public.accept_business_invitation('20000000-0000-0000-0000-000000000002')$$, 'P0001', 'No pending invitation', 'a user cannot accept an invitation that was never issued');

-- B is not yet a member of business A; public listing data is distinct from private data.
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);
select set_config('request.jwt.claims', '{"sub":"10000000-0000-0000-0000-000000000002","role":"authenticated","business_id":"20000000-0000-0000-0000-000000000001"}', true);
select is((select count(*)::integer from public.businesses where id = '20000000-0000-0000-0000-000000000001'), 1, 'active business listing remains public by design');
select is((select count(*)::integer from public.business_private_details where business_id = '20000000-0000-0000-0000-000000000001'), 0, 'non-member B cannot read private business A details');
select is((select count(*)::integer from public.vehicles where id = '30000000-0000-0000-0000-000000000001'), 0, 'B cannot read A vehicle');
select is((select count(*)::integer from public.maintenance_records where vehicle_id = '30000000-0000-0000-0000-000000000001'), 0, 'B cannot read A maintenance');
select is((select count(*)::integer from public.service_requests where id = '80000000-0000-0000-0000-000000000001'), 0, 'B cannot read A service request');
select is((select count(*)::integer from public.service_request_business_matches where request_id = '80000000-0000-0000-0000-000000000001'), 0, 'B cannot see match data before business membership');
select is((select count(*)::integer from public.service_requests where id = '80000000-0000-0000-0000-000000000004'), 0, 'B cannot see a submitted request before its business is matched');
select is((select count(*)::integer from public.service_jobs where id = '90000000-0000-0000-0000-000000000001'), 0, 'client-supplied business_id claim does not grant access to service jobs');
select throws_ok($$select public.invite_business_member('20000000-0000-0000-0000-000000000001', auth.uid(), 'admin')$$, 'P0001', 'Business administrator access required', 'non-member cannot invite themselves as an administrator');
select is((select count(*)::integer from public.business_members where business_id = '20000000-0000-0000-0000-000000000001' and user_id = auth.uid()), 0, 'B has no business A membership before invitation');
update public.service_requests set description = 'tampered' where id = '80000000-0000-0000-0000-000000000001';
select set_config('request.jwt.claims', '', true);
reset role;
select is((select description from public.service_requests where id = '80000000-0000-0000-0000-000000000001'), 'A service request', 'B non-owner cannot modify A service request');
set local role authenticated;
select throws_ok($$select public.submit_service_request('80000000-0000-0000-0000-000000000001')$$, 'P0001', 'Request cannot be submitted', 'B cannot submit A service request');

-- Invitation is not an active membership until the invited user accepts it.
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select public.invite_business_member('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002', 'mechanic');
select ok((select expires_at > statement_timestamp() and expires_at <= statement_timestamp() + interval '7 days' and invitation_cancelled_at is null from public.business_members where business_id = '20000000-0000-0000-0000-000000000001' and user_id = '10000000-0000-0000-0000-000000000002'), 'new invitation gets a seven-day UTC timestamptz expiry');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000003', true);
select throws_ok($$select public.accept_business_invitation('20000000-0000-0000-0000-000000000001')$$, 'P0001', 'No pending invitation', 'a different user cannot accept B invitation');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);
select ok(not public.is_business_member('20000000-0000-0000-0000-000000000001', array['owner','admin','mechanic']), 'invited B has no business authorization before acceptance');
select is((select count(*)::integer from public.business_private_details where business_id = '20000000-0000-0000-0000-000000000001'), 0, 'invited B cannot read private business details before acceptance');
select public.accept_business_invitation('20000000-0000-0000-0000-000000000001');
select ok(public.is_business_member('20000000-0000-0000-0000-000000000001', array['mechanic']), 'B gains only the invited mechanic role after acceptance');
select is((select count(*)::integer from public.businesses where id = '20000000-0000-0000-0000-000000000001'), 1, 'accepted B can read its member business');
select ok(public.is_business_member('20000000-0000-0000-0000-000000000002', array['mechanic']), 'an already-active membership remains valid even if an invitation expiry timestamp is in the past');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select throws_ok($$select public.invite_business_member('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002', 'mechanic')$$, 'P0001', 'User is already an active business member', 're-inviting an accepted member cannot downgrade their active membership');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);

-- Request matches are server-managed. Verify quote gates under the caller role.
select throws_ok($$insert into public.service_request_business_matches(request_id, business_id) values ('80000000-0000-0000-0000-000000000002', '20000000-0000-0000-0000-000000000001')$$, '42501', null, 'client cannot create or alter a service-request match');
select throws_ok($$select public.create_service_request_match('80000000-0000-0000-0000-000000000003', '20000000-0000-0000-0000-000000000001')$$, '42501', null, 'authenticated client cannot call the server-only matching function');
reset role;
set local role service_role;
select set_config('request.jwt.claim.role', 'service_role', true);
select is(public.create_service_request_match('80000000-0000-0000-0000-000000000003', '20000000-0000-0000-0000-000000000001'), true, 'trusted server can match an open request to an active business');
select is(public.create_service_request_match('80000000-0000-0000-0000-000000000003', '20000000-0000-0000-0000-000000000001'), false, 'repeating the match call is idempotent');
select is((select count(*)::integer from public.service_request_business_matches where request_id = '80000000-0000-0000-0000-000000000003' and business_id = '20000000-0000-0000-0000-000000000001'), 1, 'duplicate match calls leave exactly one relationship');
select throws_ok($$select public.create_service_request_match('80000000-0000-0000-0000-000000000002', '20000000-0000-0000-0000-000000000001')$$, 'P0001', 'Service request is not eligible for matching', 'server cannot match a draft request');
reset role;
set local role authenticated;
select set_config('request.jwt.claim.role', 'authenticated', true);
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);
select throws_ok($$insert into public.service_quotes(request_id, business_id, mechanic_id, amount, status) values ('80000000-0000-0000-0000-000000000002', '20000000-0000-0000-0000-000000000001', '70000000-0000-0000-0000-000000000002', 90, 'offered')$$, 'P0001', 'Service request is not accepting quotes', 'draft request cannot accept a quote');
select throws_ok($$insert into public.service_quotes(request_id, business_id, mechanic_id, amount, status) values ('80000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000002', '70000000-0000-0000-0000-000000000002', 120, 'offered')$$, '42501', null, 'otherwise-authorized business cannot quote an unmatched request');
insert into public.service_quotes(id, request_id, business_id, mechanic_id, amount, description, status)
values ('81000000-0000-0000-0000-000000000002', '80000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001', '70000000-0000-0000-0000-000000000002', 125, 'Matched business quote', 'offered');
select is((select count(*)::integer from public.service_quotes where id = '81000000-0000-0000-0000-000000000002'), 1, 'a member mechanic can submit a quote for a business matched to the request');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select is((select count(*)::integer from public.service_quotes q join public.service_requests r on r.id = q.request_id where r.customer_id = auth.uid()), 1, 'customer A can read its own service quote');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);

-- C is a valid mechanic/business owner for a different business, but cannot quote A's request.
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000003', true);
select throws_ok($$insert into public.service_quotes(request_id, business_id, mechanic_id, amount, status) values ('80000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001', '70000000-0000-0000-0000-000000000002', 120, 'offered')$$, '42501', null, 'non-member cannot submit a quote for another business');
select is((select count(*)::integer from public.service_quotes where id = '81000000-0000-0000-0000-000000000002'), 0, 'unrelated user cannot read customer A quote');
select is((select count(*)::integer from public.conversations where id = 'a0000000-0000-0000-0000-000000000001'), 0, 'non-participant C cannot read A/B conversation');
select is((select count(*)::integer from public.messages where conversation_id = 'a0000000-0000-0000-0000-000000000001'), 0, 'non-participant C cannot read A/B messages');
select throws_ok($$insert into public.messages(conversation_id, sender_id, body) values ('a0000000-0000-0000-0000-000000000001', auth.uid(), 'not allowed')$$, '42501', null, 'non-participant C cannot send to A/B conversation');
select is((select count(*)::integer from public.service_job_approvals where service_job_id = '90000000-0000-0000-0000-000000000001'), 0, 'non-customer C cannot read job A approvals');
select throws_ok($$select public.decide_service_job_approval('91000000-0000-0000-0000-000000000001', true)$$, 'P0001', 'Approval is not pending for this customer', 'non-customer cannot decide a customer approval');
select is((select count(*)::integer from storage.objects where bucket_id = 'sanai360-business-documents' and name like '20000000-0000-0000-0000-000000000001/%'), 0, 'non-member C cannot read business A documents');
select throws_ok($$insert into storage.objects(bucket_id, name, owner_id, metadata) values ('sanai360-service-media', '20000000-0000-0000-0000-000000000001/90000000-0000-0000-0000-000000000001/unauthorized.jpg', auth.uid(), '{"mimetype":"image/jpeg"}'::jsonb)$$, '42501', null, 'C cannot upload media to a service job owned by business A');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000004', true);
select throws_ok($$insert into public.service_quotes(request_id, business_id, mechanic_id, amount, status) values ('80000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001', '70000000-0000-0000-0000-000000000002', 130, 'offered')$$, '42501', null, 'active staff role without quote authority cannot submit a quote');

-- Expiry, cancellation, cross-user acceptance, and safe re-invitation.
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000003', true);
select throws_ok($$select public.accept_business_invitation('20000000-0000-0000-0000-000000000003')$$, 'P0001', 'No pending invitation', 'expired invitation cannot be accepted');
select is((select status from public.business_members where business_id = '20000000-0000-0000-0000-000000000003' and user_id = auth.uid()), 'invited', 'expired invitation remains recorded for audit rather than being deleted');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select public.invite_business_member('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000003', 'staff');
select public.cancel_business_invitation('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000003');
select ok((select invitation_cancelled_at is not null from public.business_members where business_id = '20000000-0000-0000-0000-000000000001' and user_id = '10000000-0000-0000-0000-000000000003'), 'cancellation marks the pending invitation without deleting membership history');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000003', true);
select throws_ok($$select public.accept_business_invitation('20000000-0000-0000-0000-000000000001')$$, 'P0001', 'No pending invitation', 'cancelled invitation cannot be accepted');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select public.invite_business_member('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000003', 'staff');
select ok((select invitation_cancelled_at is null and expires_at > statement_timestamp() from public.business_members where business_id = '20000000-0000-0000-0000-000000000001' and user_id = '10000000-0000-0000-0000-000000000003'), 're-invitation clears cancellation and issues a fresh expiry');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000003', true);
select public.accept_business_invitation('20000000-0000-0000-0000-000000000001');
select ok(public.is_business_member('20000000-0000-0000-0000-000000000001', array['staff']), 're-invited user becomes active only after acceptance');

-- Member B can access business work, but cannot change quote price/status or owner-only documents.
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);
select is((select count(*)::integer from public.service_request_business_matches where request_id = '80000000-0000-0000-0000-000000000001'), 1, 'matched business mechanic can read its own match');
select is((select count(*)::integer from public.service_requests where id = '80000000-0000-0000-0000-000000000001'), 1, 'matched business member can read the matched request');
select is((select count(*)::integer from public.service_requests where id = '80000000-0000-0000-0000-000000000004'), 0, 'business member cannot read an unmatched request');
select is((select count(*)::integer from public.messages where conversation_id = 'a0000000-0000-0000-0000-000000000001'), 1, 'conversation participant B can read its messages');
select throws_ok($$update public.service_quotes set amount = 1, status = 'withdrawn' where id = '81000000-0000-0000-0000-000000000002'$$, '42501', null, 'client cannot mutate quote price or status directly');
select is((select count(*)::integer from storage.objects where bucket_id = 'sanai360-business-documents' and name like '20000000-0000-0000-0000-000000000001/%'), 0, 'mechanic B cannot read owner/admin-only business documents');

-- Customer A can decide the approval and read its own conversation, but not another job's conversation.
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select is((select count(*)::integer from public.conversations where id = 'a0000000-0000-0000-0000-000000000001'), 1, 'conversation participant A can read its conversation');
select is((select count(*)::integer from public.conversations where id = 'a0000000-0000-0000-0000-000000000002'), 0, 'A cannot read a different service job conversation');
select throws_ok($$insert into public.messages(conversation_id, sender_id, body) values ('a0000000-0000-0000-0000-000000000002', auth.uid(), 'cross-job')$$, '42501', null, 'A cannot send to a different service job conversation');
select throws_ok($$select public.create_service_conversation('90000000-0000-0000-0000-000000000002')$$, 'P0001', 'Service-job membership required', 'A cannot create a conversation for another customer service job');
select throws_ok($$update public.service_job_approvals set status = 'approved' where id = '91000000-0000-0000-0000-000000000001'$$, '42501', null, 'customer cannot mutate approval rows outside the decision RPC');
select public.decide_service_job_approval('91000000-0000-0000-0000-000000000001', true);
select is((select status from public.service_job_approvals where id = '91000000-0000-0000-0000-000000000001'), 'approved', 'customer can decide their own pending extra-work approval');
select is((select count(*)::integer from storage.objects where bucket_id = 'sanai360-business-documents' and name like '20000000-0000-0000-0000-000000000001/%'), 1, 'business owner can read its own private business document');

-- Notification ACL, service-tracking RPC boundary, indexes, and the empty-slot check.
select ok((select relrowsecurity from pg_class where oid = 'public.notifications'::regclass), 'notifications RLS is enabled');
select ok((select relrowsecurity from pg_class where oid = 'public.partner_service_notifications'::regclass), 'partner notifications RLS is enabled');
select is((select count(*)::integer from pg_policies where schemaname = 'public' and tablename = 'notifications' and cmd = 'ALL'), 0, 'notifications has no FOR ALL policy');
select is((select count(*)::integer from pg_policies where schemaname = 'public' and tablename = 'partner_service_notifications' and cmd = 'ALL'), 0, 'partner notifications has no FOR ALL policy');
select is((select count(*)::integer from pg_policies where schemaname = 'public' and tablename = 'notifications' and cmd = 'INSERT'), 0, 'notifications has no INSERT policy');
select is((select count(*)::integer from pg_policies where schemaname = 'public' and tablename = 'notifications' and cmd = 'DELETE'), 0, 'notifications has no DELETE policy');
select is((select count(*)::integer from pg_policies where schemaname = 'public' and tablename = 'partner_service_notifications' and cmd = 'INSERT'), 0, 'partner notifications has no INSERT policy');
select ok(has_table_privilege('authenticated', 'public.notifications', 'select'), 'authenticated can select notifications');
select ok(not has_table_privilege('authenticated', 'public.notifications', 'insert'), 'authenticated cannot insert notifications');
select ok(not has_table_privilege('authenticated', 'public.notifications', 'delete'), 'authenticated cannot delete notifications');
select ok(has_column_privilege('authenticated', 'public.notifications', 'read_at', 'update'), 'authenticated can update only notification read_at');
select ok(not has_column_privilege('authenticated', 'public.notifications', 'title', 'update'), 'authenticated cannot update notification title');
select ok(not has_column_privilege('authenticated', 'public.notifications', 'body', 'update'), 'authenticated cannot update notification body');
select ok(not has_table_privilege('anon', 'public.notifications', 'select'), 'anon cannot select notifications');
select ok(not has_table_privilege('public', 'public.notifications', 'select'), 'public cannot select notifications');
select ok(has_table_privilege('authenticated', 'public.partner_service_notifications', 'select'), 'authenticated can select partner notifications');
select ok(not has_table_privilege('authenticated', 'public.partner_service_notifications', 'insert'), 'authenticated cannot insert partner notifications');
select ok(has_column_privilege('authenticated', 'public.partner_service_notifications', 'read_at', 'update'), 'authenticated can update partner notification read_at');
select ok(not has_column_privilege('authenticated', 'public.partner_service_notifications', 'title', 'update'), 'authenticated cannot update partner notification title');
select ok(has_table_privilege('service_role', 'public.notifications', 'insert'), 'service_role retains notification management insert');
select ok(has_table_privilege('service_role', 'public.partner_service_notifications', 'delete'), 'service_role retains partner notification management delete');
select has_index('public', 'partner_service_notifications', 'partner_service_notifications_user_unread_idx', 'partner unread notifications are indexed');
select has_index('public', 'service_jobs', 'service_jobs_customer_updated_idx', 'customer service jobs are indexed');
select has_index('public', 'service_jobs', 'service_jobs_business_status_idx', 'business service jobs are indexed by status');
select has_index('public', 'service_job_status_history', 'service_job_status_history_job_created_idx', 'status history is indexed');
select has_index('public', 'service_job_approvals', 'service_job_approvals_job_status_idx', 'job approvals are indexed');
select has_index('public', 'service_delivery_records', 'service_delivery_records_customer_idx', 'delivery records are indexed by customer');
select ok(exists (select 1 from pg_constraint where conname = 'car_wash_reservations_slot_nonempty' and conrelid = 'public.car_wash_reservations'::regclass and contype = 'c'), 'empty car-wash slots are rejected by a check constraint');
select ok(exists (select 1 from pg_constraint where conname = 'car_wash_reservations_slot_nonempty' and conrelid = 'public.car_wash_reservations'::regclass and not convalidated), 'empty-slot check is NOT VALID and does not claim old rows were scanned');
select ok(not exists (select 1 from pg_constraint where conrelid = 'public.valet_assignments'::regclass and contype = 'c' and pg_get_constraintdef(oid) ilike '%towing_request_id%' and pg_get_constraintdef(oid) ilike '%inspection_request_id%'), 'no exact-one valet parent constraint was added');
select ok((select p.prosecdef and exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) cfg where cfg in ('search_path=', 'search_path=""')) from pg_proc p where p.oid = 'public.advance_service_job(uuid,text,text)'::regprocedure), 'advance_service_job is SECURITY DEFINER with a fixed search_path');
select ok((select p.prosecdef and exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) cfg where cfg in ('search_path=', 'search_path=""')) from pg_proc p where p.oid = 'public.confirm_service_delivery(uuid)'::regprocedure), 'confirm_service_delivery is SECURITY DEFINER with a fixed search_path');
select ok((select p.prosecdef and exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) cfg where cfg in ('search_path=', 'search_path=""')) from pg_proc p where p.oid = 'public.decide_service_job_approval(uuid,boolean)'::regprocedure), 'decide_service_job_approval is SECURITY DEFINER with a fixed search_path');
select ok(has_function_privilege('authenticated', 'public.advance_service_job(uuid,text,text)', 'execute'), 'authenticated can execute advance_service_job');
select ok(not has_function_privilege('anon', 'public.advance_service_job(uuid,text,text)', 'execute'), 'anon cannot execute advance_service_job');
select ok(not has_function_privilege('public', 'public.advance_service_job(uuid,text,text)', 'execute'), 'public cannot execute advance_service_job');
select ok(has_function_privilege('authenticated', 'public.confirm_service_delivery(uuid)', 'execute'), 'authenticated can execute confirm_service_delivery');
select ok(not has_function_privilege('anon', 'public.confirm_service_delivery(uuid)', 'execute'), 'anon cannot execute confirm_service_delivery');
select ok(has_function_privilege('authenticated', 'public.decide_service_job_approval(uuid,boolean)', 'execute'), 'authenticated can execute decide_service_job_approval');
select ok(not has_function_privilege('anon', 'public.decide_service_job_approval(uuid,boolean)', 'execute'), 'anon cannot execute decide_service_job_approval');
select ok(not has_table_privilege('authenticated', 'public.service_jobs', 'update'), 'authenticated cannot update service_jobs directly');
select ok(not has_table_privilege('authenticated', 'public.service_job_status_history', 'insert'), 'authenticated cannot insert status history directly');
select ok(not has_table_privilege('authenticated', 'public.service_delivery_records', 'update'), 'authenticated cannot update delivery records directly');
select ok(exists (select 1 from pg_policies where schemaname = 'storage' and tablename = 'objects' and policyname = 'sanai360_vehicle_documents_read'), 'existing vehicle document object policy was not dropped');
select throws_ok($$update public.notifications set title = 'changed' where id = 'b1000000-0000-0000-0000-000000000001'$$, '42501', null, 'column grant blocks notification title updates');
select throws_ok($$insert into public.notifications(user_id, notification_type, title, body) values (auth.uid(), 'x', 't', 'b')$$, '42501', null, 'authenticated cannot insert a notification row');
select throws_ok($$delete from public.notifications where id = 'b1000000-0000-0000-0000-000000000001'$$, '42501', null, 'authenticated cannot delete a notification row');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000003', true);
select is((select count(*)::integer from public.notifications where id = 'b1000000-0000-0000-0000-000000000001'), 0, 'another user cannot read A notification');
select is((select count(*)::integer from public.partner_service_notifications where id = 'b2000000-0000-0000-0000-000000000001'), 0, 'another user cannot read A partner notification');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select is((select count(*)::integer from public.notifications where id = 'b1000000-0000-0000-0000-000000000001'), 1, 'owner can read own notification');
update public.notifications set read_at = now() where id = 'b1000000-0000-0000-0000-000000000001';
select ok((select read_at is not null from public.notifications where id = 'b1000000-0000-0000-0000-000000000001'), 'owner can mark own notification read');
select throws_ok($$update public.partner_service_notifications set title = 'changed' where id = 'b2000000-0000-0000-0000-000000000001'$$, '42501', null, 'column grant blocks partner notification title updates');
select throws_ok($$update public.service_jobs set status = 'delivered_to_customer' where id = '90000000-0000-0000-0000-000000000001'$$, '42501', null, 'client cannot write service job status directly');
select throws_ok($$insert into public.service_job_status_history(service_job_id, status, actor_id) values ('90000000-0000-0000-0000-000000000001', 'repair_started', auth.uid())$$, '42501', null, 'client cannot append status history directly');
select throws_ok($$update public.service_delivery_records set customer_confirmed = true where service_job_id = '90000000-0000-0000-0000-000000000001'$$, '42501', null, 'client cannot confirm delivery by updating the table');
-- User A owns business A, so the outsider case uses the job of business C.
select throws_ok($$select public.advance_service_job('90000000-0000-0000-0000-000000000002', 'arrived_at_service', 'no')$$, 'P0001', 'Business membership required', 'a non-member cannot advance a business-owned job');
select throws_ok($$select public.confirm_service_delivery('90000000-0000-0000-0000-000000000001')$$, 'P0001', 'Delivery cannot be confirmed by this user', 'customer cannot confirm delivery before the job is ready');

-- Stage 1.9: multi-role profile context, partner onboarding, and private avatars.
insert into auth.users(id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data)
values ('10000000-0000-0000-0000-000000000008', 'authenticated', 'authenticated', 'target-admin@example.test', '', now(), '{}', '{"first_name":"Platform Admin"}')
on conflict (id) do nothing;
insert into public.user_roles(user_id, role)
values ('10000000-0000-0000-0000-000000000008', 'platform_admin')
on conflict (user_id, role) do nothing;
insert into public.partner_role_applications(id, user_id, requested_role, note)
values ('d1000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002', 'mechanic', 'Test application')
on conflict (id) do update set status = 'pending', reviewed_by = null, reviewed_at = null;

select has_table('public', 'partner_role_applications', 'partner role applications table exists');
select ok((select relrowsecurity from pg_class where oid = 'public.partner_role_applications'::regclass), 'partner role applications RLS is enabled');
select ok(not has_table_privilege('authenticated', 'public.partner_role_applications', 'insert'), 'authenticated cannot insert partner_role_applications directly');
select ok(not has_table_privilege('authenticated', 'public.partner_role_applications', 'update'), 'authenticated cannot update partner_role_applications directly');
select ok(not has_column_privilege('authenticated', 'public.profiles', 'active_role', 'update'), 'authenticated cannot update profiles.active_role directly');
select ok(not has_column_privilege('authenticated', 'public.profiles', 'active_business_id', 'update'), 'authenticated cannot update profiles.active_business_id directly');
select ok(not has_table_privilege('authenticated', 'public.user_roles', 'insert'), 'authenticated cannot insert user_roles directly');
select ok(not (select public from storage.buckets where id = 'sanai360-avatars'), 'avatars bucket is private');
select is((select file_size_limit::bigint from storage.buckets where id = 'sanai360-avatars'), 5242880::bigint, 'avatars bucket has a 5 MiB limit');
select ok((select p.prosecdef and exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) cfg where cfg in ('search_path=', 'search_path=""')) from pg_proc p where p.oid = 'public.switch_active_role(text,uuid)'::regprocedure), 'switch_active_role is SECURITY DEFINER with fixed search_path');
select ok((select p.prosecdef and exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) cfg where cfg in ('search_path=', 'search_path=""')) from pg_proc p where p.oid = 'public.get_my_role_contexts()'::regprocedure), 'get_my_role_contexts is SECURITY DEFINER with fixed search_path');
select ok((select p.prosecdef and exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) cfg where cfg in ('search_path=', 'search_path=""')) from pg_proc p where p.oid = 'public.request_partner_role_onboarding(text,uuid,text)'::regprocedure), 'request_partner_role_onboarding is SECURITY DEFINER with fixed search_path');
select ok((select p.prosecdef and exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) cfg where cfg in ('search_path=', 'search_path=""')) from pg_proc p where p.oid = 'public.suspend_business_member(uuid,uuid)'::regprocedure), 'suspend_business_member is SECURITY DEFINER with fixed search_path');
select ok((select p.prosecdef and exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) cfg where cfg in ('search_path=', 'search_path=""')) from pg_proc p where p.oid = 'public.remove_business_member(uuid,uuid)'::regprocedure), 'remove_business_member is SECURITY DEFINER with fixed search_path');
select ok((select p.prosecdef and exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) cfg where cfg in ('search_path=', 'search_path=""')) from pg_proc p where p.oid = 'public.list_business_members(uuid)'::regprocedure), 'business member list is SECURITY DEFINER with fixed search_path');
select ok((select p.prosecdef and exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) cfg where cfg in ('search_path=', 'search_path=""')) from pg_proc p where p.oid = 'public.list_pending_partner_role_applications()'::regprocedure), 'partner application list is SECURITY DEFINER with fixed search_path');
select ok((select p.prosecdef and exists (select 1 from unnest(coalesce(p.proconfig, array[]::text[])) cfg where cfg in ('search_path=', 'search_path=""')) from pg_proc p where p.oid = 'public.decide_partner_role_application(uuid,text)'::regprocedure), 'partner application decision is SECURITY DEFINER with fixed search_path');
select ok(not has_function_privilege('anon', 'public.suspend_business_member(uuid,uuid)', 'execute'), 'anon cannot execute suspend_business_member');
select ok(not has_function_privilege('anon', 'public.remove_business_member(uuid,uuid)', 'execute'), 'anon cannot execute remove_business_member');
select ok(has_function_privilege('authenticated', 'public.suspend_business_member(uuid,uuid)', 'execute'), 'authenticated can invoke guarded suspend_business_member');
select ok(has_function_privilege('authenticated', 'public.remove_business_member(uuid,uuid)', 'execute'), 'authenticated can invoke guarded remove_business_member');
select ok(has_function_privilege('authenticated', 'public.list_business_members(uuid)', 'execute'), 'authenticated can invoke guarded list_business_members');
select ok(has_function_privilege('authenticated', 'public.list_pending_partner_role_applications()', 'execute'), 'authenticated can invoke guarded partner application list');
select ok(has_function_privilege('authenticated', 'public.decide_partner_role_application(uuid,text)', 'execute'), 'authenticated can invoke guarded partner application decision');
select ok(not has_function_privilege('anon', 'public.switch_active_role(text,uuid)', 'execute'), 'anon cannot execute switch_active_role');
select ok(has_function_privilege('authenticated', 'public.switch_active_role(text,uuid)', 'execute'), 'authenticated can execute switch_active_role');
select throws_ok($$update public.profiles set active_role = 'mechanic' where id = auth.uid()$$, '42501', null, 'client cannot update profiles.active_role directly');
select throws_ok($$select public.switch_active_role('mechanic', null)$$, 'P0001', 'Role is not assigned to this user', 'customer cannot switch to an unassigned mechanic role');
select throws_ok($$select public.switch_active_role('business', '20000000-0000-0000-0000-000000000002')$$, 'P0001', 'Active business membership required', 'customer cannot switch into another business');
select is((public.switch_active_role('business', '20000000-0000-0000-0000-000000000001') ->> 'active_role'), 'business', 'business owner can switch active_role to business');


-- Production data flows (202612280002): reviews, quotes, matching, documents,
-- valet handover, towing, car wash, messaging and event notifications.
reset role;
select has_table('public', 'mechanic_reviews', 'mechanic reviews table exists');
select ok((select relrowsecurity from pg_class where oid = 'public.mechanic_reviews'::regclass), 'mechanic_reviews RLS is enabled');
select ok(not has_table_privilege('authenticated', 'public.mechanic_reviews', 'insert'), 'clients cannot insert reviews directly');
select is((select count(*)::integer from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public' and p.proname in (
    'discover_mechanics','list_mechanic_reviews','submit_mechanic_review','get_request_quotes','update_my_mechanic_profile',
    'update_business_listing','submit_service_request_to_businesses','reject_service_quote','list_business_service_requests',
    'list_valet_tasks','claim_valet_request','lock_my_valet_assignment','confirm_pickup','advance_valet_request','confirm_return',
    'acknowledge_vehicle_handover','my_towing_provider_id','list_towing_tasks','submit_towing_offer','get_towing_offers',
    'accept_towing_offer','advance_towing_request','create_car_wash_reservation','list_my_conversations','mark_conversation_read',
    'notify_user','notify_on_event','close_request_on_delivery')
    and p.prosecdef and exists (select 1 from unnest(p.proconfig) c where c in ('search_path=', 'search_path=""'))),
  28, 'every new privileged function is SECURITY DEFINER with an empty search_path');
select is((select count(*)::integer from unnest(array[
    'public.submit_mechanic_review(uuid,integer,text)','public.get_request_quotes(uuid)','public.reject_service_quote(uuid)',
    'public.submit_service_request_to_businesses(uuid,uuid[])','public.list_business_service_requests(uuid)','public.list_valet_tasks()',
    'public.claim_valet_request(uuid)','public.confirm_pickup(uuid,integer,boolean,text,text)','public.confirm_return(uuid,integer,text,text)',
    'public.acknowledge_vehicle_handover(uuid)','public.list_towing_tasks()','public.submit_towing_offer(uuid,numeric,integer)',
    'public.accept_towing_offer(uuid)','public.create_car_wash_reservation(uuid,uuid,timestamptz)','public.list_my_conversations()']) f
  where has_function_privilege('anon', f, 'execute')), 0, 'anon cannot execute any of the new account RPCs');
select is((select count(*)::integer from unnest(array[
    'public.notify_user(uuid,text,text,text,jsonb)','public.notify_on_event()','public.lock_my_valet_assignment(uuid)',
    'public.my_towing_provider_id()','public.close_request_on_delivery()']) f
  where has_function_privilege('authenticated', f, 'execute')), 0, 'clients cannot execute internal helpers');
select is((select count(*)::integer from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public'
  and tablename in ('maintenance_records','mechanic_favorites','service_requests','service_quotes','service_job_approvals',
    'inspection_valet_requests','towing_requests','towing_offers','vehicle_handover_records','notifications','messages')), 11,
  'every table streamed by the client is in the realtime publication');
select ok((select count(*) >= 10 from public.service_categories where is_active), 'reference service categories are available');
select ok(public.is_valid_working_hours('{"mon":{"open":"09:00","close":"18:00"}}'), 'valid working hours are accepted');
select ok(not public.is_valid_working_hours('{"mon":{"open":"18:00","close":"09:00"}}'), 'reversed working hours are rejected');
select ok(public.is_open_at('{}', now()) is null, 'unknown working hours do not produce an open/closed claim');
select ok(public.is_open_at('{"mon":{"open":"09:00","close":"18:00"}}', '2026-12-28 07:00:00+00'), 'opening hours are evaluated in Istanbul time');
select ok(not public.is_open_at('{"mon":{"open":"09:00","close":"18:00"}}', '2026-12-28 15:00:00+00'), 'closing time is exclusive');
select ok(not public.is_open_at('{"mon":{"open":"09:00","close":"18:00"}}', '2026-12-29 07:00:00+00'), 'a missing day is closed');

insert into auth.users(id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data)
values
  ('10000000-0000-0000-0000-000000000005', 'authenticated', 'authenticated', 'target-valet@example.test', '', now(), '{}', '{"first_name":"Valet","last_name":"Driver"}'),
  ('10000000-0000-0000-0000-000000000006', 'authenticated', 'authenticated', 'target-valet2@example.test', '', now(), '{}', '{"first_name":"Other"}'),
  ('10000000-0000-0000-0000-000000000007', 'authenticated', 'authenticated', 'target-tow@example.test', '', now(), '{}', '{"first_name":"Tow"}');
insert into public.user_roles(user_id, role) values
  ('10000000-0000-0000-0000-000000000005', 'valet'),
  ('10000000-0000-0000-0000-000000000006', 'valet'),
  ('10000000-0000-0000-0000-000000000007', 'tow_truck');
insert into public.business_members(business_id, user_id, role, status)
  values ('20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000007', 'staff', 'active');
insert into public.towing_providers(id, business_name, phone, business_id)
  values ('c0000000-0000-0000-0000-000000000001', 'Test Towing', '5550000009', '20000000-0000-0000-0000-000000000003');
insert into public.car_wash_businesses(id, business_name) values ('c1000000-0000-0000-0000-000000000001', 'Test Wash');
insert into public.car_wash_services(id, business_id, name, price, duration_minutes)
  values ('c2000000-0000-0000-0000-000000000001', 'c1000000-0000-0000-0000-000000000001', 'Wash', 300, 60);
insert into public.service_requests(id, customer_id, vehicle_id, category_id, description, status)
  values ('80000000-0000-0000-0000-000000000005', '10000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', '60000000-0000-0000-0000-000000000001', 'A new draft', 'draft');
insert into public.service_request_photos(request_id, storage_path, content_type, size_bytes, uploaded_by)
  values ('80000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000000001/80000000-0000-0000-0000-000000000004/a.jpg', 'image/jpeg', 10, '10000000-0000-0000-0000-000000000001');
insert into public.service_jobs(id, customer_id, vehicle_id, business_id, vehicle_label, business_name, status, mechanic_profile_id)
  values ('90000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001', 'Test A', 'Test Business A', 'delivered_to_customer', '70000000-0000-0000-0000-000000000002');

-- Matching and quote rejection.
set local role authenticated;
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);
select throws_ok($$select public.submit_service_request_to_businesses('80000000-0000-0000-0000-000000000005', array['20000000-0000-0000-0000-000000000001']::uuid[])$$, '42501', null, 'B cannot share A draft request');
select is((select count(*)::integer from public.service_request_photos where request_id = '80000000-0000-0000-0000-000000000004'), 0, 'a matched business cannot read photos of an unmatched request');
select throws_ok($$select public.reject_service_quote('81000000-0000-0000-0000-000000000002')$$, '42501', null, 'the quoting mechanic cannot reject the quote for the customer');
select throws_ok($$select * from public.get_request_quotes('80000000-0000-0000-0000-000000000001')$$, '42501', null, 'only the customer can use the quote read model');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select throws_ok($$select public.submit_service_request_to_businesses('80000000-0000-0000-0000-000000000005', array[]::uuid[])$$, 'P0001', 'Select between 1 and 10 businesses', 'at least one business must be selected');
select throws_ok($$select public.submit_service_request_to_businesses('80000000-0000-0000-0000-000000000005', array['20000000-0000-0000-0000-000000000003']::uuid[])$$, 'P0001', 'Business is not eligible for matching', 'a business without an active mechanic cannot be selected');
select is(public.submit_service_request_to_businesses('80000000-0000-0000-0000-000000000005', array['20000000-0000-0000-0000-000000000001']::uuid[]), 1, 'the customer can share their own draft with a selected business');
select is((select status from public.service_requests where id = '80000000-0000-0000-0000-000000000005'), 'submitted', 'sharing the draft submits it');
select throws_ok($$select public.submit_service_request_to_businesses('80000000-0000-0000-0000-000000000005', array['20000000-0000-0000-0000-000000000001']::uuid[])$$, 'P0001', 'Request cannot be submitted', 'a submitted request cannot be submitted twice');
select is((select mechanic_name || '|' || business_name from public.get_request_quotes('80000000-0000-0000-0000-000000000001')), 'Mechanic B|Test Business A', 'quote cards receive mechanic and business names');
select public.reject_service_quote('81000000-0000-0000-0000-000000000002');
select is((select status from public.service_quotes where id = '81000000-0000-0000-0000-000000000002'), 'rejected', 'the customer can reject an offered quote');
select is((select status from public.service_requests where id = '80000000-0000-0000-0000-000000000001'), 'submitted', 'a request without live offers waits for quotes again');
select throws_ok($$select public.reject_service_quote('81000000-0000-0000-0000-000000000002')$$, 'P0001', 'Quote is not available', 'a rejected quote cannot be rejected again');
select throws_ok($$select public.accept_service_quote('81000000-0000-0000-0000-000000000002')$$, 'P0001', 'Quote is not available', 'a rejected quote cannot be accepted');
select ok(exists (select 1 from public.notifications where user_id = auth.uid() and notification_type = 'quote'), 'the customer is notified about a real quote');
select throws_ok($$select * from public.list_business_service_requests('20000000-0000-0000-0000-000000000002')$$, '42501', null, 'a non-member cannot list requests of a business');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);
select ok(exists (select 1 from public.list_business_service_requests('20000000-0000-0000-0000-000000000001') where id = '80000000-0000-0000-0000-000000000005'), 'the matched mechanic sees the shared request');
select ok(exists (select 1 from public.notifications where user_id = auth.uid() and notification_type = 'request'), 'business members are notified about a shared request');

-- Reviews and discovery.
select throws_ok($$select public.submit_mechanic_review('90000000-0000-0000-0000-000000000003', 5, 'x')$$, '42501', null, 'only the customer of the job can review it');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select throws_ok($$select public.submit_mechanic_review('90000000-0000-0000-0000-000000000001', 5, 'x')$$, 'P0001', 'Only delivered service jobs can be reviewed', 'an unfinished job cannot be reviewed');
select throws_ok($$select public.submit_mechanic_review('90000000-0000-0000-0000-000000000003', 6, 'x')$$, 'P0001', 'Rating must be between 1 and 5', 'rating range is enforced');
select ok(public.submit_mechanic_review('90000000-0000-0000-0000-000000000003', 5, 'first') is not null, 'the customer can review a delivered job');
select public.submit_mechanic_review('90000000-0000-0000-0000-000000000003', 4, 'edited');
select is((select count(*)::integer from public.mechanic_reviews), 1, 'reviewing the same job again edits the review');
set local role anon;
select is((select rating::text || '|' || review_count || '|' || business_name || '|' || address from public.discover_mechanics('70000000-0000-0000-0000-000000000002')), '4.0|1|Test Business A|Test Address A', 'discovery exposes real rating, review count and address');
select is((select reviewer_name from public.list_mechanic_reviews('70000000-0000-0000-0000-000000000002')), 'A Updated U.', 'public reviews show only a shortened reviewer name');
set local role authenticated;
select throws_ok($$select public.update_business_listing('20000000-0000-0000-0000-000000000002', 'x', '{}')$$, '42501', null, 'a non-member cannot edit a business listing');
select throws_ok($$select public.update_my_mechanic_profile('A', null, null, 1)$$, '42501', null, 'a user without a mechanic profile cannot edit one');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);
select public.update_my_mechanic_profile('Mechanic B', 'bio', array['Fren', ' '], 750);
select is((select starting_price::text || '|' || specializations::text from public.discover_mechanics('70000000-0000-0000-0000-000000000002')), '750.00|{Fren}', 'a mechanic can publish a starting price');

-- Vehicle documents.
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select throws_ok($$insert into public.vehicle_documents(vehicle_id, document_type, storage_path, file_name, content_type, size_bytes, uploaded_by) values ('30000000-0000-0000-0000-000000000001', 'photo', '10000000-0000-0000-0000-000000000002/30000000-0000-0000-0000-000000000002/x.jpg', 'x.jpg', 'image/jpeg', 10, auth.uid())$$, '42501', null, 'document metadata cannot point at another user folder');
select throws_ok($$insert into public.vehicle_documents(vehicle_id, document_type, storage_path, file_name, content_type, size_bytes, uploaded_by, maintenance_record_id) values ('30000000-0000-0000-0000-000000000001', 'invoice', '10000000-0000-0000-0000-000000000001/30000000-0000-0000-0000-000000000001/y.jpg', 'y.jpg', 'image/jpeg', 10, auth.uid(), '40000000-0000-0000-0000-000000000002')$$, '42501', null, 'a document cannot be linked to another vehicle maintenance record');
insert into public.vehicle_documents(vehicle_id, document_type, storage_path, file_name, content_type, size_bytes, uploaded_by, maintenance_record_id) values ('30000000-0000-0000-0000-000000000001', 'photo', '10000000-0000-0000-0000-000000000001/30000000-0000-0000-0000-000000000001/z.jpg', 'z.jpg', 'image/jpeg', 10, auth.uid(), '40000000-0000-0000-0000-000000000001');
select is((select count(*)::integer from public.vehicle_documents where document_type = 'photo'), 1, 'the owner can register a vehicle photo');

-- Valet flow.
select throws_ok($$insert into public.inspection_valet_requests(user_id, pickup_address, inspection_center, status) values (auth.uid(), 'a', 'b', 'delivered')$$, '42501', null, 'a customer cannot create an already delivered valet request');
select throws_ok($$insert into public.inspection_valet_requests(user_id, pickup_address, inspection_center, valet_fee) values (auth.uid(), 'a', 'b', 1)$$, '42501', null, 'a customer cannot set the valet fee');
insert into public.inspection_valet_requests(id, user_id, vehicle_id, pickup_address, inspection_center, contact_phone, scheduled_at)
  values ('d0000000-0000-0000-0000-000000000001', auth.uid(), '30000000-0000-0000-0000-000000000001', 'Pickup', 'Center', '5551112233', now() + interval '1 day');
select throws_ok($$select * from public.list_valet_tasks()$$, '42501', null, 'a customer cannot list valet tasks');
select throws_ok($$select public.claim_valet_request('d0000000-0000-0000-0000-000000000001')$$, '42501', null, 'a customer cannot claim a valet request');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000005', true);
select ok((select contact_phone is null and plate is null and not is_mine from public.list_valet_tasks() where id = 'd0000000-0000-0000-0000-000000000001'), 'open valet tasks hide contact details');
select throws_ok($$select public.confirm_pickup('d0000000-0000-0000-0000-000000000001', 1000, true)$$, '42501', null, 'pickup needs an assignment');
select ok(public.claim_valet_request('d0000000-0000-0000-0000-000000000001') is not null, 'a valet can claim an open request');
select is((select contact_phone from public.list_valet_tasks() where id = 'd0000000-0000-0000-0000-000000000001'), '5551112233', 'the assigned valet sees the contact phone');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000006', true);
select throws_ok($$select public.claim_valet_request('d0000000-0000-0000-0000-000000000001')$$, 'P0001', 'Valet request is not available', 'a second valet cannot claim the same request');
select throws_ok($$select public.confirm_pickup('d0000000-0000-0000-0000-000000000001', 1000, true)$$, '42501', null, 'another valet cannot confirm the pickup');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000005', true);
select throws_ok($$select public.confirm_pickup('d0000000-0000-0000-0000-000000000001', 1000, false)$$, 'P0001', 'Key handover is required', 'pickup requires the key');
select throws_ok($$select public.confirm_return('d0000000-0000-0000-0000-000000000001', 1000)$$, 'P0001', 'Invalid valet status transition', 'return cannot precede pickup');
select ok(public.confirm_pickup('d0000000-0000-0000-0000-000000000001', 1100, true, '1/2', 'scratch') is not null, 'the assigned valet can confirm pickup');
select throws_ok($$select public.confirm_pickup('d0000000-0000-0000-0000-000000000001', 1100, true)$$, 'P0001', 'Invalid valet status transition', 'pickup cannot be confirmed twice');
select throws_ok($$select public.advance_valet_request('d0000000-0000-0000-0000-000000000001', 'delivered')$$, 'P0001', 'Invalid valet status transition', 'delivery is only possible through confirm_return');
select public.advance_valet_request('d0000000-0000-0000-0000-000000000001', 'returning');
select throws_ok($$select public.confirm_return('d0000000-0000-0000-0000-000000000001', 1099)$$, 'P0001', 'Mileage is invalid', 'return mileage cannot be below pickup mileage');
select ok(public.confirm_return('d0000000-0000-0000-0000-000000000001', 1120) is not null, 'the assigned valet can confirm the return');
select is((select count(*)::integer from public.vehicle_handover_records where user_id = '10000000-0000-0000-0000-000000000001'), 2, 'both handovers are recorded and readable by the driver');
select throws_ok($$select public.acknowledge_vehicle_handover((select id from public.vehicle_handover_records where handover_type = 'return'))$$, 'P0001', 'Handover record is not pending for this customer', 'the driver cannot countersign for the customer');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select is((select status from public.inspection_valet_requests where id = 'd0000000-0000-0000-0000-000000000001'), 'delivered', 'the customer sees the delivered status');
select public.acknowledge_vehicle_handover((select id from public.vehicle_handover_records where handover_type = 'return'));
select ok((select customer_confirmed and confirmed_at is not null from public.vehicle_handover_records where handover_type = 'return'), 'the customer can countersign the handover');

-- Towing flow.
select throws_ok($$insert into public.towing_requests(user_id, current_address, target_address, status) values (auth.uid(), 'a', 'b', 'completed')$$, '42501', null, 'a customer cannot create a completed towing request');
insert into public.towing_requests(id, user_id, current_address, target_address) values ('e0000000-0000-0000-0000-000000000001', auth.uid(), 'From', 'To');
select throws_ok($$select * from public.list_towing_tasks()$$, '42501', null, 'a customer cannot list towing tasks');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000007', true);
select is((select customer_phone from public.list_towing_tasks() where id = 'e0000000-0000-0000-0000-000000000001'), null, 'the customer phone is hidden before acceptance');
select throws_ok($$select public.advance_towing_request('e0000000-0000-0000-0000-000000000001', 'on_the_way')$$, '42501', null, 'progress needs an accepted offer');
select ok(public.submit_towing_offer('e0000000-0000-0000-0000-000000000001', 900, 30) is not null, 'a towing operator can submit an offer');
select throws_ok($$select public.submit_towing_offer('e0000000-0000-0000-0000-000000000001', 800, 30)$$, 'P0001', 'An offer is already pending', 'one pending offer per provider');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);
select throws_ok($$select * from public.get_towing_offers('e0000000-0000-0000-0000-000000000001')$$, '42501', null, 'another user cannot read towing offers');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select ok((select provider_phone is null from public.get_towing_offers('e0000000-0000-0000-0000-000000000001')), 'provider phone is hidden before acceptance');
select public.accept_towing_offer((select id from public.get_towing_offers('e0000000-0000-0000-0000-000000000001')));
select is((select provider_phone from public.get_towing_offers('e0000000-0000-0000-0000-000000000001')), '5550000009', 'provider phone is visible after acceptance');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000007', true);
select throws_ok($$select public.advance_towing_request('e0000000-0000-0000-0000-000000000001', 'completed')$$, 'P0001', 'Invalid towing status transition', 'towing steps cannot be skipped');
select public.advance_towing_request('e0000000-0000-0000-0000-000000000001', 'on_the_way');
select is((select status from public.list_towing_tasks() where id = 'e0000000-0000-0000-0000-000000000001'), 'on_the_way', 'the accepted provider can advance the request');

-- Car wash, messaging and notification preferences.
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select throws_ok($$insert into public.car_wash_reservations(user_id, business_id, service_id, scheduled_slot, total_price) values (auth.uid(), 'c1000000-0000-0000-0000-000000000001', 'c2000000-0000-0000-0000-000000000001', tstzrange(now(), now() + interval '1 hour'), 1)$$, '42501', null, 'the client cannot choose its own car-wash price');
select throws_ok($$select public.create_car_wash_reservation('c2000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000002', now() + interval '1 day')$$, '42501', null, 'a reservation needs an owned vehicle');
select ok(public.create_car_wash_reservation('c2000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', now() + interval '1 day') is not null, 'the customer can reserve a car wash');
select is((select total_price from public.car_wash_reservations), 300::numeric, 'the reservation price comes from the service row');
select throws_ok($$select public.create_car_wash_reservation('c2000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', now() + interval '1 day')$$, 'P0001', 'Reservation slot is not available', 'overlapping reservations are rejected');
insert into public.messages(conversation_id, sender_id, body) values ('a0000000-0000-0000-0000-000000000001', auth.uid(), 'new message');
insert into public.messages(conversation_id, sender_id, body) values ('a0000000-0000-0000-0000-000000000001', auth.uid(), 'second message');
select throws_ok($$select public.mark_conversation_read('a0000000-0000-0000-0000-000000000002')$$, '42501', null, 'a non-member cannot mark a conversation read');
select is((select count(*)::integer from public.list_my_conversations()), 1, 'A lists only its own conversation');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);
select ok((select unread_count >= 2 from public.list_my_conversations() where id = 'a0000000-0000-0000-0000-000000000001'), 'the peer sees unread messages');
select is((select count(*)::integer from public.notifications where notification_type = 'message'), 1, 'unread messages produce one notification per conversation');
reset role;
select public.notify_user('10000000-0000-0000-0000-000000000003', 'quote', 't', 'b', '{}');
update public.profiles set notification_preferences = '{"quote_offers": false}' where id = '10000000-0000-0000-0000-000000000003';
select public.notify_user('10000000-0000-0000-0000-000000000003', 'quote', 't', 'b', '{}');
select is((select count(*)::integer from public.notifications where user_id = '10000000-0000-0000-0000-000000000003' and notification_type = 'quote'), 1, 'disabled notification preferences are honored');

select set_config('app.skip_notifications', 'on', true);
select public.notify_user('10000000-0000-0000-0000-000000000003', 'message', 't', 'import', '{}');
select set_config('app.skip_notifications', '', true);
select is((select count(*)::integer from public.notifications where body = 'import'), 0, 'a legacy import can run without notifying users');
select ok(not has_column_privilege('authenticated', 'public.profiles', 'notification_preferences', 'update'), 'authenticated cannot update notification_preferences directly');
select ok(not has_function_privilege('anon', 'public.update_my_notification_preferences(jsonb)', 'execute'), 'anon cannot call update_my_notification_preferences');
set local role authenticated;
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000003', true);
select throws_ok($$update public.profiles set notification_preferences = '{}' where id = auth.uid()$$, '42501', null, 'a direct preference update is rejected');
select is(public.update_my_notification_preferences('{"marketing": true}') ->> 'marketing', 'true', 'a user can change an own preference');
select is((select notification_preferences ->> 'quote_offers' from public.profiles where id = auth.uid()), 'false', 'preferences that were not sent stay unchanged');
select throws_ok($$select public.update_my_notification_preferences('{"active_role": true}')$$, '22023', null, 'unknown preference keys are rejected');
select throws_ok($$select public.update_my_notification_preferences('{"marketing": "yes"}')$$, '22023', null, 'non-boolean preferences are rejected');
reset role;
select is((select count(*)::integer from public.profiles where notification_preferences ->> 'marketing' = 'true'), 1, 'no other profile was changed');

set local role authenticated;
select throws_ok($$select public.suspend_business_member('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000004')$$, 'P0001', 'Business administrator access required', 'non-admin business member cannot suspend a teammate');
select throws_ok($$select public.remove_business_member('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000004')$$, 'P0001', 'Business administrator access required', 'non-admin business member cannot remove a teammate');
select throws_ok($$select public.list_business_members('20000000-0000-0000-0000-000000000001')$$, 'P0001', 'Business administrator access required', 'non-admin business member cannot list a team');
select throws_ok($$select public.decide_partner_role_application('d1000000-0000-0000-0000-000000000001', 'approved')$$, 'P0001', 'Platform administrator access required', 'non-admin cannot approve a partner application');
select throws_ok($$select public.list_pending_partner_role_applications()$$, 'P0001', 'Platform administrator access required', 'non-admin cannot list partner applications');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000008', true);
select is(jsonb_array_length(public.list_pending_partner_role_applications()), 1, 'platform admin can list pending applications');
select lives_ok($$select public.decide_partner_role_application('d1000000-0000-0000-0000-000000000001', 'approved')$$, 'platform admin can approve a partner application');
reset role;
select is((select status from public.partner_role_applications where id = 'd1000000-0000-0000-0000-000000000001'), 'approved', 'approval marks the application approved');
select ok(exists (select 1 from public.user_roles where user_id = '10000000-0000-0000-0000-000000000002' and role = 'mechanic'), 'approval grants the requested role');
set local role authenticated;
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select is(jsonb_array_length(public.list_business_members('20000000-0000-0000-0000-000000000001')), 2, 'business owner can list business members');
select lives_ok($$select public.suspend_business_member('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000004')$$, 'business owner can suspend a non-owner member');
select is((select status from public.business_members where business_id = '20000000-0000-0000-0000-000000000001' and user_id = '10000000-0000-0000-0000-000000000004'), 'suspended', 'suspension updates member status');
select throws_ok($$select public.remove_business_member('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001')$$, 'P0001', 'You cannot remove your own membership', 'business owner cannot remove own membership');
select lives_ok($$select public.remove_business_member('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000004')$$, 'business owner can remove a suspended member');
select is((select count(*)::integer from public.business_members where business_id = '20000000-0000-0000-0000-000000000001' and user_id = '10000000-0000-0000-0000-000000000004'), 0, 'removed member no longer has membership');
reset role;

select * from finish();
rollback;
