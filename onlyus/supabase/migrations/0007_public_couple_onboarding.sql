-- Public couple onboarding. Apply after migrations 0001..0006.
-- Existing conversation rows and memberships are preserved; auth signup no longer
-- implies membership. Shared-data authorization remains conversation membership.

-- Remove the legacy global signup/approval restrictions without deleting data.
drop trigger if exists approved_users_max2 on public.approved_users;
drop function if exists public.enforce_two_approved();
drop trigger if exists auth_users_gate on auth.users;
drop function if exists public.gate_auth_signup();
drop index if exists public.conversations_single;

-- is_approved is retained because earlier policies reference it, but is no longer
-- an approval-list gate. It means only that the request has an authenticated UID.
create or replace function public.is_approved()
returns boolean language sql stable security definer set search_path = '' as $$
  select (select auth.uid()) is not null
$$;

-- A user can belong to at most one conversation. The existing (conversation_id,
-- user_id) primary key remains; this index also prevents concurrent cross-couple joins.
create unique index if not exists conversation_members_one_couple_per_user
  on public.conversation_members (user_id);

alter table public.conversations
  add column if not exists status text not null default 'active',
  add column if not exists created_by uuid references auth.users(id) on delete set null;
alter table public.conversations
  drop constraint if exists conversations_status_check;
alter table public.conversations
  add constraint conversations_status_check check (status in ('pending','active'));

-- The existing hardening guard makes conversation identity/creation metadata
-- immutable. Permit only the intended onboarding state transition here.
create or replace function public.guard_conversation_update()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if pg_catalog.current_setting('request.jwt.claim.role', true) = 'service_role'
     or ((select auth.uid()) is null and current_user in ('postgres', 'supabase_admin')) then
    return new;
  end if;
  if new.id is distinct from old.id
     or new.created_at is distinct from old.created_at
     or new.created_by is distinct from old.created_by
     or (new.status is distinct from old.status
         and not (old.status = 'pending' and new.status = 'active')) then
    raise exception 'Only disappearing_seconds and onboarding activation may be modified on conversations';
  end if;
  return new;
end;
$$;

-- Lock the parent conversation before capacity check so simultaneous invite
-- acceptances cannot exceed the existing two-member ceiling.
create or replace function public.enforce_two_members()
returns trigger language plpgsql security definer set search_path = '' as $$
declare current_count integer;
begin
  perform 1 from public.conversations where id = new.conversation_id for update;
  select count(*) into current_count from public.conversation_members
    where conversation_id = new.conversation_id;
  if current_count >= 2 then
    raise exception 'A conversation has exactly two members';
  end if;
  return new;
end;
$$;

-- New identities get only private profile/preferences rows; no conversation is
-- created or joined. Preserve approved_users linkage when a matching legacy row exists.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
declare display_name_value text;
begin
  update public.approved_users set user_id = new.id
    where email = lower(new.email) and (user_id is null or user_id = new.id);
  display_name_value := nullif(pg_catalog.btrim(new.raw_user_meta_data ->> 'display_name'), '');
  if display_name_value is null then display_name_value := 'New member'; end if;
  display_name_value := pg_catalog.left(display_name_value, 40);
  insert into public.profiles (id, display_name) values (new.id, display_name_value)
    on conflict (id) do nothing;
  insert into public.notification_preferences (user_id) values (new.id)
    on conflict (user_id) do nothing;
  return new;
end;
$$;

-- Unpaired users can read their own profile; paired users may read profiles of
-- members sharing their conversation. Existing update policy is unchanged.
drop policy if exists profiles_read on public.profiles;
create policy profiles_read on public.profiles for select to authenticated using (
  id = (select auth.uid())
  or exists (
    select 1 from public.conversation_members mine
    join public.conversation_members theirs on theirs.conversation_id = mine.conversation_id
    where mine.user_id = (select auth.uid()) and theirs.user_id = profiles.id
  )
);

-- The digest is the only persisted invite credential. No direct client access is granted.
create table if not exists public.couple_invites (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  created_by uuid not null references auth.users(id) on delete cascade,
  token_hash bytea not null unique,
  expires_at timestamptz not null,
  accepted_by uuid references auth.users(id) on delete set null,
  accepted_at timestamptz,
  revoked_at timestamptz,
  created_at timestamptz not null default now(),
  constraint couple_invites_hash_len check (octet_length(token_hash) = 32)
);
alter table public.couple_invites enable row level security;
revoke all on table public.couple_invites from public, anon, authenticated;

