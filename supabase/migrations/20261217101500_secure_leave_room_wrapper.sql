create or replace function public.leave_room(p_room_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  select private.leave_room(p_room_id);
$$;

revoke all on function public.leave_room(uuid) from public;
grant execute on function public.leave_room(uuid) to authenticated;