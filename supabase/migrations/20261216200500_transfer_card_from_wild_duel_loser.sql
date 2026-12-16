-- A wild-card player can join a duel without exposing a matching symbol.
-- If they lose, transfer one of their remaining cards instead.
do $$
declare v_def text; v_old text; v_new text;
begin
 v_def:=pg_get_functiondef('private.resolve_capture_attempts(uuid)'::regprocedure);
 v_old:=$old$
      select * into v_loser_card from public.game_cards
      where game_id=p_game_id and owner_user_id=v_loser and is_face_up
        and symbol_id=v_game.duel_symbol and not is_consumed
      order by revealed_at desc limit 1 for update;
      if not found then
        -- A wild-card player may be eligible without exposing a card of the duel symbol.
        select * into v_loser_card from public.game_cards
        where game_id=p_game_id and owner_user_id=v_loser and not is_consumed
        order by position limit 1 for update;
      end if;
      if found then
        update public.game_cards set owner_user_id=v_winner,is_face_up=false,
          revealed_at=null,is_consumed=false where id=v_loser_card.id;
        v_transferred:=v_transferred+1;
        insert into public.game_events(game_id,room_id,actor_user_id,event_type,payload)
        values(p_game_id,v_game.room_id,v_loser,'player_penalty',
          jsonb_build_object('penalty','card_transferred','card_id',v_loser_card.id,'to_user_id',v_winner));
      end if;
$old$;
 v_new:=$new$
      select * into v_loser_card from public.game_cards
      where game_id=p_game_id and owner_user_id=v_loser and is_face_up
        and symbol_id=v_game.duel_symbol and not is_consumed
      order by revealed_at desc limit 1 for update;
      if not found then
        select * into v_loser_card from public.game_cards
        where game_id=p_game_id and owner_user_id=v_loser and not is_consumed
        order by position limit 1 for update;
      end if;
      if found then
        update public.game_cards set owner_user_id=v_winner,is_face_up=false,
          revealed_at=null,is_consumed=false where id=v_loser_card.id;
        v_transferred:=v_transferred+1;
        insert into public.game_events(game_id,room_id,actor_user_id,event_type,payload)
        values(p_game_id,v_game.room_id,v_loser,'player_penalty',
          jsonb_build_object('penalty','card_transferred','card_id',v_loser_card.id,'to_user_id',v_winner));
      end if;
$ new$;
 if position(v_old in v_def)=0 then raise exception 'transfer block missing'; end if;
 execute replace(v_def,v_old,v_new);
end $$;