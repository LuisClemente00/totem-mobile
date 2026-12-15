-- TOTEM latency-compensated capture race.
-- The matching database migration is applied to project cjhxibpncszxkvoinxae.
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
create index if not exists capture_attempts_game_time_idx
  on public.capture_attempts(game_id, estimated_server_at);
alter table public.capture_attempts enable row level security;
revoke all on public.capture_attempts from anon, authenticated;

create or replace function private.capture_clock_sync()
returns timestamptz language sql security definer set search_path = ''
as $$ select clock_timestamp(); $$;
create or replace function public.capture_clock_sync()
returns timestamptz language sql security invoker set search_path = ''
as $$ select private.capture_clock_sync(); $$;
revoke all on function private.capture_clock_sync() from public, anon, authenticated;
grant execute on function private.capture_clock_sync() to authenticated;
revoke all on function public.capture_clock_sync() from public, anon;
grant execute on function public.capture_clock_sync() to authenticated;

create or replace function private.submit_capture_attempt(
  p_game_id uuid, p_client_attempt_id uuid default gen_random_uuid(),
  p_estimated_server_at timestamptz default null, p_estimated_rtt_ms integer default 0
)
returns table(accepted boolean, server_received_at timestamptz, reason text, resolution_pending boolean)
language plpgsql security definer set search_path = ''
as $$
declare
  v_game public.games%rowtype;
  v_uid uuid := auth.uid();
  v_now timestamptz := clock_timestamp();
  v_rtt integer := greatest(0, least(coalesce(p_estimated_rtt_ms,0), 500));
begin
  if v_uid is null then raise exception 'authentication_required'; end if;
  select * into v_game from public.games where id=p_game_id for update;
  if not found or not private.is_room_member(v_game.room_id) then raise exception 'not_room_member'; end if;
  if v_game.status <> 'active' or not v_game.active_duel then
    return query select false,v_now,'no_active_duel'::text,false; return;
  end if;
  if not (coalesce(v_game.state->'eligible_user_ids','[]'::jsonb) @> jsonb_build_array(v_uid::text)) then
    return query select false,v_now,'not_eligible'::text,false; return;
  end if;
  if p_client_attempt_id is null or p_estimated_server_at is null then
    return query select false,v_now,'missing_timing_data'::text,false; return;
  end if;
  if p_estimated_server_at < v_now - make_interval(secs => (v_rtt::numeric / 2000.0 + 0.08)::double precision)
     or p_estimated_server_at > v_now + interval '80 milliseconds' then
    return query select false,v_now,'timing_out_of_bounds'::text,false; return;
  end if;
  insert into public.capture_attempts(game_id,room_id,player_id,client_attempt_id,estimated_server_at,server_received_at,estimated_rtt_ms)
  values(p_game_id,v_game.room_id,v_uid,p_client_attempt_id,p_estimated_server_at,v_now,v_rtt)
  on conflict (game_id,player_id,client_attempt_id) do nothing;
  if not found then return query select false,v_now,'duplicate_attempt'::text,false; return; end if;
  insert into public.game_events(game_id,room_id,actor_user_id,event_type,payload,server_received_at)
  values(p_game_id,v_game.room_id,v_uid,'capture_attempt',
    jsonb_build_object('client_attempt_id',p_client_attempt_id,'estimated_server_at',p_estimated_server_at,'estimated_rtt_ms',v_rtt),v_now);
  return query select true,v_now,'attempt_recorded'::text,true;
end;
$$;
create or replace function public.submit_capture_attempt(
  p_game_id uuid, p_client_attempt_id uuid default gen_random_uuid(),
  p_estimated_server_at timestamptz default null, p_estimated_rtt_ms integer default 0
)
returns table(accepted boolean, server_received_at timestamptz, reason text, resolution_pending boolean)
language sql security invoker set search_path = ''
as $$ select * from private.submit_capture_attempt(p_game_id,p_client_attempt_id,p_estimated_server_at,p_estimated_rtt_ms); $$;
revoke all on function private.submit_capture_attempt(uuid,uuid,timestamptz,integer) from public, anon, authenticated;
grant execute on function private.submit_capture_attempt(uuid,uuid,timestamptz,integer) to authenticated;
revoke all on function public.submit_capture_attempt(uuid,uuid,timestamptz,integer) from public, anon;
grant execute on function public.submit_capture_attempt(uuid,uuid,timestamptz,integer) to authenticated;

