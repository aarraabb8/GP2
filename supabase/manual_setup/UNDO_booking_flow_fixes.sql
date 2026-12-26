-- Undoes 20261226160000_booking_flow_fixes.sql and 20261226145305_admin_notes_and_recheck.sql.
-- Do not run it unless the team agrees. It deletes admin notes and brings the four bugs back.
drop trigger if exists audit_group_trips on public.group_trips;
drop trigger if exists audit_app_bookings on public.app_bookings;
drop trigger if exists audit_feedback on public.feedback;
drop trigger if exists booking_cancellations_notify on public.booking_cancellations;
drop function if exists public.trg_booking_cancellation_notify();
alter function public.verify_check_in(text, text, text, double precision, double precision, double precision)
  set search_path to 'public';
create or replace function public.app_bookings_set_guide()
returns trigger language plpgsql security definer set search_path to 'public' as $function$
begin
  if new.model = 'group_trip' then
    select guide_id into new.guide_id from public.group_trips where id = new.trip_id;
  else
    select guide_id into new.guide_id from public.catalogue_guides where guide_key = new.guide_key;
  end if;
  return new;
end $function$;
drop table if exists public.booking_admin_notes;
alter table public.restaurants drop column if exists needs_recheck;

-- To undo 20261226160200_guide_reads_cancellations.sql as well, drop the one
-- policy it creates (see the policy name in that file).
