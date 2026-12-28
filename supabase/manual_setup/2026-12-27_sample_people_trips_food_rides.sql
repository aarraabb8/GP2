-- =====================================================================
-- JordanSide-dev: SAMPLE people, trips, food and rides (27 Dec 2026)
-- NOT a migration: `supabase db push` never runs it.
--
-- Adds rows only: 10 guides with 1 trip each, 9 home cooks with dishes,
-- 3 transport companies with rides both ways. No table, function, policy
-- or existing row is changed.
--
-- The people, companies, prices and seats are INVENTED. The places, winter
-- opening hours and walking routes were checked on the web on 27 Dec 2026.
-- What the app shows as a sample: guides (is_sample), trip titles, and the
-- names of cooks and companies.
--
-- Every account ends in @sample.jordanside.example (.example is reserved, so
-- the addresses belong to nobody). The accounts have NO password: nobody can
-- sign in until PART 2 is run by a person. Never write a password here.
-- No phone numbers, licence numbers, documents or ratings were invented.
--
-- 28 Dec 2026: ayham asked for no "sample" word next to these people. The file
-- 2026-12-28_more_test_people_and_places.sql takes it out and changes the
-- addresses to @jordanside.example. Remove the accounts with PART 2 of that
-- file: PARTS 2 and 3 below no longer find them.
-- =====================================================================

-- ---------------------------------------------------------------------
-- PART 1. Add everything. Safe to run again: rows that exist are skipped.
-- ---------------------------------------------------------------------
begin;

-- 1a. Accounts. The trigger on auth.users makes the public.users rows.
create temp table s_people (n int, kind text, mail text, first text, last text) on commit drop;
insert into s_people values
  ( 1,'guide','guide.petra',   'Laith', 'Al-Wardi'),
  ( 2,'guide','guide.rum',     'Saqer', 'Al-Ramli'),
  ( 3,'guide','guide.jerash',  'Dana',  'Al-Amoudi'),
  ( 4,'guide','guide.deadsea', 'Yousef','Al-Malhi'),
  ( 5,'guide','guide.amman',   'Rand',  'Al-Daraj'),
  ( 6,'guide','guide.ajloun',  'Tareq', 'Al-Ballout'),
  ( 7,'guide','guide.madaba',  'Mira',  'Al-Fusaifisi'),
  ( 8,'guide','guide.dana',    'Anas',  'Al-Wadi'),
  ( 9,'guide','guide.karak',   'Hala',  'Al-Qalaa'),
  (10,'guide','guide.aqaba',   'Bahaa', 'Al-Murjani'),
  (21,'food','cook.amman',     'Umm Layan', '(sample)'),
  (22,'food','cook.madaba',    'Umm Yazan', '(sample)'),
  (23,'food','cook.jerash',    'Umm Taym',  '(sample)'),
  (24,'food','cook.ajloun',    'Abu Zaid',  '(sample)'),
  (25,'food','cook.karak',     'Umm Hashem','(sample)'),
  (26,'food','cook.dana',      'Umm Nayef', '(sample)'),
  (27,'food','cook.petra',     'Umm Saqr',  '(sample)'),
  (28,'food','cook.rum',       'Abu Falah', '(sample)'),
  (29,'food','cook.aqaba',     'Umm Naseem','(sample)'),
  (41,'transport','ride.zaytouna','Zaytouna','Rides (sample)'),
  (42,'transport','ride.ghaima',  'Ghaima',  'Shuttle (sample)'),
  (43,'transport','ride.najma',   'Najma',   'Vans (sample)');
alter table s_people add id uuid, add email text;
update s_people set id = ('5a3b1e00-0000-4000-9000-' || lpad(n::text, 12, '0'))::uuid,
                    email = mail || '@sample.jordanside.example';

insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change, raw_app_meta_data, raw_user_meta_data)
select '00000000-0000-0000-0000-000000000000', id, 'authenticated', 'authenticated', email, '', now(), now(), now(), '', '', '', '',
  '{"provider":"email","providers":["email"]}',
  jsonb_build_object('sub', id, 'email', email, 'first_name', first, 'last_name', last,
                     'email_verified', true, 'phone_verified', false, 'onboarding_completed', true)
from s_people on conflict (id) do nothing;

insert into auth.identities (provider_id, user_id, identity_data, provider, created_at, updated_at)
select id::text, id, jsonb_build_object('sub', id, 'email', email, 'first_name', first, 'last_name', last,
                                        'email_verified', true, 'phone_verified', false), 'email', now(), now()
from s_people on conflict (provider_id, provider) do nothing;

update public.users u set role = case p.kind when 'guide' then 'guide' else 'provider' end
from s_people p where p.id = u.id and u.role = 'tourist';

