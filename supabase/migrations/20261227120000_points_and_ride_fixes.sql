-- Fixes to 20261227013003_rides.sql and 20261227013004_points_and_rewards.sql.
-- Applied to the live database on 27 Dec 2026, right after those files.
--
-- 1. Trip points. A booking turns 'completed' by itself when its time ends
--    (run_booking_maintenance), and nobody marks who came. So 100/150 points
--    went to people who booked and did not show up. Trip points are off until
--    bookings have attendance (K19). Then replace "false" below with the
--    attendance check.
-- 2. A cancellation request that the admin rejected no longer takes the trip
--    points away (only matters once 1 is switched on).
-- 3. ride_json: on a private ride the provider saw the traveller's pickup
--    address before accepting. Now it is hidden until accepted, like the phone
--    and like food orders. Shared rides keep showing the provider's own
--    meeting point.
--
-- To undo: create the two functions again from the two files named above.

create or replace function public.points_ledger(p_user uuid)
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
     and not exists (select 1 from public.booking_cancellations x where x.booking_id = b.id and x.status <> 'rejected')
     and false -- K19: replace with "the guide marked this person as present".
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

create or replace function public.ride_json(r public.ride_requests, p_for_provider boolean) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('id', r.id, 'offer', r.offer_id, 'from', r.from_town, 'to', r.to_town, 'start', r.starts_at,
    'provider', (select business_name from public.service_providers where id = r.provider_id),
    'people', r.people, 'seats', r.seats, 'per_person', r.per_person, 'price_fils', r.price_fils, 'status', r.status,
    'created_at', r.created_at, 'notes', r.notes, 'decline_reason', r.reason, 'driver', r.driver,
    'pickup', case when p_for_provider and r.status = 'waiting' and not r.per_person then '' else coalesce(r.pickup, '') end,
    'phone', case when p_for_provider and r.status = 'waiting' then null else r.phone end,
    'passenger', case when p_for_provider then public.person_name(r.user_id) else '' end,
    'problem', case when p_for_provider then null else (select s.body from public.service_reports s
        where s.kind = 'ride' and s.ref_id = r.id and s.user_id = r.user_id) end);
$$;
