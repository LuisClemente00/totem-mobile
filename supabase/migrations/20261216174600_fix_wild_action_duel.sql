-- Wild challenges the latest exposed symbol and the player who played Wild joins the duel.
do $$
declare
  d text;
  old_pick text := $p$group by symbol_id order by count(*) desc, min(revealed_at) asc limit 1;$p$;
  old_gate text := $g$if cardinality(coalesce(v_eligible,'{}'::uuid[]))>=2 then$g$;
  new_gate text := $n$if v_action='wild' and v_match is not null then
      v_eligible:=array_append(coalesce(v_eligible,'{}'::uuid[]),v_uid);
    end if;
    if cardinality(coalesce(v_eligible,'{}'::uuid[]))>=2 then$n$;
begin
  d:=pg_get_functiondef('private.reveal_next_card(uuid)'::regprocedure);
  if position(old_pick in d)=0 or position(old_gate in d)=0 then
    raise exception 'Expected action fragments not found; no function changed';
  end if;
  d:=replace(d,old_pick,'order by revealed_at desc limit 1;');
  d:=replace(d,old_gate,new_gate);
  execute d;
end $$;