-- 1b. Guides. licence_verified stays false: there is no licence to check.
insert into public.guides (id, approval_status, is_sample, regions, languages, specialities, offers_food, offers_transport,
                           price_per_day_fils, headline_en, headline_ar, bio, bio_ar)
select p.id, 'approved', true, v.regions, v.langs, v.spec, v.food, true, v.fee,
  v.head_en, v.head_ar,
  v.bio_en || ' This is a sample profile, not a real person.', v.bio_ar || ' هذا ملف تجريبي، مش شخص حقيقي.'
from (values
  ( 1, array['Petra'], array['Arabic','English'], array['History','Walking'], true, 60000,
    'Petra on foot, before the crowds', 'البترا مشي، قبل الزحمة',
    'Walks Petra early and at an easy pace, with time for the Royal Tombs.', 'بمشي بالبترا من الصبح وعلى مهل، مع وقت للأضرحة الملكية.'),
  ( 2, array['Wadi Rum'], array['Arabic','English'], array['Desert','Camping'], true, 65000,
    'Desert drives and nights under the stars', 'جولات صحرا وليالي تحت النجوم',
    'Plans the desert day around the sunset and the evening fire.', 'برتّب يوم الصحرا على الغروب وقعدة النار.'),
  ( 3, array['Jerash'], array['Arabic','English','French'], array['History','Families'], true, 50000,
    'The Roman city, told as a story', 'المدينة الرومانية مثل الحكاية',
    'Shows Jerash street by street, with stops for children.', 'بفرجيك جرش شارع شارع، مع وقفات للأطفال.'),
  ( 4, array['Dead Sea'], array['Arabic','English'], array['Relaxing','Families'], false, 45000,
    'A slow day at the lowest place on earth', 'يوم رايق بأخفض مكان بالعالم',
    'Explains how to float safely, then leaves you time to rest.', 'بشرحلك كيف تطفو بأمان، وبعدها وقتك للراحة.'),
  ( 5, array['Amman'], array['Arabic','English'], array['City walks','Food'], true, 40000,
    'Stairs, markets and old Amman', 'أدراج وأسواق وعمّان القديمة',
    'Takes the old stairs from the Citadel down to the markets.', 'بنزل على الأدراج القديمة من القلعة للأسواق.'),
  ( 6, array['Ajloun'], array['Arabic','English'], array['Nature','Walking'], true, 45000,
    'A castle and an oak forest in one day', 'قلعة وغابة بلوط بيوم واحد',
    'Joins the castle with an easy forest walk.', 'بجمع بين القلعة ومشي سهل بالغابة.'),
  ( 7, array['Madaba'], array['Arabic','English','Italian'], array['Art','History'], true, 45000,
    'Mosaics and the view from Mount Nebo', 'الفسيفساء وإطلالة جبل نيبو',
    'Reads the mosaic map with you, piece by piece.', 'بقرأ معك خارطة الفسيفساء قطعة قطعة.'),
  ( 8, array['Dana'], array['Arabic','English'], array['Nature','Villages'], true, 50000,
    'The stone village above the valley', 'القرية الحجرية فوق الوادي',
    'Keeps to the village paths in winter, when the high trails are closed.', 'بالشتا بمشي بطرق القرية، لأن المسارات العالية مسكّرة.'),
  ( 9, array['Karak'], array['Arabic','English'], array['History','Castles'], true, 45000,
    'Halls and tunnels of Karak Castle', 'قاعات وأنفاق قلعة الكرك',
    'Walks the castle from the upper court to the lower halls.', 'بلف القلعة من الساحة العليا للقاعات التحتا.'),
  (10, array['Aqaba'], array['Arabic','English','Russian'], array['Sea','City walks'], true, 45000,
    'Aqaba by the water, on foot', 'العقبة على البحر، مشي',
    'Shows the old town and the shore, away from the big hotels.', 'بفرجيك البلدة القديمة والشط، بعيد عن الفنادق الكبيرة.')
) v (n, regions, langs, spec, food, fee, head_en, head_ar, bio_en, bio_ar)
join s_people p on p.n = v.n
on conflict (id) do nothing;

-- 1c. One trip for each guide. Each itinerary line and safety note has both
-- languages, because the server keeps only one text for them.
insert into public.group_trips (id, guide_id, guide_name, title_en, title_ar, destination_en, destination_ar,
  description_en, description_ar, starts_at, ends_at, meeting_point_en, meeting_point_ar, capacity, price_per_seat_fils,
  family, itinerary, services, image, published, review_status, review_note, reviewed_at)
