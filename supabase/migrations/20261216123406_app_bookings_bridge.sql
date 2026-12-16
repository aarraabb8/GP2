-- App booking backend (group trips + private guide requests).
-- Uses public.app_bookings, NOT public.bookings (the handoff bookings table stays untouched).
-- Money in integer fils (1 JOD = 1000 fils). No payment provider: nothing here moves money.

create table if not exists public.booking_settings (
  id smallint primary key default 1 check (id = 1),
  minimum_guide_fee_fils integer not null default 20000 check (minimum_guide_fee_fils >= 0),
  guide_fee_unit text check (guide_fee_unit in ('per_person', 'per_group')),
  cancellation_tiers jsonb,
  group_booking_cutoff_hours integer check (group_booking_cutoff_hours >= 0),
  private_request_response_hours integer check (private_request_response_hours > 0),
  support_email text,
  updated_at timestamptz not null default now()
);
-- Tiers mirror app_settings refund rules (GP1 FR-8.5 to FR-8.7).
insert into public.booking_settings (id, cancellation_tiers, private_request_response_hours) values (1,
  jsonb_build_array(
    jsonb_build_object('min_hours_before', public.setting('refund_full_hours'), 'fee_percent', 0),
    jsonb_build_object('min_hours_before', public.setting('refund_partial_hours'), 'fee_percent', 100 - public.setting('refund_partial_percent')),
    jsonb_build_object('min_hours_before', 0, 'fee_percent', 100)),
  public.setting('booking_response_hours')::int)
on conflict (id) do nothing;
alter table public.booking_settings enable row level security;
create policy "settings readable by everyone" on public.booking_settings for select using (true);
revoke insert, update, delete on public.booking_settings from anon, authenticated;

create table if not exists public.group_trips (
  id uuid primary key default gen_random_uuid(),
  guide_id uuid not null references auth.users (id) on delete cascade,
  guide_name text not null,
  title_en text not null check (char_length(title_en) between 4 and 140),
  title_ar text,
  destination_en text not null,
  destination_ar text,
  description_en text default '',
  description_ar text default '',
  starts_at timestamptz not null,
  ends_at timestamptz not null check (ends_at > starts_at),
  meeting_point_en text not null,
  meeting_point_ar text,
  capacity integer not null check (capacity between 1 and 200),
  price_per_seat_fils integer not null check (price_per_seat_fils >= 0),
  family jsonb not null default '{}'::jsonb,
  itinerary jsonb not null default '[]'::jsonb,
  services jsonb not null default '[]'::jsonb,
  image text,
  published boolean not null default true,
  created_at timestamptz not null default now()
);
create index if not exists group_trips_starts_idx on public.group_trips (starts_at) where published;
create index if not exists group_trips_guide_idx on public.group_trips (guide_id);
alter table public.group_trips enable row level security;
create policy "published trips are public" on public.group_trips for select using (published or guide_id = auth.uid());
create policy "guides insert own trips" on public.group_trips for insert to authenticated with check (guide_id = auth.uid());
create policy "guides update own trips" on public.group_trips for update to authenticated using (guide_id = auth.uid()) with check (guide_id = auth.uid());

create table if not exists public.app_bookings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  model text not null check (model in ('group_trip', 'private_guide')),
  trip_id uuid references public.group_trips (id) on delete restrict,
  guide_key text,
  guide_name text not null,
  title_en text not null,
  title_ar text,
  destination_en text default '',
  destination_ar text default '',
  starts_at timestamptz not null,
  participants integer not null check (participants between 1 and 60),
  services jsonb not null default '[]'::jsonb,
  amount_fils integer not null check (amount_fils >= 0),
  amount_complete boolean not null default false,
  notes text,
  image text,
  status text not null default 'pending'
    check (status in ('awaiting_guide', 'pending', 'confirmed', 'completed', 'cancelled', 'declined')),
  payment_status text not null default 'not_collected' check (payment_status in ('not_collected', 'paid')),
  created_at timestamptz not null default now()
);
create index if not exists app_bookings_user_idx on public.app_bookings (user_id, starts_at);
create index if not exists app_bookings_trip_idx on public.app_bookings (trip_id) where status in ('pending', 'confirmed');
alter table public.app_bookings enable row level security;
create policy "travellers read own app bookings" on public.app_bookings for select to authenticated using (user_id = auth.uid());
create policy "guides read app bookings on their trips" on public.app_bookings for select to authenticated
  using (exists (select 1 from public.group_trips t where t.id = trip_id and t.guide_id = auth.uid()));
