-- =====================================================================
-- JordanSide-dev: more test people, trips, food, rides, activities and
-- places (28 Dec 2026). NOT a migration: `supabase db push` never runs it.
-- Run after 2026-12-27_sample_people_trips_food_rides.sql.
--
-- ayham, 28 Dec: these accounts are for testing the app, and the screens
-- must not say "sample" next to them.
--
-- The people, companies, groups, prices and seats are INVENTED. The places
-- are real. No review, rating, licence or booking was invented, and the app
-- never says that JordanSide checked these people.
-- HOW TO FIND THEM: every id starts with 5a3b1e00-, every account ends in
-- @jordanside.example (.example is reserved: the addresses belong to nobody).
-- REMOVE THEM BEFORE THE APP OPENS TO REAL PEOPLE: see PART 2.
-- Passwords are not in this file and must never be put in it.
-- =====================================================================

-- PART 1. Safe to run again: rows that exist are skipped.
begin;
-- 1a. The accounts of 27 Dec: no "sample" in their names and texts.
update auth.users set email = replace(email, '@sample.jordanside.example', '@jordanside.example'), updated_at = now(),
  raw_user_meta_data = raw_user_meta_data || jsonb_build_object(
    'email', replace(email, '@sample.jordanside.example', '@jordanside.example'),
    'last_name', btrim(replace(raw_user_meta_data->>'last_name', '(sample)', '')))
 where id::text like '5a3b1e00-%' and email like '%@sample.jordanside.example';
update auth.identities i set identity_data = i.identity_data || jsonb_build_object('email', u.email, 'last_name', u.raw_user_meta_data->>'last_name')
  from auth.users u where u.id = i.user_id and u.id::text like '5a3b1e00-%';
update public.service_providers set business_name = replace(business_name, ' (تجريبي · sample)', '') where id::text like '5a3b1e00-%';
update public.guides set bio = replace(bio, ' This is a sample profile, not a real person.', ''),
  bio_ar = replace(bio_ar, ' هذا ملف تجريبي، مش شخص حقيقي.', '') where id::text like '5a3b1e00-%';
update public.group_trips set title_en = replace(title_en, ' (sample)', ''), title_ar = replace(title_ar, ' (تجريبية)', ''),
  description_en = replace(description_en, ' Sample trip: the guide and the prices are invented.', ''),
  description_ar = replace(description_ar, ' رحلة تجريبية: المرشد والأسعار من خيالنا.', ''), review_note = null
 where id::text like '5a3b1e00-%' and title_en like '% (sample)';
update public.ride_offers set review_note = null where id::text like '5a3b1e00-%' and review_note like 'Sample data%';

-- 1b. New accounts. The trigger on auth.users makes the public.users rows.
create temp table n_people on commit drop as
select ('5a3b1e00-0000-4000-9000-' || lpad(r[1], 12, '0'))::uuid id, r[2] role, r[3] || '@jordanside.example' email, r[4] first, r[5] last from regexp_split_to_table($d$11|guide|guide.salt|Zaid|Al-Safsaf
12|guide|guide.ummqais|Lujain|Al-Zaytoun
13|guide|guide.azraq|Qais|Al-Qasab
14|guide|guide.shobak|Farah|Al-Sakhra
15|guide|guide.rumwalks|Nawaf|Al-Kathib
16|guide|guide.petratrails|Rima|Al-Wardiya
17|guide|guide.weibdeh|Karam|Al-Yasmin
18|guide|guide.baptism|Sama|Al-Nahri
19|guide|guide.families|Omar|Al-Nada
20|guide|guide.coral|Jude|Al-Mawj
30|provider|cook.salt|Umm Rakan|
31|provider|cook.pastry|Abu Nadeem|
32|provider|cook.nebo|Umm Issa|
33|provider|cook.columns|Umm Majd|
34|provider|cook.forest|Umm Jad|
35|provider|cook.sweimeh|Umm Shaden|
36|provider|cook.ghor|Abu Sanad|
37|provider|cook.moab|Umm Bashar|
38|provider|cook.village|Abu Khalaf|
39|provider|cook.sela|Umm Fares|
40|provider|cook.sands|Umm Salman|
44|provider|cook.gulf|Abu Marsa|
45|provider|ride.sanabel|Sanabel|Transport
46|provider|ride.nakheel|Nakheel|Cars
47|provider|ride.rimal|Rimal|Desert Rides
48|provider|ride.yasmin|Yasmin|Family Rides
49|provider|ride.jisr|Jisr|Shuttle
50|provider|ride.sahel|Sahel|Vans
51|provider|ride.qamar|Qamar|Night Cars
61|tourist|group.khutwa|Sanad|Al-Darb
62|tourist|group.balloot|Raneem|Al-Sindyan
63|tourist|group.darraja|Fadi|Al-Dawlab
64|tourist|group.qamra|Salma|Al-Najm
65|tourist|group.hara|Yazan|Al-Hara
66|tourist|group.mawja|Leen|Al-Shatt
67|tourist|group.sanasel|Hamza|Al-Sanasel
68|tourist|group.fsaifsa|Tala|Al-Hajar
69|tourist|group.wardi|Mousa|Al-Siq
70|tourist|group.qalaa|Aseel|Al-Sour$d$, E'\n') l, lateral (select string_to_array(l, '|') r) x;
insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change, raw_app_meta_data, raw_user_meta_data)
select '00000000-0000-0000-0000-000000000000', id, 'authenticated', 'authenticated', email, '', now(), now(), now(), '', '', '', '',
  '{"provider":"email","providers":["email"]}', jsonb_build_object('sub', id, 'email', email, 'first_name', first, 'last_name', last,
  'email_verified', true, 'phone_verified', false, 'onboarding_completed', true)
from n_people on conflict (id) do nothing;
insert into auth.identities (provider_id, user_id, identity_data, provider, created_at, updated_at)
select id::text, id, jsonb_build_object('sub', id, 'email', email, 'first_name', first, 'last_name', last,
  'email_verified', true, 'phone_verified', false), 'email', now(), now()
from n_people on conflict (provider_id, provider) do nothing;
update public.users u set role = p.role from n_people p where p.id = u.id and u.role = 'tourist' and p.role <> 'tourist';

-- 1c. Guides. is_sample stays true in the table (the app shows no badge for
-- it) and licence_verified stays false: there is no licence to check.
insert into public.guides (id, approval_status, is_sample, regions, languages, specialities, offers_food, offers_transport,
  price_per_day_fils, headline_en, headline_ar, bio, bio_ar)
select ('5a3b1e00-0000-4000-9000-' || lpad(r[1], 12, '0'))::uuid, 'approved', true, array[r[2]], string_to_array(r[3], ','), string_to_array(r[4], ','), r[5] = 't', true,
  r[6]::int, r[7], r[8], r[9], r[10] from regexp_split_to_table($d$11|Salt|Arabic,English|History,Food|t|45000|Old Salt and its yellow stone|السلط القديمة وحجرها الأصفر|Walks the old town slowly, with time to talk to the shopkeepers.|بمشي بالبلد القديمة على مهل، مع وقت نحكي مع أصحاب المحلات.
12|Umm Qais|Arabic,English,German|History,Villages|t|50000|Gadara, the lake and village food|جدارا والبحيرة وأكل القرية|Joins the ruins of Gadara with the life of the village today.|بربط بين آثار جدارا وحياة القرية اليوم.
13|Azraq|Arabic,English|Birds,Desert castles|t|50000|Desert castles and wetland birds|قصور الصحرا وطيور الأزرق|Brings binoculars and knows where the birds rest.|بجيب معي ناظور وبعرف وين بترتاح الطيور.
14|Shobak|Arabic,English|Castles,Walking|t|45000|Shobak, the quiet castle|الشوبك، القلعة الهادية|Likes the places that most tours pass by.|بحب الأماكن اللي أغلب الجولات بتمر عنها وما بتوقف.
15|Wadi Rum|Arabic,English|Desert,Walking|t|65000|Wadi Rum on foot|وادي رم مشي|Walks the canyons instead of driving past them.|بمشي بالسيوق بدل ما نمر عنها بالسيارة.
16|Petra|Arabic,English,Spanish|Walking,History|t|60000|The high paths of Petra|دروب البترا العالية|Plans the climbs for the cool hours of the day.|برتّب الطلعات على ساعات الجو البارد.
17|Amman|Arabic,English,French|Art,City walks|t|40000|Art and cafes on Jabal al-Weibdeh|فن وقهوة بجبل اللويبدة|Shows the galleries, the stairs and the wall paintings.|بفرجيك المعارض والأدراج والرسومات على الحيطان.
18|Baptism Site|Arabic,English,Italian|Religious sites,History|f|45000|The Jordan River and the holy places|نهر الأردن والأماكن المقدسة|Explains each place with respect for every faith.|بشرح كل مكان باحترام لكل الأديان.
19|Jerash|Arabic,English|Families,Nature|t|42000|Easy days out for families|طلعات سهلة للعائلات|Keeps the walks short and the breaks long.|المشي قصير والاستراحات طويلة.
20|Aqaba|Arabic,English|Sea,Families|t|45000|Life in the Red Sea, seen from the shore|حياة البحر الأحمر من على الشط|Tells the story of the reef without touching it.|بحكي قصة المرجان بدون ما نلمسه.$d$, E'\n') l, lateral (select string_to_array(l, '|') r) x
on conflict (id) do nothing;

-- 1d. Local groups. contact_phone is required; this is not a real number.
insert into public.activity_groups (id, owner_id, name, town, about, contact_phone, status, reviewed_at)
select ('5a3b1e00-0000-4000-8500-' || lpad(r[1], 12, '0'))::uuid, ('5a3b1e00-0000-4000-9000-' || lpad(r[1], 12, '0'))::uuid, r[2] || ' · ' || r[3], r[4], r[5] || E'\n' || r[6], '0000000000', 'approved', now()
from regexp_split_to_table($d$61|خطوة|Khutwa Hikers|amman|بنمشي كل أسبوع بمكان جديد، للي ببدأ وللي متعوّد.|We walk somewhere new each week, for beginners and regulars.
62|بلوط|Balloot Forest Club|ajloun|مشي وتخييم بغابات الشمال، وبنرجّع زبالتنا معنا.|Walks and camps in the northern forests. We take our rubbish home.
63|دراجة|Darraja Cycling|amman|مسيرات بسكليتات هادية، والخوذة شرط.|Easy group rides. Helmets are a must.
64|قمرا|Qamra Desert Nights|wadiRum|ليالي صحرا ونجوم وقصص حوالين النار.|Desert nights, stars and stories around the fire.
65|حارة|Hara Walks|amman|بنتمشى بالحارات القديمة وبنسمع قصص أهلها.|We stroll the old neighbourhoods and hear their stories.
66|موجة|Mawja Shore Club|aqaba|نشاطات على البحر وتنظيف الشط.|Things to do by the sea, and beach clean-ups.
67|سناسل|Sanasel Trails|dana|مسارات القرى والمدرّجات بالجنوب.|Village paths and terraces in the south.
68|فسيفسا|Fsaifsa Circle|madaba|فن ومشي وقعدات بمادبا.|Art, walks and gatherings in Madaba.
69|وردي|Wardi Walkers|wadiMusa|أهل وادي موسى بمشوا مع الضيوف.|People of Wadi Musa walking with visitors.
70|قلعة|Qalaa Friends|karak|بنحب التاريخ والسهرات البسيطة.|We like history and simple evenings.$d$, E'\n') l, lateral (select string_to_array(l, '|') r) x
on conflict (id) do nothing;
commit;

begin;
-- Sunset in Wadi Rum on 8 January is about 17:45.
update public.group_trips set itinerary = replace(itinerary::text, '"16:30"', '"17:15"')::jsonb where id = '5a3b1e00-0000-4000-8000-000000000202';

-- 1e. Trips. Photos: Wikimedia Commons; "@slug" takes the photo of that place.
insert into public.group_trips (id, guide_id, guide_name, title_en, title_ar, destination_en, destination_ar, description_en, description_ar,
  starts_at, ends_at, meeting_point_en, meeting_point_ar, capacity, price_per_seat_fils, family, itinerary, services, image, published, review_status, reviewed_at)
select ('5a3b1e00-0000-4000-8000-' || lpad(r[1], 12, '0'))::uuid, u.id, btrim(u.first_name || ' ' || u.last_name), r[3], r[4], r[5], r[6],
  r[7] || ' Entry tickets are not included.' || E'\nPhoto: ' || i.credit, r[8] || ' تذاكر الدخول مش مشمولة.' || E'\nالصورة: ' || i.credit,
  r[9]::timestamp at time zone 'Asia/Amman', r[10]::timestamp at time zone 'Asia/Amman', r[11], r[12], r[13]::int, r[14]::int,
  jsonb_build_object('children_allowed', true, 'family_friendly', r[15]::int <= 8, 'minimum_age', r[15]::int, 'safety_note', r[17] || E'\n' || r[16]),
  (select jsonb_agg(jsonb_build_object('time', split_part(s, '~', 1), 'title', split_part(s, '~', 2) || E'\n' || split_part(s, '~', 3)) order by o)
     from unnest(string_to_array(r[18], '#')) with ordinality z(s, o)),
  case when r[19] = '' then '[]'::jsonb else jsonb_build_array(jsonb_build_object('id', 'svc-food', 'kind', 'food', 'title_en', r[19], 'title_ar', r[20],
    'detail_en', 'Cooked by a local home cook and brought to the group', 'detail_ar', 'أكل بيتي من طبّاخ محلي وبيوصل للمجموعة', 'per_person', true, 'price_fils', r[21]::int)) end
  || case when r[22] = '' then '[]'::jsonb else jsonb_build_array(jsonb_build_object('id', 'svc-transport', 'kind', 'transport', 'title_en', 'Shared ride from Amman and back',
    'title_ar', 'مواصلات مشتركة من عمّان ورجعة', 'detail_en', 'Leaves from 7th Circle', 'detail_ar', 'الانطلاق من الدوار السابع', 'per_person', true, 'price_fils', r[22]::int)) end,
  i.url, true, 'approved', now()
