-- The previous policies used an unqualified conversation_id reference inside
-- a subquery that also reads conversation_members. PostgreSQL resolved both
-- sides to cm.conversation_id, making the predicate true for any membership.
-- Qualify the outer messages row so reads and sends require membership in the
-- exact conversation.

drop policy if exists messages_member_read on public.messages;
create policy messages_member_read on public.messages
  for select to authenticated
  using (exists (
    select 1
    from public.conversation_members cm
    where cm.conversation_id = public.messages.conversation_id
      and cm.user_id = auth.uid()
  ));

drop policy if exists messages_member_insert on public.messages;
create policy messages_member_insert on public.messages
  for insert to authenticated
  with check (
    sender_id = auth.uid()
    and exists (
      select 1
      from public.conversation_members cm
      where cm.conversation_id = public.messages.conversation_id
        and cm.user_id = auth.uid()
    )
  );
