-- JordanSide — group trips, private guide requests, cancellations & refunds,
-- place suggestions and app feedback.
--
-- STATUS: PREPARED, NOT APPLIED. Review with the team, then apply with
--   supabase db push      (or paste into the SQL editor)
-- Additive only: creates new tables/functions/policies, never alters or
-- drops existing objects. Safe to run on a project that only uses Auth.
--
-- Money is stored in integer fils (1 JOD = 1000 fils).
-- No payment provider is connected: payment_status stays 'not_collected'
-- and refunds are only recorded — nothing here moves money.

create extension if not exists pgcrypto;

-- ── Settings (one row; values decided by the business) ────────────────────
create table if not exists public.booking_settings (
  id smallint primary key default 1 check (id = 1),
  minimum_guide_fee_fils integer not null default 20000 check (minimum_guide_fee_fils >= 0),
  guide_fee_unit text check (guide_fee_unit in ('per_person', 'per_group')),        -- null = undecided
  cancellation_tiers jsonb,                                                          -- null = not configured
  group_booking_cutoff_hours integer check (group_booking_cutoff_hours >= 0),
  private_request_response_hours integer check (private_request_response_hours > 0),
  support_email text,
  updated_at timestamptz not null default now()
);
insert into public.booking_settings (id) values (1) on conflict do nothing;
alter table public.booking_settings enable row level security;
create policy "settings readable by everyone" on public.booking_settings for select using (true);
-- Writes: service role / dashboard only (no policy).

-- ── Group trips ───────────────────────────────────────────────────────────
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
  family jsonb not null default '{}'::jsonb,   -- children_allowed, family_friendly, minimum_age, recommended_*_age, safety_note
  itinerary jsonb not null default '[]'::jsonb,
  services jsonb not null default '[]'::jsonb, -- optional services; price_fils null = set by provider
  image text,
  published boolean not null default true,
  created_at timestamptz not null default now()
);
create index if not exists group_trips_starts_idx on public.group_trips (starts_at) where published;
alter table public.group_trips enable row level security;
create policy "published trips are public" on public.group_trips for select using (published or guide_id = auth.uid());
create policy "guides insert own trips" on public.group_trips for insert with check (guide_id = auth.uid());
create policy "guides update own trips" on public.group_trips for update using (guide_id = auth.uid()) with check (guide_id = auth.uid());

-- ── Bookings (both models) ────────────────────────────────────────────────
create table if not exists public.bookings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  model text not null check (model in ('group_trip', 'private_guide')),
  trip_id uuid references public.group_trips (id) on delete restrict,
  guide_key text,                      -- guide user id or catalogue key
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
  status text not null default 'pending'
    check (status in ('awaiting_guide', 'pending', 'confirmed', 'completed', 'cancelled', 'declined')),
  payment_status text not null default 'not_collected' check (payment_status in ('not_collected', 'paid')),
  created_at timestamptz not null default now()
);
create index if not exists bookings_user_idx on public.bookings (user_id, starts_at);
create index if not exists bookings_trip_idx on public.bookings (trip_id) where status in ('pending', 'confirmed');
alter table public.bookings enable row level security;
create policy "travellers read own bookings" on public.bookings for select using (user_id = auth.uid());
create policy "guides read bookings on their trips" on public.bookings for select
  using (exists (select 1 from public.group_trips t where t.id = trip_id and t.guide_id = auth.uid()));
-- Inserts/updates only through the security-definer functions below.

-- ── Cancellation requests ─────────────────────────────────────────────────
create table if not exists public.booking_cancellations (
  booking_id uuid primary key references public.bookings (id) on delete cascade,
  requested_at timestamptz not null default now(),
  reason text,
  fee_fils integer check (fee_fils >= 0),       -- null = policy not configured, decided in review
  refund_fils integer check (refund_fils >= 0),
  status text not null default 'requested'
    check (status in ('requested', 'approved', 'rejected', 'refund_processing', 'refunded')),
  decided_at timestamptz,
  decision_note text
);
alter table public.booking_cancellations enable row level security;
create policy "travellers read own cancellations" on public.booking_cancellations for select
  using (exists (select 1 from public.bookings b where b.id = booking_id and b.user_id = auth.uid()));
