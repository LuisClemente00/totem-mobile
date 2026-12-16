-- Vortex randomizes everyone else's order but keeps the player who played it
-- at the head of the new order, so the next turn is well-defined.
do $$
declare
  d text;
  old_vortex text := $v$select jsonb_agg(to_jsonb(uid) order by random()) into v_order
        from jsonb_array_elements_text(v_order) as p(uid);
        v_index:=0;
        v_next_index:=1%v_count;$v$;
  new_vortex text := $n$select jsonb_build_array(to_jsonb(v_uid)) ||
          coalesce((
            select jsonb_agg(to_jsonb(uid) order by random())
            from jsonb_array_elements_text(v_order) as p(uid)
            where uid::uuid<>v_uid
          ),'[]'::jsonb)
        into v_order;
        v_index:=0;
        v_next_index:=1%v_count;$n$;
begin
  d:=pg_get_functiondef('private.reveal_next_card(uuid)'::regprocedure);
  if position(old_vortex in d)=0 then
    raise exception 'Expected vortex implementation not found; no function changed';
  end if;
  d:=replace(d,old_vortex,new_vortex);
  execute d;
end $$;
