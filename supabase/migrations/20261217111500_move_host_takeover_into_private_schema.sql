create or replace function private.claim_room_host_if_stale(p_room_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_room public.rooms%rowtype;
  v_next_host uuid;
begin
  if v_uid is null then
    raise exception 'authentication_required';
  end if;

  select * into v_room
  from public.rooms
  where id = p_room_id
  for update;

  if not found then
    raise exception 'room_not_found';
  end if;

  if v_room.status <> 'lobby' then
    return false;
  end if;

  if not exists (
    select 1 from public.room_players
    where room_id = p_room_id
      and user_id = v_uid
      and last_seen_at >= now() - interval '50 seconds'
  ) then
    raise exception 'active_room_member_required';
  end if;

  if exists (
    select 1 from public.room_players
    where room_id = p_room_id
      and user_id = v_room.host_user_id
      and last_seen_at >= now() - interval '60 seconds'
  ) then
    return false;
  end if;

  select user_id into v_next_host
  from public.room_players
  where room_id = p_room_id
    and user_id <> v_room.host_user_id
    and last_seen_at >= now() - interval '50 seconds'
  order by joined_at asc, seat asc
  limit 1;

  if v_next_host is null then
    return false;
  end if;

  update public.rooms
  set host_user_id = v_next_host,
      updated_at = now()
  where id = p_room_id;

  update public.room_players
  set is_host = (user_id = v_next_host),
      is_ready = case when user_id = v_next_host then true else is_ready end
  where room_id = p_room_id;

  return true;
end;
$$;

revoke all on function private.claim_room_host_if_stale(uuid) from public, anon;
grant execute on function private.claim_room_host_if_stale(uuid) to authenticated;

create or replace function public.claim_room_host_if_stale(p_room_id uuid)
returns boolean
language sql
security invoker
set search_path = ''
as $$
  select private.claim_room_host_if_stale(p_room_id);
$$;

revoke all on function public.claim_room_host_if_stale(uuid) from public, anon;
grant execute on function public.claim_room_host_if_stale(uuid) to authenticated;