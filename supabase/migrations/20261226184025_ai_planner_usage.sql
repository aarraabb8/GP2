-- Applied to the live database on 26 Dec 2026 with the owner's approval.
-- Usage limits for the AI planner (supabase/functions/plan-trip). Adds one table, two functions and
-- three settings the admin can change. Nothing existing is changed.
-- Undo: drop the two functions and the table, and delete the three settings.

-- No trip details and no text are stored: only who, when, which kind and how many tokens.
create table public.ai_plan_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  kind text not null check (kind in ('plan', 'change')),
  status text not null default 'started' check (status in ('started', 'done', 'failed')),
  model text,
  input_tokens integer not null default 0,
  output_tokens integer not null default 0,
  created_at timestamptz not null default now()
);
create index ai_plan_requests_user_time on public.ai_plan_requests (user_id, created_at desc);
create index ai_plan_requests_time on public.ai_plan_requests (created_at desc);
alter table public.ai_plan_requests enable row level security;
revoke all on public.ai_plan_requests from anon, authenticated;
grant select on public.ai_plan_requests to authenticated;
create policy "admins read ai plan usage" on public.ai_plan_requests for select to authenticated using (public.is_admin());

insert into public.app_settings (key, value, category, description, min_value, max_value, is_integer) values
  ('ai_plans_per_day', 1, 'planner', 'AI plans one user can make per day', 0, 50, true),
  ('ai_changes_per_day', 1, 'planner', 'AI changes to a plan one user can make per day', 0, 50, true),
  ('ai_requests_per_day_total', 50, 'planner', 'AI planner requests of all users together per day', 0, 10000, true)
on conflict (key) do nothing;

-- Called only by the Edge Function (service_role). Days start at midnight in Amman.
create function public.claim_ai_plan(p_user uuid, p_kind text)
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  day_start timestamptz := date_trunc('day', now() at time zone 'Asia/Amman') at time zone 'Asia/Amman';
  lim int;
  rid uuid;
begin
  if p_kind is null or p_kind not in ('plan', 'change') then
    raise exception 'Unknown kind' using errcode = '22023';
  end if;
  -- One at a time, so two requests at once cannot both pass the limit.
  perform pg_advisory_xact_lock(hashtext('claim_ai_plan'));
  if (select count(*) from ai_plan_requests where created_at >= day_start) >= setting('ai_requests_per_day_total') then
    return jsonb_build_object('allowed', false, 'reason', 'total');
  end if;
  lim := setting(case p_kind when 'plan' then 'ai_plans_per_day' else 'ai_changes_per_day' end)::int;
  -- A failed request does not use up the day, but five of them do: each one costs money.
  if (select count(*) from ai_plan_requests where user_id = p_user and kind = p_kind and status <> 'failed' and created_at >= day_start) >= lim
     or (select count(*) from ai_plan_requests where user_id = p_user and status = 'failed' and created_at >= day_start) >= 5 then
    return jsonb_build_object('allowed', false, 'reason', 'user');
  end if;
  insert into ai_plan_requests (user_id, kind) values (p_user, p_kind) returning id into rid;
  return jsonb_build_object('allowed', true, 'id', rid);
end $function$;

create function public.finish_ai_plan(p_id uuid, p_ok boolean, p_model text, p_input integer, p_output integer)
returns void
language sql
security definer
set search_path to 'public'
as $function$
  update ai_plan_requests
     set status = case when p_ok then 'done' else 'failed' end, model = p_model,
         input_tokens = greatest(coalesce(p_input, 0), 0), output_tokens = greatest(coalesce(p_output, 0), 0)
   where id = p_id and status = 'started';
$function$;

revoke all on function public.claim_ai_plan(uuid, text) from public, anon, authenticated;
revoke all on function public.finish_ai_plan(uuid, boolean, text, integer, integer) from public, anon, authenticated;
grant execute on function public.claim_ai_plan(uuid, text) to service_role;
grant execute on function public.finish_ai_plan(uuid, boolean, text, integer, integer) to service_role;
