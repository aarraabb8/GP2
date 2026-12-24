-- =====================================================================
-- JordanSide-dev: 14 SAMPLE group trips led by guides
-- Prepared 24 Dec 2026. NOT a migration: it is not in migrations/, so
-- `supabase db push` never runs it. NOT RUN and not tested on a database.
-- Run it by hand in the Supabase dashboard SQL editor, one part at a time,
-- after Khaled agrees. Take a backup first (README rule).
--
-- It adds rows only. It changes no table, function, policy or booking rule.
--
-- Good to know before running:
--  * Every title says "(sample)" / "(تجريبية)", because group_trips has no
--    is_sample column. Prices, seats and times are examples, not real offers.
--  * A trip needs an approved guide. By default only guides marked
--    is_sample get trips, so no real guide is shown leading a trip they do
--    not lead. The trips are shared out between all of them in turn.
--    2026-12-22_test_accounts_and_stamp_locations.sql, part 1, shows how to
--    make a sample guide. Use two or three to see trips by several guides.
--  * The server treats these like any trip: a signed-in user who books one
--    gets a real "confirmed" row in app_bookings, and the guide shows as
--    busy for private requests at the time of the trip.
-- =====================================================================


-- ---------------------------------------------------------------------
-- PART 1 (read only). Who will lead the trips? Expect at least one row.
-- ---------------------------------------------------------------------
select g.id, u.first_name, u.last_name, g.approval_status, g.is_sample
from public.guides g
join public.users u on u.id = g.id
where g.approval_status = 'approved'
order by g.is_sample desc, g.id;


-- ---------------------------------------------------------------------
-- PART 2. Add the trips. Safe to run again: trips that exist are skipped.
-- Dates count from the day you run it, one trip a day at most, so a guide
-- never has two at once. Times are Jordan time.
-- ---------------------------------------------------------------------
begin;

do $$
begin
  if not exists (select 1 from public.guides where approval_status = 'approved' and is_sample) then
    raise exception 'No approved sample guide. Create one first (see the notes at the top).';
  end if;
end $$;

