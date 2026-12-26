-- NOT APPLIED TO THE LIVE DATABASE (26 Dec 2026). Waits for the owner to approve it.
-- Booking flow fixes found by the 26 Dec 2026 test run. Nothing is dropped, no row is changed,
-- no table policy is changed. Undo: supabase/manual_setup/UNDO_booking_flow_fixes.sql

-- 1. A private request sent to a real guide never reached that guide.
-- The app sends the guide's own id as guide_key; the trigger only looked in catalogue_guides, which
-- is empty, so guide_id stayed null. A linked catalogue guide still wins; otherwise the key is matched
-- to an approved guide's id. An unknown key still leaves guide_id null, as before.
create or replace function public.app_bookings_set_guide()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $function$
begin
  if new.model = 'group_trip' then
    select guide_id into new.guide_id from public.group_trips where id = new.trip_id;
  else
    select guide_id into new.guide_id from public.catalogue_guides where guide_key = new.guide_key;
    if new.guide_id is null then
      select id into new.guide_id from public.guides
       where id::text = lower(new.guide_key) and approval_status = 'approved';
    end if;
  end if;
  return new;
end $function$;

-- 2. verify_check_in uses pgcrypto's crypt(), which lives in the "extensions" schema. The function only
-- searched "public", so every QR and staff-code check-in failed with "function crypt does not exist".
alter function public.verify_check_in(text, text, text, double precision, double precision, double precision)
  set search_path to 'public', 'extensions';

-- 3. A guide was not told when a traveller cancelled.
create or replace function public.trg_booking_cancellation_notify()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $function$
declare b public.app_bookings;
begin
  select * into b from public.app_bookings where id = new.booking_id;
  if b.guide_id is not null and exists (select 1 from public.users where id = b.guide_id) then
    perform public.notify(b.guide_id, 'booking_cancelled', 'Booking cancelled',
      coalesce(b.title_en, 'A trip') || ' was cancelled by the traveller (' || b.participants || ' seat(s)).',
      jsonb_build_object('booking_id', b.id, 'trip_id', b.trip_id, 'model', b.model));
  end if;
  return null;
end $function$;
revoke all on function public.trg_booking_cancellation_notify() from public, anon, authenticated;

create trigger booking_cancellations_notify after insert on public.booking_cancellations
  for each row execute function public.trg_booking_cancellation_notify();

-- 4. Trips, bookings and feedback were missing from the audit log the admin dashboard shows.
create trigger audit_group_trips after insert or update or delete on public.group_trips
  for each row execute function public.audit_row();
create trigger audit_app_bookings after insert or update or delete on public.app_bookings
  for each row execute function public.audit_row();
create trigger audit_feedback after insert or update or delete on public.feedback
  for each row execute function public.audit_row();