-- Status changes (approve / reject / refunded) are made by staff with the service role.

-- Once anyone has booked, the guide may not shrink capacity below the seats
-- taken, change the price, or move the date/meeting point. Cancelling a trip
-- with bookings is done by staff (refunds), not by editing it.
create or replace function public.guard_booked_trip_edits() returns trigger
language plpgsql security definer set search_path = public as $$
declare taken int;
begin
  select coalesce(sum(participants), 0) into taken from public.bookings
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

-- Seats taken per trip (pending + confirmed, minus cancelled-in-progress).
create or replace view public.group_trips_public with (security_invoker = true) as
select t.*,
  coalesce((select sum(b.participants) from public.bookings b
            where b.trip_id = t.id and b.status in ('pending', 'confirmed')
              and not exists (select 1 from public.booking_cancellations c
                              where c.booking_id = b.id and c.status <> 'rejected')), 0)::int as booked_seats
from public.group_trips t;

create or replace view public.my_bookings with (security_invoker = true) as
select b.*, 'server'::text as source,
  (select to_jsonb(c) - 'booking_id' from public.booking_cancellations c where c.booking_id = b.id) as cancellation
from public.bookings b
where b.user_id = auth.uid();

-- Seats are counted by the function, so a booking can never overfill a trip.
create or replace function public.book_group_trip(p_trip_id uuid, p_seats int, p_service_ids text[], p_notes text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  t public.group_trips;
  taken int;
  cutoff int;
  svc jsonb;
  amount int;
  complete boolean;
  b public.bookings;
begin
  if auth.uid() is null then raise exception 'not_allowed'; end if;
  select * into t from public.group_trips where id = p_trip_id for update;  -- serialises bookings per trip
  if not found or not t.published or t.starts_at <= now() then raise exception 'trip_unavailable'; end if;
  select group_booking_cutoff_hours into cutoff from public.booking_settings where id = 1;
  if cutoff is not null and t.starts_at - make_interval(hours => cutoff) < now() then raise exception 'cutoff_passed'; end if;
  select booked_seats into taken from public.group_trips_public where id = p_trip_id;
  if p_seats < 1 or taken + p_seats > t.capacity then raise exception 'not_enough_seats'; end if;

  select coalesce(jsonb_agg(s), '[]'::jsonb) into svc
  from jsonb_array_elements(t.services) s where s->>'id' = any(coalesce(p_service_ids, '{}'));
  amount := t.price_per_seat_fils * p_seats + coalesce((
    select sum(case when (s->>'per_person')::boolean then (s->>'price_fils')::int * p_seats else (s->>'price_fils')::int end)
    from jsonb_array_elements(svc) s where s->>'price_fils' is not null), 0);
  complete := not exists (select 1 from jsonb_array_elements(svc) s where s->>'price_fils' is null);

  insert into public.bookings (user_id, model, trip_id, guide_key, guide_name, title_en, title_ar, destination_en, destination_ar,
                               starts_at, participants, services, amount_fils, amount_complete, notes, status)
  values (auth.uid(), 'group_trip', t.id, t.guide_id::text, t.guide_name, t.title_en, t.title_ar, t.destination_en, t.destination_ar,
          t.starts_at, p_seats, svc, amount, complete, p_notes, 'confirmed')
  returning * into b;
  return to_jsonb(b) || jsonb_build_object('source', 'server');
end $$;

-- Without a guide calendar table the answer is "unknown" (null) unless the
-- guide already has an overlapping confirmed private trip.
create or replace function public.check_guide_availability(p_guide_key text, p_starts_at timestamptz, p_hours int)
returns boolean language sql security definer set search_path = public as $$
  select case when exists (
    select 1 from public.bookings b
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
  b public.bookings;
  fee int;
begin
  if auth.uid() is null then raise exception 'not_allowed'; end if;
  if p_starts_at <= now() then raise exception 'trip_unavailable'; end if;
  select * into s from public.booking_settings where id = 1;
  fee := case when s.guide_fee_unit = 'per_person' then s.minimum_guide_fee_fils * p_participants else s.minimum_guide_fee_fils end;
  insert into public.bookings (user_id, model, guide_key, guide_name, title_en, title_ar, destination_en, starts_at,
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

-- Fee is computed on the server from the configured tiers, never from the client.
create or replace function public.request_booking_cancellation(p_booking_id uuid, p_reason text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  b public.bookings;
  tiers jsonb;
  hours numeric;
  tier jsonb;
  fee int;
begin
  select * into b from public.bookings where id = p_booking_id and user_id = auth.uid() for update;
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

-- Participants list for the trip's guide only.
create or replace function public.trip_participants(p_trip_id uuid)
returns table (traveller_name text, participants int, status text, contact text)  -- contact is always null: travellers' emails are never shown to guides
language sql security definer set search_path = public as $$
  select coalesce(nullif(trim(coalesce(u.raw_user_meta_data->>'first_name', '') || ' ' ||
                              coalesce(u.raw_user_meta_data->>'last_name', '')), ''), 'Traveller'),
         b.participants,
         case when c.booking_id is not null and c.status <> 'rejected' then 'cancelled' else b.status end,
         null::text
  from public.bookings b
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
grant execute on function public.book_group_trip(uuid, int, text[], text) to authenticated;
grant execute on function public.request_private_guide(text, text, text, timestamptz, int, text[], text) to authenticated;
grant execute on function public.request_booking_cancellation(uuid, text) to authenticated;
grant execute on function public.trip_participants(uuid) to authenticated;
grant execute on function public.check_guide_availability(text, timestamptz, int) to authenticated;

-- ── Place suggestions ─────────────────────────────────────────────────────
create table if not exists public.place_suggestions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  place_name text not null check (char_length(place_name) between 3 and 140),
  area text not null,
  description text not null check (char_length(description) >= 20),
  story text default '',
  latitude double precision check (latitude between -90 and 90),
  longitude double precision check (longitude between -180 and 180),
  guide_name text,
  guide_contact text,
  contact_email text not null,
  photo_count smallint not null default 0 check (photo_count between 0 and 5),
  status text not null default 'submitted'
    check (status in ('submitted', 'under_review', 'info_needed', 'approved', 'rejected')),
  review_note text,
  created_at timestamptz not null default now()
);
alter table public.place_suggestions enable row level security;
create policy "users read own suggestions" on public.place_suggestions for select using (user_id = auth.uid());
create policy "users submit suggestions" on public.place_suggestions for insert
  with check (user_id = auth.uid() and status = 'submitted' and review_note is null);
-- Review status changes: staff via service role.

-- Private photo bucket: owner folder only, never public.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('place-suggestion-photos', 'place-suggestion-photos', false, 8388608, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;
create policy "owner uploads suggestion photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'place-suggestion-photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "owner reads suggestion photos" on storage.objects for select to authenticated
  using (bucket_id = 'place-suggestion-photos' and (storage.foldername(name))[1] = auth.uid()::text);

-- ── App feedback ──────────────────────────────────────────────────────────
create table if not exists public.app_feedback (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  topic text not null check (topic in ('idea', 'problem', 'booking', 'content', 'other')),
  message text not null check (char_length(message) between 10 and 2000),
  created_at timestamptz not null default now()
);
alter table public.app_feedback enable row level security;
create policy "users send feedback" on public.app_feedback for insert with check (user_id = auth.uid());
