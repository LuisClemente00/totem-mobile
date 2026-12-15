-- Latency-compensated capture race.
-- Attempts are collected briefly and resolved by corrected server-clock timestamp.
create table if not exists public.capture_attempts (
  id uuid primary key default gen_random_uuid(),
  game_id uuid not null references public.games(id) on delete cascade,
  room_id uuid not null references public.rooms(id) on delete cascade,
  player_id uuid not null references auth.users(id) on delete cascade,
  client_attempt_id uuid not null,
  estimated_server_at timestamptz not null,
  server_received_at timestamptz not null default clock_timestamp(),
  estimated_rtt_ms integer not null default 0,
  created_at timestamptz not null default clock_timestamp(),
  unique (game_id, player_id, client_attempt_id)
);
create index if not exists capture_attempts_game_time_idx on public.capture_attempts(game_id, estimated_server_at);
alter table public.capture_attempts enable row level security;
revoke all on public.capture_attempts from anon, authenticated;

-- Full function definitions are deployed to Supabase in this migration:
-- capture_clock_sync(), submit_capture_attempt(...), resolve_capture_attempts(...).
