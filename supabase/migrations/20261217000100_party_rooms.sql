-- StarJoy: secure party-room foundation.
-- Voice media transport is intentionally separate; this migration manages room state and membership only.

create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;

create table if not exists public.party_rooms (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (char_length(trim(name)) between 1 and 40),
  is_public boolean not null default true,
  capacity integer not null default 8 check (capacity between 2 and 12),
  status text not null default 'open' check (status in ('open', 'closed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.party_room_secrets (
  room_id uuid primary key references public.party_rooms(id) on delete cascade,
  password_digest text not null
);

create table if not exists public.party_room_members (
  room_id uuid not null references public.party_rooms(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  seat_no integer not null check (seat_no between 1 and 12),
  role text not null default 'member' check (role in ('host', 'member')),
  joined_at timestamptz not null default now(),
  primary key (room_id, user_id),
  unique (room_id, seat_no)
);

create index if not exists party_rooms_discovery_idx
  on public.party_rooms (status, is_public, created_at desc);
create index if not exists party_room_members_user_idx
  on public.party_room_members (user_id, joined_at desc);

alter table public.party_rooms enable row level security;
alter table public.party_room_secrets enable row level security;
alter table public.party_room_members enable row level security;

drop policy if exists "Public rooms and own rooms are visible" on public.party_rooms;
create policy "Public rooms and own rooms are visible"
on public.party_rooms for select to authenticated
using (
  (status = 'open' and is_public = true)
  or owner_id = (select auth.uid())
  or exists (
    select 1 from public.party_room_members m
    where m.room_id = id and m.user_id = (select auth.uid())
  )
);

-- SECURITY DEFINER avoids recursive evaluation of the membership table's RLS policy.
create or replace function public.is_party_room_member(p_room_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.party_room_members m
    where m.room_id = p_room_id
      and m.user_id = (select auth.uid())
  );
$$;

revoke all on function public.is_party_room_member(uuid) from public;
grant execute on function public.is_party_room_member(uuid) to authenticated;

drop policy if exists "Room roster visible to room members" on public.party_room_members;
create policy "Room roster visible to room members"
on public.party_room_members for select to authenticated
using (public.is_party_room_member(room_id));

-- No client-side policies are granted on party_room_secrets.
-- All writes and password checks go through the RPCs below.

create or replace function public.create_party_room(
  p_name text,
  p_capacity integer default 8,
  p_is_public boolean default true,
  p_password text default null
)
returns uuid
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_user_id uuid := auth.uid();
  v_room_id uuid;
begin
  if v_user_id is null then
    raise exception 'authentication_required';
  end if;
  if p_name is null or char_length(trim(p_name)) not between 1 and 40 then
    raise exception 'invalid_room_name';
  end if;
  if p_capacity is null or p_capacity not between 2 and 12 then
    raise exception 'invalid_capacity';
  end if;
  if p_is_public = false and coalesce(length(p_password), 0) < 4 then
    raise exception 'private_room_password_required';
  end if;
  if p_password is not null and length(p_password) > 72 then
    raise exception 'password_too_long';
  end if;

  insert into public.party_rooms (owner_id, name, is_public, capacity)
  values (v_user_id, trim(p_name), p_is_public, p_capacity)
  returning id into v_room_id;

  insert into public.party_room_members (room_id, user_id, seat_no, role)
  values (v_room_id, v_user_id, 1, 'host');

  if not p_is_public then
    insert into public.party_room_secrets (room_id, password_digest)
    values (v_room_id, extensions.crypt(p_password, extensions.gen_salt('bf')));
  end if;

  return v_room_id;
end;
$$;

create or replace function public.join_party_room(
  p_room_id uuid,
  p_password text default null
)
returns integer
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_user_id uuid := auth.uid();
  v_room public.party_rooms%rowtype;
  v_digest text;
  v_seat integer;
begin
  if v_user_id is null then
    raise exception 'authentication_required';
  end if;

  select * into v_room
  from public.party_rooms
  where id = p_room_id
  for update;

  if not found or v_room.status <> 'open' then
    raise exception 'room_unavailable';
  end if;

  if not v_room.is_public then
    select password_digest into v_digest
    from public.party_room_secrets
    where room_id = p_room_id;
    if v_digest is null or p_password is null
       or extensions.crypt(p_password, v_digest) <> v_digest then
      raise exception 'invalid_room_password';
    end if;
  end if;

  select seat_no into v_seat
  from public.party_room_members
  where room_id = p_room_id and user_id = v_user_id;

  if found then
    return v_seat;
  end if;

  select coalesce(max(seat_no), 0) + 1 into v_seat
  from public.party_room_members
  where room_id = p_room_id;

  if v_seat > v_room.capacity then
    raise exception 'room_full';
  end if;

  insert into public.party_room_members (room_id, user_id, seat_no, role)
  values (p_room_id, v_user_id, v_seat, 'member');

  update public.party_rooms set updated_at = now() where id = p_room_id;
  return v_seat;
end;
$$;

create or replace function public.leave_party_room(p_room_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_role text;
begin
  if v_user_id is null then
    raise exception 'authentication_required';
  end if;

  select role into v_role
  from public.party_room_members
  where room_id = p_room_id and user_id = v_user_id
  for update;

  if v_role is null then
    return;
  end if;

  delete from public.party_room_members
  where room_id = p_room_id and user_id = v_user_id;

  if v_role = 'host' then
    update public.party_rooms set status = 'closed', updated_at = now()
    where id = p_room_id;
  else
    update public.party_rooms set updated_at = now()
    where id = p_room_id;
  end if;
end;
$$;

revoke all on function public.create_party_room(text, integer, boolean, text) from public;
revoke all on function public.join_party_room(uuid, text) from public;
revoke all on function public.leave_party_room(uuid) from public;
grant execute on function public.create_party_room(text, integer, boolean, text) to authenticated;
grant execute on function public.join_party_room(uuid, text) to authenticated;
grant execute on function public.leave_party_room(uuid) to authenticated;
