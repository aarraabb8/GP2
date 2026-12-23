-- "Wadi Rajef Trail" was placeholder data: no trail has that name, and its coordinates were about 12 km off.
-- The real route from Al-Rajef village is the Al Tajrah Trail, published by the Petra Development and
-- Tourism Region Authority (https://visitpetra.jo/en/Trail/33, read 2026-12-23).
-- Village location from OpenStreetMap (Al-Rajef, 30.1900, 35.4430). No freely licensed photos were found.
-- The rating 4.9 had no real reviews behind it, so it is reset to 0 like the other seeded places.
update public.destinations
   set slug = 'al-tajrah-trail',
       title = 'Al Tajrah Trail (Al-Rajef)',
       title_ar = 'مسار التجرة (الراجف)',
       region = 'Ma''an', activity_type = 'hiking', difficulty_level = 'hard',
       latitude = 30.1900, longitude = 35.4430,
       average_rating = 0,
       summary_en = 'An official Petra-region hike from Al-Rajef village down Wadi Tajra to the spring at Al-Sada, on the edge of Wadi Araba.',
       summary_ar = 'مسار مشي رسمي في إقليم البتراء من قرية الراجف عبر وادي التجرة حتى نبع الصادة على أطراف وادي عربة.',
       description = 'The trail starts near Al-Rajef, a village about 25 km south of the Petra Visitor Center, and drops into the valley past the old Jarrah Dam, which still collects water. It then follows Wadi Tajra, a gorge about 7 km long, west to Al-Sada, where a spring is ringed by oleander trees and there are Nabataean ruins. The Petra Development and Tourism Region Authority rates it moderate to difficult.',
       description_ar = 'يبدأ المسار قرب الراجف، وهي قرية تبعد نحو 25 كم جنوب مركز زوار البتراء، ثم ينزل إلى الوادي مروراً بسد الجراح القديم الذي ما زال يجمع المياه. بعد ذلك يتبع وادي التجرة، وهو وادٍ ضيق بطول نحو 7 كم، غرباً حتى الصادة، حيث نبع تحيط به أشجار الدفلى وآثار نبطية. وتصنّفه سلطة إقليم البتراء التنموي السياحي بين المتوسط والصعب.',
       visit_duration_en = 'About 4 hours of walking, one way', visit_duration_ar = 'نحو أربع ساعات مشي في اتجاه واحد',
       best_time_en = 'Winter, on dry days, and spring. Do not hike when rain is forecast: flash floods are a risk.',
       best_time_ar = 'الشتاء في الأيام الجافة، والربيع. لا تمشِ فيه عند توقع المطر بسبب خطر السيول.',
       tips_en = array['The trailhead is reached from Al-Rajef by 4x4. Arrange transport and a local guide before you go.',
                       'Ask at the Petra Visitor Center about current conditions before planning the hike.',
                       'There are hidden cracks in the rock, so watch your step. Not suited to young children.']::text[],
       tips_ar = array['يُوصل إلى بداية المسار من الراجف بسيارة دفع رباعي، فرتّب النقل ودليلاً محلياً قبل الذهاب.',
                       'اسأل في مركز زوار البتراء عن حالة المسار قبل التخطيط للرحلة.',
                       'في الصخر شقوق غير ظاهرة فانتبه لخطواتك. لا يناسب الأطفال الصغار.']::text[],
       ticket_prices = null, prices_source = null, prices_checked_on = null, prices_confirmed = false,
       updated_at = now()
 where title = 'Wadi Rajef Trail' and slug is null;
