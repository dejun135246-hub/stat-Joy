-- StarJoy party-room storage for the existing REST API PostgreSQL database.
-- This is intentionally separate from Supabase Auth: the current API owns users and sessions.
CREATE TABLE IF NOT EXISTS party_rooms (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name VARCHAR(40) NOT NULL CHECK (char_length(btrim(name)) BETWEEN 1 AND 40),
  is_public BOOLEAN NOT NULL DEFAULT true,
  capacity SMALLINT NOT NULL DEFAULT 8 CHECK (capacity BETWEEN 2 AND 12),
  status VARCHAR(16) NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'closed')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS party_room_secrets (
  room_id UUID PRIMARY KEY REFERENCES party_rooms(id) ON DELETE CASCADE,
  password_hash TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS party_room_members (
  room_id UUID NOT NULL REFERENCES party_rooms(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  seat_no SMALLINT NOT NULL CHECK (seat_no BETWEEN 1 AND 12),
  role VARCHAR(16) NOT NULL DEFAULT 'member' CHECK (role IN ('host', 'member')),
  joined_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (room_id, user_id),
  UNIQUE (room_id, seat_no)
);

CREATE INDEX IF NOT EXISTS party_rooms_discovery_idx
  ON party_rooms (status, is_public, created_at DESC);
CREATE INDEX IF NOT EXISTS party_room_members_user_idx
  ON party_room_members (user_id, joined_at DESC);
CREATE INDEX IF NOT EXISTS party_room_members_room_idx
  ON party_room_members (room_id, joined_at ASC);
