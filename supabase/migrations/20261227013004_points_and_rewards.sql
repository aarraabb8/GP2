-- NOT APPLIED to the live database. Tested on a local copy only (27 Dec 2026).
-- Needs the three files before it.
--
-- Points and rewards. Points are never stored or sent by the app: they are
-- calculated from what the server already knows is completed (trips, rides,
-- activities the organiser marked, passport stamps) minus what was spent.
-- Values: owner decision of 22 Dec 2026 (docs/handoff/DECISIONS.md). The value
-- for activities (50, like a ride) is new and still to be confirmed.
--
-- The list of rewards starts empty on purpose. An admin adds a reward only
-- after a real partner agreed to it.
--
-- Only adds things. To undo: drop the functions of this file, then the tables
-- reward_vouchers and rewards.

create table public.rewards (
  id uuid primary key default gen_random_uuid(),
  category text not null check (category in ('restaurants', 'rides', 'trips', 'gifts')),
  kind text not null check (kind in ('voucher', 'code', 'discount', 'gift')),
  cost integer not null check (cost between 10 and 10000),
  -- 1 Bronze, 2 Silver, 3 Gold
  level integer not null default 1 check (level between 1 and 3),
  title_en text not null check (char_length(btrim(title_en)) between 3 and 80),
  title_ar text not null check (char_length(btrim(title_ar)) between 3 and 80),
  partner_en text not null check (char_length(btrim(partner_en)) between 2 and 80),
  partner_ar text not null check (char_length(btrim(partner_ar)) between 2 and 80),
  use_en text not null check (char_length(btrim(use_en)) between 3 and 200),
  use_ar text not null check (char_length(btrim(use_ar)) between 3 and 200),
  days integer not null default 30 check (days between 1 and 365),
  -- How many are left. Null: no limit.
  stock integer check (stock >= 0),
  active boolean not null default true,
  created_by uuid references public.users(id) on delete set null,
  created_at timestamptz not null default now()
);
create index rewards_created_by_idx on public.rewards (created_by);

create table public.reward_vouchers (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  reward_id uuid not null references public.rewards(id),
  code text not null unique,
  cost integer not null check (cost > 0),
  taken_at timestamptz not null default now(),
  until timestamptz not null,
  used_at timestamptz
);
create index reward_vouchers_user_idx on public.reward_vouchers (user_id);
create index reward_vouchers_reward_idx on public.reward_vouchers (reward_id);

alter table public.rewards enable row level security;
alter table public.reward_vouchers enable row level security;
revoke all on public.rewards, public.reward_vouchers from anon, authenticated;
grant select on public.rewards, public.reward_vouchers to authenticated;
create policy "admin reads rewards" on public.rewards for select to authenticated using ((select public.is_admin()));
create policy "admin reads vouchers" on public.reward_vouchers for select to authenticated using ((select public.is_admin()));
create trigger audit_rewards after insert or update or delete on public.rewards
  for each row execute function public.audit_row();
create trigger audit_reward_vouchers after insert or update or delete on public.reward_vouchers
  for each row execute function public.audit_row();

-- Every line of the history of one person. The stamp rules are the same as
-- computeProgress() in lib/features/passport/progress/passport_progress.dart.
create function public.points_ledger(p_user uuid)
returns table (id text, kind text, points integer, at timestamptz, title_en text, title_ar text)
language sql stable security definer set search_path = public as $$
  with st as (
    select s.stamp_id, s.collected_at, c.region_id, c.theme, c.name_en, c.name_ar, r.name_en as region_en, r.name_ar as region_ar,
           row_number() over (order by s.collected_at, s.stamp_id) as n,
           row_number() over (partition by c.region_id order by s.collected_at, s.stamp_id) as in_region,
           row_number() over (partition by c.theme order by s.collected_at, s.stamp_id) as in_kind,
           (select count(*) from public.passport_stamps x where x.region_id = c.region_id) as region_size
      from public.passport_user_stamps s
      join public.passport_stamps c on c.id = s.stamp_id
      join public.passport_regions r on r.id = c.region_id
     where s.user_id = p_user),
  firsts as (
    select st.*, row_number() over (partition by (in_region = 1) order by n) as region_no,
           row_number() over (partition by (in_kind = 1) order by n) as kind_no from st)
  select 'trip:' || b.id, case b.model when 'private_guide' then 'privateGuide' else 'groupTrip' end,
         case b.model when 'private_guide' then 150 else 100 end, public.app_booking_ends_at(b), b.title_en, b.title_ar
    from public.app_bookings b where b.user_id = p_user and b.status = 'completed'
     and not exists (select 1 from public.booking_cancellations x where x.booking_id = b.id)
  union all
  select 'ride:' || r.id, 'ride', 50, coalesce(r.completed_at, r.starts_at),
         'Ride, ' || f.name_en || ' to ' || t.name_en, 'مشوار ' || f.name_ar || ' إلى ' || t.name_ar
    from public.ride_requests r join public.towns f on f.id = r.from_town join public.towns t on t.id = r.to_town
   where r.user_id = p_user and r.status = 'completed'
  union all
  select 'activity:' || a.id, 'activity', 50, coalesce(j.marked_at, a.starts_at), a.title, a.title
    from public.activity_joins j join public.activities a on a.id = j.activity_id
   where j.user_id = p_user and j.status = 'joined' and j.attended and a.status = 'approved'
  union all
  select 'stamp:' || stamp_id, 'stamp', 10, collected_at, name_en, name_ar from st
  union all
  select 'firstInRegion:' || region_id, 'firstInRegion', 10, collected_at, region_en, region_ar from st where in_region = 1
  union all
  select 'regionComplete:' || region_id, 'regionComplete', 15, collected_at, region_en, region_ar from st where in_region = region_size
  union all
  select 'challenge:first-steps', 'challenge', 20, collected_at, 'First steps', 'الخطوات الأولى' from st where n = 2
  union all
  select 'challenge:beyond-one-city', 'challenge', 30, collected_at, 'Beyond one city', 'أبعد من مدينة واحدة'
    from firsts where in_region = 1 and region_no = 3
  union all
  select 'challenge:many-sides', 'challenge', 30, collected_at, 'Many sides of Jordan', 'وجوه الأردن المتعددة'
    from firsts where in_kind = 1 and kind_no = 3
  union all
  select 'spent:' || v.id, 'spent', -v.cost, v.taken_at, w.title_en, w.title_ar
    from public.reward_vouchers v join public.rewards w on w.id = v.reward_id where v.user_id = p_user;
