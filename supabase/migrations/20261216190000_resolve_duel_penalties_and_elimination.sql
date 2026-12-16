-- Resolve every losing participant in a multi-player duel and eliminate players
-- whose decks have been exhausted. The game ends when one survivor remains.
create or replace function private.resolve_capture_attempts(p_game_id uuid)
returns table(resolved boolean, winner_user_id uuid, reason text)
language plpgsql security definer set search_path to ''
as $function$
declare
  v_game public.games%rowtype;
  v_first_received timestamptz;
  v_winner uuid;
  v_loser uuid;
  v_now timestamptz:=clock_timestamp();
  v_protected uuid[];
  v_order jsonb;
  v_old_order jsonb;
  v_current uuid;
  v_current_index integer;
  v_survivors uuid[];
  v_loser_card public.game_cards%rowtype;
  v_transferred integer:=0;
  v_eliminated integer:=0;
  v_final_winner uuid;
begin
  select * into v_game from public.games where id=p_game_id for update;
  if not found or not private.is_room_member(v_game.room_id) then raise exception 'not_room_member'; end if;
  if v_game.status<>'active' or not v_game.active_duel then
    return query select false,v_game.winner_user_id,'no_active_duel'::text; return;
  end if;
  select min(server_received_at) into v_first_received from public.capture_attempts
  where game_id=p_game_id and player_id in (
    select (value#>>'{}')::uuid from jsonb_array_elements(coalesce(v_game.state->'eligible_user_ids','[]'::jsonb)) value
  );
  if v_first_received is null then return query select false,null::uuid,'no_attempts'::text; return; end if;
  if v_now<v_first_received+interval '650 milliseconds' then
    return query select false,null::uuid,'collection_window_open'::text; return;
  end if;
  select ca.player_id into v_winner from public.capture_attempts ca
  where ca.game_id=p_game_id and ca.player_id in (
    select (value#>>'{}')::uuid from jsonb_array_elements(coalesce(v_game.state->'eligible_user_ids','[]'::jsonb)) value
  ) order by ca.estimated_server_at,ca.server_received_at,ca.player_id limit 1;
  if v_winner is null then return query select false,null::uuid,'no_attempts'::text; return; end if;

  v_protected:=array(select jsonb_array_elements_text(coalesce(v_game.state->'protected_user_ids','[]'::jsonb))::uuid);
  for v_loser in
    select (value#>>'{}')::uuid from jsonb_array_elements(coalesce(v_game.state->'eligible_user_ids','[]'::jsonb)) value
    where (value#>>'{}')::uuid<>v_winner
  loop
    if v_loser=any(v_protected) then
      v_protected:=array_remove(v_protected,v_loser);
      insert into public.game_events(game_id,room_id,actor_user_id,event_type,payload)
      values(p_game_id,v_game.room_id,v_loser,'player_penalty',
        jsonb_build_object('penalty','shield_absorbed_duel_loss','winner_user_id',v_winner));
    else
      select * into v_loser_card from public.game_cards
      where game_id=p_game_id and owner_user_id=v_loser and is_face_up
        and symbol_id=v_game.duel_symbol and not is_consumed
      order by revealed_at desc limit 1 for update;
      if found then
        update public.game_cards set owner_user_id=v_winner,is_face_up=false,
          revealed_at=null,is_consumed=false where id=v_loser_card.id;
        v_transferred:=v_transferred+1;
        insert into public.game_events(game_id,room_id,actor_user_id,event_type,payload)
        values(p_game_id,v_game.room_id,v_loser,'player_penalty',
          jsonb_build_object('penalty','card_transferred','card_id',v_loser_card.id,'to_user_id',v_winner));
      end if;
    end if;
  end loop;

  update public.game_cards set is_consumed=true,is_face_up=false,revealed_at=null
  where game_id=p_game_id and is_face_up and symbol_id=v_game.duel_symbol
    and coalesce(card_data->>'kind','symbol')='symbol';

  for v_loser in
    select rp.user_id from public.room_players rp
    where rp.room_id=v_game.room_id and not exists (
      select 1 from public.game_cards gc where gc.game_id=p_game_id
        and gc.owner_user_id=rp.user_id and not gc.is_consumed
    )
  loop
    v_eliminated:=v_eliminated+1;
    insert into public.game_events(game_id,room_id,actor_user_id,event_type,payload)
    values(p_game_id,v_game.room_id,v_loser,'player_penalty',
      jsonb_build_object('penalty','player_eliminated','reason','no_cards_remaining'));
  end loop;

  select coalesce(array_agg(rp.user_id order by rp.seat),'{}'::uuid[]) into v_survivors
  from public.room_players rp where rp.room_id=v_game.room_id and exists (
    select 1 from public.game_cards gc where gc.game_id=p_game_id
      and gc.owner_user_id=rp.user_id and not gc.is_consumed
  );
  v_old_order:=coalesce(v_game.state->'turn_order','[]'::jsonb);
  v_current:=(v_game.state->>'current_player_id')::uuid;
  select coalesce(jsonb_agg(value order by ordinality),'[]'::jsonb) into v_order
  from jsonb_array_elements(v_old_order) with ordinality as x(value,ordinality)
  where (value#>>'{}')::uuid=any(v_survivors);

  if cardinality(v_survivors)<=1 then
    v_final_winner:=case when cardinality(v_survivors)=1 then v_survivors[1] else v_winner end;
    update public.games set status='finished',finished_at=v_now,winner_user_id=v_final_winner,
      active_duel=false,duel_symbol=null,
      state=state||jsonb_build_object('eligible_user_ids','[]'::jsonb,
        'protected_user_ids',to_jsonb(v_protected),'turn_order',v_order,
        'current_turn_index',0,'current_player_id',v_final_winner)
    where id=p_game_id;
    insert into public.game_events(game_id,room_id,actor_user_id,event_type,payload)
    values(p_game_id,v_game.room_id,v_final_winner,'game_finished',
      jsonb_build_object('winner_user_id',v_final_winner,'reason','last_player_standing'));
  else
    select ordinality-1 into v_current_index from jsonb_array_elements(v_order)
      with ordinality x(value,ordinality) where (value#>>'{}')::uuid=v_current;
    if v_current_index is null then v_current_index:=0; end if;
    update public.games set active_duel=false,duel_symbol=null,winner_user_id=v_winner,
      state=state||jsonb_build_object('eligible_user_ids','[]'::jsonb,
        'protected_user_ids',to_jsonb(v_protected),'turn_order',v_order,
        'current_turn_index',v_current_index,'current_player_id',(v_order->>v_current_index)::uuid)
    where id=p_game_id;
  end if;
  insert into public.game_events(game_id,room_id,actor_user_id,event_type,payload,server_received_at)
  values(p_game_id,v_game.room_id,v_winner,'capture_resolved',
    jsonb_build_object('winner_user_id',v_winner,'resolution','latency_compensated_window',
      'window_ms',650,'cards_collected',v_transferred,'players_eliminated',v_eliminated),v_now);
  delete from public.capture_attempts where game_id=p_game_id;
  return query select true,v_winner,'winner'::text;
end;
$function$;