create or replace function private.resolve_capture_attempts(p_game_id uuid)
returns table(resolved boolean,winner_user_id uuid,reason text)
language plpgsql security definer set search_path = ''
as $$
declare
  v_game public.games%rowtype;
  v_first_received timestamptz;
  v_winner uuid;
  v_loser uuid;
  v_winner_position integer;
  v_loser_card public.game_cards%rowtype;
  v_now timestamptz := clock_timestamp();
begin
  select * into v_game from public.games where id=p_game_id for update;
  if not found or not private.is_room_member(v_game.room_id) then raise exception 'not_room_member'; end if;
  if v_game.status <> 'active' or not v_game.active_duel then
    return query select false,v_game.winner_user_id,'no_active_duel'::text; return;
  end if;
  select min(server_received_at) into v_first_received from public.capture_attempts
  where game_id=p_game_id and player_id in (
    select (value#>>'{}')::uuid from jsonb_array_elements(coalesce(v_game.state->'eligible_user_ids','[]'::jsonb)) value
  );
  if v_first_received is null then return query select false,null::uuid,'no_attempts'::text; return; end if;
  if v_now < v_first_received + interval '650 milliseconds' then
    return query select false,null::uuid,'collection_window_open'::text; return;
  end if;
  select ca.player_id into v_winner from public.capture_attempts ca
  where ca.game_id=p_game_id and ca.player_id in (
    select (value#>>'{}')::uuid from jsonb_array_elements(coalesce(v_game.state->'eligible_user_ids','[]'::jsonb)) value
  )
  order by ca.estimated_server_at asc,ca.server_received_at asc,ca.player_id asc limit 1;
  if v_winner is null then return query select false,null::uuid,'no_attempts'::text; return; end if;
  select (value#>>'{}')::uuid into v_loser from jsonb_array_elements(coalesce(v_game.state->'eligible_user_ids','[]'::jsonb)) value
  where (value#>>'{}')::uuid<>v_winner limit 1;
  if v_loser is not null then
    select * into v_loser_card from public.game_cards
    where game_id=p_game_id and owner_user_id=v_loser and is_face_up and symbol_id=v_game.duel_symbol
    order by revealed_at desc limit 1 for update;
    if found then
      select coalesce(max(position),-1)+1 into v_winner_position from public.game_cards where game_id=p_game_id and owner_user_id=v_winner;
      update public.game_cards set owner_user_id=v_winner,position=v_winner_position,is_face_up=false,revealed_at=null where id=v_loser_card.id;
      insert into public.game_events(game_id,room_id,actor_user_id,event_type,payload)
      values(p_game_id,v_game.room_id,v_loser,'player_penalty',jsonb_build_object('penalty','card_transferred','card_id',v_loser_card.id,'to_user_id',v_winner));
    end if;
  end if;
  update public.game_cards set is_face_up=false,revealed_at=null where game_id=p_game_id and is_face_up and symbol_id=v_game.duel_symbol;
  update public.games set active_duel=false,winner_user_id=v_winner,duel_symbol=null,
    state=state||jsonb_build_object('eligible_user_ids','[]'::jsonb) where id=p_game_id;
  insert into public.game_events(game_id,room_id,actor_user_id,event_type,payload,server_received_at)
  values(p_game_id,v_game.room_id,v_winner,'capture_resolved',
    jsonb_build_object('winner_user_id',v_winner,'resolution','latency_compensated_window','window_ms',650),v_now);
  return query select true,v_winner,'winner'::text;
end;
$$;
create or replace function public.resolve_capture_attempts(p_game_id uuid)
returns table(resolved boolean,winner_user_id uuid,reason text)
language sql security invoker set search_path = ''
as $$ select * from private.resolve_capture_attempts(p_game_id); $$;
revoke all on function private.resolve_capture_attempts(uuid) from public, anon, authenticated;
grant execute on function private.resolve_capture_attempts(uuid) to authenticated;
revoke all on function public.resolve_capture_attempts(uuid) from public, anon;
grant execute on function public.resolve_capture_attempts(uuid) to authenticated;
