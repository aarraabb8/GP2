-- =====================================================================
-- JordanSide-dev: test-account roles and passport stamp locations
-- Prepared 22 Dec 2026. NOT a migration: it is not in migrations/, so
-- `supabase db push` never runs it. Run it by hand in the Supabase
-- dashboard SQL editor, one part at a time, after Khaled agrees.
-- Take a backup first (README rule).
-- =====================================================================


-- ---------------------------------------------------------------------
-- PART 0 (read only). Run first and look at the results.
-- public.users and public.guides were built in the dashboard, so their
-- exact columns are not in the repo. These queries show them.
-- ---------------------------------------------------------------------

-- 0a. Which roles exist today, and the rule on public.users.role.
select role, count(*) from public.users group by role order by role;
select conname, pg_get_constraintdef(oid)
from pg_constraint where conrelid = 'public.users'::regclass and contype = 'c';

-- 0b. Columns of public.guides that must be filled when a row is created.
select column_name, data_type, column_default
from information_schema.columns
where table_schema = 'public' and table_name = 'guides'
  and is_nullable = 'NO' and column_default is null;

-- 0c. How the server decides "admin" and "approved guide".
select pg_get_functiondef('public.is_admin()'::regprocedure);
select pg_get_functiondef('public.is_approved_guide()'::regprocedure);

-- 0d. The three test accounts exist and have a public.users row.
--     Create them first: Authentication > Users > Add user (with
--     "Auto confirm user" ticked), or sign up in the app and confirm.
--     Replace the three addresses below.
select a.email, a.email_confirmed_at is not null as confirmed, u.id is not null as has_profile, u.role
from auth.users a left join public.users u on u.id = a.id
where a.email in ('ADMIN_EMAIL_HERE', 'GUIDE_EMAIL_HERE', 'TOURIST_EMAIL_HERE');


-- ---------------------------------------------------------------------
-- PART 1. Roles for the test accounts. Replace the addresses.
-- If 0a shows the role rule uses other words than 'admin' / 'guide' /
-- 'tourist', change them here to match before running.
-- ---------------------------------------------------------------------
begin;

-- Admin: is_admin() and the admin notifications read users.role = 'admin'.
update public.users set role = 'admin'
where id = (select id from auth.users where email = 'ADMIN_EMAIL_HERE');

-- Tourist: plain account, no change except making the role explicit.
update public.users set role = 'tourist'
where id = (select id from auth.users where email = 'TOURIST_EMAIL_HERE');

-- Guide: role, then a guides row (guides.id = users.id) set to approved.
-- is_sample = true so the app labels this test guide as a sample, because
-- approved guides are visible to every visitor through guide_profiles().
-- If 0b listed more required columns, add them to this insert.
update public.users set role = 'guide'
where id = (select id from auth.users where email = 'GUIDE_EMAIL_HERE');

insert into public.guides (id, approval_status, is_sample)
select id, 'approved', true from auth.users where email = 'GUIDE_EMAIL_HERE'
on conflict (id) do update set approval_status = 'approved', is_sample = true;

-- Check before committing: expect 3 rows with the right roles,
-- and the guide approved.
select a.email, u.role, g.approval_status, g.is_sample
from auth.users a
join public.users u on u.id = a.id
left join public.guides g on g.id = a.id
where a.email in ('ADMIN_EMAIL_HERE', 'GUIDE_EMAIL_HERE', 'TOURIST_EMAIL_HERE');

commit;   -- or: rollback;  if anything above looks wrong

-- There is no "provider" role on the server. Transport and food are
-- options a guide offers (guides.offers_transport / offers_food); the
-- app's partner sign-up has no table behind it yet. A provider test
-- account needs Khaled to decide how providers are stored first.


