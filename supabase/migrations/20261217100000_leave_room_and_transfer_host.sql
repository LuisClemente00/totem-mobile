create or replace function private.leave_room(p_room_id uuid)
returns void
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

  if not exists (
    select 1 from public.room_players
    where room_id = p_room_id and user_id = v_uid
  ) then
    raise exception 'not_room_member';
  end if;

  if v_room.status = 'in_game' then
    raise exception 'game_in_progress';
  end if;

  if v_room.status = 'closed' then
    delete from public.room_players
    where room_id = p_room_id and user_id = v_uid;
    return;
  end if;

  if v_room.host_user_id = v_uid then
    select user_id into v_next_host
    from public.room_players
    where room_id = p_room_id and user_id <> v_uid
    order by joined_at asc, seat asc
    limit 1;

    if v_next_host is null then
      update public.rooms
      set status = 'closed', updated_at = now()
      where id = p_room_id;
    else
      update public.rooms
      set host_user_id = v_next_host, updated_at = now()
      where id = p_room_id;
    end if;
  end if;

  delete from public.room_players
  where room_id = p_room_id and user_id = v_uid;

  if v_next_host is not null then
    update public.room_players
    set is_host = (user_id = v_next_host),
        is_ready = case when user_id = v_next_host then true else is_ready end
    where room_id = p_room_id;
  end if;

  -- Compact seats without violating the unique (room_id, seat) constraint.
  update public.room_players
  set seat = seat + 8
  where room_id = p_room_id;

  with ranked as (
    select user_id, row_number() over (order by joined_at asc, seat asc) as new_seat
    from public.room_players
    where room_id = p_room_id
  )
  update public.room_players rp
  set seat = ranked.new_seat::smallint
  from ranked
  where rp.room_id = p_room_id and rp.user_id = ranked.user_id;
end;
$$;

revoke all on function private.leave_room(uuid) from public;

create or replace function public.leave_room(p_room_id uuid)
returns void
language sql
security invoker
set search_path = ''
as $$
  select private.leave_room(p_room_id);
$$;

revoke all on function public.leave_room(uuid) from public;
grant execute on function public.leave_room(uuid) to authenticated;