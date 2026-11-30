-- Multi-couple onboarding assertions for migration 0007.
-- Prerequisites: apply migrations 0001..0007 to a disposable Supabase-compatible
-- PostgreSQL database with auth.uid(), auth.users, pgcrypto (extensions schema),
-- and the roles/permissions used by Supabase. Run as a database owner. This script
-- creates synthetic auth users inside a transaction and rolls everything back.
-- It does not connect to or mutate any live project.
begin;

do $$
declare
  u1 uuid := 'd1000000-0000-4000-8000-000000000001';
  u2 uuid := 'd1000000-0000-4000-8000-000000000002';
  u3 uuid := 'd1000000-0000-4000-8000-000000000003';
  u4 uuid := 'd1000000-0000-4000-8000-000000000004';
  u5 uuid := 'd1000000-0000-4000-8000-000000000005';
  c1 uuid; c2 uuid; c3 uuid;
  code1 text; old_code1 text; code2 text; code3 text;
  expiry timestamptz;
  payload jsonb;
  failed boolean;
  n integer;
begin
  -- UUIDs intentionally reserved for this rollback-only test.
  insert into auth.users (id, aud, role, email, encrypted_password, email_confirmed_at,
                          raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
  values
    (u1,'authenticated','authenticated','onboard-test-u1@example.invalid','',now(),'{}','{"display_name":"U1"}',now(),now()),
    (u2,'authenticated','authenticated','onboard-test-u2@example.invalid','',now(),'{}','{"display_name":"U2"}',now(),now()),
    (u3,'authenticated','authenticated','onboard-test-u3@example.invalid','',now(),'{}','{"display_name":"U3"}',now(),now()),
    (u4,'authenticated','authenticated','onboard-test-u4@example.invalid','',now(),'{}','{"display_name":"U4"}',now(),now());

  if (select count(*) from profiles where id in (u1,u2,u3,u4)) <> 4 then
    raise exception 'Signup trigger did not create all profiles';
  end if;
  if (select count(*) from conversation_members where user_id in (u1,u2,u3,u4)) <> 0 then
    raise exception 'Signup trigger unexpectedly joined a conversation';
  end if;

  -- Creator 1 starts couple 1; creator 3 independently starts couple 2.
  perform set_config('request.jwt.claims', jsonb_build_object('sub',u1,'role','authenticated')::text,true);
  payload := public.create_couple_invite();
  c1 := (payload->>'conversation_id')::uuid; code1 := payload->>'invite_code';
  old_code1 := code1;
  expiry := (payload->>'expires_at')::timestamptz;
  if expiry <= now() or expiry > now() + interval '7 days' + interval '1 minute' then
    raise exception 'Invite expiry is not approximately seven days';
  end if;
  if not exists (select 1 from public.couple_invites where conversation_id=c1
                 and token_hash=extensions.digest(code1,'sha256')) then
    raise exception 'Invite digest was not stored';
  end if;
  payload := public.create_couple_invite();
  if (payload->>'conversation_id')::uuid <> c1 or payload->>'invite_code' = old_code1 then
    raise exception 'Replacement invite did not reuse the pending couple with a new code';
  end if;
  code1 := payload->>'invite_code';
  if not exists (select 1 from public.couple_invites where conversation_id=c1
                 and token_hash=extensions.digest(old_code1,'sha256') and revoked_at is not null) then
    raise exception 'Replaced invite was not revoked';
  end if;
  if exists (select 1 from public.couple_invites where token_hash=convert_to(code1,'UTF8')) then
    raise exception 'Raw invite code appears to be stored';
  end if;

  perform set_config('request.jwt.claims', jsonb_build_object('sub',u3,'role','authenticated')::text,true);
  payload := public.create_couple_invite();
  c2 := (payload->>'conversation_id')::uuid; code2 := payload->>'invite_code';
  if c1 = c2 or (select count(*) from public.conversations where id in (c1,c2)) <> 2 then
    raise exception 'Independent users did not create independent couples';
  end if;

  -- Same-user redemption is forbidden; correct partner joins, and replay is rejected.
  perform set_config('request.jwt.claims', jsonb_build_object('sub',u1,'role','authenticated')::text,true);
  failed := false;
  begin perform public.join_couple(old_code1); exception when others then failed := true; end;
  if not failed then raise exception 'Superseded invite was accepted'; end if;
  failed := false;
  begin perform public.join_couple(code1); exception when others then failed := true; end;
  if not failed then raise exception 'Creator redeemed their own invite'; end if;

  perform set_config('request.jwt.claims', jsonb_build_object('sub',u2,'role','authenticated')::text,true);
  if public.join_couple(code1) <> c1 then raise exception 'Invite joined the wrong conversation'; end if;
  payload := public.get_current_couple();
  if payload->>'user_id' <> u2::text or payload->>'partner_user_id' <> u1::text then
    raise exception 'Current couple did not return authenticated member identities';
  end if;
  failed := false;
  begin perform public.join_couple(code1); exception when others then failed := true; end;
  if not failed then raise exception 'Reused invite was accepted'; end if;

  -- Cross-couple join attempt for an already paired member is rejected.
  failed := false;
  begin perform public.join_couple(code2); exception when others then failed := true; end;
  if not failed then raise exception 'Paired user joined a second couple'; end if;

  -- A third distinct user can fill couple 2. Expired/revoked invites must fail.
  perform set_config('request.jwt.claims', jsonb_build_object('sub',u4,'role','authenticated')::text,true);
  if public.join_couple(code2) <> c2 then raise exception 'Second couple join failed'; end if;
  if (public.get_current_couple()->>'member_count')::integer <> 2 then
    raise exception 'Couple member count is incorrect';
  end if;
  failed := false;
  begin perform public.join_couple(code2); exception when others then failed := true; end;
  if not failed then raise exception 'Full couple accepted another member'; end if;

  -- A second valid token confirms capacity failure independently of replay checks.
  insert into auth.users (id,aud,role,email,encrypted_password,email_confirmed_at,
    raw_app_meta_data,raw_user_meta_data,created_at,updated_at)
  values (u5,'authenticated','authenticated','onboard-test-u5@example.invalid','',now(),'{}','{}',now(),now());
  insert into public.couple_invites (conversation_id,created_by,token_hash,expires_at)
  values (c2,u3,extensions.digest(repeat('a',64),'sha256'),now()+interval '7 days');
  perform set_config('request.jwt.claims', jsonb_build_object('sub',u5,'role','authenticated')::text,true);
  failed := false;
  begin perform public.join_couple(repeat('a',64)); exception when others then failed := true; end;
  if not failed then raise exception 'Valid invite joined a full couple'; end if;

  -- Manufacture an expired invite in a test-only conversation for u3's separate spare;
  -- instead revoke existing unused invite after creating one as fresh user (u1 is paired,
  -- so use a temporary fifth identity).
  declare u6 uuid := 'd1000000-0000-4000-8000-000000000006'; begin
    insert into auth.users (id,aud,role,email,encrypted_password,email_confirmed_at,
      raw_app_meta_data,raw_user_meta_data,created_at,updated_at)
    values (u6,'authenticated','authenticated','onboard-test-u6@example.invalid','',now(),'{}','{}',now(),now());
    perform set_config('request.jwt.claims', jsonb_build_object('sub',u6,'role','authenticated')::text,true);
    perform set_config('request.jwt.claims', jsonb_build_object('sub',u6,'role','authenticated')::text,true);
    payload := public.create_couple_invite();
    c3 := (payload->>'conversation_id')::uuid; code3 := payload->>'invite_code';
    update public.couple_invites set expires_at = now() - interval '1 second'
      where conversation_id = c3;
    failed := false;
    begin perform public.join_couple(code3); exception when others then failed := true; end;
    if not failed then raise exception 'Expired invite was accepted'; end if;
    update public.couple_invites set expires_at = now() + interval '7 days', revoked_at=now()
      where conversation_id = c3;
    failed := false;
    begin perform public.join_couple(code3); exception when others then failed := true; end;
    if not failed then raise exception 'Revoked invite was accepted'; end if;
  end;

  -- Profiles: authenticated own profile before pairing, and only shared-couple
  -- profiles thereafter. Exercise RLS under authenticated role.
  reset role;
  perform set_config('request.jwt.claims', jsonb_build_object('sub',u5,'role','authenticated')::text,true);
  set local role authenticated;
  select count(*) into n from public.profiles where id=u5;
  if n <> 1 then raise exception 'Unpaired user cannot read own profile'; end if;
  select count(*) into n from public.profiles where id in (u1,u2,u3,u4);
  if n <> 0 then raise exception 'Unpaired user can read other profiles'; end if;
  select count(*) into n from public.conversations;
  if n <> 0 then raise exception 'Unpaired stranger can read conversations'; end if;
  select count(*) into n from public.conversation_members;
  if n <> 0 then raise exception 'Unpaired stranger can read memberships'; end if;
  reset role;
  perform set_config('request.jwt.claims', jsonb_build_object('sub',u1,'role','authenticated')::text,true);
  set local role authenticated;
  select count(*) into n from public.conversations where id=c2;
  if n <> 0 then raise exception 'Member of couple 1 can read couple 2 conversation'; end if;
  select count(*) into n from public.profiles where id in (u3,u4);
  if n <> 0 then raise exception 'Member of couple 1 can read couple 2 profiles'; end if;
  reset role;

  -- Database-level concurrency invariants: one-member-per-user unique index and
  -- serialized parent-row capacity trigger. True simultaneous-session scheduling
  -- is not reproducible in a single transaction; integration CI should race two
  -- join_couple calls with one invite and confirm exactly one succeeds.
  if not exists (select 1 from pg_indexes where schemaname='public'
    and indexname='conversation_members_one_couple_per_user' and indexdef ilike '%UNIQUE%') then
    raise exception 'Missing one-couple-per-user unique index';
  end if;
  if (select count(*) from public.conversation_members where conversation_id=c1) <> 2
     or (select count(*) from public.conversation_members where conversation_id=c2) <> 2 then
    raise exception 'Two-member invariant failed';
  end if;

  raise notice 'Multi-couple onboarding assertions passed (concurrent-session race requires integration CI).';
end;
$$;
rollback;
