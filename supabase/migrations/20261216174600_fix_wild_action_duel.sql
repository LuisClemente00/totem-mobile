-- Wild must challenge the most recently exposed symbol and include its actor
-- as a valid challenger, even though the wild card itself has no symbol_id.
do $$
declare
  d text;
  old_pick text := $old$        group by symbol_id order by count(*) desc, min(revealed_at) asc limit 1;$old$;
  new_pick text := $new$        order by revealed_at desc limit 1;$new$;
  old_eligible text := $old$    select array_agg(distinct owner_user_id) into v_eligible
    from public.game_cards where game_id=p_game_id and is_face_up
      and symbol_id=v_match and owner_user_id is not null
      and coalesce(card_data->>'kind','symbol')='symbol';
    if cardinality(coalesce(v_eligible,'{}'::uuid[]))>=2 then$old$;
  new_eligible text := $new$    select array_agg(distinct owner_user_id) into v_eligible
    from public.game_cards where game_id=p_game_id and is_face_up
      and symbol_id=v_match and owner_user_id is not null
      and coalesce(card_data->>'kind','symbol')='symbol';
    if v_action='wild' and v_match is not null then
      v_eligible:=array_append(coalesce(v_eligible,'{}'::uuid[]),v_uid);
    end if;
    if cardinality(coalesce(v_eligible,'{}'::uuid[]))>=2 then$old$;
begin
  d:=pg_get_functiondef('private.reveal_next_card(uuid)'::regprocedure);
  if position(old_pick in d)=0 or position(old_eligible in d)=0 then
    raise exception 'Expected reveal_next_card source fragments were not found; migration stopped safely';
  end if;
  d:=replace(d,old_pick,new_pick);
  d:=replace(d,old_eligible,new_eligible);
  execute d;
end $$;
