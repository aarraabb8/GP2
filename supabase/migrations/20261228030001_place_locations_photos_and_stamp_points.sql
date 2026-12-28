-- NOT APPLIED to the live database. Tested on a local copy only (28 Dec 2026).
--
-- Data only: no table, function or rule changes.
-- Positions come from OpenStreetMap (read 28 Dec 2026) or from planner_places,
-- not from a visit. When a place has no point of its own on the map, the
-- comment names what the point is. Places that could not be found stay empty.
--
-- To undo: see the end of the file.

-- 1. Places without a position (87 of 110). Only empty ones are filled.
update public.destinations d
set latitude = v.lat, longitude = v.lng, updated_at = now()
from (values
  ('abu-darwish', 31.9415, 35.9376), -- the mosque
  ('abu-ubayda', 32.2325, 35.6164), -- the shrine
  ('ahl-al-kahf', 31.8992, 35.9733), -- the mosque beside the cave
  ('ajloun', 32.3802, 35.7636), -- reserve reception
  ('ajloun-cabins', 32.3802, 35.7636), -- reserve reception
  ('ajloun-zipline', 32.3802, 35.7636), -- reserve reception
  ('al-khubtha', 30.3263, 35.4499), -- Al-Khubtha Trail
  ('amman-citadel', 31.9545, 35.9349), -- the Citadel
  ('amra', 31.8018, 36.5875), -- the bath house
  ('anjara-church', 32.3066, 35.7557), -- Anjara, the town; the church itself is not on the map
  ('aqaba-beach-camp', 29.4233, 34.9734), -- Aqaba South Beach
  ('aqaba-birds', 29.5754, 34.9857), -- visitor office of the observatory
  ('aqaba-fort', 29.5214, 35.0020), -- Aqaba Castle
  ('aqaba-marine', 29.4282, 34.9715), -- Aqaba Marine Park
  ('automobile-museum', 31.9831, 35.8263), -- planner_places automobile-museum
  ('azraq-castle', 31.8803, 36.8276), -- the castle
  ('bani-hamida', 31.5663, 35.6360), -- Mukawir village
  ('baptism-site', 31.8463, 35.5774), -- planner_places baptism-site
  ('beidha-camp', 30.3708, 35.4476), -- Beidha; the camps are around it
  ('beidha-monastery', 30.3708, 35.4476), -- Beidha, the start of the walk
  ('burdah-arch', 29.4735, 35.5001), -- the bridge
  ('burqu-camp', 32.6085, 37.9622), -- Qasr Burqu
  ('camel-tea', 29.6392, 35.4344), -- Wadi Rum Visitor Center, where every visit starts
  ('cedar-pride', 29.4233, 34.9734), -- Aqaba South Beach, not the wreck: the shore the dive starts from
  ('dana', 30.6743, 35.6083), -- planner_places dana-village
  ('dana-crafts', 30.6743, 35.6083), -- planner_places dana-village
  ('dana-feynan', 30.6743, 35.6083), -- planner_places dana-village
  ('darat-al-funun', 31.9542, 35.9305), -- planner_places darat-al-funun
  ('dead-sea-panorama', 31.6295, 35.5844), -- planner_places deadsea-panorama
  ('dibeen', 32.2441, 35.8285), -- the reserve
  ('disah-camp', 29.6535, 35.5143), -- Ad-Disah village
  ('downtown-food-walk', 31.9497, 35.9347), -- planner_places downtown-amman
  ('fifa', 30.9602, 35.4227), -- the reserve
  ('high-place', 30.3215, 35.4470), -- planner_places high-place
  ('husseini-mosque', 31.9496, 35.9347), -- the mosque
  ('iraq-amir-women', 31.9151, 35.7539), -- Iraq al-Amir, the village
  ('jabal-haroun', 30.3168, 35.4067), -- the summit
  ('jerash-festival', 32.2775, 35.8907), -- the Oval Plaza of the site
  ('jordan-museum', 31.9456, 35.9273), -- planner_places jordan-museum
  ('jordan-trail-camps', 30.6743, 35.6083), -- planner_places dana-village
  ('karak-castle', 31.1805, 35.7017), -- planner_places karak-castle
  ('king-abdullah-mosque', 31.9611, 35.9128), -- planner_places king-abdullah-mosque
  ('lots-cave', 31.0468, 35.5028), -- the cave
  ('maain', 31.6088, 35.6121), -- planner_places main-hot-springs
  ('madaba-map', 31.7177, 35.7941), -- planner_places madaba-map
  ('mazar-shrines', 31.0674, 35.6959), -- Al-Mazar al-Janubi, the town
  ('military-museum', 29.4465, 34.9671), -- the museum
  ('monastery-trail', 30.3382, 35.4310), -- planner_places monastery
  ('mount-nebo', 31.7682, 35.7253), -- planner_places mount-nebo
  ('mujib', 31.4671, 35.5731), -- planner_places mujib-siq
  ('mujib-viewpoint', 31.4717, 35.7817), -- the viewpoint on the King’s Highway
  ('mukawir', 31.5674, 35.6241), -- planner_places mukawir
  ('national-gallery', 31.9589, 35.9156), -- planner_places national-gallery
  ('orjan-soap', 32.3937, 35.7313), -- Orjan village
  ('orjan-trail', 32.3802, 35.7636), -- reserve reception, the start of the walk
  ('petra-museum', 30.3253, 35.4678), -- planner_places petra-museum
  ('petra-night', 30.3243, 35.4679), -- Petra Visitor Center
  ('qasr-hallabat', 32.0928, 36.3279), -- the castle
  ('rainbow', 31.9491, 35.9292), -- the middle of the street
  ('rakhabat-canyon', 29.5706, 35.4368), -- the canyon path
  ('rasoun-camp', 32.3987, 35.7596), -- Rasoun village
  ('roman-theatre', 31.9516, 35.9393), -- planner_places roman-theatre
  ('rum', 29.6392, 35.4344), -- Wadi Rum Visitor Center, where every visit starts
  ('rum-balloon', 29.6392, 35.4344), -- Wadi Rum Visitor Center, where every visit starts
  ('rum-bivouac', 29.6392, 35.4344), -- Wadi Rum Visitor Center, where every visit starts
  ('rum-climbing', 29.6392, 35.4344), -- Wadi Rum Visitor Center, where every visit starts
  ('rum-domes', 29.6392, 35.4344), -- Wadi Rum Visitor Center, where every visit starts
  ('rum-dunes', 29.6392, 35.4344), -- Wadi Rum Visitor Center, where every visit starts
  ('rum-jeep', 29.6392, 35.4344), -- Wadi Rum Visitor Center, where every visit starts
  ('rum-sandboarding', 29.6392, 35.4344), -- Wadi Rum Visitor Center, where every visit starts
  ('rum-stargazing', 29.6392, 35.4344), -- Wadi Rum Visitor Center, where every visit starts
  ('rummana-campsite', 30.6871, 35.5733), -- Rummana Camp
  ('salt-old-town', 32.0387, 35.7262), -- planner_places salt-old-town
  ('saraya-irbid', 32.5577, 35.8480), -- the museum
  ('shaumari', 31.7447, 36.7826), -- the reserve
  ('souk-jara', 31.9494, 35.9303), -- the market
  ('tell-mar-elias', 32.3623, 35.7226), -- planner_places mar-elias
  ('touqan', 32.0383, 35.7293), -- Salt Archaeological Museum, which is in the house
  ('um-ad-dami', 29.3075, 35.4329), -- the summit
  ('umm-ar-rasas', 31.5054, 35.9210), -- planner_places umm-ar-rasas
  ('umm-qais-honey', 32.6540, 35.6845), -- Umm Qais village
  ('wadi-numeira', 31.1278, 35.5369), -- the walk in the wadi
  ('wadi-rajib', 32.2406, 35.6958), -- Rajib village
  ('wadi-zarqa-main', 31.6181, 35.5673), -- Wadi Zarqa Ma’in
  ('weibdeh', 31.9554, 35.9280), -- Paris Square
  ('yarmouk', 32.6763, 35.7106), -- the reserve
  ('zarb-dinner', 29.6392, 35.4344) -- Wadi Rum Visitor Center, where every visit starts
) as v (slug, lat, lng)
where d.slug = v.slug and d.latitude is null and d.longitude is null;