create policy "admin reads app bookings" on public.app_bookings for select to authenticated using (public.is_admin());
revoke insert, update, delete on public.app_bookings from anon, authenticated;

create table if not exists public.booking_cancellations (
  booking_id uuid primary key references public.app_bookings (id) on delete cascade,
  requested_at timestamptz not null default now(),
  reason text,
  fee_fils integer check (fee_fils >= 0),
  refund_fils integer check (refund_fils >= 0),
  status text not null default 'requested'
    check (status in ('requested', 'approved', 'rejected', 'refund_processing', 'refunded')),
  decided_at timestamptz,
  decision_note text
);
alter table public.booking_cancellations enable row level security;
create policy "travellers read own cancellations" on public.booking_cancellations for select to authenticated
  using (exists (select 1 from public.app_bookings b where b.id = booking_id and b.user_id = auth.uid()));
create policy "admin reads cancellations" on public.booking_cancellations for select to authenticated using (public.is_admin());
revoke insert, update, delete on public.booking_cancellations from anon, authenticated;

create or replace function public.guard_booked_trip_edits() returns trigger
language plpgsql security definer set search_path = public as $$
declare taken int;
begin
  select coalesce(sum(participants), 0) into taken from public.app_bookings
  where trip_id = old.id and status in ('pending', 'confirmed');
  if taken > 0 then
    if new.capacity < taken then raise exception 'not_allowed: capacity below booked seats'; end if;
    if new.price_per_seat_fils <> old.price_per_seat_fils or new.starts_at <> old.starts_at
       or new.ends_at <> old.ends_at or new.meeting_point_en <> old.meeting_point_en
       or new.services <> old.services or new.family <> old.family then
      raise exception 'not_allowed: trip has bookings';
    end if;
  end if;
  return new;
end $$;
drop trigger if exists guard_booked_trip_edits on public.group_trips;
create trigger guard_booked_trip_edits before update on public.group_trips
  for each row execute function public.guard_booked_trip_edits();

-- Seat counting runs as definer so travellers see real availability, not only their own seats.
create or replace function public.group_trip_booked_seats(p_trip_id uuid) returns int
language sql stable security definer set search_path = public as $$
  select coalesce(sum(b.participants), 0)::int from public.app_bookings b
  where b.trip_id = p_trip_id and b.status in ('pending', 'confirmed')
    and not exists (select 1 from public.booking_cancellations c where c.booking_id = b.id and c.status <> 'rejected');
$$;
revoke all on function public.group_trip_booked_seats(uuid) from public;
grant execute on function public.group_trip_booked_seats(uuid) to anon, authenticated;

create or replace view public.group_trips_public with (security_invoker = true) as
select t.*, public.group_trip_booked_seats(t.id) as booked_seats
from public.group_trips t;

create or replace view public.my_bookings with (security_invoker = true) as
select b.*, 'server'::text as source,
  (select to_jsonb(c) - 'booking_id' from public.booking_cancellations c where c.booking_id = b.id) as cancellation
from public.app_bookings b
where b.user_id = auth.uid();
grant select on public.group_trips_public, public.my_bookings to anon, authenticated;

create or replace function public.book_group_trip(p_trip_id uuid, p_seats int, p_service_ids text[], p_notes text)
returns jsonb language plpgsql security definer set search_path = public as $$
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
  if not found or not t.published or t.starts_at <= now() then raise exception 'trip_unavailable'; end if;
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
end $$;

