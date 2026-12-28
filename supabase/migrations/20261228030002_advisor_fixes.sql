-- NOT APPLIED to the live database. Tested on a local copy only (28 Dec 2026).
-- Answers to the Supabase security and performance advisors, read 28 Dec 2026.
-- No table, rule or answer of a function changes.

-- 1. These functions only run from triggers. A trigger does not need this
-- right, so nobody has to be able to call them through the API.
do $$
declare f record;
begin
  for f in
    select p.oid::regprocedure as sig from pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and p.prosecdef and p.prorettype = 'trigger'::regtype
  loop
    execute format('revoke execute on function %s from public, anon, authenticated', f.sig);
  end loop;
end $$;

-- 2. A fixed search path, as every other function has.
do $$
declare f record;
begin
  for f in
    select p.oid::regprocedure as sig from pg_proc p
    where p.pronamespace = 'public'::regnamespace and p.proname = 'similar_destinations'
  loop
    execute format('alter function %s set search_path = public', f.sig);
  end loop;
end $$;

-- 3. Foreign keys without an index: deleting or joining reads the whole table.
create index if not exists addons_provider_id_fk_idx on public.addons (provider_id);
create index if not exists app_settings_updated_by_fk_idx on public.app_settings (updated_by);
create index if not exists budget_tourist_id_fk_idx on public.budget (tourist_id);
create index if not exists catalogue_guides_guide_id_fk_idx on public.catalogue_guides (guide_id);
create index if not exists catalogue_guides_linked_by_fk_idx on public.catalogue_guides (linked_by);
create index if not exists complaints_resolved_by_fk_idx on public.complaints (resolved_by);
create index if not exists destinations_created_by_fk_idx on public.destinations (created_by);
create index if not exists discovery_points_region_id_fk_idx on public.discovery_points (region_id);
create index if not exists discovery_visits_point_id_fk_idx on public.discovery_visits (point_id);
create index if not exists discovery_visits_reviewed_by_fk_idx on public.discovery_visits (reviewed_by);
create index if not exists feedback_user_id_fk_idx on public.feedback (user_id);
create index if not exists group_trips_reviewed_by_fk_idx on public.group_trips (reviewed_by);
create index if not exists listing_addons_addon_id_fk_idx on public.listing_addons (addon_id);
create index if not exists passport_check_ins_stamp_id_fk_idx on public.passport_check_ins (stamp_id);
create index if not exists passport_stamps_region_id_fk_idx on public.passport_stamps (region_id);
create index if not exists passport_user_stamps_check_in_id_fk_idx on public.passport_user_stamps (check_in_id);
create index if not exists passport_user_stamps_stamp_id_fk_idx on public.passport_user_stamps (stamp_id);
create index if not exists passport_venue_codes_created_by_fk_idx on public.passport_venue_codes (created_by);
create index if not exists passport_venue_codes_stamp_id_fk_idx on public.passport_venue_codes (stamp_id);
create index if not exists place_photos_reviewed_by_fk_idx on public.place_photos (reviewed_by);
create index if not exists registration_requests_reviewed_by_fk_idx on public.registration_requests (reviewed_by);
create index if not exists review_flags_flagged_by_fk_idx on public.review_flags (flagged_by);
create index if not exists reviews_food_provider_id_fk_idx on public.reviews (food_provider_id);
create index if not exists reviews_transport_provider_id_fk_idx on public.reviews (transport_provider_id);
create index if not exists trip_activities_activity_id_fk_idx on public.trip_activities (activity_id);
create index if not exists trip_activities_trip_id_fk_idx on public.trip_activities (trip_id);
create index if not exists trip_addons_addon_id_fk_idx on public.trip_addons (addon_id);
create index if not exists wishlist_destination_id_fk_idx on public.wishlist (destination_id);

-- 4. Petra had a rating of 4.8 without a single review. The app does not show
-- this column; an average may only come from reviews.
update public.destinations d
set average_rating = default
where d.average_rating > 0
  and not exists (select 1 from public.reviews r where r.destination_id = d.id);

-- To undo: drop the indexes named *_fk_idx; grant execute on the functions of
-- part 1 again; alter function public.similar_destinations(...) reset search_path.
