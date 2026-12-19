# Destinations and guide profiles: how the app reads them

For the frontend teammate. The data is live in Supabase now. Today the place and
guide screens read from files in the code (`lib/features/guides_providers/models/provider_data.dart`
and the explore/map data). Switching them to the queries below makes them show
real data. No backend work is needed on your side.

## Destinations

One call returns each place with its photos and activities:

```dart
final rows = await Supabase.instance.client
    .from('destinations')
    .select('*, destination_photos(*), destination_activities(*)')
    .eq('status', 'approved')
    .not('slug', 'is', null)
    .order('title');
```

Works signed in or signed out. Only `approved` places are returned.

| Column | Meaning |
|---|---|
| `slug` | Stable id for links: `petra`, `wadi-rum`, `jerash`, `dead-sea`, `ajloun-castle` |
| `title` / `title_ar` | Name |
| `summary_en` / `summary_ar` | One line for cards |
| `description` / `description_ar` | Full text for the details page |
| `region`, `activity_type`, `difficulty_level` | Filters |
| `latitude`, `longitude` | Map pin |
| `visit_duration_en/_ar`, `best_time_en/_ar` | Short facts |
| `tips_en` / `tips_ar` | List of tips |
| `opening_hours` | JSON, may be null (unknown) |
| `ticket_prices` | JSON list: `audience_en`, `audience_ar`, `price_fils` (null = unknown), `note_en` |
| `prices_confirmed` | `false` = price not confirmed by an official page. Show "check before you go" |
| `prices_checked_on` | Date the prices were checked |
| `is_sample` | `true` = made-up demo content. All 5 current places are real (`false`) |

`destination_photos`: `url`, `caption_en`, `caption_ar`, `author`, `license`,
`source_url`, `sort_order`. Sort by `sort_order`; the first photo is the cover.

**Photo credit is required.** The photos are from Wikimedia Commons under CC
licences. Under each photo (or in an info sheet), show:
`Photo: {author}, {license}` and link it to `source_url`.

`destination_activities`: `name_en/_ar`, `description_en/_ar`,
`duration_minutes` (may be null), `difficulty`, `price_fils` (null = not a fixed
price), `price_note_en`, `sort_order`.

Money is in fils: `price_fils / 1000` = JOD.

## Guide profiles

```dart
// All approved guides, top guides first
final guides = await Supabase.instance.client.rpc('guide_profiles');

// One guide
final one = await Supabase.instance.client
    .rpc('guide_profiles', params: {'p_guide_id': guideId});
```

Returns: `id`, `first_name`, `last_name`, `profile_photo`, `headline_en/_ar`,
`bio`, `bio_ar`, `languages`, `specialities`, `regions`, `years_experience`,
`price_per_day_fils`, `offers_food`, `offers_transport`, `average_rating`,
`review_count`, `top_guide_status`, `licence_verified`, `is_sample`, and
`photos` (list of `url`, `caption_en`, `caption_ar`).

Only approved guides appear. Suspended guides disappear on their own. The
licence number is private and never returned.

There are no approved guides yet, so this returns an empty list until real
guides sign up and the admin approves them. Show an empty state.

Use `guide_profiles`, not the older `guide_public_profile` (fewer fields).

### Guide editing their own profile

A signed-in guide can update their own row:

```dart
await Supabase.instance.client.from('guides').update({
  'headline_en': '...', 'bio': '...', 'languages': [...], 'regions': [...],
  'years_experience': 8, 'price_per_day_fils': 40000, 'licence_number': '...',
}).eq('id', myUserId);
```

The database ignores attempts to change `approval_status`, `average_rating`,
`top_guide_status`, `licence_verified` or `is_sample`. Changing the licence
number removes the "verified" badge until an admin checks it again.

Gallery photos: insert into `guide_photos` (`guide_id` = own id, `url`,
`caption_en`, `caption_ar`, `sort_order`). Upload the image to the public
`photos` bucket under `<your user id>/...` first and store its public URL.
The database rejects a URL outside the guide's own folder. Full upload steps
are in [`CONTENT_AND_PHOTOS_API.md`](CONTENT_AND_PHOTOS_API.md).
