-- False-grab penalty: a premature/non-eligible shake makes the player collect
-- Extend the event enum before creating the RPC that writes this event.
alter type public.game_event_type add value if not exists 'false_grab_penalty';

-- every currently face-up, unconsumed card from the shared table pile.
create or replace function private.submit_false_grab(p_game_id uuid)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  v_game public.games%rowtype;
  v_uid uuid := auth.uid();
  v_count integer := 0;
  v_next_position integer := 0;
begin
  if v_uid is null then raise exception 'authentication_required'; end if;
  select * into v_game from public.games where id=p_game_id for update;
  if not found or not private.is_room_member(v_game.room_id) then raise exception 'not_room_member'; end if;
  if v_game.status <> 'active' then
    return jsonb_build_object('accepted', false, 'reason', 'game_not_active');
  end if;
  if v_game.active_duel
     and coalesce(v_game.state->'eligible_user_ids', '[]'::jsonb) @> jsonb_build_array(v_uid::text) then
    return jsonb_build_object('accepted', false, 'reason', 'use_duel_capture');
  end if;
  select coalesce(max(position), -1) + 1 into v_next_position
  from public.game_cards where game_id=p_game_id and owner_user_id=v_uid;
  with locked_pile as (
    select id, revealed_at, position
    from public.game_cards
    where game_id=p_game_id and is_face_up=true and is_consumed=false
    order by revealed_at nulls last, position, id
    for update
  ), pile as (
    select id, row_number() over (order by revealed_at nulls last, position, id) - 1 as offset
    from locked_pile
  )
  update public.game_cards gc
  set owner_user_id=v_uid, position=v_next_position+pile.offset,
      is_face_up=false, revealed_at=null
  from pile where gc.id=pile.id;
  get diagnostics v_count = row_count;

  -- If a non-participant grabs during a duel, the pile is taken and that duel ends.
  if v_game.active_duel then
    update public.games
    set active_duel=false,
        duel_symbol=null,
        state=state || jsonb_build_object('eligible_user_ids','[]'::jsonb)
    where id=p_game_id;
    delete from public.capture_attempts where game_id=p_game_id;
  end if;

  insert into public.game_events(game_id,room_id,actor_user_id,event_type,payload,server_received_at)
  values(p_game_id,v_game.room_id,v_uid,'false_grab_penalty',
    jsonb_build_object('penalty','collect_face_up_pile','cards_collected',v_count,
      'reason',case when v_game.active_duel then 'not_eligible_for_duel' else 'no_active_duel' end),
    clock_timestamp());
  update public.games set state=state||jsonb_build_object(
    'last_penalty_user_id',v_uid,'last_penalty_cards',v_count,'last_penalty_at',clock_timestamp())
  where id=p_game_id;
  return jsonb_build_object('accepted',true,'penalty','collect_face_up_pile','cards_collected',v_count);
end;
$$;
create or replace function public.submit_false_grab(p_game_id uuid)
returns jsonb language sql security definer set search_path = ''
as $$ select private.submit_false_grab(p_game_id); $$;
revoke all on function private.submit_false_grab(uuid) from public, anon, authenticated;
grant execute on function private.submit_false_grab(uuid) to authenticated;
revoke all on function public.submit_false_grab(uuid) from public, anon;
grant execute on function public.submit_false_grab(uuid) to authenticated;
