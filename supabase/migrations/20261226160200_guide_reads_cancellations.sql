-- Lets a guide see that a traveller cancelled a booking with them.
-- Today a cancelled private request still reads as "confirmed" for the
-- guide, because booking_cancellations can only be read by the traveller
-- and the admin. This adds one SELECT policy. It changes no booking rule,
-- no data and no other policy. Undo: drop the policy.
--
-- NOT APPLIED TO THE LIVE DATABASE. Waits for approval together with
-- 20261226160000_booking_flow_fixes.sql.

drop policy if exists "guides read cancellations of their bookings" on public.booking_cancellations;
create policy "guides read cancellations of their bookings" on public.booking_cancellations
  for select to authenticated
  using (exists (
    select 1 from public.app_bookings b
    left join public.group_trips t on t.id = b.trip_id
    where b.id = booking_id and (b.guide_id = auth.uid() or t.guide_id = auth.uid())
  ));