-- 2. The nine stamps that had no place to take the photo. The app keeps the
-- same points in lib/features/missions/data/mission_catalog.dart and shows
-- each one only after it finds it here.
insert into public.discovery_points
  (id, region_id, stamp_id, name_en, name_ar, mission_type, latitude, longitude,
   place_en, place_ar, description_en, description_ar, prompt_en, prompt_ar, map_label_en, map_label_ar)
values
  ('rainbow-street-walk', 'amman', 'rainbow-street', 'Rainbow Street', 'شارع الرينبو', 'hidden', 31.9491, 35.9292,
   'Amman · Jabal Amman', 'عمّان · جبل عمّان',
   'An old street of cafés, small shops and stone houses in Jabal Amman.',
   'شارع قديم فيه مقاهٍ ومحلات صغيرة وبيوت حجرية في جبل عمّان.',
   'Stand near the middle of the street and frame its stone houses',
   'قف قرب منتصف الشارع واجعل بيوته الحجرية في الإطار', 'Rainbow St', 'الرينبو'),
  ('jerash-oval-plaza', 'jerash', 'oval-plaza', 'Oval Plaza', 'الساحة البيضاوية', 'heritage', 32.2775, 35.8907,
   'Jerash · the forum', 'جرش · الساحة العامة',
   'A wide paved forum inside a ring of columns, at the start of the main street.',
   'ساحة مرصوفة واسعة تحيط بها الأعمدة، عند بداية الشارع الرئيسي.',
   'Capture the curve of the columns',
   'التقط انحناءة الأعمدة حول الساحة', 'Oval Plaza', 'الساحة'),
  ('jerash-hadrians-arch', 'jerash', 'hadrians-arch', 'Hadrian’s Arch', 'قوس هادريان', 'heritage', 32.2723, 35.8913,
   'Jerash · south entrance', 'جرش · المدخل الجنوبي',
   'The triumphal arch at the south end of the site, built for the visit of Emperor Hadrian.',
   'قوس النصر في الطرف الجنوبي من الموقع، بُني لزيارة الإمبراطور هادريان.',
   'Frame the whole arch',
   'اجعل القوس كاملاً في الإطار', 'Arch', 'القوس'),
  ('aqaba-reef-shore', 'aqaba', 'aqaba-reef', 'Coral reef shore', 'شاطئ الشعاب المرجانية', 'nature', 29.4232, 34.9753,
   'Aqaba · South Beach', 'العقبة · الشاطئ الجنوبي',
   'The shore above the coral of the Aqaba Marine Reserve.',
   'الشاطئ المطل على مرجان محمية العقبة البحرية.',
   'From the beach, frame the water above the reef. Keep the phone out of the sea',
   'من الشاطئ، اجعل الماء فوق الشعاب في الإطار. أبقِ الهاتف بعيداً عن البحر', 'Reef', 'المرجان'),
  ('aqaba-gulf-beach', 'aqaba', 'aqaba-gulf', 'Al-Ghandour Beach', 'شاطئ الغندور', 'scenic', 29.5252, 35.0007,
   'Aqaba · town beach', 'العقبة · شاطئ المدينة',
   'The town beach at the head of the Gulf of Aqaba.',
   'شاطئ المدينة عند رأس خليج العقبة.',
   'Frame the gulf with the mountains behind it',
   'اجعل الخليج والجبال خلفه في الإطار', 'Beach', 'الشاطئ'),
  ('dead-sea-amman-beach', 'deadsea', 'deadsea-shore', 'Dead Sea shore', 'شاطئ البحر الميت', 'nature', 31.7000, 35.5825,
   'Dead Sea · Amman Tourist Beach', 'البحر الميت · شاطئ عمّان السياحي',
   'A public beach with an entrance fee, on the lowest shore on Earth.',
   'شاطئ عام برسم دخول، على أخفض شاطئ على وجه الأرض.',
   'Frame the shore and the water',
   'اجعل الشاطئ والماء في الإطار', 'Shore', 'الشاطئ'),
  ('dana-village-view', 'more', 'dana-village', 'Dana Village', 'قرية ضانا', 'nature', 30.6743, 35.6083,
   'Tafileh · Dana', 'الطفيلة · ضانا',
   'A stone village on the edge of the Dana valley.',
   'قرية حجرية على حافة وادي ضانا.',
   'Frame the stone houses with the valley below them',
   'اجعل البيوت الحجرية والوادي تحتها في الإطار', 'Dana', 'ضانا'),
  ('qusayr-amra-domes', 'more', 'qusayr-amra', 'Qusayr Amra', 'قصير عمرة', 'heritage', 31.8018, 36.5875,
   'Zarqa · eastern desert', 'الزرقاء · البادية الشرقية',
   'A small Umayyad bath house known for its painted walls.',
   'حمّام أموي صغير معروف برسوم جدرانه.',
   'Frame the domes from outside',
   'اجعل قباب القصير في الإطار من الخارج', 'Amra', 'عمرة'),
  ('salt-old-houses', 'more', 'salt-old-town', 'As-Salt Old Town', 'السلط القديمة', 'heritage', 32.0387, 35.7262,
   'As-Salt · Abu Jaber House', 'السلط · بيت أبو جابر',
   'Yellow stone houses in the old centre of As-Salt.',
   'بيوت من الحجر الأصفر في وسط السلط القديم.',
   'Frame the yellow stone houses',
   'اجعل البيوت ذات الحجر الأصفر في الإطار', 'As-Salt', 'السلط')
