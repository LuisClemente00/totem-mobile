-- Incremental source migration for the authoritative action/card lifecycle.
-- The full action resolution and capture finalization functions were deployed
-- with this feature; this migration preserves the consumed-card invariant.
alter table public.game_cards
  add column if not exists is_consumed boolean not null default false;
create index if not exists game_cards_remaining_idx
  on public.game_cards(game_id, owner_user_id, is_consumed, position);
do $$
declare d text;
begin
  d:=pg_get_functiondef('private.reveal_next_card(uuid)'::regprocedure);
  d:=replace(d,
    E'  if v_match is not null then',
    E'  if v_action is not null then\n    update public.game_cards set is_consumed=true where id=v_card.id;\n  end if;\n\n  if v_match is not null then');
  execute d;
end $$;
