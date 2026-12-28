-- PROPOSAL, NOT APPLIED. Needs the team's agreement before it becomes a migration.
-- Additive only: one new table and three functions. Nothing that exists is changed.
-- Holds the answers of travellers who agreed to share them (assistant, thumbs up
-- and down), to train the next version of the suggestion model.
create table public.suggestion_answers (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  trip jsonb not null,
  offers jsonb not null,
  chosen smallint not null,
  liked boolean not null,
  why text check (why in ('price', 'far', 'taste', 'time', 'been')),
  is_test boolean not null default false,
  created_at timestamptz not null default now()
);
create index suggestion_answers_user on public.suggestion_answers (user_id, created_at);
alter table public.suggestion_answers enable row level security; -- no policy: only the functions below
revoke all on public.suggestion_answers from anon, authenticated;

-- Keeps only the known fields, so no text of the traveller can get in.
create function public.save_suggestion_answer(p_answer jsonb) returns void
language plpgsql security definer set search_path to 'public' as $function$
declare
  me uuid := auth.uid();
  t jsonb := p_answer->'trip';
  o jsonb;
  clean jsonb := '[]';
  word constant text := '^[A-Za-z]{2,20}$';
begin
  if me is null then raise exception 'sign in first' using errcode = '42501'; end if;
  if jsonb_typeof(p_answer->'offers') is distinct from 'array' or jsonb_array_length(p_answer->'offers') not between 1 and 12
     or jsonb_typeof(t) is distinct from 'object'
     or (p_answer->>'chosen')::int not between 0 and jsonb_array_length(p_answer->'offers') - 1
     or (p_answer->>'chosen') is null or (p_answer->>'liked') is null
     or not coalesce((t->>'arrival') ~ word, false)
     or exists (select 1 from jsonb_array_elements_text((t->'interests') || (t->'route')) w where w !~ word) then
    raise exception 'not a suggestion answer' using errcode = '22023';
  end if;
  for o in select * from jsonb_array_elements(p_answer->'offers') loop
    if not coalesce((o->>'town') ~ word, false) or not coalesce((o->>'kind') in ('place', 'trip', 'activity', 'food'), false)
       or exists (select 1 from jsonb_array_elements_text(o->'tags') w where w !~ word) then
      raise exception 'not a suggestion answer' using errcode = '22023';
    end if;
    clean := clean || jsonb_build_array(jsonb_build_object('kind', o->'kind', 'town', o->'town', 'tags', coalesce(o->'tags', '[]'),
      'hours', (o->>'hours')::numeric, 'price', (o->>'price')::numeric, 'hard', (o->>'hard')::boolean, 'pop', (o->>'pop')::numeric));
  end loop;
  perform pg_advisory_xact_lock(hashtext('suggestion_answers' || me::text));
  if (select count(*) from suggestion_answers where user_id = me and created_at > now() - interval '1 day') >= 100 then return; end if;
  insert into suggestion_answers (id, user_id, trip, offers, chosen, liked, why, is_test)
  values ((p_answer->>'id')::uuid, me,
    jsonb_build_object('days', least(greatest((t->>'days')::int, 1), 60), 'month', least(greatest((t->>'month')::int, 0), 12),
      'people', least(greatest((t->>'people')::int, 1), 40), 'kids', (t->>'kids')::boolean, 'budget', (t->>'budget')::numeric,
      'interests', coalesce(t->'interests', '[]'), 'arrival', t->'arrival', 'route', coalesce(t->'route', '[]')),
    clean, (p_answer->>'chosen')::int, (p_answer->>'liked')::boolean, p_answer->>'why',
    coalesce((p_answer->>'test')::boolean, false) or me::text like '5a3b1e00-%')
  on conflict (id) do nothing; -- the app may send the same answer twice
end $function$;

create function public.forget_suggestion_answers() returns void
language sql security definer set search_path to 'public' as $function$
  delete from suggestion_answers where user_id = auth.uid();
$function$;

-- For training. People are numbers that change with every export; no account and no time.
create function public.export_suggestion_answers() returns setof jsonb
language plpgsql security definer set search_path to 'public' as $function$
begin
  if not public.is_admin() then raise exception 'admins only' using errcode = '42501'; end if;
  return query
    with people as (select user_id, row_number() over (order by random()) as n from (select distinct user_id from suggestion_answers) u)
    select jsonb_build_object('person', p.n, 'trip', a.trip, 'offers', a.offers, 'chosen', a.chosen, 'liked', a.liked, 'why', a.why, 'test', a.is_test)
    from suggestion_answers a join people p using (user_id) order by p.n, random();
end $function$;

revoke all on function public.save_suggestion_answer(jsonb) from public, anon;
revoke all on function public.forget_suggestion_answers() from public, anon;
revoke all on function public.export_suggestion_answers() from public, anon;
grant execute on function public.save_suggestion_answer(jsonb) to authenticated;
grant execute on function public.forget_suggestion_answers() to authenticated;
grant execute on function public.export_suggestion_answers() to authenticated;
