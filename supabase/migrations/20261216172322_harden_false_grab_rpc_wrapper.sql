create or replace function public.submit_false_grab(p_game_id uuid)
returns jsonb language sql security invoker set search_path = ''
as $$ select private.submit_false_grab(p_game_id); $$;
revoke all on function public.submit_false_grab(uuid) from public, anon;
grant execute on function public.submit_false_grab(uuid) to authenticated;
