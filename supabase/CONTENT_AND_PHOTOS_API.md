# Restaurants, hidden gems, passport, missions and photos: how the app reads them

For the frontend teammates. All of this is live in Supabase. Each table holds
exactly what the Dart file holds today (copied on 2026-12-19), so switching a
screen to Supabase shows the same content. After that, the admin can change it
without a new app release.

Everything below works signed in or signed out unless it says otherwise.

| Dart file today | Supabase |
|---|---|
| `food/data/restaurant_catalog.dart` (`JordanTown`, `RestaurantCatalog`) | `towns`, `restaurants` |
| `hidden_gems/data/gem_stories.dart` + names in `place_data.dart` | `hidden_gems`, `hidden_gem_chapters` |
| `passport/data/passport_catalog.g.dart` | `passport_regions`, `passport_stamps`, `passport_achievements` |
| `missions/data/mission_catalog.dart` | `discovery_points`, `offline_regions` |
| `map/data/map_points.dart` | No table: build the markers from `discovery_points` and `restaurants` as today |

## Towns and restaurants

```dart
final db = Supabase.instance.client;
final towns = await db.from('towns').select().order('sort_order');
final restaurants = await db.from('restaurants').select().order('sort_order');
```

- `towns.id` is the `JordanTown` enum name: `amman`, `madaba`, `jerash`,
  `ajloun`, `deadSea`, `karak`, `dana`, `wadiMusa`, `wadiRum`, `aqaba`.
  `JordanTown.values.byName(row['id'])` works.
- `restaurants.town_id` points to `towns.id`.
- `kind`: `restaurant`, `street_food`, `sweets`, `cafe`, `cooking_class`
  (the `FoodKind` names in snake_case).
- `dishes_en` / `dishes_ar`: only dishes a source names, not a full menu.
- `price_level`: 1 budget, 2 mid-range, 3 high-end, null = not verified.
- `hours_reported`, `phone_reported`: as reported by a source, may be out of date.
- `latitude` / `longitude` are null: use the town centre, as the app does now.
- `sources`: list of `{title, url}`. Show them like today.
- `verified_on`: the research date (2026-12-01).

## Hidden gems

```dart
final gems = await db
    .from('hidden_gems')
    .select('*, hidden_gem_chapters(*)')
    .order('sort_order');
```

- `id` is the app's place id (`amra`, `touqan`, `rainbow`).
- `name_en/_ar`, `area_en/_ar`, `region` (`North`, `Central`, `South`) and
  `cover_image` replace the lookups in `place_data.dart` and `hidden_gems_screen.dart`.
- `verified = false` means the story is sample text: keep the
  "Sample, awaiting verification" label.
- Sort `hidden_gem_chapters` by `sort_order`. Each chapter has `title_en/_ar`
  and `text_en/_ar` (the narration text).

## Passport

```dart
final regions = await db.from('passport_regions').select().order('sort_order');
final stamps = await db.from('passport_stamps').select();
final achievements = await db.from('passport_achievements').select().order('sort_order');
```

- `passport_regions.ink_light` / `ink_dark`: colours as `#RRGGBB`.
  `Color(int.parse(hex.substring(1), radix: 16) | 0xFF000000)`.
- `passport_stamps.theme`: `heritage`, `nature`, `adventure`, `hidden`.
- `passport_achievements.rule`: `any_stamp`, `region_complete`, `heritage`,
  `nature`, `adventure`, `hidden` (the `AchievementRule` names in snake_case).

## Missions and offline maps

```dart
final points = await db.from('discovery_points').select().eq('is_active', true);
final offline = await db.from('offline_regions').select().order('sort_order');
```

`discovery_points` now also has `place_en/_ar`, `description_en/_ar`,
`prompt_en/_ar` and `map_label_en/_ar`. `mission_type` matches `MissionType`.
Coordinates on the server are the ones used to verify a visit.

`offline_regions` has the same fields as `OfflineRegion`, in snake_case.

## Images: app assets and uploaded photos

An image field can hold either an app asset path (`assets/images/...`) or a
web URL (an uploaded photo). Show both with one helper:

```dart
Widget photo(String? path, {BoxFit fit = BoxFit.cover}) {
  if (path == null) return const Placeholder();
  return path.startsWith('http')
      ? Image.network(path, fit: fit)
      : Image.asset(path, fit: fit);
}
```

## Uploading photos (tourists and guides)

Every user uploads into their own folder of the public `photos` bucket:
`photos/<user id>/<anything>.jpg`. JPEG, PNG or WebP, up to 5 MB. The database
checks every photo URL: a URL outside the user's own folder, or a link to
another website, is rejected.

```dart
final uid = db.auth.currentUser!.id;
final path = '$uid/${DateTime.now().millisecondsSinceEpoch}.jpg';
await db.storage.from('photos').uploadBinary(
      path, bytes, fileOptions: const FileOptions(contentType: 'image/jpeg'));
final url = db.storage.from('photos').getPublicUrl(path);
```

Then attach `url` where it is needed:

| Where | How | Who |
|---|---|---|
| Profile photo | `update users set profile_photo = url` (own row) | Anyone signed in |
| Guide gallery | insert into `guide_photos` (`guide_id` = own id) | The guide |
| Group trip cover | set `group_trips.image` on own trip | The trip's guide. The trip goes back to admin review |
| Photo of a place | insert into `place_photos` (below) | Anyone signed in |

### Photos of places (`place_photos`)

```dart
await db.from('place_photos').insert({
  'target_type': 'restaurant',      // destination, restaurant, hidden_gem, group_trip
  'target_id': 'hashem',            // destinations.id or group_trips.id as text, or the restaurant / gem id
  'url': url,
  'caption_en': 'Falafel at lunchtime',
  'rights_confirmed': true,         // ask: "I took this photo"
});
```

- Every new photo starts as `pending`. Only the admin makes it public with
  `rpc('review_place_photo', params: {'p_photo_id': id, 'p_decision': 'approved', 'p_note': null})`
  (or `'rejected'`).
- Public list for a place:
  `from('place_photos').select().eq('target_type', 'restaurant').eq('target_id', 'hashem').eq('status', 'approved')`.
- A user also sees their own pending and rejected photos (show a "Waiting for review" badge).
- `group_trip` photos: only the trip's guide or someone who booked the trip.
- `rights_confirmed` is required. Without it the insert fails.
- A user can delete their own photo. Editing after upload is admin only.
- At most 30 photos per user waiting for review.

Admin screen: list `place_photos` where `status = 'pending'`, oldest first.

## Error messages

The database returns plain sentences for photo problems, for example
"Upload the photo to your own photos folder first". Show the message instead of
the raw `PostgrestException` text.
