-- K14: a private guide request must reach a real guide.
--
-- The app now sends the guide's account id as p_guide_key, and the trigger
-- app_bookings_set_guide finds the guide by that id (tested 27 Dec 2026: the
-- guide gets the request and a notification). But a key that matches no
-- approved guide (an old sample guide name, a guide who was suspended) was
-- still saved with guide_id null: nobody saw it and the traveller waited.
-- Now such a request is refused with "trip_unavailable", which the app
-- already shows as an error (lib/features/bookings/data/booking_remote.dart).
--
-- Also refused: asking yourself to be your own guide.
-- Nothing else differs from 20261216123406_app_bookings_bridge.sql.
-- To undo: create the function again from that file.

create or replace function public.request_private_guide(p_guide_key text, p_guide_name text, p_destination_en text,
    p_starts_at timestamptz, p_participants integer, p_service_ids text[], p_notes text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  s public.booking_settings;
  b public.app_bookings;
  fee int;
  g uuid;
begin
  if auth.uid() is null then raise exception 'not_allowed'; end if;
  if p_starts_at <= now() then raise exception 'trip_unavailable'; end if;
  -- The same lookup as the trigger app_bookings_set_guide.
  select c.guide_id into g from public.catalogue_guides c
    join public.guides x on x.id = c.guide_id and x.approval_status = 'approved'
   where c.guide_key = p_guide_key;
  if g is null then
    select id into g from public.guides where id::text = lower(p_guide_key) and approval_status = 'approved';
  end if;
  if g is null then
    raise exception 'trip_unavailable: this guide is not taking requests' using errcode = '22023';
  end if;
  if g = auth.uid() then
    raise exception 'not_allowed: you cannot book yourself' using errcode = '22023';
  end if;
  select * into s from public.booking_settings where id = 1;
  fee := case when s.guide_fee_unit = 'per_person' then s.minimum_guide_fee_fils * p_participants else s.minimum_guide_fee_fils end;
  insert into public.app_bookings (user_id, model, guide_key, guide_name, title_en, title_ar, destination_en, starts_at,
                               participants, services, amount_fils, amount_complete, notes, status)
  values (auth.uid(), 'private_guide', p_guide_key, p_guide_name, 'Private trip · ' || p_destination_en,
          'رحلة خاصة · ' || p_destination_en, p_destination_en, p_starts_at, p_participants,
          (select coalesce(jsonb_agg(jsonb_build_object('id', x, 'kind', case when x like '%food%' then 'food' else 'transport' end,
                                                       'title_en', x, 'price_fils', null)), '[]'::jsonb)
           from unnest(coalesce(p_service_ids, '{}')) x),
          fee, s.guide_fee_unit is not null and coalesce(array_length(p_service_ids, 1), 0) = 0, p_notes, 'awaiting_guide')
  returning * into b;
  return to_jsonb(b) || jsonb_build_object('source', 'server');
end $$;
