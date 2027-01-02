-- Undo for 2027-01-02_PROPOSAL_qa_server_fixes.sql: the two functions as they were before.

begin;

CREATE OR REPLACE FUNCTION public.book_group_trip(p_trip_id uuid, p_seats integer, p_service_ids text[], p_notes text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  t public.group_trips; taken int; cutoff int; svc jsonb; amount int; complete boolean; b public.app_bookings;
begin
  if auth.uid() is null then raise exception 'not_allowed'; end if;
  select * into t from public.group_trips where id = p_trip_id for update;
  if not found or not t.published or t.review_status <> 'approved' or t.starts_at <= now()
     or not exists (select 1 from public.guides g where g.id = t.guide_id and g.approval_status = 'approved') then
    raise exception 'trip_unavailable';
  end if;
  if t.guide_id = auth.uid() then raise exception 'not_allowed: own trip'; end if;
  select group_booking_cutoff_hours into cutoff from public.booking_settings where id = 1;
  if cutoff is not null and t.starts_at - make_interval(hours => cutoff) < now() then raise exception 'cutoff_passed'; end if;
  taken := public.group_trip_booked_seats(p_trip_id);
  if p_seats is null or p_seats < 1 or taken + p_seats > t.capacity then raise exception 'not_enough_seats'; end if;
  select coalesce(jsonb_agg(s), '[]'::jsonb) into svc
  from jsonb_array_elements(t.services) s where s->>'id' = any(coalesce(p_service_ids, '{}'));
  amount := t.price_per_seat_fils * p_seats + coalesce((
    select sum(case when coalesce((s->>'per_person')::boolean, false) then (s->>'price_fils')::int * p_seats else (s->>'price_fils')::int end)
    from jsonb_array_elements(svc) s where s->>'price_fils' is not null), 0);
  complete := not exists (select 1 from jsonb_array_elements(svc) s where s->>'price_fils' is null);
  insert into public.app_bookings (user_id, model, trip_id, guide_key, guide_name, title_en, title_ar, destination_en, destination_ar,
                               starts_at, participants, services, amount_fils, amount_complete, notes, image, status)
  values (auth.uid(), 'group_trip', t.id, t.guide_id::text, t.guide_name, t.title_en, t.title_ar, t.destination_en, t.destination_ar,
          t.starts_at, p_seats, svc, amount, complete, p_notes, t.image, 'confirmed')
  returning * into b;
  return to_jsonb(b) || jsonb_build_object('source', 'server');
end $function$;

CREATE OR REPLACE FUNCTION public.group_trip_booked_seats(p_trip_id uuid)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select coalesce(sum(b.participants), 0)::int from public.app_bookings b
  where b.trip_id = p_trip_id and b.status in ('pending', 'confirmed')
    and not exists (select 1 from public.booking_cancellations c where c.booking_id = b.id and c.status <> 'rejected');
$function$;

grant execute on function public.touch_updated_at() to public;

commit;