select ('5a3b1e00-0000-4000-8000-' || lpad((200 + v.n)::text, 12, '0'))::uuid, p.id, p.first || ' ' || p.last,
  v.t_en || ' (sample)', v.t_ar || ' (تجريبية)', v.d_en, v.d_ar,
  v.a_en || ' Entry tickets are not included. Sample trip: the guide and the prices are invented.' || coalesce(E'\nPhoto: ' || v.credit, ''),
  v.a_ar || ' تذاكر الدخول مش مشمولة. رحلة تجريبية: المرشد والأسعار من خيالنا.' || coalesce(E'\nالصورة: ' || v.credit, ''),
  v.s at time zone 'Asia/Amman', v.e at time zone 'Asia/Amman', v.m_en, v.m_ar, v.seats, v.price,
  jsonb_build_object('children_allowed', true, 'family_friendly', v.age <= 8, 'minimum_age', v.age, 'safety_note', v.safe),
  (select jsonb_agg(jsonb_build_object('time', split_part(l, '|', 1), 'title', split_part(l, '|', 2) || E'\n' || split_part(l, '|', 3)) order by o)
     from unnest(string_to_array(v.plan, '#')) with ordinality x(l, o)),
  coalesce((select jsonb_agg(s) from (
    select jsonb_build_object('id', 'svc-food', 'kind', 'food', 'title_en', v.f_en, 'title_ar', v.f_ar, 'detail_en', 'Cooked by a local home cook and brought to the group',
      'detail_ar', 'بتطبخه طبّاخة محلية وبيوصل للمجموعة', 'per_person', true, 'price_fils', v.f_price) s where v.f_price is not null
    union all
    select jsonb_build_object('id', 'svc-transport', 'kind', 'transport', 'title_en', 'Shared ride from Amman and back', 'title_ar', 'مواصلات مشتركة من عمّان ورجعة',
      'detail_en', 'Leaves from 7th Circle', 'detail_ar', 'الانطلاق من الدوار السابع', 'per_person', true, 'price_fils', v.r_price) where v.r_price is not null) z), '[]'::jsonb),
  v.img, true, 'approved', 'Sample data, added 27 Dec 2026.', now()
