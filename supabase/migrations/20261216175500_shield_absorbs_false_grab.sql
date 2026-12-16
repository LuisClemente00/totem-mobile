-- A shield absorbs the next penalty, including an early/false totem grab.
do $$
declare
  d text;
  old_decl text := $d$v_next_position integer := 0;$d$;
  new_decl text := $d$v_next_position integer := 0;
  v_protected uuid[];$d$;
  old_point text := $p$  select coalesce(max(position), -1) + 1 into v_next_position
  from public.game_cards where game_id=p_game_id and owner_user_id=v_uid;$p$;
  new_point text := $n$  v_protected:=array(select jsonb_array_elements_text(
    coalesce(v_game.state->'protected_user_ids','[]'::jsonb))::uuid);
  if v_uid=any(v_protected) then
    v_protected:=array_remove(v_protected,v_uid);
    update public.games set state=state||jsonb_build_object(
      'protected_user_ids',to_jsonb(v_protected))
    where id=p_game_id;
    insert into public.game_events(game_id,room_id,actor_user_id,event_type,payload,server_received_at)
    values(p_game_id,v_game.room_id,v_uid,'player_penalty',
      jsonb_build_object('penalty','shield_absorbed_false_grab','cards_collected',0),
      clock_timestamp());
    return jsonb_build_object('accepted',true,'penalty','shield_blocked','cards_collected',0);
  end if;
  select coalesce(max(position), -1) + 1 into v_next_position
  from public.game_cards where game_id=p_game_id and owner_user_id=v_uid;$n$;
begin
  d:=pg_get_functiondef('private.submit_false_grab(uuid)'::regprocedure);
  if position(old_decl in d)=0 or position(old_point in d)=0 then
    raise exception 'Expected false-grab function fragments not found; no function changed';
  end if;
  d:=replace(d,old_decl,new_decl);
  d:=replace(d,old_point,new_point);
  execute d;
end $$;