create or replace function public.create_couple_invite()
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  uid uuid := (select auth.uid());
  cid uuid;
  raw_code text;
  expiry timestamptz := pg_catalog.now() + interval '7 days';
begin
  if uid is null then raise exception 'Authentication required'; end if;
  -- Serialize concurrent create/reissue requests for the same account.
  perform 1 from auth.users where id = uid for update;
  select cm.conversation_id into cid
    from public.conversation_members cm
    join public.conversations c on c.id = cm.conversation_id
    where cm.user_id = uid and c.created_by = uid and c.status = 'pending'
      and (select count(*) from public.conversation_members members
           where members.conversation_id = cm.conversation_id) = 1
    limit 1;
  if cid is null then
    if exists (select 1 from public.conversation_members where user_id = uid) then
      raise exception 'User already belongs to a couple';
    end if;
    insert into public.conversations (status, created_by) values ('pending', uid) returning id into cid;
    insert into public.conversation_members (conversation_id, user_id) values (cid, uid);
  else
    update public.couple_invites set revoked_at = pg_catalog.now()
      where conversation_id = cid and accepted_at is null and revoked_at is null;
  end if;
  raw_code := pg_catalog.encode(extensions.gen_random_bytes(32), 'hex');
  insert into public.couple_invites (conversation_id, created_by, token_hash, expires_at)
    values (cid, uid, extensions.digest(raw_code, 'sha256'), expiry);
  return pg_catalog.jsonb_build_object('conversation_id', cid, 'invite_code', raw_code, 'expires_at', expiry);
end;
$$;

create or replace function public.join_couple(p_invite_code text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  uid uuid := (select auth.uid());
  invite_row public.couple_invites%rowtype;
  member_total integer;
begin
  if uid is null then raise exception 'Authentication required'; end if;
  if p_invite_code is null or p_invite_code !~ '^[0-9a-fA-F]{64}$' then
    raise exception 'Invalid invite';
  end if;
  select * into invite_row from public.couple_invites
    where token_hash = extensions.digest(p_invite_code, 'sha256') for update;
  if not found then raise exception 'Invalid invite'; end if;
  if invite_row.created_by = uid then raise exception 'Invite must be accepted by a different user'; end if;
  if invite_row.accepted_at is not null or invite_row.revoked_at is not null then
    raise exception 'Invite is no longer available';
  end if;
  if invite_row.expires_at <= pg_catalog.now() then raise exception 'Invite has expired'; end if;
  if exists (select 1 from public.conversation_members where user_id = uid) then
    raise exception 'User already belongs to a couple';
  end if;
  perform 1 from public.conversations where id = invite_row.conversation_id for update;
  select count(*) into member_total from public.conversation_members
    where conversation_id = invite_row.conversation_id;
  if member_total >= 2 then raise exception 'Couple is full'; end if;
  insert into public.conversation_members (conversation_id, user_id)
    values (invite_row.conversation_id, uid);
  update public.couple_invites set accepted_by = uid, accepted_at = pg_catalog.now()
    where id = invite_row.id;
  update public.conversations set status = 'active'
    where id = invite_row.conversation_id;
  return invite_row.conversation_id;
end;
$$;

create or replace function public.get_current_couple()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare uid uuid := (select auth.uid()); result jsonb;
begin
  if uid is null then raise exception 'Authentication required'; end if;
  select pg_catalog.jsonb_build_object(
    'conversation_id', c.id,
    'member_count', (select count(*) from public.conversation_members cm where cm.conversation_id = c.id),
    'user_id', uid,
    'partner_user_id', (select partner.user_id from public.conversation_members partner
                        where partner.conversation_id = c.id and partner.user_id <> uid limit 1),
    'status', c.status
  ) into result
  from public.conversation_members mine
  join public.conversations c on c.id = mine.conversation_id
  where mine.user_id = uid
  limit 1;
  return result;
end;
$$;

revoke all on function public.create_couple_invite() from public, anon;
revoke all on function public.join_couple(text) from public, anon;
revoke all on function public.get_current_couple() from public, anon;
grant execute on function public.create_couple_invite() to authenticated;
grant execute on function public.join_couple(text) to authenticated;
grant execute on function public.get_current_couple() to authenticated;