with leaders as (
  select g.id,
         coalesce(nullif(btrim(concat_ws(' ', u.first_name, u.last_name)), ''), 'Sample guide') as name,
         row_number() over (order by g.id) - 1 as n,
         count(*) over () as total
  from public.guides g
  join public.users u on u.id = g.id
  where g.approval_status = 'approved' and g.is_sample
),
trips (no, day, start_time, hours, title_en, title_ar, dest_en, dest_ar, about_en, about_ar,
       meet_en, meet_ar, seats, price_fils, min_age, image) as (values
  ( 1,  4, time '08:00', 8, 'Petra: the Siq and the Treasury', 'البترا: السيق والخزنة', 'Petra', 'البترا',
    'A day on foot through the Siq to the Treasury and the Royal Tombs.', 'يوم مشي بالسيق للخزنة والأضرحة الملكية.',
    'Petra Visitor Centre', 'مركز زوّار البترا', 14, 35000, 8, 'assets/images/discover/petra_siq.png'),
  ( 2,  5, time '15:00', 4, 'Wadi Rum at sunset', 'غروب وادي رم', 'Wadi Rum', 'وادي رم',
    'An afternoon among the dunes, ending with the sunset.', 'بعد الظهر بين الكثبان، وبنختم بالغروب.',
    'Wadi Rum Visitor Centre', 'مركز زوّار وادي رم', 12, 30000, 6, 'assets/images/discover/wadi_rum_dunes.png'),
  ( 3,  6, time '09:00', 5, 'Jerash with a storyteller', 'جرش مع حكاياتها', 'Jerash', 'جرش',
    'The Roman city at an easy pace: Hadrian''s Arch, the Oval Plaza and the theatres.', 'المدينة الرومانية على مهل: قوس هادريان والساحة البيضاوية والمسارح.',
    'Hadrian''s Arch, Jerash', 'قوس هادريان، جرش', 16, 20000, 6, null),
  ( 4,  7, time '16:00', 3, 'Downtown Amman on foot', 'وسط البلد مشي', 'Amman', 'عمّان',
    'Old stairs, markets and the Roman Theatre.', 'أدراج قديمة وأسواق والمدرج الروماني.',
    'Roman Theatre, Amman', 'المدرج الروماني، عمّان', 15, 15000, 6, 'assets/images/redesign/amman_limestone.jpg'),
  ( 5,  8, time '08:30', 5, 'Ajloun Castle and the forest', 'قلعة عجلون والغابة', 'Ajloun', 'عجلون',
    'The castle first, then a walk among the oaks.', 'القلعة أول، وبعدها مشي بين البلوط.',
    'Ajloun Castle entrance', 'مدخل قلعة عجلون', 14, 22000, 8, 'assets/images/discover/ajloun_forest.png'),
  ( 6,  9, time '10:00', 6, 'A slow day at the Dead Sea', 'يوم رايق بالبحر الميت', 'Dead Sea', 'البحر الميت',
    'Time to float and rest by the water.', 'وقت للطفو والراحة عند المي.',
    'Amman Tourist Beach, Dead Sea', 'شاطئ عمّان السياحي، البحر الميت', 16, 25000, 6, 'assets/images/discover/dead_sea.png'),
  ( 7, 10, time '09:00', 5, 'Umm Qais and its views', 'أم قيس وإطلالاتها', 'Umm Qais', 'أم قيس',
    'The ruins of Gadara and the view to the north.', 'آثار جدارا والإطلالة على الشمال.',
    'Umm Qais site entrance', 'مدخل موقع أم قيس', 14, 22000, 6, null),
  ( 8, 11, time '08:00', 6, 'Dana village walk', 'مشي بقرية ضانا', 'Dana', 'ضانا',
    'The stone village and a walk along the edge of the valley.', 'القرية الحجرية ومشي على طرف الوادي.',
    'Dana village entrance', 'مدخل قرية ضانا', 12, 28000, 10, 'assets/images/discover/dana_village.png'),
  ( 9, 12, time '09:30', 5, 'Madaba mosaics', 'فسيفساء مادبا', 'Madaba', 'مادبا',
    'The map church and the old town, with time for the workshops.', 'كنيسة الخارطة والبلدة القديمة، ووقت للمشاغل.',
    'St George''s Church, Madaba', 'كنيسة القديس جاورجيوس، مادبا', 14, 20000, 6, null),
  (10, 13, time '10:00', 4, 'As-Salt old streets', 'شوارع السلط القديمة', 'As-Salt', 'السلط',
    'Yellow stone houses, stairs and the market street.', 'بيوت الحجر الأصفر والأدراج وشارع السوق.',
    'Historic Old Salt Museum', 'متحف السلط التاريخي', 14, 15000, 6, 'assets/images/redesign/salt_courtyard.jpg'),
  (11, 14, time '09:00', 4, 'Little Petra in the morning', 'البترا الصغيرة الصبح', 'Little Petra', 'البترا الصغيرة',
    'A short canyon walk, quieter than the big site.', 'مشي قصير بالسيق البارد، أهدى من الموقع الكبير.',
    'Little Petra car park', 'موقف البترا الصغيرة', 12, 18000, 6, null),
  (12, 15, time '10:00', 5, 'Azraq wetland and birds', 'واحة الأزرق والطيور', 'Azraq', 'الأزرق',
    'The wetland paths and the birds that stop there.', 'ممرات المحمية والطيور اللي بتوقف فيها.',
    'Azraq Wetland Reserve', 'محمية الأزرق المائية', 12, 24000, 6, null),
  (13, 16, time '14:00', 18, 'Night camp in Wadi Rum', 'ليلة تخييم بوادي رم', 'Wadi Rum', 'وادي رم',
    'Sunset, dinner at the camp and a night under the stars.', 'غروب وعشا بالمخيم وليلة تحت النجوم.',
    'Wadi Rum Visitor Centre', 'مركز زوّار وادي رم', 12, 45000, 8, 'assets/images/discover/wadi_rum_camp.png'),
  (14, 18, time '07:00', 9, 'Petra: up to the Monastery', 'البترا: طلعة الدير', 'Petra', 'البترا',
    'A long day with many steps, for people who walk often.', 'يوم طويل وأدراج كثيرة، للي متعوّدين يمشوا.',
    'Petra Visitor Centre', 'مركز زوّار البترا', 10, 40000, 12, null)
)
insert into public.group_trips as g (
  id, guide_id, guide_name, title_en, title_ar, destination_en, destination_ar, description_en, description_ar,
  starts_at, ends_at, meeting_point_en, meeting_point_ar, capacity, price_per_seat_fils, family, image,
  published, review_status, reviewed_at)
select
  -- Fixed ids, so part 3 removes exactly these rows and nothing else.
  ('5a3b1e00-0000-4000-8000-' || lpad(t.no::text, 12, '0'))::uuid,
  l.id, l.name,
  t.title_en || ' (sample)', t.title_ar || ' (تجريبية)', t.dest_en, t.dest_ar,
  t.about_en || ' Sample trip: the price and times are examples.', t.about_ar || ' رحلة تجريبية: السعر والمواعيد أمثلة.',
  s.starts_at, s.starts_at + make_interval(hours => t.hours),
  t.meet_en, t.meet_ar, t.seats, t.price_fils,
  jsonb_build_object('children_allowed', true, 'family_friendly', t.min_age <= 8, 'minimum_age', t.min_age),
  t.image, true, 'approved', now()
from trips t
join leaders l on l.n = (t.no - 1) % l.total
cross join lateral (
  select (((now() at time zone 'Asia/Amman')::date + t.day) + t.start_time) at time zone 'Asia/Amman' as starts_at
) s
on conflict (id) do nothing;

-- Check before committing: 14 rows, shared out between the guides.
select guide_name, title_en, destination_en, starts_at at time zone 'Asia/Amman' as starts_jordan, price_per_seat_fils / 1000.0 as jod
from public.group_trips
where id::text like '5a3b1e00-0000-4000-8000-%'
order by starts_at;

commit;   -- or: rollback;  if anything above looks wrong


-- ---------------------------------------------------------------------
-- PART 3 (only when you want them gone). Removes these sample trips. A
-- trip somebody booked cannot be deleted, so it is hidden instead.
-- ---------------------------------------------------------------------
-- begin;
-- update public.group_trips set published = false
--   where id::text like '5a3b1e00-0000-4000-8000-%';
-- delete from public.group_trips t
--   where t.id::text like '5a3b1e00-0000-4000-8000-%'
--     and not exists (select 1 from public.app_bookings b where b.trip_id = t.id);
-- commit;
