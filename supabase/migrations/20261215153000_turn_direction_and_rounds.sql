-- Make sequential turn advancement honor the server-authoritative direction
-- and advance the round counter whenever the turn order wraps.
create or replace function private.reveal_next_card(p_game_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_card public.game_cards%rowtype;
  v_game public.games%rowtype;
  v_uid uuid := auth.uid();
  v_match text;
  v_eligible uuid[];
  v_duel boolean := false;
  v_order jsonb;
  v_index integer;
  v_direction integer;
  v_next_index integer;
  v_next_player uuid;
  v_count integer;
  v_new_round integer;
begin
  if v_uid is null then raise exception 'authentication_required'; end if;
  select * into v_game from public.games where id=p_game_id and status='active' for update;
  if not found or not private.is_room_member(v_game.room_id) then raise exception 'not_room_member'; end if;
  if v_game.active_duel then raise exception 'duel_in_progress'; end if;
  v_order := coalesce(v_game.state->'turn_order','[]'::jsonb);
  v_count := jsonb_array_length(v_order);
  v_index := coalesce((v_game.state->>'current_turn_index')::integer,0);
  v_direction := case when (v_game.state->>'direction')::integer = -1 then -1 else 1 end;
  if v_count=0 then raise exception 'turn_order_missing'; end if;
  if v_index < 0 or v_index >= v_count then raise exception 'invalid_turn_index'; end if;
  if (v_order->>v_index)::uuid <> v_uid then raise exception 'not_your_turn'; end if;
  select * into v_card from public.game_cards
  where game_id=p_game_id and owner_user_id=v_uid and not is_face_up
  order by position limit 1 for update;
  if not found then raise exception 'no_cards_remaining'; end if;
  update public.game_cards set is_face_up=true,revealed_at=clock_timestamp() where id=v_card.id;
  insert into public.game_events(game_id,room_id,actor_user_id,event_type,payload)
  values(p_game_id,v_game.room_id,v_uid,'card_revealed',
    jsonb_build_object('card_id',v_card.id,'symbol_id',v_card.symbol_id,'card_data',v_card.card_data));
  v_next_index := (v_index + v_direction + v_count) % v_count;
  v_next_player := (v_order->>v_next_index)::uuid;
  if coalesce(v_card.card_data->>'kind','symbol')='symbol' then
    select symbol_id into v_match from public.game_cards
    where game_id=p_game_id and is_face_up and owner_user_id<>v_uid
      and symbol_id=v_card.symbol_id and coalesce(card_data->>'kind','symbol')='symbol'
    order by revealed_at desc limit 1;
    if v_match is not null then
      select array_agg(distinct owner_user_id) into v_eligible from public.game_cards
      where game_id=p_game_id and is_face_up and symbol_id=v_match
        and owner_user_id is not null and coalesce(card_data->>'kind','symbol')='symbol';
      update public.games set active_duel=true,duel_symbol=v_match,duel_started_at=clock_timestamp(),
        winner_user_id=null,
        state=state||jsonb_build_object(
          'eligible_user_ids',to_jsonb(v_eligible),
          'current_turn_index',v_next_index,
          'current_player_id',v_next_player,
          'direction',v_direction
        )
      where id=p_game_id;
      insert into public.game_events(game_id,room_id,actor_user_id,event_type,payload)
      values(p_game_id,v_game.room_id,v_uid,'duel_started',
        jsonb_build_object('symbol_id',v_match,'eligible_user_ids',to_jsonb(v_eligible)));
      v_duel := true;
    end if;
  end if;
  v_new_round := v_game.round_number;
  if (v_direction=1 and v_next_index=0) or (v_direction=-1 and v_next_index=v_count-1) then
    v_new_round := v_new_round + 1;
  end if;
  update public.games set round_number=v_new_round,
    state=state||jsonb_build_object(
      'current_turn_index',v_next_index,
      'current_player_id',v_next_player,
      'direction',v_direction
    )
  where id=p_game_id;
  return jsonb_build_object(
    'card_id',v_card.id,'symbol_id',v_card.symbol_id,'card_data',v_card.card_data,
    'duel_started',v_duel,'duel_symbol',v_match,'next_player_id',v_next_player,
    'round_number',v_new_round,'direction',v_direction
  );
end;
$function$;