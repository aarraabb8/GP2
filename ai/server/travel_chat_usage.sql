-- PROPOSAL, NOT APPLIED. Needs the team's agreement before it becomes a migration.
-- Additive only: one new table and two functions for
-- the travel-chat Edge Function. Nothing of the existing planner is changed.
create table public.ai_chat_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  status text not null default 'started' check (status in ('started', 'done', 'failed')),
  model text,
  input_tokens integer not null default 0,
  output_tokens integer not null default 0,
  created_at timestamptz not null default now()
);
create index ai_chat_requests_user_day on public.ai_chat_requests (user_id, created_at);
create index ai_chat_requests_day on public.ai_chat_requests (created_at);
alter table public.ai_chat_requests enable row level security; -- no policy: the server only
revoke all on public.ai_chat_requests from anon, authenticated;

create function public.claim_ai_chat(p_user uuid) returns jsonb
language plpgsql security definer set search_path to 'public' as $function$
declare
  day_start timestamptz := date_trunc('day', now() at time zone 'Asia/Amman') at time zone 'Asia/Amman';
  rid uuid;
begin
  perform pg_advisory_xact_lock(hashtext('claim_ai_chat'));
  if (select count(*) from ai_chat_requests where created_at >= day_start) >= 200 then
    return jsonb_build_object('allowed', false, 'reason', 'total');
  end if;
  if (select count(*) from ai_chat_requests where user_id = p_user and created_at >= day_start) >= 10
     or (select count(*) from ai_chat_requests where user_id = p_user and created_at >= now() - interval '1 minute') >= 3 then
    return jsonb_build_object('allowed', false, 'reason', 'user');
  end if;
  insert into ai_chat_requests (user_id) values (p_user) returning id into rid;
  return jsonb_build_object('allowed', true, 'id', rid);
end $function$;

create function public.finish_ai_chat(p_id uuid, p_ok boolean, p_model text, p_input integer, p_output integer) returns void
language sql security definer set search_path to 'public' as $function$
  update ai_chat_requests
     set status = case when p_ok then 'done' else 'failed' end, model = p_model,
         input_tokens = greatest(coalesce(p_input, 0), 0), output_tokens = greatest(coalesce(p_output, 0), 0)
   where id = p_id and status = 'started';
$function$;

revoke all on function public.claim_ai_chat(uuid) from public, anon, authenticated;
revoke all on function public.finish_ai_chat(uuid, boolean, text, integer, integer) from public, anon, authenticated;
grant execute on function public.claim_ai_chat(uuid) to service_role;
grant execute on function public.finish_ai_chat(uuid, boolean, text, integer, integer) to service_role;