from (values
  (1, 'Petra: the Siq, the Treasury and the Royal Tombs', 'البترا: السيق والخزنة والأضرحة الملكية', 'Petra', 'البترا',
   'Through the 1.2 km Siq to the Treasury, then the Street of Facades, the theatre and the Royal Tombs. Lunch comes from Umm Saqr, a home cook in Wadi Musa, and the group eats together near the visitor centre.',
   'من السيق (1.2 كم) للخزنة، وبعدها شارع الواجهات والمسرح والأضرحة الملكية. الغدا من أم صقر، طبّاخة من وادي موسى، وبناكل سوا قريب من مركز الزوّار.',
   timestamp '2027-01-02 08:00', timestamp '2027-01-02 15:00', 'Petra Visitor Centre', 'مركز زوّار البترا', 12, 35000, 8,
   E'حوالي 8 كم مشي على أرض مش مستوية. البس حذا مريح وطبقات دافية.\nAbout 8 km on uneven ground. Wear good shoes and warm layers.',
   '08:00|اللقاء عند مركز الزوّار|Meet at the visitor centre#08:30|المشي بالسيق للخزنة|Walk the Siq to the Treasury#10:30|شارع الواجهات والمسرح|Street of Facades and the theatre#11:30|الأضرحة الملكية|The Royal Tombs#14:00|غدا المجموعة|Lunch together#15:00|النهاية|Finish',
   'Lunch by Umm Saqr: maqluba and salad', 'غدا من أم صقر: مقلوبة وسلطة', 7000, null::int,
   'assets/images/discover/petra_siq.png', null::text),
  (2, 'A night in Wadi Rum', 'ليلة بوادي رم', 'Wadi Rum', 'وادي رم',
   'An afternoon by 4x4 to Lawrence''s Spring and Um Fruth Arch, sunset on the sand, then dinner and a night at a camp. The zarb is made by Abu Falah, a local cook, and served at the camp.',
   'بعد الظهر بالجيب لعين لورنس وقوس أم فروث، والغروب على الرمل، وبعدها عشا وليلة بالمخيم. الزرب من أبو فلاح، طبّاخ من المنطقة، وبينأكل بالمخيم.',
   timestamp '2027-01-08 13:00', timestamp '2027-01-09 09:30', 'Wadi Rum Visitor Centre', 'مركز زوّار وادي رم', 10, 55000, 8,
   E'ليالي الشتا بالصحرا باردة كثير. جيب جاكيت سميك وطاقية.\nWinter nights in the desert are very cold. Bring a thick jacket and a hat.',
   '13:00|اللقاء عند مركز الزوّار|Meet at the visitor centre#13:30|عين لورنس|Lawrence''s Spring#14:45|قوس أم فروث|Um Fruth Arch#16:30|الغروب على الرمل|Sunset on the sand#19:00|زرب وقعدة نار بالمخيم|Zarb dinner and a fire at the camp#08:00|فطور ورجعة|Breakfast and the way back',
   'Zarb dinner by Abu Falah', 'عشا زرب من أبو فلاح', 9000, 34000, 'assets/images/discover/wadi_rum_camp.png', null),
  (3, 'Jerash: a walk through the Roman city', 'جرش: مشي بالمدينة الرومانية', 'Jerash', 'جرش',
   'Hadrian''s Arch, the Oval Plaza, the South Theatre, the Cardo and the Temple of Artemis. Lunch is brought by Umm Taym, a home cook in Jerash.',
   'قوس هادريان والساحة البيضاوية والمسرح الجنوبي وشارع الأعمدة ومعبد أرتميس. الغدا بتجيبه أم تيم، طبّاخة من جرش.',
   timestamp '2027-01-09 09:30', timestamp '2027-01-09 14:00', 'Hadrian''s Arch, Jerash', 'قوس هادريان، جرش', 15, 20000, 6,
   E'مشي سهل بس الظل قليل والحجار بتزحلق إذا شتّت.\nEasy walking, but the stones are slippery after rain.',
   '09:30|قوس هادريان|Hadrian''s Arch#10:15|الساحة البيضاوية والمسرح الجنوبي|Oval Plaza and South Theatre#11:15|شارع الأعمدة ومعبد أرتميس|The Cardo and the Temple of Artemis#12:30|متحف جرش|Jerash museum#13:15|غدا المجموعة|Lunch together',
   'Lunch by Umm Taym: msakhan', 'غدا من أم تيم: مسخّن', 6000, 12000,
   'https://upload.wikimedia.org/wikipedia/commons/thumb/e/ed/Oval_plaza_in_Jerash.jpg/1280px-Oval_plaza_in_Jerash.jpg', 'Dennis G. Jarvis, CC BY-SA 2.0, Wikimedia Commons'),
  (4, 'A slow day at the Dead Sea', 'يوم رايق بالبحر الميت', 'Dead Sea', 'البحر الميت',
   'Time to float, rest and watch the light change over the water, at the lowest place on earth. Bring your own lunch or buy it at the beach.',
   'وقت للطفو والراحة وإنت تتفرّج على الضو على المي، بأخفض مكان بالعالم. جيب غداك معك أو اشتريه من الشط.',
   timestamp '2027-01-15 10:30', timestamp '2027-01-15 15:30', 'Amman Tourist Beach, Dead Sea', 'شاطئ عمّان السياحي، البحر الميت', 16, 25000, 6,
   E'لا تغطّس راسك ولا تحلق قبل بيوم. المي مالحة كثير وبتحرق العيون.\nKeep your head out of the water and do not shave the day before. The salt burns the eyes.',
   '10:30|اللقاء عند الشاطئ|Meet at the beach#11:00|شرح السلامة والطفو|Safety talk and floating#13:00|استراحة غدا|Lunch break#14:00|وقت حر على الشط|Free time on the shore#15:30|النهاية|Finish',
   null, null, null, 16000, 'assets/images/discover/dead_sea.png', null),
  (5, 'Old Amman: the Citadel, the stairs and the markets', 'عمّان القديمة: القلعة والأدراج والأسواق', 'Amman', 'عمّان',
   'From the Citadel down the old stairs to the Roman Theatre, then the downtown markets. Umm Layan, a home cook in Amman, sends a tasting box for the end of the walk.',
   'من جبل القلعة على الأدراج القديمة للمدرج الروماني، وبعدها أسواق وسط البلد. أم ليان، طبّاخة من عمّان، بتبعث صندوق تذوّق لآخر الجولة.',
   timestamp '2027-01-16 10:00', timestamp '2027-01-16 14:00', 'Amman Citadel entrance', 'مدخل جبل القلعة', 14, 15000, 6,
   E'في أدراج كثيرة ونزلات، مش مناسبة لعربايات الأطفال.\nMany stairs on the way down. Not suitable for pushchairs.',
   '10:00|جبل القلعة|The Citadel#11:15|الأدراج القديمة|The old stairs#11:45|المدرج الروماني|The Roman Theatre#12:30|أسواق وسط البلد|Downtown markets#13:30|صندوق التذوّق|Tasting box',
   'Tasting box by Umm Layan', 'صندوق تذوّق من أم ليان', 5000, null, 'assets/images/redesign/amman_limestone.jpg', null),
  (6, 'Ajloun: the castle and the oak forest', 'عجلون: القلعة وغابة البلوط', 'Ajloun', 'عجلون',
   'The castle first, then the easy 2 km Roe Deer Trail in Ajloun Forest Reserve. Lunch is brought by Abu Zaid, a home cook in Ajloun.',
   'القلعة أول، وبعدها مسار الأيل الأسمر السهل (2 كم) بمحمية غابات عجلون. الغدا بجيبه أبو زيد، طبّاخ من عجلون.',
   timestamp '2027-01-22 09:30', timestamp '2027-01-22 14:30', 'Ajloun Castle entrance', 'مدخل قلعة عجلون', 12, 22000, 8,
   E'ممكن يكون في مطر وطين. إذا الطقس خطر بتتأجل الرحلة.\nRain and mud are possible. In dangerous weather the trip moves to another day.',
   '09:30|قلعة عجلون|Ajloun Castle#11:15|الطريق للمحمية|Drive to the reserve#11:45|مسار الأيل الأسمر|Roe Deer Trail#13:15|غدا المجموعة|Lunch together#14:30|النهاية|Finish',
   'Lunch by Abu Zaid: lentil soup and makmoura', 'غدا من أبو زيد: شوربة عدس ومكمورة', 7000, 14000, 'assets/images/discover/ajloun_forest.png', null),
  (7, 'Madaba mosaics and Mount Nebo', 'فسيفساء مادبا وجبل نيبو', 'Madaba', 'مادبا',
   'Mount Nebo in the morning, then the mosaic map in St George''s Church and the Archaeological Park. Lunch is brought by Umm Yazan, a home cook in Madaba.',
   'جبل نيبو الصبح، وبعدها خارطة الفسيفساء بكنيسة القديس جاورجيوس والمتنزه الأثري. الغدا بتجيبه أم يزن، طبّاخة من مادبا.',
   timestamp '2027-01-23 09:00', timestamp '2027-01-23 14:00', 'Mount Nebo entrance', 'مدخل جبل نيبو', 14, 20000, 6,
   E'أماكن دينية: البس لبس محتشم واحكي بصوت واطي.\nThese are places of worship: dress modestly and speak quietly.',
   '09:00|جبل نيبو|Mount Nebo#10:30|الطريق لمادبا|Drive to Madaba#11:00|خارطة الفسيفساء|The mosaic map#12:00|المتنزه الأثري|Archaeological Park#13:00|غدا المجموعة|Lunch together',
   'Lunch by Umm Yazan: stuffed vine leaves', 'غدا من أم يزن: ورق دوالي', 6000, 8000,
   'https://upload.wikimedia.org/wikipedia/commons/thumb/f/f0/Byzantine_mosaic_floor_at_Mount_Nebo%2C_Jordan%2C_2018.jpg/960px-Byzantine_mosaic_floor_at_Mount_Nebo%2C_Jordan%2C_2018.jpg', 'Middle East Minorities, CC BY 4.0, Wikimedia Commons'),
  (8, 'Dana: the stone village', 'ضانا: القرية الحجرية', 'Dana', 'ضانا',
   'The old stone lanes, the terraces and the viewpoints over Wadi Dana. The long reserve trails are closed in winter, so the walk stays around the village. Lunch is brought by Umm Nayef, a home cook in Dana.',
   'الزقاق الحجرية القديمة والمدرّجات والإطلالات على وادي ضانا. مسارات المحمية الطويلة مسكّرة بالشتا، فالمشي حوالين القرية. الغدا بتجيبه أم نايف، طبّاخة من ضانا.',
   timestamp '2027-01-29 10:00', timestamp '2027-01-29 14:30', 'Dana village entrance', 'مدخل قرية ضانا', 10, 28000, 8,
   E'ممكن يكون في ثلج أو ضباب. خليك مع المجموعة وبعيد عن الحواف.\nSnow or fog is possible. Stay with the group and away from the edges.',
   '10:00|اللقاء بالقرية|Meet in the village#10:20|الزقاق القديمة|The old lanes#11:15|المدرّجات والإطلالات|Terraces and viewpoints#13:00|غدا المجموعة|Lunch together#14:30|النهاية|Finish',
   'Lunch by Umm Nayef: freekeh with chicken', 'غدا من أم نايف: فريكة بالدجاج', 7000, 24000, 'assets/images/discover/dana_village.png', null),
  (9, 'Karak Castle: halls, tunnels and mansaf', 'قلعة الكرك: قاعات وأنفاق ومنسف', 'Karak', 'الكرك',
   'The castle from the upper court to the vaulted halls below, then the old town. Karak is known for its mansaf: Umm Hashem, a home cook here, makes it for the group.',
   'القلعة من الساحة العليا للقاعات المقبّبة تحت، وبعدها البلدة القديمة. الكرك مشهورة بالمنسف: أم هاشم، طبّاخة من هون، بتعمله للمجموعة.',
   timestamp '2027-01-30 10:00', timestamp '2027-01-30 14:30', 'Karak Castle entrance', 'مدخل قلعة الكرك', 14, 22000, 8,
   E'الأنفاق معتمة وأرضها مش مستوية. جيب ضو صغير.\nThe tunnels are dark and uneven. Bring a small torch.',
   '10:00|مدخل القلعة|Castle entrance#10:20|الساحة العليا|The upper court#11:15|القاعات والأنفاق|Halls and tunnels#12:15|البلدة القديمة|The old town#13:15|منسف المجموعة|Mansaf together',
   'Mansaf by Umm Hashem', 'منسف من أم هاشم', 9000, 16000,
   'https://upload.wikimedia.org/wikipedia/commons/thumb/b/b0/Kerak_Castle_%28Panoramic_View%29.jpg/960px-Kerak_Castle_%28Panoramic_View%29.jpg', 'Bashar Tabbah, CC BY-SA 4.0, Wikimedia Commons'),
  (10, 'Aqaba: the old town and the shore', 'العقبة: البلدة القديمة والشط', 'Aqaba', 'العقبة',
   'Aqaba Castle, the old market streets and a walk along the gulf. Lunch is sayadieh by Umm Naseem, a home cook in Aqaba, brought to the shore.',
   'قلعة العقبة وشوارع السوق القديم ومشي على الخليج. الغدا صيادية من أم نسيم، طبّاخة من العقبة، وبتوصل عالشط.',
   timestamp '2027-01-29 10:00', timestamp '2027-01-29 14:00', 'Aqaba Castle entrance', 'مدخل قلعة العقبة', 14, 18000, 6,
   E'السباحة مش ضمن الرحلة.\nSwimming is not part of this trip.',
   '10:00|قلعة العقبة|Aqaba Castle#11:00|السوق القديم|The old market#12:00|مشي على الشط|Walk along the shore#13:00|صيادية المجموعة|Sayadieh together',
   'Sayadieh by Umm Naseem', 'صيادية من أم نسيم', 8000, null,
   'https://upload.wikimedia.org/wikipedia/commons/thumb/4/43/20100927_aqaba032.JPG/960px-20100927_aqaba032.JPG', 'Jean Housen, CC BY-SA 3.0, Wikimedia Commons')
) v (n, t_en, t_ar, d_en, d_ar, a_en, a_ar, s, e, m_en, m_ar, seats, price, age, safe, plan, f_en, f_ar, f_price, r_price, img, credit)
join s_people p on p.n = v.n
on conflict (id) do nothing;

