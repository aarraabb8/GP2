-- Design A's listing/trip/booking flow is replaced by group_trips + app_bookings (Design B).
-- Nothing is deleted. The tables were empty on 16 Dec 2026. Access from the app API is closed.

do $$
declare t text; f text;
begin
  foreach t in array array['trips','bookings','trip_listings','listing_activities','listing_addons',
                           'trip_activities','trip_addons','budget'] loop
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('comment on table public.%I is %L', t,
      'RETIRED 2026-12-16: replaced by group_trips / app_bookings. Not used by the app. Kept empty; drop later after a backup.');
  end loop;

  foreach f in array array[
    'public.book_trip(uuid)',
    'public.cancel_booking(uuid, text)',
    'public.create_trip(uuid, date, integer, uuid[], numeric, numeric, uuid[])',
    'public.set_trip_budget(uuid, numeric, numeric)',
    'public.update_trip_addons(uuid, uuid[])',
    'public.featured_listings(integer)',
    'public.recommended_listings(integer)',
    'public.search_listings(text, text, text, date, numeric, numeric, numeric, numeric, numeric, integer, integer)',
    'public.suggested_addons(uuid)',
    'public.destination_guides(uuid)',
    'public.set_listing_status(uuid, text)',
    'public.set_listing_featured(uuid, boolean)'] loop
    execute format('revoke execute on function %s from public, anon, authenticated', f);
    execute format('comment on function %s is %L', f,
      'RETIRED 2026-12-16: part of the old listing/trip booking flow. Use group_trips / app_bookings RPCs.');
  end loop;
end $$;