-- Run with Supabase CLI: supabase test db
-- Security regression checks for the SECURITY DEFINER party-room functions.
begin;

select plan(4);

select ok(
  exists (
    select 1 from pg_proc
    where oid = 'public.is_party_room_member(uuid)'::regprocedure
      and proconfig @> ARRAY['search_path=""']
  ),
  'membership helper pins an empty search_path'
);

select ok(
  exists (
    select 1 from pg_proc
    where oid = 'public.create_party_room(text,integer,boolean,text)'::regprocedure
      and proconfig @> ARRAY['search_path=""']
  ),
  'create RPC pins an empty search_path'
);

select ok(
  exists (
    select 1 from pg_proc
    where oid = 'public.join_party_room(uuid,text)'::regprocedure
      and proconfig @> ARRAY['search_path=""']
  ),
  'join RPC pins an empty search_path'
);

select ok(
  exists (
    select 1 from pg_proc
    where oid = 'public.leave_party_room(uuid)'::regprocedure
      and proconfig @> ARRAY['search_path=""']
  ),
  'leave RPC pins an empty search_path'
);

select * from finish();
rollback;