-- 1d. Home cooks. Their address is never stored.
create temp table s_cooks (n int, town text, ar text, words text, fee int, dishes text) on commit drop;
insert into s_cooks values
  (21,'amman','أم ليان',E'طبخ بيت يومي وصناديق للرحلات.\nEveryday home food and boxes for trips.',2000,
   'صندوق تذوّق · Tasting box|فلافل ومتبّل ومعجنات · Falafel, mutabbal, pastries|5000|vegetarian,gluten#مقلوبة دجاج · Chicken maqluba|رز وباذنجان ودجاج · Rice, eggplant, chicken|6000|meat#مجدّرة · Mujaddara|عدس ورز وبصل · Lentils, rice, onions|3500|vegetarian'),
  (22,'madaba','أم يزن',E'دوالي ملفوفة باليد.\nVine leaves rolled by hand.',2000,
   'ورق دوالي · Stuffed vine leaves|رز ولحمة · Rice and meat|6000|meat#كوسا محشي · Stuffed zucchini|رز ولحمة بصلصة بندورة · Rice and meat in tomato sauce|5500|meat#فتوش · Fattoush|سلطة مع خبز محمّص · Salad with toasted bread|3000|vegetarian,gluten'),
  (23,'jerash','أم تيم',E'مسخّن بزيت زيتون الشمال.\nMsakhan with olive oil from the north.',2000,
   'مسخّن · Msakhan|خبز وبصل وسماق ودجاج · Bread, onion, sumac, chicken|6000|meat,gluten#قلاية بندورة · Galayet bandora|بندورة وزيت زيتون · Tomatoes and olive oil|3500|vegetarian#معكرونة باللبن · Pasta in yoghurt|لبن وثوم · Yoghurt and garlic|4000|vegetarian,gluten,dairy'),
  (24,'ajloun','أبو زيد',E'أكل جبل للأيام الباردة.\nMountain food for cold days.',2500,
   'مكمورة · Makmoura|طبقات عجين ودجاج وبصل · Layers of dough, chicken, onion|7000|meat,gluten#شوربة عدس · Lentil soup|عدس وكمون · Lentils and cumin|2500|vegetarian#مناقيش زعتر · Zaatar manakish|خبز وزعتر وزيت · Bread, thyme, oil|2000|vegetarian,gluten'),
  (25,'karak','أم هاشم',E'منسف كركي بالجميد.\nKarak mansaf with jameed.',2500,
   'منسف · Mansaf|لحمة وجميد ورز ولوز · Lamb, jameed, rice, almonds|9000|meat,dairy,nuts,gluten#رشوف · Rashouf|عدس ولبن وجريش · Lentils, yoghurt, wheat|4000|vegetarian,dairy,gluten#سلطة عربية · Arabic salad|خضار وليمون · Vegetables and lemon|2000|vegetarian'),
  (26,'dana','أم نايف',E'فريكة وخبز طابون.\nFreekeh and taboon bread.',2500,
   'فريكة بالدجاج · Freekeh with chicken|قمح أخضر مدخّن · Smoked green wheat|7000|meat,gluten#خبز طابون وزيت · Taboon bread and oil|مع زيتون ولبنة · With olives and labneh|3000|vegetarian,gluten,dairy#شوربة خضار · Vegetable soup|خضار الموسم · Vegetables of the season|2500|vegetarian'),
  (27,'wadiMusa','أم صقر',E'مقلوبة وغدا للي راجع من البترا.\nMaqluba and lunch after a day in Petra.',2000,
   'مقلوبة وسلطة · Maqluba and salad|رز ودجاج وخضار · Rice, chicken, vegetables|7000|meat#مسخّن رول · Msakhan rolls|خبز رقيق ودجاج · Thin bread and chicken|5000|meat,gluten#برغل ببندورة · Bulgur with tomato|برغل وحمّص · Bulgur and chickpeas|3500|vegetarian,gluten'),
  (28,'wadiRum','أبو فلاح',E'زرب من فرن الرمل، بيوصل على المخيم.\nZarb from the sand oven, brought to your camp.',3000,
   'زرب · Zarb|لحمة ودجاج وخضار من فرن الرمل · Meat and vegetables from the sand oven|9000|meat#زرب خضار · Vegetable zarb|بطاطا وجزر وبصل · Potatoes, carrots, onions|6000|vegetarian#خبز شراك وسلطات · Shrak bread and salads|ثلاث سلطات · Three salads|3000|vegetarian,gluten'),
  (29,'aqaba','أم نسيم',E'صيادية وسمك من البحر الأحمر.\nSayadieh and fish from the Red Sea.',2000,
   'صيادية · Sayadieh|سمك ورز وبصل · Fish, rice, onions. Contains fish|8000|#سمك مشوي · Grilled fish|مع سلطة وطحينية · With salad and tahini. Contains fish|9000|#رز بالخضار · Vegetable rice|رز وخضار · Rice and vegetables|4000|vegetarian');

