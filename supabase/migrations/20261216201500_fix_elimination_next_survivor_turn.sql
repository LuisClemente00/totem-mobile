do $$
declare
  v_def text;
  v_old text;
  v_new text;
begin
  v_def := pg_get_functiondef('private.reveal_next_card(uuid)'::regprocedure);
  v_def := replace(v_def,
    '  v_survivors uuid[];',
    '  v_survivors uuid[];' || E'\n  v_step integer;\n  v_original_count integer;\n  v_candidate uuid;');
  v_old := E'    v_count:=jsonb_array_length(v_order);\n    v_direction:=case when (v_game.state->>''direction'')::integer=-1 then -1 else 1 end;\n    v_index:=coalesce((v_game.state->>''current_turn_index'')::integer,0);\n    v_next_index:=(v_index+v_direction+v_count)%v_count;\n    v_next_player:=(v_order->>v_next_index)::uuid;';
  v_new := E'    v_count:=jsonb_array_length(v_order);\n    v_original_count:=jsonb_array_length(coalesce(v_game.state->''turn_order'',''[]''::jsonb));\n    v_index:=coalesce((v_game.state->>''current_turn_index'')::integer,0);\n    v_next_player:=null;\n    for v_step in 1..v_original_count loop\n      v_candidate:=(v_game.state->''turn_order''->>((v_index + v_direction*v_step + v_original_count*2) % v_original_count))::text::uuid;\n      if v_candidate=any(v_survivors) then\n        select ordinality-1 into v_next_index\n        from jsonb_array_elements_text(v_order) with ordinality as p(uid,ordinality)\n        where uid::uuid=v_candidate;\n        v_next_player:=v_candidate;\n        exit;\n      end if;\n    end loop;\n    if v_next_player is null then raise exception ''no_surviving_next_player''; end if;';
  if position('v_original_count integer' in v_def)=0 then
    raise exception 'Could not add declarations to reveal_next_card';
  end if;
  if position(v_old in v_def)=0 then
    raise exception 'Could not find elimination turn-selection block';
  end if;
  v_def:=replace(v_def,v_old,v_new);
  execute v_def;
end $$;