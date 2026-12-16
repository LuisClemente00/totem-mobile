do $$
declare v_def text; v_old text; v_new text;
begin
 v_def:=pg_get_functiondef('private.resolve_capture_attempts(uuid)'::regprocedure);
 v_def:=replace(v_def,'  v_final_winner uuid;','  v_final_winner uuid;'||E'\n  v_step integer;\n  v_old_count integer;\n  v_direction integer;\n  v_candidate uuid;');
 v_old:=$old$
    select ordinality-1 into v_current_index from jsonb_array_elements(v_order)
      with ordinality x(value,ordinality) where (value#>>'{}')::uuid=v_current;
    if v_current_index is null then v_current_index:=0; end if;
$old$;
 v_new:=$new$
    select ordinality-1 into v_current_index from jsonb_array_elements(v_order)
      with ordinality x(value,ordinality) where (value#>>'{}')::uuid=v_current;
    if v_current_index is null then
      v_old_count:=jsonb_array_length(v_old_order);
      v_direction:=case when (v_game.state->>'direction')::integer=-1 then -1 else 1 end;
      v_current_index:=null;
      for v_step in 0..greatest(v_old_count-1,0) loop
        v_candidate:=(v_old_order->>((coalesce((v_game.state->>'current_turn_index')::integer,0)
          +v_direction*v_step+v_old_count*2)%v_old_count))::text::uuid;
        if v_candidate=any(v_survivors) then
          select ordinality-1 into v_current_index
          from jsonb_array_elements_text(v_order) with ordinality p(uid,ordinality)
          where uid::uuid=v_candidate;
          exit;
        end if;
      end loop;
      if v_current_index is null then v_current_index:=0; end if;
    end if;
$new$;
 if position('v_old_count integer' in v_def)=0 then raise exception 'Could not add turn-selection variables'; end if;
 if position(v_old in v_def)=0 then raise exception 'Could not find duel turn-selection block'; end if;
 execute replace(v_def,v_old,v_new);
end $$;