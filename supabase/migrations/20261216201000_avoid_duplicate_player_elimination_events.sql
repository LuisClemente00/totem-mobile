-- Prevent repeated elimination events for a player already eliminated.
do $$
declare v_def text; v_old text; v_new text;
begin
 v_def:=pg_get_functiondef('private.resolve_capture_attempts(uuid)'::regprocedure);
 v_old:=$old$
    where rp.room_id=v_game.room_id and not exists (
      select 1 from public.game_cards gc where gc.game_id=p_game_id
        and gc.owner_user_id=rp.user_id and not gc.is_consumed
    )
$old$;
 v_new:=$new$
    where rp.room_id=v_game.room_id and not exists (
      select 1 from public.game_cards gc where gc.game_id=p_game_id
        and gc.owner_user_id=rp.user_id and not gc.is_consumed
    )
    and not exists (
      select 1 from public.game_events ge where ge.game_id=p_game_id
        and ge.actor_user_id=rp.user_id and ge.event_type='player_penalty'
        and ge.payload->>'penalty'='player_eliminated'
    )
$new$;
 if position(v_old in v_def)=0 then raise exception 'elimination block missing'; end if;
 execute replace(v_def,v_old,v_new);
end $$;