from regexp_split_to_table($d$211|11|Salt: the old town and its courtyards|السلط: البلد القديمة وحوش بيوتها|As-Salt|السلط|Yellow stone houses, Hammam Street and the old stairs, on foot.|بيوت الحجر الأصفر وشارع الحمّام والأدراج القديمة، مشي.|2027-01-09 10:00|2027-01-09 14:00|Al-Ain Plaza, Salt|ساحة العين، السلط|12|16000|6|Many stairs. Wear good shoes.|أدراج كثيرة. البس حذا مريح.|10:00~ساحة العين~Al-Ain Plaza#10:45~شارع الحمّام~Hammam Street#12:00~الأدراج والإطلالة~The stairs and the viewpoint#13:00~غدا المجموعة~Lunch together|Lunch by Umm Rakan: mansaf|غدا من أم راكان: منسف|8000|6000|9/93/As_Salt_Latin_Church_and_Jaber_house.JPG/960px-As_Salt_Latin_Church_and_Jaber_house.JPG|Freedom's Falcon, CC BY-SA 3.0
212|12|Umm Qais: Gadara above the lake|أم قيس: جدارا فوق البحيرة|Umm Qais|أم قيس|The basalt theatre, the colonnaded street and the view over the Sea of Galilee.|المدرج البازلتي وشارع الأعمدة والإطلالة على بحيرة طبريا.|2027-01-16 10:00|2027-01-16 14:30|Umm Qais site entrance|مدخل موقع أم قيس|14|24000|6|Windy in winter. Bring a jacket and your ID for the road.|في هوا بالشتا. جيب جاكيت وهويتك للطريق.|10:00~مدخل الموقع~Site entrance#10:30~المدرج الغربي~The west theatre#11:30~شارع الأعمدة~The colonnaded street#12:30~الإطلالة~The viewpoint#13:15~غدا المجموعة~Lunch together|Lunch by Abu Zaid: makmoura|غدا من أبو زيد: مكمورة|7000|15000|@umm-qais|
213|13|Desert castles and Azraq wetland|قصور الصحرا وواحة الأزرق|Azraq|الأزرق|Qasr Kharana, the painted walls of Qusayr Amra and the boardwalk of the wetland.|قصر الخرانة ورسومات قصير عمرة والممشى الخشبي بالواحة.|2027-01-22 09:00|2027-01-22 15:00|Qasr Kharana entrance|مدخل قصر الخرانة|14|26000|6|Long drives between the stops. Bring water.|المسافات بين المحطات طويلة. جيب مي.|09:00~قصر الخرانة~Qasr Kharana#10:15~قصير عمرة~Qusayr Amra#12:00~قلعة الأزرق~Azraq Castle#13:15~ممشى الواحة~The wetland boardwalk#14:30~النهاية~Finish|Lunch box by Umm Layan|صندوق غدا من أم ليان|5000|14000|7/71/20100922_qasr_amra05.JPG/960px-20100922_qasr_amra05.JPG|Jean Housen, CC BY-SA 3.0
214|14|Shobak Castle, quiet and high|قلعة الشوبك، هادية وعالية|Shobak|الشوبك|The Crusader castle of Montreal, its two chapels and the wide view.|قلعة مونتريال الصليبية وكنيستيها والإطلالة الواسعة.|2027-01-23 10:30|2027-01-23 14:00|Shobak Castle entrance|مدخل قلعة الشوبك|12|20000|8|Uneven stones and no railings in places.|حجار مش مستوية وفي أماكن بدون حواجز.|10:30~مدخل القلعة~Castle entrance#11:00~الكنيستين~The two chapels#12:00~الأبراج والإطلالة~Towers and viewpoint#13:00~غدا المجموعة~Lunch together|Lunch by Umm Saqr: msakhan rolls|غدا من أم صقر: مسخّن رول|6000|24000|@shobak-castle|
215|15|Wadi Rum on foot: canyons and inscriptions|وادي رم مشي: سيوق ونقوش|Wadi Rum|وادي رم|A slow walk from Lawrence's Spring to the carvings of Khazali Canyon.|مشي على مهل من عين لورنس لنقوش سيق الخزعلي.|2027-01-16 09:00|2027-01-16 14:30|Wadi Rum Visitor Centre|مركز زوّار وادي رم|10|32000|10|About 7 km on sand. Bring warm layers and 2 litres of water.|حوالي 7 كم على الرمل. جيب طبقات دافية ولترين مي.|09:00~مركز الزوّار~Visitor centre#09:45~عين لورنس~Lawrence's Spring#11:15~مشي بالرمل~Across the sand#12:30~سيق الخزعلي~Khazali Canyon#13:30~شاي وغدا~Tea and lunch|Lunch by Umm Salman: galayet with shrak|غدا من أم سلمان: قلاية وشراك|6000|34000|5/59/2019_Israel_Jordanien_0765_Wadi_Rum_-_Khazali_Canyon.JPG/960px-2019_Israel_Jordanien_0765_Wadi_Rum_-_Khazali_Canyon.JPG|Steffen 962, CC BY-SA 4.0
216|16|Petra from above: the High Place|البترا من فوق: المذبح|Petra|البترا|Up the old steps to the High Place of Sacrifice, then down past the Garden Temple.|طلوع الدرج القديم للمذبح، ونزول من عند معبد الحديقة.|2027-01-23 08:00|2027-01-23 14:30|Petra Visitor Centre|مركز زوّار البترا|10|38000|12|A steep climb on steps. Not for people with a fear of heights.|طلعة قوية على درج. مش مناسبة للي بخاف من المرتفعات.|08:00~مركز الزوّار~Visitor centre#09:00~الخزنة~The Treasury#09:45~طلعة المذبح~Climb to the High Place#11:45~نزلة وادي فرسة~Down through Wadi Farasa#13:30~غدا المجموعة~Lunch together|Lunch by Umm Saqr: maqluba|غدا من أم صقر: مقلوبة|7000|28000|5/56/High_Place_of_Sacrifice_Jebel_al-Madbah_Petra_Jordan1432.jpg/960px-High_Place_of_Sacrifice_Jebel_al-Madbah_Petra_Jordan1432.jpg|Michael Gunther, CC BY-SA 3.0
217|17|Jabal al-Weibdeh: art, stairs and coffee|جبل اللويبدة: فن وأدراج وقهوة|Amman|عمّان|Darat al-Funun, the National Gallery and the painted stairs of the neighbourhood.|دارة الفنون والمتحف الوطني وأدراج الحي الملوّنة.|2027-01-09 11:00|2027-01-09 14:00|Paris Circle, Jabal al-Weibdeh|دوار باريس، جبل اللويبدة|12|12000|6|Hills and stairs. The galleries may close on holidays.|طلعات وأدراج. المعارض ممكن تسكّر بالعطل.|11:00~دوار باريس~Paris Circle#11:20~المتحف الوطني~National Gallery#12:15~الأدراج~The stairs#12:45~دارة الفنون~Darat al-Funun#13:30~قهوة~Coffee|Pastries by Abu Nadeem|معجنات من أبو نديم|3000||e/e7/Darat_Al_Funoun.JPG/960px-Darat_Al_Funoun.JPG|Aseel Ahmad, CC BY-SA 3.0
218|18|The Baptism Site and Mount Nebo|المغطس وجبل نيبو|Baptism Site|المغطس|Bethany Beyond the Jordan by the river, then the view from Mount Nebo.|المغطس على النهر، وبعدها الإطلالة من جبل نيبو.|2027-01-30 09:00|2027-01-30 14:00|Baptism Site visitor centre|مركز زوّار المغطس|14|23000|6|Places of worship: dress modestly. Bring your ID, the site is on the border.|أماكن عبادة: لبس محتشم. جيب هويتك، الموقع على الحدود.|09:00~مركز الزوّار~Visitor centre#09:30~المغطس والنهر~The Baptism Site and the river#11:30~الطريق لنيبو~Drive to Nebo#12:15~جبل نيبو~Mount Nebo#14:00~النهاية~Finish||||12000|c/c4/Al-Maghtas_-_Steps_to_the_baptism_pool.jpg/960px-Al-Maghtas_-_Steps_to_the_baptism_pool.jpg|Alena Belova for Exhibo, CC BY-SA 4.0
219|19|Jerash for families|جرش للعائلات|Jerash|جرش|A short visit with stories, a treasure hunt between the columns and a long lunch.|زيارة قصيرة مع قصص ولعبة بحث بين الأعمدة وغدا طويل.|2027-01-23 10:00|2027-01-23 13:30|Hadrian's Arch, Jerash|قوس هادريان، جرش|16|17000|4|Keep the children close, there are open edges.|خلي الأطفال قريبين، في حواف مفتوحة.|10:00~قوس هادريان~Hadrian's Arch#10:30~لعبة البحث~The treasure hunt#11:45~المسرح الجنوبي~South Theatre#12:30~غدا طويل~A long lunch|Lunch by Umm Majd: chicken and potatoes|غدا من أم مجد: صينية دجاج وبطاطا|5000|12000|b/bd/Gerasa%2C_Jordan_%2833661571274%29.jpg/960px-Gerasa%2C_Jordan_%2833661571274%29.jpg|Carole Raddato from Frankfurt, Germany, CC BY-SA 2.0
220|20|Aqaba: the reef from the shore|العقبة: المرجان من على الشط|Aqaba|العقبة|The aquarium of the marine station, then a glass-bottom boat over the reef.|أكواريوم محطة العلوم البحرية، وبعدها قارب زجاجي فوق المرجان.|2027-01-15 10:00|2027-01-15 13:30|Aqaba aquarium entrance|مدخل الأكواريوم، العقبة|12|24000|4|Life jackets are worn on the boat.|لازم سترة النجاة على القارب.|10:00~الأكواريوم~The aquarium#11:15~القارب الزجاجي~Glass-bottom boat#12:45~غدا على الشط~Lunch on the shore|Lunch by Umm Naseem: sayadieh|غدا من أم نسيم: صيادية|8000||2/29/Reef2116_%289714450379%29.jpg/960px-Reef2116_%289714450379%29.jpg|NOAA Photo Library, Public domain
221|1|Little Petra and Beidha|البترا الصغيرة والبيضا|Little Petra|البترا الصغيرة|The painted ceiling of Siq al-Barid and the old village of Beidha.|السقف المرسوم بالسيق البارد وقرية البيضا القديمة.|2027-03-20 09:00|2027-03-20 13:00|Little Petra car park|موقف البترا الصغيرة|12|22000|6|Short climbs on rock steps.|طلعات قصيرة على درج صخري.|09:00~موقف السيارات~Car park#09:20~السيق البارد~Siq al-Barid#10:45~قرية البيضا~Beidha village#12:00~غدا المجموعة~Lunch together|Lunch by Umm Saqr: maqluba|غدا من أم صقر: مقلوبة|7000|28000|4/49/05_Little_Petra_Canyon_Trail_-_The_Trail_Starts_at_the_End_of_Little_Petra_-_panoramio.jpg/1280px-05_Little_Petra_Canyon_Trail_-_The_Trail_Starts_at_the_End_of_Little_Petra_-_panoramio.jpg|hikinginjordan, CC BY-SA 3.0
222|2|Wadi Rum sunrise by 4x4|شروق وادي رم بالجيب|Wadi Rum|وادي رم|Out before the sun, tea on the dunes, then the arch of Um Fruth.|طلعة قبل الشمس وشاي على الكثبان، وبعدها قوس أم فروث.|2027-03-26 05:30|2027-03-26 10:00|Wadi Rum village rest house|استراحة قرية رم|10|30000|6|Very cold before sunrise. Bring a jacket.|برد كثير قبل الشروق. جيب جاكيت.|05:30~اللقاء بالقرية~Meet in the village#06:20~الشروق على الكثبان~Sunrise on the dunes#07:30~فطور~Breakfast#08:45~قوس أم فروث~Um Fruth Arch|Breakfast by Abu Falah|فطور من أبو فلاح|4000||f/f1/Um_Frouth_Rock_Bridge.jpg/960px-Um_Frouth_Rock_Bridge.jpg|Cadouf, CC BY-SA 4.0
223|3|Jerash in spring|جرش بالربيع|Jerash|جرش|The temples of Zeus and Artemis among the wild flowers.|معبد زيوس وأرتميس بين الورد البري.|2027-03-27 09:30|2027-03-27 13:30|Hadrian's Arch, Jerash|قوس هادريان، جرش|15|20000|6|Little shade. Bring a hat.|الظل قليل. جيب طاقية.|09:30~قوس هادريان~Hadrian's Arch#10:15~معبد زيوس~Temple of Zeus#11:30~معبد أرتميس~Temple of Artemis#12:45~غدا المجموعة~Lunch together|Lunch by Umm Taym: msakhan|غدا من أم تيم: مسخّن|6000|12000|a/a2/20100921_gerasb17.JPG/960px-20100921_gerasb17.JPG|Jean Housen, CC BY 3.0
224|4|Dead Sea sunset|غروب البحر الميت|Dead Sea|البحر الميت|An afternoon of floating and the sunset over the hills on the other side.|بعد ظهر للطفو والغروب على الجبال بالجهة الثانية.|2027-03-20 15:00|2027-03-20 20:00|Amman Tourist Beach, Dead Sea|شاطئ عمّان السياحي، البحر الميت|16|25000|6|Keep your head out of the water.|لا تغطّس راسك بالمي.|15:00~اللقاء عند الشاطئ~Meet at the beach#15:30~شرح السلامة والطفو~Safety talk and floating#18:30~الغروب~Sunset#19:15~عشا خفيف~Light dinner|Dinner by Umm Shaden: fukharat|عشا من أم شادن: فخارة|7000|16000|b/bd/Dead_Sea%2C_Jordanian_Shore.jpg/1280px-Dead_Sea%2C_Jordanian_Shore.jpg|Alexandermcnabb, CC BY-SA 4.0
225|5|Downtown Amman by taste|وسط البلد بالطعم|Amman|عمّان|Spices, sweets and falafel through the downtown markets.|بهارات وحلويات وفلافل بأسواق وسط البلد.|2027-01-23 11:00|2027-01-23 14:00|Grand Husseini Mosque square|ساحة المسجد الحسيني|12|14000|6|Tell the guide about allergies before the start.|احكي للمرشد عن أي حساسية قبل البداية.|11:00~المسجد الحسيني~Husseini Mosque#11:30~سوق السكر~The sugar market#12:30~البهارات~The spice shops#13:15~حلويات~Sweets|Tasting box by Umm Layan|صندوق تذوّق من أم ليان|5000||3/31/Amman_Husseini_Mosque_20260604_194359.jpg/960px-Amman_Husseini_Mosque_20260604_194359.jpg|R Prazeres, CC BY-SA 4.0
226|6|Spring walk near Rasoun|مشي الربيع قرب راسون|Ajloun|عجلون|A village path through oak and orchards when the hills are green.|طريق قرية بين البلوط والبساتين والجبال خضرا.|2027-03-26 09:30|2027-03-26 14:00|Rasoun village centre|وسط قرية راسون|12|20000|10|About 6 km with one steep part.|حوالي 6 كم وفيها طلعة قوية وحدة.|09:30~وسط القرية~Village centre#10:00~طريق البلوط~The oak path#12:00~البساتين~The orchards#13:00~غدا المجموعة~Lunch together|Lunch by Umm Jad: rice with green beans|غدا من أم جاد: فاصوليا ورز|5000|14000|2/2f/Ajlun_Forest_Reserve_09.jpg/960px-Ajlun_Forest_Reserve_09.jpg|Mohammad hajeer, CC BY-SA 4.0
227|7|Umm ar-Rasas and Mukawir|أم الرصاص ومكاور|Madaba|مادبا|The mosaic floor of St Stephen's Church, then the hill of Machaerus.|أرضية فسيفساء كنيسة القديس اسطفان، وبعدها تلة مكاور.|2027-03-27 09:00|2027-03-27 14:30|Umm ar-Rasas visitor centre|مركز زوّار أم الرصاص|12|25000|8|The hill of Mukawir is steep and windy.|تلة مكاور طلعتها قوية وفيها هوا.|09:00~أم الرصاص~Umm ar-Rasas#11:30~الطريق لمكاور~Drive to Mukawir#12:15~طلعة التلة~Up the hill#13:30~غدا المجموعة~Lunch together|Lunch by Umm Yazan: stuffed zucchini|غدا من أم يزن: كوسا محشي|5500|14000|4/44/Umm_ar-Rasas_Arcs.jpg/960px-Umm_ar-Rasas_Arcs.jpg|Bashar Tabbah, CC BY-SA 4.0
228|8|Dana viewpoints and village crafts|إطلالات ضانا وشغل القرية|Dana|ضانا|The viewpoints of the valley and the small workshops of the village.|إطلالات الوادي ومشاغل القرية الصغيرة.|2027-03-20 10:00|2027-03-20 14:00|Dana village entrance|مدخل قرية ضانا|10|26000|6|Stay away from the edges.|خليك بعيد عن الحواف.|10:00~اللقاء بالقرية~Meet in the village#10:30~الإطلالات~Viewpoints#12:00~المشاغل~Workshops#13:00~غدا المجموعة~Lunch together|Lunch by Umm Nayef: freekeh|غدا من أم نايف: فريكة|7000|24000|f/fc/Dana_Village_-_panoramio.jpg/960px-Dana_Village_-_panoramio.jpg|Adeeb Atwan, CC BY 3.0
229|9|Karak in the afternoon|الكرك بعد الظهر|Karak|الكرك|The lanes of the old town, then the castle walls and the view.|زقاق البلد القديمة، وبعدها أسوار القلعة والإطلالة.|2027-03-26 13:30|2027-03-26 17:00|Karak Castle entrance|مدخل قلعة الكرك|14|20000|8|Bring a small torch for the halls.|جيب ضو صغير للقاعات.|13:30~البلد القديمة~The old town#15:00~القلعة~The castle#16:30~الأسوار والإطلالة~The walls and the view|Mansaf by Umm Hashem|منسف من أم هاشم|9000|16000|b/b0/Kerak_Castle_%28Panoramic_View%29.jpg/960px-Kerak_Castle_%28Panoramic_View%29.jpg|Bashar Tabbah, CC BY-SA 4.0
230|10|Aqaba: old houses and the market|العقبة: بيوت قديمة والسوق|Aqaba|العقبة|The ruins of Ayla, the house of Sharif Hussein and the spice market.|آثار أيلة وبيت الشريف الحسين وسوق البهارات.|2027-03-27 10:00|2027-03-27 13:30|Ayla ruins, Aqaba|آثار أيلة، العقبة|14|16000|6|Warm at midday. Bring water.|الظهر دافي. جيب مي.|10:00~آثار أيلة~Ayla ruins#11:00~بيت الشريف~Sharif Hussein's house#12:00~سوق البهارات~The spice market#12:45~غدا المجموعة~Lunch together|Lunch by Abu Marsa: fish tajine|غدا من أبو مرسى: طاجن سمك|8000||6/61/Ayla01.JPG/960px-Ayla01.JPG|fr:User:Bel Adone, Public domain$d$, E'\n') l, lateral (select string_to_array(l, '|') r) x
join public.users u on u.id = ('5a3b1e00-0000-4000-9000-' || lpad(r[2], 12, '0'))::uuid
cross join lateral (
  select 'https://upload.wikimedia.org/wikipedia/commons/thumb/' || r[23] url, r[24] || ', Wikimedia Commons' credit where r[23] not like '@%'
  union all (select p.url, p.author || ', ' || p.license from public.destination_photos p join public.destinations d on d.id = p.destination_id
    where d.slug = substr(r[23], 2) order by p.sort_order limit 1)) i
on conflict (id) do nothing;
commit;

begin;
-- 1f. Home cooks and transport companies.
insert into public.service_providers (id, business_name, provider_type, region, approval_status)
select ('5a3b1e00-0000-4000-9000-' || lpad(r[1], 12, '0'))::uuid, r[2], case when r[3] = '' then 'transport' else 'food' end,
  coalesce((select name_en from public.towns where id = r[3]), 'Amman'), 'approved'
from regexp_split_to_table($d$30|أم راكان · Umm Rakan|amman
31|أبو نديم · Abu Nadeem|amman
32|أم عيسى · Umm Issa|madaba
33|أم مجد · Umm Majd|jerash
34|أم جاد · Umm Jad|ajloun
35|أم شادن · Umm Shaden|deadSea
36|أبو سند · Abu Sanad|deadSea
37|أم بشار · Umm Bashar|karak
38|أبو خلف · Abu Khalaf|dana
39|أم فارس · Umm Fares|wadiMusa
40|أم سلمان · Umm Salman|wadiRum
44|أبو مرسى · Abu Marsa|aqaba
45|سنابل · Sanabel Transport|
46|نخيل · Nakheel Cars|
47|رمال · Rimal Desert Rides|
48|ياسمين · Yasmin Family Rides|
49|جسر · Jisr Shuttle|
50|سهل · Sahel Vans|
51|قمر · Qamar Night Cars|$d$, E'\n') l, lateral (select string_to_array(l, '|') r) x
on conflict (id) do nothing;
insert into public.cook_kitchens (cook_id, town, words, delivers, delivery_fee_fils, days_before)
select ('5a3b1e00-0000-4000-9000-' || lpad(r[1], 12, '0'))::uuid, r[2], r[3] || E'\n' || r[4], true, r[5]::int, 1
from regexp_split_to_table($d$30|amman|منسف وأكل عزايم، قبل بيوم.|Mansaf and big family meals, ordered a day before.|2500
31|amman|معجنات طازة من الفرن.|Pastries fresh from the oven.|1500
32|madaba|أكل فلّاحي على أصوله.|Village food made the old way.|2000
33|jerash|صواني للعائلات الكبيرة.|Oven trays for big families.|2000
34|ajloun|خضار من الأرض وزيت زيتون البلد.|Vegetables from the land and local olive oil.|2000
35|deadSea|فخارات بتنطبخ على مهل.|Clay pots cooked slowly.|2500
36|deadSea|مشاوي وسلطات من خضار الغور.|Grills and salads with vegetables from the valley.|3000
37|karak|أكل كركي للأيام العادية.|Everyday food from Karak.|2000
38|dana|خبز صاج وشاي بالميرمية للي بمشوا.|Saj bread and sage tea for walkers.|2000
39|wadiMusa|عشا دافي بعد يوم طويل بالبترا.|A warm dinner after a long day in Petra.|2000
40|wadiRum|أكل بدوي بسيط على الحطب.|Simple Bedouin food over a wood fire.|3000
44|aqaba|سمك اليوم من سوق العقبة.|Fish of the day from the Aqaba market.|2000$d$, E'\n') l, lateral (select string_to_array(l, '|') r) x
on conflict (cook_id) do nothing;
insert into public.cook_dishes (id, cook_id, name, about, price_fils, facts, max_per_day)
select ('5a3b1e00-0000-4000-8300-' || lpad(r[1], 12, '0'))::uuid, ('5a3b1e00-0000-4000-9000-' || lpad(r[2], 12, '0'))::uuid, r[3], r[4], r[5]::int, coalesce(string_to_array(nullif(r[6], ''), ','), '{}'), 20
from regexp_split_to_table($d$3001|30|منسف · Mansaf|لحمة وجميد ورز · Lamb, jameed, rice|8000|meat,dairy,gluten
3002|30|كبسة دجاج · Chicken kabsa|رز وبهارات · Rice and spices|6000|meat
3003|30|سلطة ولبن · Salad and yoghurt|خيار ونعنع · Cucumber and mint|2000|vegetarian,dairy
3101|31|صينية معجنات · Tray of pastries|سبانخ وجبنة وزعتر · Spinach, cheese, thyme|5000|vegetarian,gluten,dairy
3102|31|صفيحة لحمة · Meat sfiha|10 حبات · 10 pieces|5000|meat,gluten
3103|31|كعك بسمسم · Sesame kaak|6 حبات · 6 pieces|2500|vegetarian,gluten
3201|32|مفتول بالدجاج · Maftoul with chicken|حمّص وبصل · Chickpeas and onion|6500|meat,gluten
3202|32|ملوخية ورز · Molokhia and rice|مع دجاج · With chicken|5500|meat
3203|32|رز بحليب · Rice pudding|فستق على الوجه · Pistachio on top|2000|vegetarian,dairy,nuts
3301|33|صينية دجاج وبطاطا · Chicken and potato tray|بالفرن · From the oven|5000|meat
3302|33|كفتة بطحينية · Kofta with tahini|مع بطاطا · With potatoes|6000|meat
3303|33|شوربة فريكة · Freekeh soup|قمح أخضر · Green wheat|3000|vegetarian,gluten
3401|34|فاصوليا ورز · Green beans and rice|بزيت الزيتون · In olive oil|5000|vegetarian
3402|34|خبز طابون بالزعتر · Taboon with thyme|زعتر بلدي · Local thyme|2500|vegetarian,gluten
3403|34|دجاج محمّر · Roast chicken|مع بصل وسماق · With onion and sumac|6500|meat
3501|35|فخارة لحمة · Meat clay pot|لحمة وخضار · Meat and vegetables|7000|meat
3502|35|فخارة خضار · Vegetable clay pot|باذنجان وكوسا وبندورة · Eggplant, zucchini, tomato|5000|vegetarian
3503|35|متبّل وخبز · Mutabbal and bread|باذنجان مشوي · Grilled eggplant|2500|vegetarian,gluten
3601|36|شيش طاووق · Shish tawook|مع ثوم وخبز · With garlic and bread|6500|meat,gluten
3602|36|كباب · Kebab|لحمة وبقدونس · Meat and parsley|7000|meat
3603|36|تبولة · Tabbouleh|بقدونس وبرغل · Parsley and bulgur|3000|vegetarian,gluten
3701|37|مجللة · Mjallaleh|خبز ولبن ودجاج · Bread, yoghurt, chicken|6000|meat,gluten,dairy
3702|37|عدس بحامض · Lentils with lemon|مع بصل مقلي · With fried onion|3000|vegetarian
3703|37|فطاير سبانخ · Spinach pies|8 حبات · 8 pieces|3500|vegetarian,gluten
3801|38|صندوق مشي · Walker's box|خبز وجبنة وزيتون وفواكه · Bread, cheese, olives, fruit|4500|vegetarian,gluten,dairy
3802|38|قلاية لحمة · Meat galayah|لحمة وبندورة · Meat and tomato|6500|meat
3803|38|برغل بعدس · Bulgur with lentils|مع سلطة · With salad|3500|vegetarian,gluten
3901|39|منسف دجاج · Chicken mansaf|جميد ورز · Jameed and rice|7000|meat,dairy,gluten
3902|39|شوربة عدس · Lentil soup|مع ليمون · With lemon|2500|vegetarian
3903|39|محشي مشكّل · Mixed stuffed vegetables|رز ولحمة · Rice and meat|6000|meat
4001|40|قلاية وشراك · Galayah with shrak|بندورة على الحطب · Tomatoes over the fire|6000|vegetarian,gluten
4002|40|دجاج على الحطب · Chicken over the fire|مع رز · With rice|7000|meat
4003|40|عربود · Arbood bread|خبز الجمر مع زيت · Ember bread with oil|2500|vegetarian,gluten
4401|44|طاجن سمك · Fish tajine|سمك وبندورة وطحينية · Contains fish|8000|
4402|44|جمبري ورز · Shrimp and rice|فيه قشريات · Contains shellfish|9500|
4403|44|بطاطا حرة · Spicy potatoes|كزبرة وثوم · Coriander and garlic|2500|vegetarian$d$, E'\n') l, lateral (select string_to_array(l, '|') r) x
on conflict (id) do nothing;

-- 1g. Rides, both ways, every day.
insert into public.ride_offers (id, provider_id, from_town, to_town, vehicle, seats, price_fils, per_person, hour, pickup, includes, days, review_status, reviewed_at)
select ('5a3b1e00-0000-4000-8400-' || lpad((r[1]::int + k)::text, 12, '0'))::uuid, ('5a3b1e00-0000-4000-9000-' || lpad(r[2], 12, '0'))::uuid, r[3 + k], r[4 - k], r[5], r[6]::int, r[7]::int, r[5] = 'minibus', r[8 + k]::int,
  case when r[5] = 'minibus' then (select pickup from public.ride_offers o where o.vehicle = 'minibus' and o.from_town = r[3 + k] and o.id::text like '5a3b1e00-%' and o.pickup is not null limit 1) end,
  case r[5] when 'saloon' then 'ماء · Water' when 'van' then 'ماء ومكان للشنط · Water, luggage space' else 'شنطة لكل شخص · One bag each' end,
  '{1,2,3,4,5,6,7}', 'approved', now()
from regexp_split_to_table($d$4500|45|amman|wadiMusa|van|7|101000|9|15
4510|45|amman|jerash|van|7|38000|9|15
4520|45|amman|ajloun|van|7|47000|9|15
4530|45|jerash|ajloun|van|7|20000|9|15
4600|46|aqaba|wadiRum|saloon|4|25000|9|15
4610|46|aqaba|wadiMusa|saloon|4|50000|9|15
4620|46|aqaba|amman|saloon|4|95000|9|15
4630|46|aqaba|dana|saloon|4|60000|9|15
4700|47|wadiRum|wadiMusa|van|8|67000|9|15
4710|47|wadiRum|aqaba|van|8|37000|9|15
4720|47|wadiRum|amman|van|8|134000|9|15
4730|47|wadiRum|dana|van|8|89000|9|15
4800|48|amman|madaba|saloon|4|21000|9|15
4810|48|amman|deadSea|saloon|4|27000|9|15
4820|48|amman|jerash|saloon|4|27000|9|15
4830|48|madaba|deadSea|saloon|4|19000|9|15
4900|49|amman|jerash|minibus|18|6000|9|15
4910|49|amman|madaba|minibus|18|4000|9|15
4920|49|madaba|karak|minibus|18|6000|9|15
4930|49|amman|wadiMusa|minibus|18|14000|9|15
5000|50|amman|karak|van|7|64000|9|15
5010|50|karak|dana|van|7|45000|9|15
5020|50|karak|wadiMusa|van|7|64000|9|15
5030|50|amman|dana|van|7|83000|9|15
5100|51|amman|aqaba|saloon|4|105000|19|21
5110|51|amman|wadiRum|saloon|4|99000|19|21
5120|51|amman|wadiMusa|saloon|4|83000|19|21
5130|51|amman|deadSea|saloon|4|31000|19|21$d$, E'\n') l, lateral (select string_to_array(l, '|') r) x cross join (values (0), (1)) b(k)
on conflict (id) do nothing;
commit;

begin;
-- 1h. Activities: ten of each kind.
insert into public.activities (id, group_id, kind, title, about, town, meeting_point, starts_at, ends_at, capacity, price_fils, difficulty, distance_km, min_age, bring, status, reviewed_at)
select ('5a3b1e00-0000-4000-8600-' || lpad(r[1], 12, '0'))::uuid, ('5a3b1e00-0000-4000-8500-' || lpad(r[2], 12, '0'))::uuid, r[3], r[4], r[5] || E'\n' || r[6], r[7], r[8],
  r[9]::timestamp at time zone 'Asia/Amman', r[10]::timestamp at time zone 'Asia/Amman', r[11]::int, r[12]::int, nullif(r[13], ''), nullif(r[14], '')::numeric, nullif(r[15], '')::int,
  case r[3] when 'hike' then 'حذا مشي ومي وأكل خفيف · Walking shoes, water, a snack' when 'walk' then 'حذا مريح ومي · Comfortable shoes, water'
    when 'bike' then 'بسكليت وخوذة ومي · A bike, a helmet, water' when 'camping' then 'كيس نوم وأواعي دافية وضو راس · Sleeping bag, warm clothes, head torch'
    when 'evening' then 'جاكيت · A jacket' end, 'approved', now()
from regexp_split_to_table($d$1|61|hike|غابات عجلون الصبح · Ajloun forest morning|مشي بين البلوط مع وقفة شاي.|Among the oaks with a tea stop.|ajloun|مركز زوّار محمية عجلون · Ajloun reserve visitor centre|2027-01-08 09:00|2027-01-08 13:00|20|5000|medium|7|12
2|62|hike|راسون وعرجان · Rasoun to Orjan|من قرية لقرية بين البساتين.|From village to village through the orchards.|ajloun|وسط قرية راسون · Rasoun village centre|2027-01-15 09:00|2027-01-15 14:00|18|6000|medium|8|12
3|67|hike|إطلالات ضانا · Dana viewpoints|حوالين القرية، لأن المسارات الطويلة مسكّرة بالشتا.|Around the village, as the long trails close in winter.|dana|مدخل قرية ضانا · Dana village entrance|2027-01-22 10:00|2027-01-22 14:00|15|7000|medium|6|12
4|69|hike|درب البيضا · The Beidha path|مشي هادي قريب من البترا الصغيرة.|A quiet walk near Little Petra.|wadiMusa|موقف البترا الصغيرة · Little Petra car park|2027-01-16 09:00|2027-01-16 13:00|16|5000|medium|8|12
5|64|hike|سيوق وادي رم · Canyons of Wadi Rum|مشي بالرمل بين الجبال.|Across the sand between the mountains.|wadiRum|مركز زوّار وادي رم · Wadi Rum Visitor Centre|2027-01-23 09:00|2027-01-23 14:00|14|10000|medium|9|14
6|61|hike|غابة دبين · Dibeen forest|صنوبر وهوا نظيف.|Pines and clean air.|jerash|مدخل محمية دبين · Dibeen reserve entrance|2027-01-29 09:30|2027-01-29 13:00|20|4000|easy|5|8
7|68|hike|تلة مكاور · The hill of Mukawir|طلعة قصيرة وقوية وإطلالة على البحر الميت.|Short, steep, with a view of the Dead Sea.|madaba|موقف موقع مكاور · Mukawir site car park|2027-01-30 09:30|2027-01-30 13:00|15|5000|medium|4|12
8|62|hike|ربيع عجلون · Ajloun in spring|الجبال خضرا والورد البري طالع.|Green hills and wild flowers.|ajloun|قلعة عجلون · Ajloun Castle|2027-03-19 09:00|2027-03-19 14:00|20|6000|medium|9|12
9|67|hike|وادي ضانا بالربيع · Wadi Dana in spring|مسار طويل للي متعوّد على المشي.|A long trail for regular walkers.|dana|مدخل قرية ضانا · Dana village entrance|2027-03-26 08:00|2027-03-26 16:00|12|15000|hard|14|16
10|69|hike|جبل هارون من بعيد · Facing Jabal Haroun|مشي على الحافة وإطلالة على الجبل.|A ridge walk facing the mountain.|wadiMusa|مركز زوّار البترا · Petra Visitor Centre|2027-03-27 08:00|2027-03-27 14:00|14|8000|hard|11|16
11|65|walk|أدراج عمّان القديمة · Old stairs of Amman|من القلعة لوسط البلد.|From the Citadel to downtown.|amman|مدخل جبل القلعة · Amman Citadel entrance|2027-01-02 10:00|2027-01-02 12:30|20|0|easy|3|6
12|65|walk|حارات اللويبدة · Lanes of al-Weibdeh|رسومات وأدراج وقهوة.|Wall art, stairs and coffee.|amman|دوار باريس · Paris Circle|2027-01-09 15:00|2027-01-09 17:30|18|3000|easy|3|6
13|68|walk|مادبا القديمة · Old Madaba|كنايس وفسيفسا وبيوت قديمة.|Churches, mosaics and old houses.|madaba|كنيسة القديس جاورجيوس · St George's Church|2027-01-15 10:00|2027-01-15 12:30|18|3000|easy|3|6
14|70|walk|سور الكرك · The walls of Karak|حوالين البلد القديمة والأبراج.|Around the old town and its towers.|karak|قلعة الكرك · Karak Castle|2027-01-16 10:00|2027-01-16 12:30|20|0|easy|4|8
15|66|walk|شط العقبة · Aqaba shoreline|مشي على البحر وقت العصر.|An afternoon walk by the sea.|aqaba|قلعة العقبة · Aqaba Castle|2027-01-08 15:30|2027-01-08 17:30|25|0|easy|4|5
16|69|walk|وادي موسى القديمة · Old Wadi Musa|بيوت الحجر وعين موسى.|Stone houses and Moses' spring.|wadiMusa|عين موسى · Ain Musa|2027-01-22 15:00|2027-01-22 17:00|18|2000|easy|4|6
17|61|walk|سوق جرش والبلد · Jerash town and market|جرش اليوم، مش بس الآثار.|Jerash today, not only the ruins.|jerash|قوس هادريان · Hadrian's Arch|2027-01-23 10:00|2027-01-23 12:30|20|2000|easy|3|6
18|67|walk|مدرّجات ضانا · Terraces of Dana|بين البساتين مع أهل القرية.|Through the gardens with people of the village.|dana|مدخل قرية ضانا · Dana village entrance|2027-01-29 10:30|2027-01-29 13:00|15|4000|easy|4|6
19|62|walk|مسار الأيل الأسمر · Roe Deer Trail|قصير ومناسب للعائلات.|Short and good for families.|ajloun|مركز زوّار محمية عجلون · Ajloun reserve visitor centre|2027-02-05 10:00|2027-02-05 12:00|20|3000|easy|2|5
20|65|walk|وسط البلد للعائلات · Downtown for families|أسواق وحلويات على مهل.|Markets and sweets at an easy pace.|amman|المدرج الروماني · Roman Theatre|2027-03-20 10:00|2027-03-20 12:30|20|3000|easy|2.5|4
21|63|bike|من مادبا لنيبو · Madaba to Nebo|طريق قرى وإطلالة بالنهاية.|Village roads with a view at the end.|madaba|كنيسة القديس جاورجيوس · St George's Church|2027-01-08 09:00|2027-01-08 12:00|15|5000|medium|20|14
22|63|bike|جمعة بلا سيارات · Friday morning ride|شوارع هادية من الصبح بدري.|Quiet streets early in the morning.|amman|مدينة الحسين للشباب · Hussein Youth City|2027-01-15 07:30|2027-01-15 10:00|25|2000|easy|18|14
23|66|bike|بسكليت على الخليج · Gulf ride|على الشط باتجاه الجنوب.|Along the shore to the south.|aqaba|قلعة العقبة · Aqaba Castle|2027-01-16 08:30|2027-01-16 11:00|15|4000|easy|22|14
24|63|bike|طريق البحر الميت · Dead Sea road|طريق مستوي، والسيارات بتمشي بسرعة فبنضل صف واحد.|Flat, but cars are fast, so we ride in one line.|deadSea|شاطئ عمّان السياحي · Amman Tourist Beach|2027-01-22 08:30|2027-01-22 11:30|12|6000|medium|30|16
25|64|bike|عجال على الرمل · Wheels on sand|بسكليتات جبلية على الرمل القاسي.|Mountain bikes on the hard sand.|wadiRum|مركز زوّار وادي رم · Wadi Rum Visitor Centre|2027-01-29 09:00|2027-01-29 12:00|10|12000|medium|16|14
26|63|bike|قرى جرش · Villages of Jerash|طلعات ونزلات بين الزيتون.|Up and down between the olive trees.|jerash|قوس هادريان · Hadrian's Arch|2027-01-30 09:00|2027-01-30 12:30|14|5000|hard|28|16
27|69|bike|طريق البيضا · The Beidha road|طلعة خفيفة وصخور وردية.|A gentle climb and pink rock.|wadiMusa|مركز زوّار البترا · Petra Visitor Centre|2027-02-05 09:00|2027-02-05 11:30|12|5000|medium|18|14
28|70|bike|سهول الكرك · Plains of Karak|طرق زراعية بين القمح.|Farm roads between the wheat fields.|karak|قلعة الكرك · Karak Castle|2027-03-19 09:00|2027-03-19 12:00|14|4000|medium|25|14
29|68|bike|ماعين ذهاب وإياب · Ma'in and back|طريق ريفي وإطلالات.|A country road with views.|madaba|مركز زوّار مادبا · Madaba visitor centre|2027-03-26 08:30|2027-03-26 12:00|14|5000|hard|30|16
30|63|bike|بسكليت للمبتدئين · First group ride|بنعلّمك تمشي مع مجموعة.|Learn how to ride in a group.|amman|مدينة الحسين للشباب · Hussein Youth City|2027-03-20 09:00|2027-03-20 11:00|20|0|easy|10|12
31|64|camping|ليلة نجوم برم · A night of stars in Rum|نار وعشا ونوم بالخيم.|A fire, dinner and tents.|wadiRum|مركز زوّار وادي رم · Wadi Rum Visitor Centre|2027-01-08 15:00|2027-01-09 10:00|16|25000|easy||10
32|64|camping|مخيم بعيد عن الضو · Camp far from the lights|لتصوير السما، جيب حامل كاميرا.|For photos of the sky. Bring a tripod.|wadiRum|مركز زوّار وادي رم · Wadi Rum Visitor Centre|2027-01-15 14:30|2027-01-16 10:00|12|30000|medium||14
33|62|camping|تخييم بغابات راسون · Rasoun forest camp|نار صغيرة بالمكان المسموح.|A small fire where it is allowed.|ajloun|وسط قرية راسون · Rasoun village centre|2027-03-19 15:00|2027-03-20 11:00|18|12000|easy||8
34|67|camping|ليلة عند ضانا · A night near Dana|مخيم بمكان مرخّص وإطلالة الصبح.|At a permitted campsite with a morning view.|dana|مدخل قرية ضانا · Dana village entrance|2027-03-26 15:00|2027-03-27 11:00|14|18000|medium||12
35|69|camping|مخيم البيضا · Beidha camp|قريب من البترا الصغيرة.|Close to Little Petra.|wadiMusa|موقف البترا الصغيرة · Little Petra car park|2027-01-22 15:00|2027-01-23 10:00|14|20000|easy||10
36|66|camping|مخيم الشط الجنوبي · South beach camp|نوم على صوت البحر.|Sleep to the sound of the sea.|aqaba|مدخل الشاطئ الجنوبي · South beach entrance|2027-01-29 15:00|2027-01-30 10:00|16|12000|easy||8
37|64|camping|مخيم للعائلات · Family desert camp|ألعاب وقصص ونوم بدري.|Games, stories and an early night.|wadiRum|مركز زوّار وادي رم · Wadi Rum Visitor Centre|2027-01-29 14:00|2027-01-30 10:00|20|22000|easy||5
38|61|camping|أول تخييم إلك · Your first camp|بنعلّمك تركّب الخيمة وتطبخ.|Learn to pitch a tent and cook.|dana|مدخل قرية ضانا · Dana village entrance|2027-04-02 14:00|2027-04-03 11:00|16|15000|easy||10
39|70|camping|ليلة بوادي بن حماد · A night by Wadi Bin Hammad|بس إذا الجو ناشف، بسبب السيول.|Only in dry weather, because of floods.|karak|قلعة الكرك · Karak Castle|2027-04-09 14:00|2027-04-10 11:00|12|15000|medium||14
40|62|camping|تخييم الصنوبر · Under the pines|بمكان مسموح قريب من دبين.|At a permitted spot near Dibeen.|jerash|مدخل محمية دبين · Dibeen reserve entrance|2027-04-02 15:00|2027-04-03 10:30|18|10000|easy||8
41|65|evening|سهرة حكايات باللويبدة · Story night in al-Weibdeh|كل واحد بحكي قصة عن حارته.|Everyone tells a story about their street.|amman|دوار باريس · Paris Circle|2027-01-07 19:00|2027-01-07 21:30|25|3000|||10
42|64|evening|نار وربابة · Fire and rababa|موسيقى بدوية وشاي.|Bedouin music and tea.|wadiRum|قرية رم · Rum village|2027-01-14 18:30|2027-01-14 21:30|30|8000|||6
43|68|evening|سهرة فسيفسا · Mosaic evening|بتعمل قطعة صغيرة وبتاخذها معك.|Make a small piece and take it home.|madaba|مركز زوّار مادبا · Madaba visitor centre|2027-01-21 17:30|2027-01-21 20:00|15|10000|||8
44|70|evening|سهرة عند القلعة · Evening by the castle|شاي بالميرمية وقصص الكرك.|Sage tea and stories of Karak.|karak|ساحة قلعة الكرك · Karak Castle plaza|2027-01-14 17:00|2027-01-14 19:30|25|2000|||8
45|66|evening|غروب وعود · Sunset and oud|عود على الشط.|Oud music on the shore.|aqaba|قلعة العقبة · Aqaba Castle|2027-01-21 16:30|2027-01-21 19:00|30|4000|||5
46|69|evening|سهرة وادي موسى · A Wadi Musa evening|قهوة عربية وألعاب ورق.|Arabic coffee and card games.|wadiMusa|عين موسى · Ain Musa|2027-01-28 18:00|2027-01-28 20:30|20|3000|||10
47|61|evening|ليلة خرايط وصور · Maps and photos night|بنختار مسارات السنة سوا.|We pick the trails of the year together.|amman|درج الكلحة، وسط البلد · Kalha stairs, downtown|2027-02-04 18:30|2027-02-04 20:30|30|0|||12
48|65|evening|مشي رمضان وقطايف · Ramadan walk and qatayef|بعد الإفطار بوسط البلد.|Downtown after iftar.|amman|المدرج الروماني · Roman Theatre|2027-02-18 20:00|2027-02-18 22:30|25|3000|||6
49|62|evening|سهرة شتوية بعجلون · Winter night in Ajloun|كستنا وشوربة ونار.|Chestnuts, soup and a fire.|ajloun|وسط قرية راسون · Rasoun village centre|2027-01-28 17:30|2027-01-28 20:30|20|5000|||6
50|67|evening|سما ضانا · The sky over Dana|بنتعرّف على النجوم بدون تلسكوب.|Learn the stars without a telescope.|dana|مدخل قرية ضانا · Dana village entrance|2027-03-25 19:30|2027-03-25 22:00|18|4000|||8
51|66|other|تنظيف الشط · Beach clean-up|القفازات والأكياس علينا.|We bring the gloves and bags.|aqaba|مدخل الشاطئ الجنوبي · South beach entrance|2027-01-09 09:00|2027-01-09 11:30|40|0|easy||6
52|62|other|زراعة أشجار · Tree planting|بلوط وصنوبر مع أهل المنطقة.|Oak and pine with people of the area.|ajloun|وسط قرية راسون · Rasoun village centre|2027-01-22 09:30|2027-01-22 12:30|40|0|easy||6
53|68|other|ورشة رسم بالشارع · Street sketching|دفتر وقلم وبس.|Only a notebook and a pencil.|madaba|كنيسة القديس جاورجيوس · St George's Church|2027-01-29 10:00|2027-01-29 12:30|15|4000|||8
54|65|other|تصوير وسط البلد · Downtown photo walk|بالتلفون أو الكاميرا.|With a phone or a camera.|amman|المدرج الروماني · Roman Theatre|2027-01-16 15:00|2027-01-16 17:30|15|3000|||12
55|70|other|يوم ألعاب شعبية · Traditional games day|سبع حجار وطاق طاق طاقية.|Seven stones and other old games.|karak|ساحة قلعة الكرك · Karak Castle plaza|2027-01-30 11:00|2027-01-30 14:00|40|0|easy||5
56|63|other|صلّح بسكليتك · Fix your bike|بنشر وفرامل وجنزير.|Punctures, brakes and the chain.|amman|مدينة الحسين للشباب · Hussein Youth City|2027-02-06 10:00|2027-02-06 12:30|15|3000|||12
57|69|other|تعلّم القهوة العربية · Arabic coffee lesson|من التحميص للفنجان.|From roasting to the cup.|wadiMusa|عين موسى · Ain Musa|2027-02-05 16:00|2027-02-05 18:00|12|5000|||8
58|67|other|مراقبة طيور · Bird watching|جيب ناظور إذا عندك.|Bring binoculars if you have them.|dana|مدخل قرية ضانا · Dana village entrance|2027-04-03 07:00|2027-04-03 10:00|12|6000|easy||10
59|61|other|إسعاف أولي للمشي · First aid on the trail|أساسيات لكل واحد بمشي.|The basics for everyone who hikes.|jerash|مدخل محمية دبين · Dibeen reserve entrance|2027-03-20 10:00|2027-03-20 13:00|20|5000|||14
60|64|other|تصوير الغروب · Sunset photography|كيف تصوّر الرمل والضو.|How to photograph sand and light.|wadiRum|مركز زوّار وادي رم · Wadi Rum Visitor Centre|2027-03-27 16:30|2027-03-27 19:30|12|10000|easy||12$d$, E'\n') l, lateral (select string_to_array(l, '|') r) x
on conflict (id) do nothing;
commit;

-- 1i. Real places, so every Explore category has ten or more. The texts are
-- the ones already in the app (demo_discover_catalog.dart), without its
-- made-up ratings, costs and durations.
begin;
insert into public.destinations (id, slug, title, title_ar, region, activity_type, difficulty_level, best_time_en, best_time_ar, description, description_ar, status)
select ('5a3b1e00-0000-4000-8700-' || lpad(r[1], 12, '0'))::uuid, r[2], r[3], r[4], r[5], r[6], nullif(r[7], ''),
  case r[8] when 'springAutumn' then 'Spring and autumn' when 'spring' then 'Spring' when 'summer' then 'Warm months' when 'autumn' then 'Autumn' else 'All year' end,
  case r[8] when 'springAutumn' then 'الربيع والخريف' when 'spring' then 'الربيع' when 'summer' then 'الأشهر الدافئة' when 'autumn' then 'الخريف' else 'طوال العام' end,
  r[9], r[10], 'approved'
from regexp_split_to_table($d$1|dana|Dana Village Trail|مسار قرية ضانا|Tafilah|hiking|moderate|springAutumn|Walk from the old stone village along terraced gardens, with wide views down Wadi Dana.|امشِ من القرية الحجرية القديمة بين البساتين المدرّجة مع إطلالات واسعة على وادي ضانا.
2|dana-feynan|Dana to Feynan Trail|مسار ضانا – فينان|Tafilah|hiking|moderate|springAutumn|A long descent through Wadi Dana, from cool highlands to the desert edge at Feynan. Arrange transport back in advance.|نزول طويل عبر وادي ضانا من المرتفعات الباردة إلى أطراف الصحراء في فينان. رتّب وسيلة العودة مسبقًا.
3|ajloun|Ajloun Forest Walk|المشي في غابات عجلون|Ajloun|hiking|easy|springAutumn|A gentle loop under evergreen oak, pistachio and strawberry trees in the northern highlands.|مسار دائري سهل تحت أشجار السنديان والبطم والقيقب في مرتفعات الشمال.
4|orjan-trail|Soap House Trail to Orjan|مسار بيت الصابون إلى عرجان|Ajloun|hiking|moderate|springAutumn|Leave the forest reserve and walk down through oak woods and orchards to the village of Orjan.|انطلق من المحمية وانزل بين غابات السنديان والبساتين حتى قرية عرجان.
5|wadi-ghuweir|Wadi Ghuweir Canyon|وادي الغوير|Tafilah|hiking|hard|springAutumn|A full-day canyon walk between narrow sandstone walls, palms and hanging greenery. Go with a local guide and never when rain is forecast.|مشي ليوم كامل بين جدران رملية ضيقة ونخيل ونباتات متدلية. اذهب مع مرشد محلي، وتجنّبه إذا كان المطر متوقعًا.
6|monastery-trail|Petra Monastery Trail|مسار الدير في البترا|Ma'an|hiking|moderate|springAutumn|Hundreds of rock-cut steps climb from the basin to the Monastery, one of Petra’s largest façades. A Petra ticket is needed.|مئات الدرجات المنحوتة تصعد من الحوض إلى الدير، إحدى أكبر واجهات البترا. يلزم تذكرة دخول البترا.
7|high-place|High Place of Sacrifice Trail|مسار المذبح|Ma'an|hiking|moderate|springAutumn|Climb to a Nabataean altar above the city, then descend past tombs in Wadi Farasa.|اصعد إلى مذبح نبطي فوق المدينة، ثم انزل قرب الأضرحة في وادي فرسا.
8|al-khubtha|Al-Khubtha Trail|مسار الخبثة|Ma'an|hiking|moderate|springAutumn|Steps beside the Royal Tombs lead to a cliff-top view over the Treasury.|درجات بجانب الأضرحة الملكية تقود إلى إطلالة من أعلى الجرف على الخزنة.
9|beidha-monastery|Little Petra to the Monastery|من البترا الصغيرة إلى الدير|Ma'an|hiking|moderate|springAutumn|A back route along mountain ledges that reaches the Monastery from the north. Take a guide and check ticket rules first.|طريق خلفي على حواف الجبال يصل إلى الدير من الشمال. خذ مرشدًا وتأكد من شروط التذاكر أولًا.
10|um-ad-dami|Jabal Umm ad Dami|جبل أم الدامي|Aqaba|hiking|hard|springAutumn|A day trip by jeep and on foot to Jordan’s highest summit, about 1,850 m, near the Saudi border.|رحلة ليوم واحد بالجيب ومشيًا إلى أعلى قمة في الأردن، نحو 1850 مترًا، قرب الحدود السعودية.
11|burdah-arch|Burdah Rock Bridge|جسر البردة الصخري|Aqaba|hiking|hard|springAutumn|A steep scramble to one of Wadi Rum’s highest natural arches. Exposed sections need a guide and a head for heights.|صعود صخري حاد إلى أحد أعلى الأقواس الطبيعية في وادي رم. الأجزاء المكشوفة تحتاج مرشدًا وعدم الخوف من المرتفعات.
12|wadi-numeira|Wadi Numeira|وادي النميرة|Karak|hiking|easy|springAutumn|A shallow stream runs between tall, banded sandstone walls close to the Dead Sea highway.|جدول ضحل يجري بين جدران رملية عالية ملوّنة قرب طريق البحر الميت.
13|amman-citadel|Amman Citadel|جبل القلعة|Amman|sightseeing|easy|yearRound|The Temple of Hercules and an Umayyad palace share a hilltop above downtown Amman.|معبد هرقل والقصر الأموي على تلة واحدة تطل على وسط عمّان.
14|roman-theatre|Roman Theatre|المدرج الروماني|Amman|sightseeing|easy|yearRound|A second-century theatre cut into the hillside, still the heart of downtown.|مدرّج من القرن الثاني الميلادي محفور في التلة وما زال قلب وسط البلد.
15|karak-castle|Karak Castle|قلعة الكرك|Karak|sightseeing|easy|yearRound|Long vaulted halls and dark passages inside one of the largest Crusader castles in the region.|قاعات طويلة معقودة وممرات معتمة داخل واحدة من أكبر القلاع الصليبية في المنطقة.
16|amra|Qusayr Amra|قصير عمرة|Zarqa|sightseeing|easy|springAutumn|A small eighth-century Umayyad bathhouse known for its wall paintings. UNESCO World Heritage Site.|حمّام أموي صغير من القرن الثامن يشتهر برسومه الجدارية، وهو موقع تراث عالمي لليونسكو.
17|azraq-castle|Azraq Castle|قلعة الأزرق|Zarqa|sightseeing|easy|springAutumn|A black basalt fort with heavy stone doors, used by T. E. Lawrence in the winter of 1917.|حصن من البازلت الأسود بأبواب حجرية ثقيلة، أقام فيه لورنس في شتاء 1917.
18|qasr-hallabat|Qasr al-Hallabat|قصر الحلابات|Zarqa|sightseeing|easy|springAutumn|A Roman fort rebuilt by the Umayyads, with mosaics and a small mosque beside it.|حصن روماني أعاد الأمويون بناءه، فيه فسيفساء ومسجد صغير بجانبه.
19|aqaba-fort|Aqaba Fort|قلعة العقبة|Aqaba|sightseeing|easy|yearRound|A Mamluk-era fort near the shore, linked to pilgrim caravans and the Arab Revolt.|قلعة تعود إلى العصر المملوكي قرب الشاطئ، ارتبطت بقوافل الحج والثورة العربية.
20|mujib|Mujib Siq Trail|مسار سيق الموجب|Madaba|adventure|moderate|summer|Wade and climb upstream between high canyon walls to a waterfall. Open in the warm season; life jackets are used.|سِر وتسلّق عكس التيار بين جدران شاهقة حتى الشلال. يفتح في الموسم الدافئ مع سترات نجاة.
21|wadi-hasa|Wadi al-Hasa River Trek|مسير نهر وادي الحسا|Tafilah|adventure|hard|springAutumn|A long day in the water past pools, rapids and warm springs. For fit walkers with an experienced guide.|يوم طويل داخل الماء بين البرك والمنحدرات والينابيع الدافئة. لأصحاب اللياقة ومع مرشد خبير.
22|wadi-zarqa-main|Wadi Zarqa Ma’in Canyoning|مغامرة وادي زرقاء ماعين|Madaba|adventure|hard|springAutumn|A rope-and-water descent from the hot springs area towards the Dead Sea. Only with a canyoning guide.|نزول بالحبال والماء من منطقة الينابيع الحارة باتجاه البحر الميت. فقط مع مرشد متخصص.
23|rum-jeep|Wadi Rum Jeep Safari|سفاري الجيب في وادي رم|Aqaba|adventure|easy|springAutumn|Cross red sand by 4×4 to dunes, rock bridges and canyon inscriptions.|اعبر الرمال الحمراء بسيارة دفع رباعي نحو الكثبان والجسور الصخرية ونقوش الأودية.
24|rum-balloon|Hot-Air Balloon over Wadi Rum|منطاد فوق وادي رم|Aqaba|adventure|easy|springAutumn|A sunrise flight above the sandstone mountains. Flights depend on wind and on the operator’s season.|رحلة عند الشروق فوق جبال الحجر الرملي. تعتمد الرحلات على الرياح وموسم المشغّل.
25|rum-climbing|Rock Climbing on Jabal Rum|تسلق الصخور في جبل رم|Aqaba|adventure|hard|springAutumn|Long traditional sandstone routes above Rum village, for climbers with a qualified guide.|مسارات تقليدية طويلة على الحجر الرملي فوق قرية رم، للمتسلقين مع مرشد مؤهل.
26|rum-sandboarding|Sandboarding on the Red Dunes|التزلج على الكثبان الحمراء|Aqaba|adventure|easy|springAutumn|Climb a steep dune and slide back down. Best early or late, when the sand is cool.|اصعد كثيبًا حادًا وانزلق نزولًا. الأفضل باكرًا أو قبل الغروب حين تبرد الرمال.
27|rakhabat-canyon|Rakhabat Canyon Scramble|عبور وادي الرخبات|Aqaba|adventure|hard|springAutumn|A maze of narrow siqs through Jabal Umm Ishrin, with short climbs. A guide is essential.|متاهة من الشقوق الضيقة عبر جبل أم عشرين مع تسلقات قصيرة. المرشد ضروري.
28|cedar-pride|Cedar Pride Wreck Dive|غوص حطام سيدار برايد|Aqaba|adventure|moderate|yearRound|A cargo ship sunk in 1985 as an artificial reef, now covered in soft corals. For certified divers.|سفينة شحن أُغرقت عام 1985 لتصبح شعابًا صناعية تغطيها اليوم المرجانيات اللينة. للغواصين المرخّصين.
29|military-museum|Underwater Military Museum|المتحف العسكري تحت الماء|Aqaba|adventure|moderate|yearRound|Tanks, vehicles and a helicopter placed on the seabed in 2019 for divers and snorkellers.|دبابات وآليات ومروحية وُضعت في قاع البحر عام 2019 للغواصين والسباحين بالأنبوب.
30|ajloun-zipline|Ajloun Forest Zip Line|الانزلاق بالحبل في غابات عجلون|Ajloun|adventure|easy|springAutumn|A short ride on a cable over the oak canopy. Check opening days with the reserve.|جولة قصيرة على حبل فوق أشجار السنديان. تأكد من أيام العمل من المحمية.
31|ajloun-cable-car|Ajloun Cable Car|تلفريك عجلون|Ajloun|adventure|easy|yearRound|Glide over forested hills towards the castle, on the line opened in 2023.|تحرّك فوق التلال المشجّرة باتجاه القلعة على الخط الذي افتُتح عام 2023.
32|rum|Wadi Rum Bedouin Camp Night|ليلة في مخيم بدوي بوادي رم|Aqaba|camping|easy|springAutumn|Sleep in a goat-hair tent after dinner and tea by the fire.|نم في خيمة من شعر الماعز بعد العشاء والشاي حول النار.
33|rum-bivouac|Open-Air Night under Umm Ishrin|مبيت في العراء تحت أم عشرين|Aqaba|camping|moderate|springAutumn|A mattress, warm blankets and no tent: a simple night in a sheltered rock hollow with a local guide.|فرشة وأغطية دافئة بلا خيمة: ليلة بسيطة في تجويف صخري محمي مع مرشد محلي.
34|rum-domes|Desert Dome Stay|مبيت في قبة صحراوية|Aqaba|camping|easy|yearRound|A heated dome with a clear panel facing the sky, for those who want the desert with a proper bed.|قبة مدفأة بواجهة شفافة نحو السماء لمن يريد الصحراء مع سرير مريح.
35|rum-stargazing|Stargazing Camp|مخيم رصد النجوم|Aqaba|camping|easy|springAutumn|Dark skies and a telescope session before sleeping in camp. Plan it around a new moon.|سماء مظلمة وجلسة تلسكوب قبل المبيت في المخيم. اختر موعدًا قرب بداية الشهر القمري.
36|disah-camp|Ad-Disah Desert Camping|تخييم صحراء الديسة|Aqaba|camping|easy|springAutumn|A quieter side of the same sandstone desert, north-east of the Wadi Rum visitor area.|جانب أهدأ من الصحراء الرملية نفسها، شمال شرق منطقة زوار وادي رم.
37|rummana-campsite|Rummana Campsite|مخيم الرمانة|Tafilah|camping|easy|springAutumn|Seasonal tents on a ridge in Dana, with short trails and birdlife at the doorstep.|خيام موسمية على حافة جبلية في ضانا مع مسارات قصيرة وطيور قريبة.
38|beidha-camp|Camping near Little Petra|تخييم قرب البترا الصغيرة|Ma'an|camping|easy|springAutumn|Bedouin-style camps among pale sandstone outcrops, a short drive from Petra.|مخيمات على الطراز البدوي بين صخور رملية فاتحة، على مسافة قصيرة بالسيارة من البترا.
39|jordan-trail-camps|Dana to Petra Trail Camps|مخيمات درب ضانا – البترا|Ma'an|camping|hard|springAutumn|Several days on the Jordan Trail with wild campsites, supported by a guide and supply vehicle.|عدة أيام على درب الأردن مع تخييم في البرية بدعم مرشد وسيارة مؤن.
40|aqaba-beach-camp|South Beach Camping|تخييم الشاطئ الجنوبي|Aqaba|camping|easy|springAutumn|Pitch near the reef, swim early and watch the sun set behind the Sinai mountains.|خيّم قرب الشعاب واسبح باكرًا وشاهد الغروب خلف جبال سيناء.
41|burqu-camp|Burqu Desert Expedition|رحلة تخييم برقع|Mafraq|camping|hard|springAutumn|A remote basalt-desert camp near Qasr Burqu and its seasonal lake. 4×4 and an experienced guide only.|تخييم في صحراء البازلت النائية قرب قصر برقع وبحيرته الموسمية. بسيارة دفع رباعي ومرشد خبير فقط.
42|ajloun-cabins|Ajloun Forest Cabins|أكواخ غابات عجلون|Ajloun|camping|easy|yearRound|Simple cabins among oak trees, a good first night outdoors for families.|أكواخ بسيطة بين أشجار السنديان، تناسب العائلات كأول ليلة في الطبيعة.
43|rasoun-camp|Rasoun Woodland Camping|تخييم أحراش راسون|Ajloun|camping|easy|springAutumn|Tents close to village orchards and walking trails in the hills north of Ajloun.|خيام قرب بساتين القرية ومسارات المشي في التلال شمال عجلون.
44|dead-sea-panorama|Dead Sea Panorama|بانوراما البحر الميت|Madaba|nature|easy|yearRound|A cliff-top terrace and museum explaining the geology of the lake below.|شرفة على حافة الجبل ومتحف يشرح جيولوجيا البحيرة في الأسفل.
45|maain|Ma’in Hot Springs|حمامات ماعين|Madaba|nature|easy|yearRound|Hot mineral waterfalls pour into pools deep in a canyon below Madaba.|شلالات معدنية حارة تصب في برك داخل وادٍ عميق أسفل مادبا.
46|mujib-viewpoint|Wadi Mujib Viewpoint|إطلالة وادي الموجب|Madaba|nature|easy|yearRound|The King’s Highway drops into a vast gorge. Stop at the rim before the hairpin bends.|ينحدر الطريق الملوكي إلى وادٍ هائل. توقف عند الحافة قبل المنعطفات الحادة.
47|shaumari|Shaumari Wildlife Reserve|محمية الشومري للأحياء البرية|Zarqa|nature|easy|springAutumn|Look for Arabian oryx, onagers and gazelles on the open steppe with a reserve guide.|ابحث عن المها العربي والأخدر والغزلان في السهوب المفتوحة مع مرشد المحمية.$d$, E'\n') l, lateral (select string_to_array(l, '|') r) x
on conflict do nothing;
commit;

begin;
insert into public.destinations (id, slug, title, title_ar, region, activity_type, difficulty_level, best_time_en, best_time_ar, description, description_ar, status)
select ('5a3b1e00-0000-4000-8700-' || lpad(r[1], 12, '0'))::uuid, r[2], r[3], r[4], r[5], r[6], nullif(r[7], ''),
  case r[8] when 'springAutumn' then 'Spring and autumn' when 'spring' then 'Spring' when 'summer' then 'Warm months' when 'autumn' then 'Autumn' else 'All year' end,
  case r[8] when 'springAutumn' then 'الربيع والخريف' when 'spring' then 'الربيع' when 'summer' then 'الأشهر الدافئة' when 'autumn' then 'الخريف' else 'طوال العام' end,
  r[9], r[10], 'approved'
from regexp_split_to_table($d$48|rum-dunes|Wadi Rum Red Dunes|كثبان وادي رم الحمراء|Aqaba|nature|easy|springAutumn|Red sand piled against sandstone cliffs, at its best just before sunset.|رمال حمراء تتكئ على جروف رملية، وأجملها قبيل الغروب.
49|aqaba-birds|Aqaba Bird Observatory|مرصد طيور العقبة|Aqaba|nature|easy|springAutumn|Lagoons and trees on a major migration route, with bird numbers peaking in spring and autumn.|برك وأشجار على مسار هجرة رئيسي، وتبلغ أعداد الطيور ذروتها في الربيع والخريف.
50|aqaba-marine|Aqaba Marine Reserve|محمية العقبة البحرية|Aqaba|nature|easy|yearRound|Coral gardens close to shore. Swim over them without touching or standing on the reef.|حدائق مرجانية قريبة من الشاطئ. اسبح فوقها دون لمس الشعاب أو الوقوف عليها.
51|dibeen|Dibeen Forest Reserve|محمية غابات دبين|Jerash|nature|easy|springAutumn|One of the last natural Aleppo pine forests in Jordan, popular for shaded walks and picnics.|من آخر غابات الصنوبر الحلبي الطبيعية في الأردن، ومناسبة للمشي في الظل والنزهات.
52|yarmouk|Yarmouk Forest Reserve|محمية غابات اليرموك|Irbid|nature|moderate|spring|Deciduous oak slopes above the Yarmouk River, bright with wildflowers in spring.|سفوح من البلوط المتساقط الأوراق فوق نهر اليرموك، تزهر بالأزهار البرية في الربيع.
53|fifa|Fifa Nature Reserve|محمية فيفا الطبيعية|Karak|nature|easy|spring|A subtropical wetland south of the Dead Sea, among the lowest nature reserves in the world.|أراضٍ رطبة شبه استوائية جنوب البحر الميت، من أخفض المحميات الطبيعية في العالم.
54|wadi-rajib|Wadi Rajib|وادي راجب|Ajloun|nature|easy|spring|A green valley with a stream and small waterfalls, busiest on spring weekends.|وادٍ أخضر فيه جدول وشلالات صغيرة، ويزدحم في عطل نهاية الأسبوع ربيعًا.
55|touqan|Beit Touqan Courtyard|باحة بيت طوقان|Balqa|cultural|easy|yearRound|An Ottoman-era merchant house in yellow stone, with arches around a quiet courtyard.|بيت تاجر من العهد العثماني بالحجر الأصفر، تحيط أقواسه بباحة هادئة.
56|salt-old-town|As-Salt Old Town|البلدة القديمة في السلط|Balqa|cultural|easy|yearRound|Stepped lanes, yellow-stone houses and a busy souq, listed by UNESCO in 2021.|أزقة مدرّجة وبيوت من الحجر الأصفر وسوق نشط، أُدرجت على قائمة اليونسكو عام 2021.
57|rainbow|Rainbow Street|شارع الرينبو|Amman|cultural|easy|yearRound|Early villas, small galleries and cafés along one of Amman’s oldest streets.|فلل قديمة ومعارض صغيرة ومقاهٍ على أحد أقدم شوارع عمّان.
58|weibdeh|Jabal al-Weibdeh Art Walk|جولة فنية في جبل اللويبدة|Amman|cultural|easy|yearRound|Wander between murals, studios and leafy stairways in Amman’s arts quarter.|تجوّل بين الجداريات والاستوديوهات والأدراج المظللة في حي الفنون بعمّان.
59|jordan-museum|The Jordan Museum|متحف الأردن|Amman|cultural|easy|yearRound|Home of the Ain Ghazal statues and pieces of the Dead Sea Scrolls.|يضم تماثيل عين غزال وقطعًا من مخطوطات البحر الميت.
60|darat-al-funun|Darat al-Funun|دارة الفنون|Amman|cultural|easy|yearRound|Contemporary Arab art shown in restored 1920s houses and a garden with Byzantine remains.|فن عربي معاصر في بيوت مرمّمة من عشرينيات القرن الماضي وحديقة فيها آثار بيزنطية.
61|national-gallery|National Gallery of Fine Arts|المتحف الوطني للفنون الجميلة|Amman|cultural|easy|yearRound|Two buildings around a park, with modern art from the Arab and Islamic worlds.|مبنيان حول حديقة يعرضان فنًا حديثًا من العالمين العربي والإسلامي.
62|automobile-museum|Royal Automobile Museum|متحف السيارات الملكي|Amman|cultural|easy|yearRound|Cars and motorcycles of the royal family, arranged as a story of modern Jordan.|سيارات ودراجات العائلة المالكة مرتبة كقصة للأردن الحديث.
63|madaba-mosaic-institute|Madaba Mosaic Institute|معهد مادبا لفن الفسيفساء|Madaba|cultural|easy|yearRound|See how students learn to make and restore mosaics. Ask before visiting, as it is a working school.|شاهد كيف يتعلم الطلبة صناعة الفسيفساء وترميمها. استأذن قبل الزيارة لأنه معهد تعليمي.
64|jerash-festival|Jerash Festival of Culture & Arts|مهرجان جرش للثقافة والفنون|Jerash|cultural|easy|summer|Summer evenings of music, dance and poetry on the Roman stages. Dates change every year.|أمسيات صيفية من الموسيقى والرقص والشعر على المسارح الرومانية. المواعيد تتغير كل عام.
65|petra-museum|Petra Museum|متحف البترا|Ma'an|cultural|easy|yearRound|Nabataean sculpture and finds beside the visitor centre. A useful stop before walking the site.|منحوتات ولقى نبطية بجانب مركز الزوار، ومحطة مفيدة قبل دخول الموقع.
66|petra-night|Petra by Night|البترا ليلًا|Ma'an|cultural|easy|yearRound|A candle-lit walk through the Siq to the Treasury with music. Runs on selected evenings.|مشي على ضوء الشموع عبر السيق حتى الخزنة مع موسيقى، في أمسيات محددة.
67|saraya-irbid|Dar As-Saraya Museum|متحف دار السرايا|Irbid|cultural|easy|yearRound|A nineteenth-century Ottoman building with mosaics and finds from northern Jordan.|مبنى عثماني من القرن التاسع عشر يضم فسيفساء ولقى من شمال الأردن.
68|zarb-dinner|Zarb Dinner in the Desert|عشاء زرب في الصحراء|Aqaba|local|easy|yearRound|Watch meat and vegetables come out of an oven buried in the sand, then eat together.|شاهد اللحم والخضار تخرج من فرن مدفون في الرمل ثم شاركوا الطعام.
69|petra-cooking|Evening Cooking Class|درس طبخ مسائي|Ma'an|local|easy|yearRound|Prepare a Jordanian dinner as a group, from soup and salads to the main dish.|حضّروا معًا عشاءً أردنيًا من الشوربة والسلطات إلى الطبق الرئيسي.
70|downtown-food-walk|Downtown Amman Food Walk|جولة طعام في وسط البلد|Amman|local|easy|yearRound|Falafel, fresh juice, spices and kunafa on foot through the old market streets.|فلافل وعصير طازج وبهارات وكنافة مشيًا في شوارع السوق القديم.
71|mosaic-workshop|Make a Mosaic in Madaba|اصنع فسيفساء في مادبا|Madaba|local|easy|yearRound|Cut coloured stone and set a small piece to take home.|اقطع الحجر الملوّن وركّب قطعة صغيرة تأخذها معك.
72|bani-hamida|Bani Hamida Weaving|نسيج بني حميدة|Madaba|local|easy|yearRound|Meet the rug-weaving tradition of the Bani Hamida women in the village of Mukawir.|تعرّف على تقليد نسج البُسط لدى نساء بني حميدة في قرية مكاور.
73|dana-crafts|Dana Village Crafts|حِرف قرية ضانا|Tafilah|local|easy|yearRound|See silverwork and local fruit products made in small village workshops.|شاهد صياغة الفضة ومنتجات الفاكهة المحلية في مشاغل القرية الصغيرة.
74|olive-harvest|Olive Harvest Day|يوم قطاف الزيتون|Ajloun|local|easy|autumn|Pick olives with a farming family, visit a press and share bread with new oil.|اقطف الزيتون مع عائلة مزارعة وزر معصرة وتذوق الخبز مع الزيت الجديد.
75|orjan-soap|Orjan Soap House|بيت الصابون في عرجان|Ajloun|local|easy|yearRound|Women from the village show how olive-oil soap is mixed, scented and cut.|نساء من القرية يشرحن خلط صابون زيت الزيتون وتعطيره وتقطيعه.
76|iraq-amir-women|Iraq al-Amir Craft Workshops|مشاغل عراق الأمير الحرفية|Amman|local|easy|yearRound|Try handmade paper, ceramics or weaving at a women’s cooperative near Qasr al-Abd.|جرّب صناعة الورق اليدوي أو الخزف أو النسيج في تعاونية نسائية قرب قصر العبد.
77|umm-qais-honey|Beekeeping in Umm Qais|تربية النحل في أم قيس|Irbid|local|easy|spring|Put on a veil, open a hive with a beekeeper and taste spring honey.|ارتدِ القناع وافتح خلية مع نحّال وتذوّق عسل الربيع.
78|camel-tea|Camel Ride & Bedouin Tea|ركوب الجمال وشاي بدوي|Aqaba|local|easy|springAutumn|A slow ride at the edge of the valley, ending with sage tea by a small fire.|جولة هادئة على أطراف الوادي تنتهي بشاي بالميرمية قرب نار صغيرة.
79|souk-jara|Souk Jara Friday Market|سوق جارا يوم الجمعة|Amman|local|easy|summer|A warm-season street market with crafts, snacks and live music off Rainbow Street.|سوق شارع في الموسم الدافئ فيه حِرف ومأكولات وموسيقى قرب شارع الرينبو.
80|mount-nebo|Mount Nebo|جبل نيبو|Madaba|religious|easy|yearRound|The hill where, by tradition, Moses saw the Promised Land. The church shelters fine Byzantine mosaics.|التلة التي يُروى أن موسى رأى منها الأرض الموعودة. تضم الكنيسة فسيفساء بيزنطية جميلة.
81|madaba-map|St George’s Church & Madaba Map|كنيسة القديس جاورجيوس وخريطة مادبا|Madaba|religious|easy|yearRound|A sixth-century mosaic map of the Holy Land survives in the floor of this Greek Orthodox church.|خريطة فسيفسائية للأراضي المقدسة من القرن السادس في أرضية هذه الكنيسة الأرثوذكسية.
82|baptism-site|Baptism Site (Al-Maghtas)|المغطس – موقع المعمودية|Balqa|religious|easy|yearRound|Churches, pools and hermit caves by the Jordan River, a UNESCO site honoured as the place of Jesus’ baptism.|كنائس وبرك وكهوف نسّاك قرب نهر الأردن، موقع لليونسكو يُكرَّم كمكان معمودية السيد المسيح.
83|king-abdullah-mosque|King Abdullah I Mosque|مسجد الملك عبدالله الأول|Amman|religious|easy|yearRound|A blue-domed landmark in central Amman. Visitors are welcome outside prayer times in modest dress.|معلم بقبة زرقاء وسط عمّان. يُرحب بالزوار خارج أوقات الصلاة بلباس محتشم.
84|husseini-mosque|Grand Husseini Mosque|المسجد الحسيني الكبير|Amman|religious|easy|yearRound|A pink-and-white mosque from 1924 at the centre of the old market streets.|مسجد باللونين الوردي والأبيض يعود إلى عام 1924 وسط شوارع السوق القديم.
85|abu-darwish|Abu Darwish Mosque|مسجد أبو درويش|Amman|religious|easy|yearRound|Black and white chequered stone on one of the highest hills in Amman.|حجارة مربعات سوداء وبيضاء على إحدى أعلى تلال عمّان.
86|mukawir|Mukawir (Machaerus)|قلعة مكاور|Madaba|religious|moderate|springAutumn|Herod’s hilltop fortress, traditionally linked to the death of John the Baptist, above the Dead Sea.|قلعة هيرودس على تلة فوق البحر الميت، يرتبط بها تقليديًا استشهاد يوحنا المعمدان.
87|umm-ar-rasas|Umm ar-Rasas|أم الرصاص|Amman|religious|easy|springAutumn|The mosaic floor of St Stephen’s Church and a tall hermit tower, on the UNESCO list since 2004.|أرضية فسيفساء كنيسة القديس إسطفان وبرج نسّاك مرتفع، على قائمة اليونسكو منذ 2004.
88|mazar-shrines|Shrines of Al-Mazar|مقامات المزار الجنوبي|Karak|religious|easy|yearRound|Tombs of companions who fell at the Battle of Mu’tah, including Ja’far ibn Abi Talib.|أضرحة صحابة استشهدوا في معركة مؤتة، منهم جعفر بن أبي طالب.
89|jabal-haroun|Jabal Haroun|جبل هارون|Ma'an|religious|hard|springAutumn|A white shrine on the peak near Petra, honoured as the tomb of the Prophet Aaron. Visit respectfully with a guide.|مقام أبيض على القمة قرب البترا يُنسب إلى النبي هارون. زره باحترام ومع مرشد.
90|abu-ubayda|Shrine of Abu Ubayda|مقام أبي عبيدة|Balqa|religious|easy|yearRound|Mosque and shrine of Abu Ubayda ibn al-Jarrah, a companion of the Prophet Muhammad.|مسجد ومقام أبي عبيدة عامر بن الجراح، من صحابة النبي محمد.
91|ahl-al-kahf|Cave of the Seven Sleepers|كهف أهل الكهف|Amman|religious|easy|yearRound|A Byzantine rock tomb that local tradition links to the story of the People of the Cave.|مدفن صخري بيزنطي يربطه التقليد المحلي بقصة أصحاب الكهف.
92|tell-mar-elias|Tell Mar Elias|تل مار إلياس|Ajloun|religious|easy|springAutumn|Ruins of a large Byzantine church on a hill associated with the Prophet Elijah.|بقايا كنيسة بيزنطية كبيرة على تلة مرتبطة بالنبي إيليا.
93|anjara-church|Our Lady of the Mountain|سيدة الجبل|Ajloun|religious|easy|yearRound|A Catholic pilgrimage shrine in the town of Anjara, in the hills south of Ajloun.|مزار حج كاثوليكي في بلدة عنجرة في التلال جنوب عجلون.
94|lots-cave|Lot’s Cave Monastery|دير كهف لوط|Karak|religious|moderate|springAutumn|A Byzantine church and monastery built around a cave linked with Lot, above the southern Dead Sea.|كنيسة ودير بيزنطيان حول كهف مرتبط بلوط، فوق جنوب البحر الميت.$d$, E'\n') l, lateral (select string_to_array(l, '|') r) x
on conflict do nothing;
commit;

begin;
-- 1j. Their photos, from Wikimedia Commons, with author and licence.
insert into public.destination_photos (id, destination_id, url, author, license, source_url, sort_order)
select ('5a3b1e00-0000-4000-8800-' || lpad(r[1], 12, '0'))::uuid, d.id, 'https://upload.wikimedia.org/wikipedia/commons/thumb/' || r[2], r[3], r[4], 'https://commons.wikimedia.org/wiki/File:' || r[5], 0
from regexp_split_to_table($d$1|f/fc/Dana_Village_-_panoramio.jpg/960px-Dana_Village_-_panoramio.jpg|Adeeb Atwan|CC BY 3.0|Dana_Village_-_panoramio.jpg
2|4/4f/23_Dana_Feynan_Trail_-_View_of_the_Valley_-_panoramio.jpg/960px-23_Dana_Feynan_Trail_-_View_of_the_Valley_-_panoramio.jpg|hikinginjordan|CC BY-SA 3.0|23_Dana_Feynan_Trail_-_View_of_the_Valley_-_panoramio.jpg
3|1/1a/Ajlun_Forest_Reserve_14.jpg/960px-Ajlun_Forest_Reserve_14.jpg|Mohammad hajeer|CC BY-SA 4.0|Ajlun_Forest_Reserve_14.jpg
4|e/e0/Ajloun_forests_JO_2.jpg/960px-Ajloun_forests_JO_2.jpg|Freedom's Falcon|CC BY-SA 3.0|Ajloun_forests_JO_2.jpg
6|b/b7/The_Monastery%2C_Petra%2C_Jordan8.jpg/1280px-The_Monastery%2C_Petra%2C_Jordan8.jpg|Diego Delso|CC BY-SA 3.0|The_Monastery,_Petra,_Jordan8.jpg
7|5/56/High_Place_of_Sacrifice_Jebel_al-Madbah_Petra_Jordan1432.jpg/960px-High_Place_of_Sacrifice_Jebel_al-Madbah_Petra_Jordan1432.jpg|Michael Gunther|CC BY-SA 3.0|High_Place_of_Sacrifice_Jebel_al-Madbah_Petra_Jordan1432.jpg
11|1/16/Burdah_Rock_Bridge.jpg/960px-Burdah_Rock_Bridge.jpg|Cadouf|CC BY-SA 4.0|Burdah_Rock_Bridge.jpg
13|3/3c/Byzantine_Church%2C_Amman_Citadel%2C_Jordan1.jpg/960px-Byzantine_Church%2C_Amman_Citadel%2C_Jordan1.jpg|Diego Delso|CC BY-SA 3.0|Byzantine_Church,_Amman_Citadel,_Jordan1.jpg
14|2/28/Amman_-_panoramio_%286%29.jpg/960px-Amman_-_panoramio_%286%29.jpg|el ui|CC BY 3.0|Amman_-_panoramio_(6).jpg
15|b/b0/Kerak_Castle_%28Panoramic_View%29.jpg/960px-Kerak_Castle_%28Panoramic_View%29.jpg|Bashar Tabbah|CC BY-SA 4.0|Kerak_Castle_(Panoramic_View).jpg
16|7/71/20100922_qasr_amra05.JPG/960px-20100922_qasr_amra05.JPG|Jean Housen|CC BY-SA 3.0|20100922_qasr_amra05.JPG
19|4/43/20100927_aqaba032.JPG/960px-20100927_aqaba032.JPG|Jean Housen|CC BY-SA 3.0|20100927_aqaba032.JPG
20|5/5b/10_Wadi_Mujib_Siq_Trail_-_In_the_Siq_-_panoramio.jpg/960px-10_Wadi_Mujib_Siq_Trail_-_In_the_Siq_-_panoramio.jpg|hikinginjordan|CC BY-SA 3.0|10_Wadi_Mujib_Siq_Trail_-_In_the_Siq_-_panoramio.jpg
32|9/98/Wadi_Rum_Camp_%2835306797640%29.jpg/960px-Wadi_Rum_Camp_%2835306797640%29.jpg|David Stanley from Nanaimo, Canada|CC BY 2.0|Wadi_Rum_Camp_(35306797640).jpg
37|1/19/15_Rummana_Mountain_Trail_-_Looking_into_the_Direction_of_Dana_Village_-_panoramio.jpg/960px-15_Rummana_Mountain_Trail_-_Looking_into_the_Direction_of_Dana_Village_-_panoramio.jpg|hikinginjordan|CC BY-SA 3.0|15_Rummana_Mountain_Trail_-_Looking_into_the_Direction_of_Dana_Village_-_panoramio.jpg
44|4/4b/Deadsea_panorama.jpg/1280px-Deadsea_panorama.jpg|Arwcheek|Public domain|Deadsea_panorama.jpg
45|3/3b/Ma%27in_Hot_Springs1.JPG/960px-Ma%27in_Hot_Springs1.JPG|Mervat Salman|CC BY-SA 3.0|Ma%27in_Hot_Springs1.JPG
50|2/29/Reef2116_%289714450379%29.jpg/960px-Reef2116_%289714450379%29.jpg|NOAA Photo Library|Public domain|Reef2116_(9714450379).jpg
51|5/51/Dibeen_Forest_Reserve_-.jpg/960px-Dibeen_Forest_Reserve_-.jpg|Sura ah83|CC0|Dibeen_Forest_Reserve_-.jpg
56|9/93/As_Salt_Latin_Church_and_Jaber_house.JPG/960px-As_Salt_Latin_Church_and_Jaber_house.JPG|Freedom's Falcon|CC BY-SA 3.0|As_Salt_Latin_Church_and_Jaber_house.JPG
57|f/f5/Rainbow_Street_4_Jul_2008_%282%29.JPG/960px-Rainbow_Street_4_Jul_2008_%282%29.JPG|Producer|CC BY-SA 3.0|Rainbow_Street_4_Jul_2008_(2).JPG
59|1/16/Jordan_Museum_Amman.jpg/960px-Jordan_Museum_Amman.jpg|Spyridon|CC BY-SA 4.0|Jordan_Museum_Amman.jpg
60|e/e7/Darat_Al_Funoun.JPG/960px-Darat_Al_Funoun.JPG|Aseel Ahmad|CC BY-SA 3.0|Darat_Al_Funoun.JPG
61|5/50/Jordan_National_Gallery_of_Fine_Arts_4.jpeg/960px-Jordan_National_Gallery_of_Fine_Arts_4.jpeg|Rami Tarawneh|CC BY-SA 4.0|Jordan_National_Gallery_of_Fine_Arts_4.jpeg
62|7/70/Automobilmuseum_Amman_2.JPG/960px-Automobilmuseum_Amman_2.JPG|Hosse|CC BY-SA 3.0|Automobilmuseum_Amman_2.JPG
64|b/bd/Gerasa%2C_Jordan_%2833661571274%29.jpg/960px-Gerasa%2C_Jordan_%2833661571274%29.jpg|Carole Raddato from Frankfurt, Germany|CC BY-SA 2.0|Gerasa,_Jordan_(33661571274).jpg
65|1/10/General_view_of_Petra_museum.jpg/960px-General_view_of_Petra_museum.jpg|DS962|CC0|General_view_of_Petra_museum.jpg
66|e/ed/Al_khazneh.jpg/1280px-Al_khazneh.jpg|Susanahajer|CC BY-SA 3.0|Al_khazneh.jpg
70|3/31/Amman_Husseini_Mosque_20260604_194359.jpg/960px-Amman_Husseini_Mosque_20260604_194359.jpg|R Prazeres|CC BY-SA 4.0|Amman_Husseini_Mosque_20260604_194359.jpg
80|f/f0/Byzantine_mosaic_floor_at_Mount_Nebo%2C_Jordan%2C_2018.jpg/960px-Byzantine_mosaic_floor_at_Mount_Nebo%2C_Jordan%2C_2018.jpg|Middle East Minorities|CC BY 4.0|Byzantine_mosaic_floor_at_Mount_Nebo,_Jordan,_2018.jpg
81|d/d7/The_Madaba_Map%2C_part_of_a_floor_mosaic_in_the_early_Byzantine_church_of_Saint_George_depicting_the_Holy_Land_in_the_6th_century_AD%2C_Madaba%2C_Jordan_%2834477807231%29.jpg/960px-thumbnail.jpg|Carole Raddato from FRANKFURT, Germany|CC BY-SA 2.0|The_Madaba_Map,_part_of_a_floor_mosaic_in_the_early_Byzantine_church_of_Saint_George_depicting_the_Holy_Land_in_the_6th_century_AD,_Madaba,_Jordan_(34477807231).jpg
82|c/c4/Al-Maghtas_-_Steps_to_the_baptism_pool.jpg/960px-Al-Maghtas_-_Steps_to_the_baptism_pool.jpg|Alena Belova for Exhibo|CC BY-SA 4.0|Al-Maghtas_-_Steps_to_the_baptism_pool.jpg
83|5/52/Jordan_W-008.jpg/960px-Jordan_W-008.jpg|Thaler Tamas|CC BY-SA 4.0|Jordan_W-008.jpg
86|6/64/01_Mukawir_Mini_Circuit_-_Seen_From_the_Access_Road_-_panoramio.jpg/960px-01_Mukawir_Mini_Circuit_-_Seen_From_the_Access_Road_-_panoramio.jpg|hikinginjordan|CC BY-SA 3.0|01_Mukawir_Mini_Circuit_-_Seen_From_the_Access_Road_-_panoramio.jpg
87|4/44/Umm_ar-Rasas_Arcs.jpg/960px-Umm_ar-Rasas_Arcs.jpg|Bashar Tabbah|CC BY-SA 4.0|Umm_ar-Rasas_Arcs.jpg
92|6/63/Mar_Elias_Church_%28Ajloun%29_84.jpg/960px-Mar_Elias_Church_%28Ajloun%29_84.jpg|Mohammad hajeer|CC BY-SA 4.0|Mar_Elias_Church_(Ajloun)_84.jpg$d$, E'\n') l, lateral (select string_to_array(l, '|') r) x
join public.destinations d on d.id = ('5a3b1e00-0000-4000-8700-' || lpad(r[1], 12, '0'))::uuid
on conflict (id) do nothing;
commit;

-- ---------------------------------------------------------------------
-- PART 2. Remove the test accounts. Deleting an account deletes its trips,
-- dishes, rides, group and activities. If somebody booked one of the trips
-- the delete stops with an error and removes nothing. The places are real
-- and can stay; the last line removes them too.
-- ---------------------------------------------------------------------
-- select count(*) from auth.users where id::text like '5a3b1e00-%' and email like '%@jordanside.example';
-- delete from auth.users where id::text like '5a3b1e00-%' and email like '%@jordanside.example';
-- delete from public.destinations where id::text like '5a3b1e00-%';