$$;

create function public.reward_json(w public.rewards) returns jsonb
language sql stable set search_path = public as $$
  select jsonb_build_object('id', w.id, 'category', w.category, 'kind', w.kind, 'cost', w.cost, 'level', w.level,
    'title_en', w.title_en, 'title_ar', w.title_ar, 'partner_en', w.partner_en, 'partner_ar', w.partner_ar,
    'use_en', w.use_en, 'use_ar', w.use_ar, 'days', w.days, 'left', w.stock);
$$;

create function public.my_points() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare uid uuid := public.need_user();
begin
  return jsonb_build_object(
    'entries', coalesce((select jsonb_agg(to_jsonb(l) order by l.at desc) from public.points_ledger(uid) l), '[]'::jsonb),
    'vouchers', coalesce((select jsonb_agg(jsonb_build_object('id', v.id, 'code', v.code, 'cost', v.cost, 'taken_at', v.taken_at,
        'until', v.until, 'used_at', v.used_at, 'reward', public.reward_json(w)) order by v.taken_at desc)
        from public.reward_vouchers v join public.rewards w on w.id = v.reward_id where v.user_id = uid), '[]'::jsonb),
    'rewards', coalesce((select jsonb_agg(public.reward_json(w) order by w.cost) from public.rewards w
        where w.active and (w.stock is null or w.stock > 0)), '[]'::jsonb));
end $$;

create function public.take_reward(p_reward uuid) returns uuid
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); w public.rewards; have int; ever int; new_id uuid;
begin
  -- One at a time per person, so points cannot be spent twice.
  perform pg_advisory_xact_lock(hashtextextended('take_reward:' || uid, 0));
  select * into w from public.rewards where id = p_reward and active for update;
  if w.id is null or w.stock = 0 then raise exception 'This reward is not available now.' using errcode = '22023'; end if;
  select coalesce(sum(points), 0), coalesce(sum(points) filter (where kind <> 'spent'), 0) into have, ever from public.points_ledger(uid);
  if (case when ever >= 800 then 3 when ever >= 300 then 2 else 1 end) < w.level then
    raise exception 'Your level is too low for this reward.' using errcode = '22023';
  end if;
  if have < w.cost then raise exception 'You do not have enough points.' using errcode = '22023'; end if;
  insert into public.reward_vouchers (user_id, reward_id, code, cost, until)
  values (uid, w.id, 'JS-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8)), w.cost, now() + make_interval(days => w.days))
  returning id into new_id;
  update public.rewards set stock = stock - 1 where id = w.id and stock is not null;
  return new_id;
end $$;

-- The person taps this in front of the partner.
create function public.use_voucher(p_voucher uuid) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user();
begin
  update public.reward_vouchers set used_at = now() where id = p_voucher and user_id = uid and used_at is null and until > now();
  if not found then raise exception 'This voucher was used or has ended.' using errcode = '22023'; end if;
end $$;

-- p_id null adds a reward. Vouchers already taken keep their cost and date.
create function public.save_reward(p_id uuid, p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_admin(); out_id uuid;
begin
  if p_id is null then
    insert into public.rewards (category, kind, cost, level, title_en, title_ar, partner_en, partner_ar, use_en, use_ar, days, stock, active, created_by)
    values (p ->> 'category', p ->> 'kind', (p ->> 'cost')::int, (p ->> 'level')::int, p ->> 'title_en', p ->> 'title_ar',
            p ->> 'partner_en', p ->> 'partner_ar', p ->> 'use_en', p ->> 'use_ar', (p ->> 'days')::int, (p ->> 'stock')::int,
            coalesce((p ->> 'active')::boolean, true), uid)
    returning id into out_id;
  else
    update public.rewards set category = p ->> 'category', kind = p ->> 'kind', cost = (p ->> 'cost')::int, level = (p ->> 'level')::int,
      title_en = p ->> 'title_en', title_ar = p ->> 'title_ar', partner_en = p ->> 'partner_en', partner_ar = p ->> 'partner_ar',
      use_en = p ->> 'use_en', use_ar = p ->> 'use_ar', days = (p ->> 'days')::int, stock = (p ->> 'stock')::int,
      active = coalesce((p ->> 'active')::boolean, true) where id = p_id returning id into out_id;
    if out_id is null then raise exception 'Reward not found.' using errcode = '22023'; end if;
  end if;
  return out_id;
exception when check_violation or not_null_violation or invalid_text_representation then
  raise exception 'Check the reward details.' using errcode = '22023';
end $$;

revoke all on function public.points_ledger(uuid), public.reward_json(public.rewards) from public, anon, authenticated;
revoke all on function public.my_points(), public.take_reward(uuid), public.use_voucher(uuid), public.save_reward(uuid, jsonb)
  from public, anon, authenticated;
grant execute on function public.my_points(), public.take_reward(uuid), public.use_voucher(uuid), public.save_reward(uuid, jsonb) to authenticated;