-- ---------------------------------------------------------------------
-- PART 2. Locations for the 21 passport stamps.
-- Today every stamp has latitude/longitude = null, so a location
-- check-in always answers "location_not_available".
-- geofence_m = how close (metres) the visitor must be, plus GPS accuracy.
-- Sources: Wikipedia article coordinates (en.wikipedia.org) or
-- OpenStreetMap objects (openstreetmap.org/<type>/<id>), read 22 Dec 2026.
-- Rows marked CHECK point at a broad area because the stamp name does
-- not name one exact place; confirm the spot before the demo.
-- ---------------------------------------------------------------------
begin;

update public.passport_stamps s set latitude = v.lat, longitude = v.lng, geofence_m = v.fence
from (values
  -- Petra
  ('treasury',       30.32208, 35.45154,  200),  -- Wikipedia: Al-Khazneh
  ('monastery',      30.33778, 35.43111,  300),  -- Wikipedia: Ed-Deir, Petra
  ('royal-tombs',    30.32882, 35.44972,  300),  -- OSM way/115515462 "Royal Tombs"
  ('high-place',     30.32148, 35.44699,  300),  -- OSM way/40995686 "Al-Madbah" (High Place of Sacrifice)
  ('petra-siq',      30.32291, 35.45604,  600),  -- OSM way/659361292 "As-Siq" (1.2 km gorge, wide fence)
  -- Wadi Rum
  ('um-fruth',       29.46873, 35.44923,  300),  -- OSM node/1025849115 "Um Fruth". CHECK: the app's own list had 29.5262, 35.4630 (about 6.5 km away)
  ('rum-camp',       29.57478, 35.42183, 2000),  -- OSM way/133897691 Wadi Rum Village. CHECK: "Desert Camp" names no single camp
  -- Amman
  ('amman-citadel',  31.95448, 35.93671,  300),  -- OSM node/6173897738 "Amman Citadel"
  ('roman-theatre',  31.95169, 35.93931,  200),  -- Wikipedia: Roman Theatre (Amman)
  ('rainbow-street', 31.95062, 35.92311,  500),  -- Wikipedia: Rainbow Street
  -- Jerash
  ('hadrians-arch',  32.27222, 35.89111,  200),  -- Wikipedia: Arch of Hadrian (Jerash); OSM way/116438102 agrees
  ('oval-plaza',     32.27748, 35.89072,  200),  -- OSM way/115555864 "Oval Plaza (Forum)"
  -- Ajloun
  ('ajloun-castle',  32.32521, 35.72728,  300),  -- Wikipedia: Ajloun Castle
  ('ajloun-forest',  32.38111, 35.76472, 1000),  -- Wikipedia: Ajloun Forest Reserve
  -- Dead Sea
  ('deadsea-shore',  31.70011, 35.58263,  500),  -- OSM way/133896436 Amman Tourist Beach. CHECK: "Salt Shore" names no single beach
  ('mujib-siq',      31.46583, 35.57333, 1000),  -- Wikipedia: Wadi Mujib. CHECK: point the fence at the Siq Trail entrance if known
  -- Aqaba
  ('aqaba-reef',     29.43056, 34.97194, 1000),  -- Wikipedia: Aqaba Marine Reserve. CHECK: "Coral Reef" names no single dive site
  ('aqaba-gulf',     29.42329, 34.97338, 1000),  -- OSM way/364376855 Aqaba South Beach. CHECK: "Gulf Shore" names no single beach
  -- More of Jordan
  ('dana-village',   30.67510, 35.61054,  500),  -- OSM way/303608680 "Dana Village"
  ('qusayr-amra',    31.80170, 36.58730,  300),  -- Wikipedia: Qusayr 'Amra
  ('salt-old-town',  32.03333, 35.73333, 1000)   -- Wikipedia: As-Salt (town centre). CHECK: old town, wide fence
) as v(id, lat, lng, fence)
where s.id = v.id;

-- Expect 21 rows, none null.
select id, latitude, longitude, geofence_m from public.passport_stamps order by id;

commit;   -- or: rollback;
