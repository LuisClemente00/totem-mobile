do $patch$
declare
  d text;
  old_block text := $old$
  if not found then
    update public.games set status='finished',finished_at=clock_timestamp(),winner_user_id=v_uid where id=p_game_id;
    insert into public.game_events(game_id,room_id,actor_user_id,event_type,payload)
    values(p_game_id,v_game.room_id,v_uid,'game_finished',jsonb_build_object('winner_user_id',v_uid,'reason','deck_empty'));
    return jsonb_build_object('game_finished',true,'winner_user_id',v_uid);
  end if;
$old$;
  new_block text := $new$
  if not found then
    insert into public.game_events(game_id,room_id,actor_user_id,event_type,payload)
    values(p_game_id,v_game.room_id,v_uid,'player_penalty',
      jsonb_build_object('penalty','player_eliminated','reason','no_cards_remaining'));

    select coalesce(array_agg(rp.user_id order by rp.seat),'{}'::uuid[])
      into v_survivors
    from public.room_players rp
    where rp.room_id=v_game.room_id
      and exists (select 1 from public.game_cards gc
        where gc.game_id=p_game_id and gc.owner_user_id=rp.user_id and not gc.is_consumed);

    select coalesce(jsonb_agg(value order by ordinality),'[]'::jsonb)
      into v_order
    from jsonb_array_elements(coalesce(v_game.state->'turn_order','[]'::jsonb))
      with ordinality x(value,ordinality)
    where (value#>>'{}')::uuid=any(v_survivors);

    if cardinality(v_survivors)<=1 then
      update public.games set status='finished',finished_at=clock_timestamp(),
        winner_user_id=case when cardinality(v_survivors)=1 then v_survivors[1] else null end,
        active_duel=false,duel_symbol=null,
        state=state||jsonb_build_object('turn_order',v_order,'current_turn_index',0,
          'current_player_id',case when cardinality(v_survivors)=1 then v_survivors[1]::text else null end)
      where id=p_game_id;
      insert into public.game_events(game_id,room_id,actor_user_id,event_type,payload)
      values(p_game_id,v_game.room_id,
        case when cardinality(v_survivors)=1 then v_survivors[1] else v_uid end,
        'game_finished',jsonb_build_object('winner_user_id',
          case when cardinality(v_survivors)=1 then v_survivors[1]::text else null end,
          'reason',case when cardinality(v_survivors)=1 then 'last_player_standing' else 'no_survivors' end));
      return jsonb_build_object('game_finished',true,'winner_user_id',
        case when cardinality(v_survivors)=1 then v_survivors[1] else null end,
        'eliminated_user_id',v_uid);
    end if;

    v_count:=jsonb_array_length(v_order);
    v_direction:=case when (v_game.state->>'direction')::integer=-1 then -1 else 1 end;
    v_index:=coalesce((v_game.state->>'current_turn_index')::integer,0);
    v_next_index:=(v_index+v_direction+v_count)%v_count;
    v_next_player:=(v_order->>v_next_index)::uuid;
    update public.games set state=state||jsonb_build_object('turn_order',v_order,
      'current_turn_index',v_next_index,'current_player_id',v_next_player)
    where id=p_game_id;
    return jsonb_build_object('player_eliminated',true,'eliminated_user_id',v_uid,
      'next_player_id',v_next_player);
  end if;
$new$;
begin
 d:=pg_get_functiondef('private.reveal_next_card(uuid)'::regprocedure);
 if position(old_block in d)=0 then raise exception 'Expected deck-empty branch not found'; end if;
 if position('v_survivors uuid[]' in d)=0 then
   d:=replace(d,'  v_protected uuid[];','  v_protected uuid[];'||chr(10)||'  v_survivors uuid[];');
 end if;
 d:=replace(d,old_block,new_block);
 execute d;
end
$patch$;
