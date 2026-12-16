create or replace function public.touch_room_presence(p_room_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if auth.uid() is null then
    raise exception 'authentication required';
  end if;
  update public.room_players
  set last_seen_at = now()
  where room_id = p_room_id and user_id = auth.uid();
  if not found then
    raise exception 'player is not a member of this room';
  end if;
end;
$$;
revoke all on function public.touch_room_presence(uuid) from public;
grant execute on function public.touch_room_presence(uuid) to authenticated;