insert into public.service_providers (id, business_name, provider_type, region, approval_status)
select p.id, case p.kind when 'food' then c.ar || ' · ' || p.first || ' (تجريبي · sample)' else t.name end, p.kind,
       coalesce((select name_en from public.towns where id = c.town), 'Amman'), 'approved'
from s_people p left join s_cooks c on c.n = p.n
left join (values (41,'زيتونة · Zaytouna Rides (تجريبي · sample)'),(42,'غيمة · Ghaima Shuttle (تجريبي · sample)'),(43,'نجمة · Najma Vans (تجريبي · sample)')) t(n, name) on t.n = p.n
where p.kind <> 'guide' on conflict (id) do nothing;

insert into public.cook_kitchens (cook_id, town, words, delivers, delivery_fee_fils, days_before)
select p.id, c.town, c.words, true, c.fee, 1 from s_cooks c join s_people p on p.n = c.n on conflict (cook_id) do nothing;

insert into public.cook_dishes (id, cook_id, name, about, price_fils, facts, max_per_day)
select ('5a3b1e00-0000-4000-8300-' || lpad((c.n * 100 + x.o)::text, 12, '0'))::uuid, p.id,
       split_part(x.l, '|', 1), split_part(x.l, '|', 2), split_part(x.l, '|', 3)::int,
       coalesce(string_to_array(nullif(split_part(x.l, '|', 4), ''), ','), '{}'), 20