on conflict (id) do nothing;

-- 3. Stamps had no position, so "Check in with location" always answered
-- "location_not_available". They take the position of their photo point.
update public.passport_stamps s
set latitude = p.latitude, longitude = p.longitude
from public.discovery_points p
where p.stamp_id = s.id and s.latitude is null and s.longitude is null;

-- 4. A photo for 27 places that had none, from Wikimedia Commons, each with
-- its author, licence and page. Every picture was looked at. The caption says
-- so when it shows the area and not the place itself.
insert into public.destination_photos (destination_id, url, caption_en, caption_ar, author, license, source_url, sort_order)
select d.id, v.url, v.caption_en, v.caption_ar, v.author, v.license, v.source_url, 0
from (values
  ('abu-darwish', 'https://upload.wikimedia.org/wikipedia/commons/thumb/d/dc/Amman_Abu-Darwish-Moschee_2.JPG/1280px-Amman_Abu-Darwish-Moschee_2.JPG',
   'Abu Darwish Mosque', 'مسجد أبو درويش', 'Zairon', 'CC BY-SA 3.0',
   'https://commons.wikimedia.org/wiki/File:Amman_Abu-Darwish-Moschee_2.JPG'),
  ('husseini-mosque', 'https://upload.wikimedia.org/wikipedia/commons/thumb/b/b9/Amman_Al_Husseini_Mosque_exterior_0085.jpg/1280px-Amman_Al_Husseini_Mosque_exterior_0085.jpg',
   'Grand Husseini Mosque', 'المسجد الحسيني الكبير', 'Dosseman', 'CC BY-SA 4.0',
   'https://commons.wikimedia.org/wiki/File:Amman_Al_Husseini_Mosque_exterior_0085.jpg'),
  ('ahl-al-kahf', 'https://upload.wikimedia.org/wikipedia/commons/thumb/1/14/Cave_of_the_Seven_Sleepers_%28Entrance%29.jpg/1280px-Cave_of_the_Seven_Sleepers_%28Entrance%29.jpg',
   'The entrance of the cave', 'مدخل الكهف', 'Bashar Tabbah', 'CC BY-SA 4.0',
   'https://commons.wikimedia.org/wiki/File:Cave_of_the_Seven_Sleepers_(Entrance).jpg'),
  ('souk-jara', 'https://upload.wikimedia.org/wikipedia/commons/thumb/7/77/Souk_Jara_4_Jul_2008_%2801%29.JPG/1280px-Souk_Jara_4_Jul_2008_%2801%29.JPG',
   'Souk Jara in 2008', 'سوق جارا عام 2008', 'Producer', 'CC BY-SA 3.0',
   'https://commons.wikimedia.org/wiki/File:Souk_Jara_4_Jul_2008_(01).JPG'),
  ('wadi-rajib', 'https://upload.wikimedia.org/wikipedia/commons/thumb/8/89/Rajib_-_panoramio_%281%29.jpg/1280px-Rajib_-_panoramio_%281%29.jpg',
   'The hills of Rajib', 'تلال راجب', 'Adeeb Atwan', 'CC BY 3.0',
   'https://commons.wikimedia.org/wiki/File:Rajib_-_panoramio_(1).jpg'),
  ('ajloun-cabins', 'https://upload.wikimedia.org/wikipedia/commons/thumb/9/9c/Ajlun_Forest_Reserve_41.jpg/1280px-Ajlun_Forest_Reserve_41.jpg',
   'Ajloun Forest Reserve, not the cabins', 'محمية غابات عجلون، وليست الأكواخ نفسها', 'Mohammad hajeer', 'CC BY-SA 4.0',
   'https://commons.wikimedia.org/wiki/File:Ajlun_Forest_Reserve_41.jpg'),
  ('olive-harvest', 'https://upload.wikimedia.org/wikipedia/commons/thumb/f/f3/Hayyan_al_Ruwaybid_05.jpg/1280px-Hayyan_al_Ruwaybid_05.jpg',
   'Olive trees in northern Jordan, not the farm of this activity', 'أشجار زيتون في شمال الأردن، وليست مزرعة هذا النشاط', 'Mohammad hajeer', 'CC BY-SA 4.0',
   'https://commons.wikimedia.org/wiki/File:Hayyan_al_Ruwaybid_05.jpg'),
  ('camel-tea', 'https://upload.wikimedia.org/wikipedia/commons/thumb/b/b5/Camels_-_Wadi_Rum_%2812465183844%29.jpg/1280px-Camels_-_Wadi_Rum_%2812465183844%29.jpg',
   'Camels in Wadi Rum', 'جِمال في وادي رم', 'Jorge Láscar from Australia', 'CC BY 2.0',
   'https://commons.wikimedia.org/wiki/File:Camels_-_Wadi_Rum_(12465183844).jpg'),
  ('zarb-dinner', 'https://upload.wikimedia.org/wikipedia/commons/thumb/c/ca/The_underground_oven_for_Zarb.jpg/1280px-The_underground_oven_for_Zarb.jpg',
   'An oven for zarb in the sand', 'فرن الزرب في الرمل', 'فيصل العدناني', 'CC BY-SA 4.0',
   'https://commons.wikimedia.org/wiki/File:The_underground_oven_for_Zarb.jpg'),
  ('aqaba-beach-camp', 'https://upload.wikimedia.org/wikipedia/commons/thumb/a/aa/Aqaba_Marine_Park%2C_Jordan.jpg/1280px-Aqaba_Marine_Park%2C_Jordan.jpg',
   'The beach of Aqaba Marine Park', 'شاطئ متنزه العقبة البحري', 'Rob', 'CC BY 2.0',
   'https://commons.wikimedia.org/wiki/File:Aqaba_Marine_Park,_Jordan.jpg'),
  ('saraya-irbid', 'https://upload.wikimedia.org/wikipedia/commons/6/6b/Irbid_Archaeological_Museum_%2836600170362%29.jpg',
   'Inside the museum', 'داخل المتحف', 'David Stanley from Nanaimo, Canada', 'CC BY 2.0',
   'https://commons.wikimedia.org/wiki/File:Irbid_Archaeological_Museum_(36600170362).jpg'),
  ('fifa', 'https://upload.wikimedia.org/wikipedia/commons/thumb/f/f0/IMG_0233_copy_07.jpg/1280px-IMG_0233_copy_07.jpg',
   'Wetland at Fifa', 'مستنقعات فيفا', 'Ibrahim nabeel salah', 'CC BY-SA 4.0',
   'https://commons.wikimedia.org/wiki/File:IMG_0233_copy_07.jpg'),
  ('touqan', 'https://upload.wikimedia.org/wikipedia/commons/thumb/a/a0/Contents_of_the_Salt_Archaeological_Museum_01.jpg/1280px-Contents_of_the_Salt_Archaeological_Museum_01.jpg',
   'Salt Archaeological Museum, in the old house', 'متحف آثار السلط في البيت القديم', 'Mohammad hajeer', 'CC BY-SA 4.0',
   'https://commons.wikimedia.org/wiki/File:Contents_of_the_Salt_Archaeological_Museum_01.jpg'),
  ('jabal-haroun', 'https://upload.wikimedia.org/wikipedia/commons/thumb/7/77/Jabal_H%C4%81r%C5%ABn_on_Top_of_Tomb_of_Aaron.jpg/1280px-Jabal_H%C4%81r%C5%ABn_on_Top_of_Tomb_of_Aaron.jpg',
   'The shrine on the summit', 'المقام على القمة', 'Bashar Tabbah', 'CC BY-SA 4.0',
   'https://commons.wikimedia.org/wiki/File:Jabal_H%C4%81r%C5%ABn_on_Top_of_Tomb_of_Aaron.jpg'),
  ('mujib-viewpoint', 'https://upload.wikimedia.org/wikipedia/commons/thumb/b/b7/Panorama_Wadi_Mujib.jpg/1280px-Panorama_Wadi_Mujib.jpg',
   'Wadi Mujib', 'وادي الموجب', 'F.Higer', 'CC BY-SA 3.0',
   'https://commons.wikimedia.org/wiki/File:Panorama_Wadi_Mujib.jpg'),
  ('dana-crafts', 'https://upload.wikimedia.org/wikipedia/commons/thumb/d/de/Dana3406.JPG/1280px-Dana3406.JPG',
   'Dana village, not the workshops', 'قرية ضانا، وليست المشاغل نفسها', 'יעקב', 'CC BY-SA 4.0',
   'https://commons.wikimedia.org/wiki/File:Dana3406.JPG'),
  ('beidha-monastery', 'https://upload.wikimedia.org/wikipedia/commons/thumb/9/9d/Baydha_Jordanie_257.JPG/1280px-Baydha_Jordanie_257.JPG',
   'Beidha, where the walk starts', 'البيضا، حيث يبدأ المسار', 'Odilia', 'CC BY-SA 3.0',
   'https://commons.wikimedia.org/wiki/File:Baydha_Jordanie_257.JPG'),
  ('beidha-camp', 'https://upload.wikimedia.org/wikipedia/commons/thumb/f/f9/Beidha%2C_Jordan%2C_2022.jpg/1280px-Beidha%2C_Jordan%2C_2022.jpg',
   'Beidha, not a camp', 'البيضا، وليست صورة مخيم', 'Vojtěch Dostál', 'CC BY-SA 4.0',
   'https://commons.wikimedia.org/wiki/File:Beidha,_Jordan,_2022.jpg'),
  ('wadi-hasa', 'https://upload.wikimedia.org/wikipedia/commons/thumb/0/0e/Wadi_Zered.JPG/1280px-Wadi_Zered.JPG',
   'A waterfall in Wadi al-Hasa', 'شلال في وادي الحسا', 'Kerem bm', 'CC BY-SA 3.0',
   'https://commons.wikimedia.org/wiki/File:Wadi_Zered.JPG'),
  ('azraq-castle', 'https://upload.wikimedia.org/wikipedia/commons/thumb/7/73/%D9%82%D9%84%D8%B9%D8%A9_%D8%A7%D9%84%D8%A3%D8%B2%D8%B1%D9%82.jpg/1280px-%D9%82%D9%84%D8%B9%D8%A9_%D8%A7%D9%84%D8%A3%D8%B2%D8%B1%D9%82.jpg',
   'Azraq Castle', 'قلعة الأزرق', 'Nader alabed', 'CC BY-SA 4.0',
   'https://commons.wikimedia.org/wiki/File:%D9%82%D9%84%D8%B9%D8%A9_%D8%A7%D9%84%D8%A3%D8%B2%D8%B1%D9%82.jpg'),
  ('shaumari', 'https://upload.wikimedia.org/wikipedia/commons/thumb/0/0d/Shaumari_Wildlife_Reserve_01.jpg/1280px-Shaumari_Wildlife_Reserve_01.jpg',
   'Shaumari Wildlife Reserve', 'محمية الشومري للأحياء البرية', 'Mohammad hajeer', 'CC BY-SA 4.0',
   'https://commons.wikimedia.org/wiki/File:Shaumari_Wildlife_Reserve_01.jpg'),
  ('burqu-camp', 'https://upload.wikimedia.org/wikipedia/commons/thumb/a/ab/Qasr_Burqu%E2%80%99_and_Lake.jpg/1280px-Qasr_Burqu%E2%80%99_and_Lake.jpg',
   'Qasr Burqu and its lake, not the camp', 'قصر برقع وبحيرته، وليس المخيم', 'Bashar Tabbah', 'CC BY-SA 4.0',
   'https://commons.wikimedia.org/wiki/File:Qasr_Burqu%E2%80%99_and_Lake.jpg'),
  ('mosaic-workshop', 'https://upload.wikimedia.org/wikipedia/commons/thumb/c/c5/Mosaic_-_Madaba.JPG/1280px-Mosaic_-_Madaba.JPG',
   'A mosaic in Madaba, not the workshop', 'لوحة فسيفساء في مادبا، وليست الورشة نفسها', 'Mervat Salman', 'CC BY-SA 3.0',
   'https://commons.wikimedia.org/wiki/File:Mosaic_-_Madaba.JPG'),
  ('rum-jeep', 'https://upload.wikimedia.org/wikipedia/commons/thumb/9/9c/A_local_driving_a_car_through_Wadi_Rum.jpg/1280px-A_local_driving_a_car_through_Wadi_Rum.jpg',
   'A car crossing Wadi Rum', 'سيارة تعبر وادي رم', 'SinanDira', 'CC BY-SA 4.0',
   'https://commons.wikimedia.org/wiki/File:A_local_driving_a_car_through_Wadi_Rum.jpg'),
  ('rum-dunes', 'https://upload.wikimedia.org/wikipedia/commons/thumb/8/8e/2019_Israel_Jordanien_0744_Wadi_Rum_-_Red_Sand_Dune.JPG/1280px-2019_Israel_Jordanien_0744_Wadi_Rum_-_Red_Sand_Dune.JPG',
   'A red dune in Wadi Rum', 'كثيب أحمر في وادي رم', 'Steffen 962', 'CC BY-SA 4.0',
   'https://commons.wikimedia.org/wiki/File:2019_Israel_Jordanien_0744_Wadi_Rum_-_Red_Sand_Dune.JPG'),
  ('rum-climbing', 'https://upload.wikimedia.org/wikipedia/commons/thumb/9/9f/A_car_leading_a_camel_in_Wadi_Rum.jpg/1280px-A_car_leading_a_camel_in_Wadi_Rum.jpg',
   'A cliff in Wadi Rum, not the route', 'جرف في وادي رم، وليس مسار التسلق نفسه', 'SinanDira', 'CC BY-SA 4.0',
   'https://commons.wikimedia.org/wiki/File:A_car_leading_a_camel_in_Wadi_Rum.jpg'),
  ('rum-bivouac', 'https://upload.wikimedia.org/wikipedia/commons/thumb/7/76/Tourists_looking_over_Wadi_Rum_valley_from_outcrop.jpg/1280px-Tourists_looking_over_Wadi_Rum_valley_from_outcrop.jpg',
   'Wadi Rum, not the place of the night', 'وادي رم، وليس مكان المبيت نفسه', 'Daniel Case', 'CC BY-SA 3.0',
   'https://commons.wikimedia.org/wiki/File:Tourists_looking_over_Wadi_Rum_valley_from_outcrop.jpg')
) as v (slug, url, caption_en, caption_ar, author, license, source_url)
join public.destinations d on d.slug = v.slug
where not exists (select 1 from public.destination_photos x where x.destination_id = d.id);

-- To undo (only while nobody has collected a stamp at the new points):
--   delete from public.discovery_points where id in ('rainbow-street-walk',
--     'jerash-oval-plaza', 'jerash-hadrians-arch', 'aqaba-reef-shore',
--     'aqaba-gulf-beach', 'dead-sea-amman-beach', 'dana-village-view',
--     'qusayr-amra-domes', 'salt-old-houses');
--   update public.passport_stamps set latitude = null, longitude = null;
--   delete from public.destination_photos where created_at = <time of this run>;
--   update public.destinations set latitude = null, longitude = null
--     where slug in (<the slugs of part 1>);
