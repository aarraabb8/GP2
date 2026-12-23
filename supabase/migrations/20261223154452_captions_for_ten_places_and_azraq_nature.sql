-- Captions for the 30 photos added on 2026-12-23, written from what each photo shows and its file description.
-- The app shows the caption above the photo credit on the place page.
update public.destination_photos p
   set caption_en = v.cap_en, caption_ar = v.cap_ar
  from (values
    ('umm-al-jimal', 0, 'Basalt ruins at Umm al-Jimal', 'أطلال بازلتية في أم الجمال'),
    ('umm-al-jimal', 1, 'A basalt house wall with its windows', 'جدار بيت من البازلت بنوافذه'),
    ('umm-al-jimal', 2, 'A doorway among the basalt houses', 'مدخل بين بيوت البازلت'),
    ('qasr-burqu', 0, 'The fort and the lake', 'القصر والبحيرة'),
    ('qasr-burqu', 1, 'The keep, overlooking the lake', 'البرج المطل على البحيرة'),
    ('qasr-burqu', 2, 'The fort and the lake from the north', 'القصر والبحيرة من جهة الشمال'),
    ('iraq-al-amir', 0, 'Columns of Qasr al-Abd', 'أعمدة قصر العبد'),
    ('iraq-al-amir', 1, 'A standing column and fallen blocks, with the valley behind', 'عمود قائم وحجارة متناثرة، والوادي في الخلفية'),
    ('iraq-al-amir', 2, 'Inside the palace', 'داخل القصر'),
    ('pella', 0, 'The site and the hills above the Jordan Valley', 'الموقع والتلال المطلة على وادي الأردن'),
    ('pella', 1, 'Stone walls at Pella', 'جدران حجرية في طبقة فحل'),
    ('pella', 2, 'Abbasid houses', 'بيوت من العصر العباسي'),
    ('umm-qais', 0, 'The terrace of the Byzantine church', 'ساحة الكنيسة البيزنطية'),
    ('umm-qais', 1, 'A general view of the ancient city', 'منظر عام للمدينة الأثرية'),
    ('umm-qais', 2, 'One of the old village houses', 'أحد البيوت القديمة في القرية'),
    ('shobak-castle', 0, 'Ruins inside the castle', 'أطلال داخل القلعة'),
    ('shobak-castle', 1, 'A ruined hall with a stone arch', 'قاعة متهدمة بقوس حجري'),
    ('shobak-castle', 2, 'Rooms and arches inside the castle', 'غرف وأقواس داخل القلعة'),
    ('little-petra', 0, 'The canyon of Siq al-Barid', 'وادي سيق البارد'),
    ('little-petra', 1, 'Rooms carved in the rock', 'غرف منحوتة في الصخر'),
    ('little-petra', 2, 'A doorway carved into a sandstone rock', 'مدخل منحوت في صخرة رملية'),
    ('qasr-kharana', 0, 'The castle from outside', 'القصر من الخارج'),
    ('qasr-kharana', 1, 'The castle in the open desert', 'القصر في الصحراء المفتوحة'),
    ('qasr-kharana', 2, 'The entrance on the south front', 'المدخل في الواجهة الجنوبية'),
    ('azraq-wetland-reserve', 0, 'A wooden platform over the pool', 'منصة خشبية فوق البركة'),
    ('azraq-wetland-reserve', 1, 'The Marsh Trail boardwalk', 'الممر الخشبي لمسار المستنقع'),
    ('azraq-wetland-reserve', 2, 'A water channel through the reeds', 'قناة ماء بين القصب'),
    ('wadi-bin-hammad', 0, 'Walking in the stream', 'المشي في مجرى الماء'),
    ('wadi-bin-hammad', 1, 'In the siq', 'داخل السيق'),
    ('wadi-bin-hammad', 2, 'Small waterfalls on the canyon wall', 'شلالات صغيرة على جدار الوادي')
  ) as v(slug, ord, cap_en, cap_ar),
  public.destinations d
 where d.slug = v.slug and p.destination_id = d.id and p.sort_order = v.ord;

-- Azraq is a wetland reserve, not a historical site. The app files any type it does not
-- list under Nature, so 'nature' moves it out of the Historical category.
update public.destinations set activity_type = 'nature', updated_at = now()
 where slug = 'azraq-wetland-reserve';
