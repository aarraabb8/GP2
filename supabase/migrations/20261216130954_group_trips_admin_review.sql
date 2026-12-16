-- Group trips are visible to tourists only after an admin approves them.

alter table public.group_trips
  add column if not exists review_status text not null default 'pending'
    check (review_status in ('pending', 'approved', 'rejected')),
  add column if not exists review_note text,
  add column if not exists reviewed_by uuid references auth.users(id) on delete set null,
  add column if not exists reviewed_at timestamptz;

create index if not exists group_trips_review_status_idx on public.group_trips (review_status);

-- Guides cannot set review fields. Changing trip details sends it back to review.
create or replace function public.group_trips_review_guard()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null or public.is_admin() then
    return new;
  end if;

  if tg_op = 'INSERT' then
    new.review_status := 'pending';
    new.review_note := null;
    new.reviewed_by := null;
    new.reviewed_at := null;
    return new;
  end if;

  new.review_status := old.review_status;
  new.review_note := old.review_note;
  new.reviewed_by := old.reviewed_by;
  new.reviewed_at := old.reviewed_at;

  if old.review_status <> 'pending' and (
       new.title_en is distinct from old.title_en or new.title_ar is distinct from old.title_ar
    or new.destination_en is distinct from old.destination_en or new.destination_ar is distinct from old.destination_ar
    or new.description_en is distinct from old.description_en or new.description_ar is distinct from old.description_ar
    or new.starts_at is distinct from old.starts_at or new.ends_at is distinct from old.ends_at
    or new.meeting_point_en is distinct from old.meeting_point_en or new.meeting_point_ar is distinct from old.meeting_point_ar
    or new.capacity is distinct from old.capacity or new.price_per_seat_fils is distinct from old.price_per_seat_fils
    or new.family is distinct from old.family or new.itinerary is distinct from old.itinerary
    or new.services is distinct from old.services or new.image is distinct from old.image
    or new.guide_name is distinct from old.guide_name) then
    new.review_status := 'pending';
    new.review_note := null;
    new.reviewed_by := null;
    new.reviewed_at := null;
  end if;
  return new;
end $$;

revoke execute on function public.group_trips_review_guard() from public, anon, authenticated;

drop trigger if exists group_trips_review_guard on public.group_trips;
create trigger group_trips_review_guard
  before insert or update on public.group_trips
  for each row execute function public.group_trips_review_guard();

-- Tourists see a trip only if the guide left it on AND an admin approved it.
drop policy if exists "published trips are public" on public.group_trips;
create policy "approved published trips are public" on public.group_trips
  for select using (
    (published and review_status = 'approved')
    or guide_id = auth.uid()
    or public.is_admin()
  );

-- Same view, with the review fields added at the end.
create or replace view public.group_trips_public
with (security_invoker = true) as
select id, guide_id, guide_name, title_en, title_ar, destination_en, destination_ar,
       description_en, description_ar, starts_at, ends_at, meeting_point_en, meeting_point_ar,
       capacity, price_per_seat_fils, family, itinerary, services, image, published, created_at,
       public.group_trip_booked_seats(id) as booked_seats,
       review_status, review_note
from public.group_trips t;

-- Booking needs an approved trip.
create or replace function public.book_group_trip(p_trip_id uuid, p_seats integer, p_service_ids text[], p_notes text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $function$
declare
  t public.group_trips;
  taken int;
  cutoff int;
  svc jsonb;
  amount int;
  complete boolean;
  b public.app_bookings;
begin
  if auth.uid() is null then raise exception 'not_allowed'; end if;
  select * into t from public.group_trips where id = p_trip_id for update;
  if not found or not t.published or t.review_status <> 'approved' or t.starts_at <= now() then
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

-- Admin approves or rejects a trip. The guide gets a notification.
create or replace function public.review_group_trip(p_trip_id uuid, p_decision text, p_note text default null)
returns public.group_trips
language plpgsql
security definer
set search_path = public
as $$
declare
  t public.group_trips;
begin
  if not public.is_admin() then raise exception 'not_allowed'; end if;
  if p_decision not in ('approved', 'rejected') then raise exception 'invalid_decision'; end if;
  if p_decision = 'rejected' and coalesce(btrim(p_note), '') = '' then
    raise exception 'note_required: say why the trip was rejected';
  end if;

  update public.group_trips
     set review_status = p_decision,
         review_note = nullif(btrim(p_note), ''),
         reviewed_by = auth.uid(),
         reviewed_at = now()
   where id = p_trip_id
  returning * into t;
  if not found then raise exception 'trip_not_found'; end if;

  if exists (select 1 from public.users where id = t.guide_id) then
    insert into public.notifications (user_id, type, title, body, data)
    values (t.guide_id, 'trip_review',
            case when p_decision = 'approved' then 'Your trip was approved' else 'Your trip was not approved' end,
            coalesce(nullif(btrim(p_note), ''), t.title_en),
            jsonb_build_object('trip_id', t.id, 'decision', p_decision));
  end if;
  return t;
end $$;

revoke execute on function public.review_group_trip(uuid, text, text) from public, anon;
grant execute on function public.review_group_trip(uuid, text, text) to authenticated;