from s_cooks c join s_people p on p.n = c.n
cross join unnest(string_to_array(c.dishes, '#')) with ordinality x(l, o)
on conflict (id) do nothing;

-- 1e. Rides, both ways, every day. Prices are samples, set near the ranges
-- that travel guides reported on 27 Dec 2026.
create temp table s_stops (town text, stop text) on commit drop;
insert into s_stops values ('amman','الدوار السابع · 7th Circle'),('wadiMusa','مركز زوّار البترا · Petra Visitor Centre'),
  ('wadiRum','مركز زوّار وادي رم · Wadi Rum Visitor Centre'),('aqaba','قلعة العقبة · Aqaba Castle'),('jerash','قوس هادريان · Hadrian''s Arch'),
  ('deadSea','شاطئ عمّان السياحي · Amman Tourist Beach'),('madaba','كنيسة القديس جاورجيوس · St George''s Church'),
  ('ajloun','قلعة عجلون · Ajloun Castle'),('karak','قلعة الكرك · Karak Castle'),('dana','مدخل القرية · Village entrance');

insert into public.ride_offers (id, provider_id, from_town, to_town, vehicle, seats, price_fils, per_person, hour, pickup, includes, days,
                                review_status, review_note, reviewed_at)
select ('5a3b1e00-0000-4000-8400-' || lpad((v.n * 10 + d.back)::text, 12, '0'))::uuid, p.id,
  case d.back when 0 then v.a else v.b end, case d.back when 0 then v.b else v.a end, v.veh,
  case v.veh when 'saloon' then 4 when 'van' then 7 else 16 end, v.price, v.veh = 'minibus',
  case d.back when 0 then v.go else v.ret end,
  case when v.veh = 'minibus' then s.stop end,
  case v.veh when 'saloon' then 'ماء · Water' when 'van' then 'ماء ومكان للشنط · Water, luggage space' else 'شنطة لكل شخص · One bag each' end,
  '{1,2,3,4,5,6,7}', 'approved', 'Sample data, added 27 Dec 2026.', now()