create or replace function public.check_guide_availability(p_guide_key text, p_starts_at timestamptz, p_hours int)
returns boolean language sql security definer set search_path = public as $$
  select case when exists (
    select 1 from public.app_bookings b
    where b.guide_key = p_guide_key and b.model = 'private_guide' and b.status = 'confirmed'
      and tstzrange(b.starts_at, b.starts_at + interval '8 hours') && tstzrange(p_starts_at, p_starts_at + make_interval(hours => p_hours))
  ) or exists (
    select 1 from public.group_trips t
    where t.guide_id::text = p_guide_key and t.published
      and tstzrange(t.starts_at, t.ends_at) && tstzrange(p_starts_at, p_starts_at + make_interval(hours => p_hours))
  ) then false else null end;
$$;

create or replace function public.request_private_guide(
  p_guide_key text, p_guide_name text, p_destination_en text, p_starts_at timestamptz,
  p_participants int, p_service_ids text[], p_notes text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  s public.booking_settings;
  b public.app_bookings;
  fee int;
begin
  if auth.uid() is null then raise exception 'not_allowed'; end if;
  if p_starts_at <= now() then raise exception 'trip_unavailable'; end if;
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

create or replace function public.request_booking_cancellation(p_booking_id uuid, p_reason text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  b public.app_bookings;
  tiers jsonb;
  hours numeric;
  tier jsonb;
  fee int;
begin
  select * into b from public.app_bookings where id = p_booking_id and user_id = auth.uid() for update;
  if not found then raise exception 'not_allowed'; end if;
  if b.starts_at <= now() or b.status not in ('pending', 'confirmed', 'awaiting_guide') then raise exception 'too_late'; end if;
  if exists (select 1 from public.booking_cancellations where booking_id = b.id) then raise exception 'too_late'; end if;

  select cancellation_tiers into tiers from public.booking_settings where id = 1;
  if tiers is not null and jsonb_array_length(tiers) > 0 then
    hours := extract(epoch from (b.starts_at - now())) / 3600;
    select t into tier from jsonb_array_elements(tiers) t
      where (t->>'min_hours_before')::numeric <= hours
      order by (t->>'min_hours_before')::numeric desc limit 1;
    fee := case when tier is null then b.amount_fils
                else least(b.amount_fils, round(b.amount_fils * coalesce((tier->>'fee_percent')::numeric, 0) / 100)
                                          + coalesce((tier->>'fixed_fee_fils')::int, 0))::int end;
  end if;
  insert into public.booking_cancellations (booking_id, reason, fee_fils, refund_fils)
  values (b.id, p_reason, fee, case when fee is null then null else b.amount_fils - fee end);
  return (select to_jsonb(m) from public.my_bookings m where m.id = b.id);
end $$;

create or replace function public.trip_participants(p_trip_id uuid)
returns table (traveller_name text, participants int, status text, contact text)
language sql security definer set search_path = public as $$
  select coalesce(nullif(trim(coalesce(u.raw_user_meta_data->>'first_name', '') || ' ' ||
                              coalesce(u.raw_user_meta_data->>'last_name', '')), ''), 'Traveller'),
         b.participants,
         case when c.booking_id is not null and c.status <> 'rejected' then 'cancelled' else b.status end,
         null::text
  from public.app_bookings b
  join public.group_trips t on t.id = b.trip_id and t.guide_id = auth.uid()
  join auth.users u on u.id = b.user_id
  left join public.booking_cancellations c on c.booking_id = b.id
  where b.trip_id = p_trip_id;
$$;

revoke all on function public.book_group_trip(uuid, int, text[], text) from public, anon;
revoke all on function public.request_private_guide(text, text, text, timestamptz, int, text[], text) from public, anon;
revoke all on function public.request_booking_cancellation(uuid, text) from public, anon;
revoke all on function public.trip_participants(uuid) from public, anon;
revoke all on function public.check_guide_availability(text, timestamptz, int) from public, anon;
revoke all on function public.guard_booked_trip_edits() from public, anon, authenticated;
grant execute on function public.book_group_trip(uuid, int, text[], text) to authenticated;
grant execute on function public.request_private_guide(text, text, text, timestamptz, int, text[], text) to authenticated;
grant execute on function public.request_booking_cancellation(uuid, text) to authenticated;
grant execute on function public.trip_participants(uuid) to authenticated;
grant execute on function public.check_guide_availability(text, timestamptz, int) to authenticated;