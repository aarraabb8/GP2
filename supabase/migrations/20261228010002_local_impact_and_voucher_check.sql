-- NOT APPLIED to the live database. Tested on a local copy only (28 Dec 2026).
-- Needs 20261228010001_booking_attendance.sql.
--
-- 1. Local impact. What a traveller's finished trips, food, rides and
--    activities were worth to the local people who ran them, and the same
--    totals for the admin. Nothing is stored: it is calculated from what the
--    server already knows is finished. The amounts are the prices of the
--    bookings. People pay each other directly, so nobody here knows whether
--    the money was really paid, and the app and the admin site say so.
-- 2. A check of a reward code for the admin, when a partner sends a code and
--    asks whether it is real.
--
-- Only adds functions. To undo:
--   drop function public.check_voucher(text, boolean), public.impact_totals(),
--     public.my_impact(), public.impact_rows(uuid);

-- One row for every finished thing. p_user null: everybody.
-- exact is false when part of the price was open at booking time.
create function public.impact_rows(p_user uuid)
returns table (kind text, ref uuid, user_id uuid, local_id uuid, who text, title_en text, title_ar text,
               at timestamptz, people integer, amount_fils integer, exact boolean)
language sql stable security definer set search_path = public as $$
  select 'trip', b.id, b.user_id, b.guide_id, b.guide_name, b.title_en, b.title_ar, b.starts_at, b.participants, b.amount_fils, b.amount_complete
    from public.app_bookings b join public.booking_attendance h on h.booking_id = b.id and h.status = 'present'
   where (p_user is null or b.user_id = p_user) and public.booking_is_on(b) and public.app_booking_ends_at(b) < now()
  union all
  -- The kitchen's name only. The home of a cook is never part of an answer.
  select 'food', o.id, o.user_id, o.cook_id, p.business_name, 'Home-cooked food', 'أكل بيتي', o.deliver_at, null, o.food_fils + o.delivery_fils, true
    from public.food_orders o left join public.service_providers p on p.id = o.cook_id
   where (p_user is null or o.user_id = p_user) and o.status = 'delivered'
  union all
  select 'ride', r.id, r.user_id, r.provider_id, p.business_name, f.name_en || ' to ' || t.name_en, f.name_ar || ' إلى ' || t.name_ar,
         r.starts_at, r.people, r.price_fils, true
    from public.ride_requests r left join public.service_providers p on p.id = r.provider_id
    join public.towns f on f.id = r.from_town join public.towns t on t.id = r.to_town
   where (p_user is null or r.user_id = p_user) and r.status = 'completed'
  union all
  select 'activity', a.id, j.user_id, g.id, g.name, a.title, a.title, a.starts_at, j.people, a.price_fils * j.people, true
    from public.activity_joins j join public.activities a on a.id = j.activity_id join public.activity_groups g on g.id = a.group_id
   where (p_user is null or j.user_id = p_user) and j.status = 'joined' and j.attended and a.status = 'approved' and a.ends_at < now();
$$;

create function public.my_impact() returns setof jsonb
language plpgsql stable security definer set search_path = public as $$
declare uid uuid := public.need_user();
begin
  return query select jsonb_build_object('kind', i.kind, 'ref', i.ref, 'local', i.local_id, 'who', coalesce(i.who, ''),
      'title_en', i.title_en, 'title_ar', i.title_ar, 'at', i.at, 'amount_fils', i.amount_fils, 'exact', i.exact)
    from public.impact_rows(uid) i order by i.at desc limit 500;
end $$;

-- For the admin. test is true for everything that touches a test account
-- (their ids start with 5a3b1e00-), so invented trips never mix into the real
-- numbers.
create function public.impact_totals() returns setof jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  perform public.need_admin();
  return query select jsonb_build_object('test', x.test, 'kind', x.kind, 'done', count(*), 'travellers', count(distinct x.user_id),
      'locals', count(distinct x.local_id), 'amount_fils', coalesce(sum(x.amount_fils), 0), 'exact', bool_and(x.exact))
    from (select i.*, coalesce(i.user_id::text like '5a3b1e00-%' or i.local_id::text like '5a3b1e00-%', false) as test
            from public.impact_rows(null) i) x
   group by grouping sets ((x.test, x.kind), (x.test)) order by x.test, x.kind nulls first;
end $$;

-- p_use false only looks. result: ready, used_now, used, ended, unknown.
create function public.check_voucher(p_code text, p_use boolean default false) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v public.reward_vouchers; w public.rewards; r text;
begin
  perform public.need_admin();
  select * into v from public.reward_vouchers where code = upper(btrim(p_code)) for update;
  if v.id is null then return jsonb_build_object('result', 'unknown'); end if;
  select * into w from public.rewards where id = v.reward_id;
  r := case when v.used_at is not null then 'used' when v.until <= now() then 'ended' else 'ready' end;
  if r = 'ready' and p_use then
    update public.reward_vouchers set used_at = now() where id = v.id returning * into v;
    r := 'used_now';
  end if;
  return jsonb_build_object('result', r, 'code', v.code, 'title_en', w.title_en, 'title_ar', w.title_ar,
    'partner_en', w.partner_en, 'partner_ar', w.partner_ar, 'taken_at', v.taken_at, 'until', v.until, 'used_at', v.used_at);
end $$;

revoke all on function public.impact_rows(uuid) from public, anon, authenticated;
revoke all on function public.my_impact(), public.impact_totals(), public.check_voucher(text, boolean) from public, anon, authenticated;
grant execute on function public.my_impact(), public.impact_totals(), public.check_voucher(text, boolean) to authenticated;