from (values
  (101,41,'amman','wadiMusa','saloon',75000,8,15), (102,41,'amman','wadiRum','saloon',90000,8,15), (103,41,'amman','aqaba','saloon',95000,8,15),
  (104,41,'amman','deadSea','saloon',28000,9,16),  (105,41,'amman','jerash','saloon',28000,9,15),  (106,41,'amman','ajloun','saloon',35000,9,15),
  (107,41,'amman','madaba','saloon',22000,9,15),   (108,41,'amman','karak','saloon',50000,8,15),   (109,41,'amman','dana','saloon',65000,8,15),
  (110,41,'wadiMusa','wadiRum','saloon',45000,9,15),(111,41,'wadiRum','aqaba','saloon',25000,10,16),(112,41,'wadiMusa','aqaba','saloon',50000,9,15),
  (201,42,'amman','wadiMusa','minibus',14000,7,16),(202,42,'amman','wadiRum','minibus',17000,7,15),(203,42,'amman','aqaba','minibus',14000,7,15),
  (204,42,'amman','deadSea','minibus',8000,9,16),  (205,42,'amman','jerash','minibus',6000,8,15),  (206,42,'amman','ajloun','minibus',7000,8,15),
  (207,42,'amman','madaba','minibus',4000,8,15),   (208,42,'amman','karak','minibus',8000,7,15),   (209,42,'amman','dana','minibus',12000,6,15),
  (210,42,'wadiMusa','wadiRum','minibus',12000,9,15),(211,42,'wadiRum','aqaba','minibus',7000,10,16),(212,42,'wadiMusa','aqaba','minibus',14000,9,15),
  (301,43,'amman','wadiMusa','van',95000,8,15),    (302,43,'amman','wadiRum','van',110000,8,15),   (303,43,'amman','aqaba','van',115000,8,15),
  (304,43,'amman','deadSea','van',40000,9,16),     (305,43,'amman','jerash','van',40000,9,15)
) v (n, who, a, b, veh, price, go, ret)
cross join (values (0), (1)) d(back)
join s_people p on p.n = v.who
join s_stops s on s.town = case d.back when 0 then v.a else v.b end
on conflict (id) do nothing;

commit;

-- ---------------------------------------------------------------------
-- PART 2. A password for the sample accounts, so a person can sign in as
-- them. Run by hand in the Supabase SQL editor. Type the password there,
-- never in this file.
-- ---------------------------------------------------------------------
-- update auth.users
--    set encrypted_password = extensions.crypt('TYPE_A_PASSWORD_HERE', extensions.gen_salt('bf')), updated_at = now()
--  where email like '%@sample.jordanside.example';

-- ---------------------------------------------------------------------
-- PART 3. Remove everything. Deleting the accounts deletes their trips,
-- dishes, orders and rides with them. Look at the count first (22).
-- If somebody booked a sample trip, the delete stops with an error and removes
-- nothing. Then hide the trips instead:
--   update public.group_trips set published = false where id::text like '5a3b1e00-%';
-- ---------------------------------------------------------------------
-- select count(*) from auth.users where email like '%@sample.jordanside.example';
-- delete from auth.users where email like '%@sample.jordanside.example';
