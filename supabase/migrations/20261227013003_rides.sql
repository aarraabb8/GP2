-- NOT APPLIED to the live database. Tested on a local copy only (27 Dec 2026).
-- Needs 20261227013001 and 20261227013002.
--
-- Rides between towns. A provider is an approved transport provider
-- (service_providers). An admin approves every offer before travellers see it.
-- A ride is completed only after the provider marked it AND the traveller
-- confirmed. The traveller pays the driver on the day; no money moves here.
--
-- Only adds things. To undo: drop the functions of this file, the tables
-- ride_requests, ride_days_off, ride_offers, and run the took_part function
-- of the file before again.

create table public.ride_offers (
  id uuid primary key default gen_random_uuid(),
  provider_id uuid not null references public.service_providers(id) on delete cascade,
  from_town text not null references public.towns(id),
  to_town text not null references public.towns(id),
  vehicle text not null check (vehicle in ('saloon', 'van', 'minibus')),
  seats integer not null,
  price_fils integer not null check (price_fils between 1000 and 1000000),
  per_person boolean not null default false,
  hour integer not null check (hour between 0 and 23),
  -- Where a shared ride leaves from. Null: the driver comes to the traveller.
  pickup text check (char_length(pickup) <= 120),
  includes text not null default '' check (char_length(includes) <= 80),
  days integer[] not null check (days <@ array[1, 2, 3, 4, 5, 6, 7] and cardinality(days) between 1 and 7),
  paused boolean not null default false,
  review_status text not null default 'pending' check (review_status in ('pending', 'approved', 'rejected')),
  review_note text,
  reviewed_by uuid references public.users(id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  check (from_town <> to_town),
  check (seats between 1 and case vehicle when 'saloon' then 4 when 'van' then 8 else 20 end),
  check (not per_person or char_length(btrim(coalesce(pickup, ''))) >= 3)
);
create index ride_offers_provider_idx on public.ride_offers (provider_id);
create index ride_offers_route_idx on public.ride_offers (from_town, to_town);
create index ride_offers_to_idx on public.ride_offers (to_town);
create index ride_offers_reviewed_by_idx on public.ride_offers (reviewed_by);

create table public.ride_days_off (
  provider_id uuid not null references public.service_providers(id) on delete cascade,
  day date not null,
  primary key (provider_id, day)
);

-- Keeps the route and price as they were when the traveller asked.
create table public.ride_requests (
  id uuid primary key default gen_random_uuid(),
  offer_id uuid not null references public.ride_offers(id) on delete cascade,
  provider_id uuid not null references public.service_providers(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  from_town text not null references public.towns(id),
  to_town text not null references public.towns(id),
  starts_at timestamptz not null,
  people integer not null check (people between 1 and 20),
  seats integer not null,
  per_person boolean not null,
  price_fils integer not null check (price_fils > 0),
  -- Removed when the ride is over. The provider sees the phone after accepting.
  pickup text check (char_length(pickup) <= 120),
  phone text check (phone is null or phone ~ '^\+?[0-9 ]{9,16}$'),
  notes text check (char_length(notes) <= 200),
  -- Name of the driver and the plate, given by the provider when accepting.
  driver text check (char_length(driver) <= 80),
  status text not null default 'waiting'
    check (status in ('waiting', 'confirmed', 'marked', 'completed', 'declined', 'cancelled', 'noShow', 'notDone')),
  reason text,
  created_at timestamptz not null default now(),
  answered_at timestamptz,
  completed_at timestamptz
);
create index ride_requests_offer_idx on public.ride_requests (offer_id, starts_at);
create index ride_requests_provider_idx on public.ride_requests (provider_id, starts_at);
create index ride_requests_user_idx on public.ride_requests (user_id, created_at);
create index ride_requests_from_idx on public.ride_requests (from_town);
create index ride_requests_to_idx on public.ride_requests (to_town);

alter table public.ride_offers enable row level security;
alter table public.ride_days_off enable row level security;
alter table public.ride_requests enable row level security;
revoke all on public.ride_offers, public.ride_days_off, public.ride_requests from anon, authenticated;
grant select on public.ride_offers to authenticated;
-- An admin sees rides without the pickup address and the phone number.
grant select (id, offer_id, provider_id, user_id, from_town, to_town, starts_at, people, seats, per_person, price_fils,
              driver, status, reason, created_at, answered_at, completed_at) on public.ride_requests to authenticated;
create policy "admin reads ride offers" on public.ride_offers for select to authenticated using ((select public.is_admin()));
create policy "admin reads rides" on public.ride_requests for select to authenticated using ((select public.is_admin()));

create trigger audit_ride_offers after insert or update or delete on public.ride_offers
  for each row execute function public.audit_row();

-- ── Helpers ─────────────────────────────────────────────────────────────────

create function public.need_driver() returns uuid
language plpgsql stable security definer set search_path = public as $$
begin
  if coalesce(public.my_approved_provider_type(), '') <> 'transport' then
    raise exception 'Only approved transport providers can do this.' using errcode = '42501';
  end if;
  return auth.uid();
end $$;

create function public.ride_open(r public.ride_requests) returns boolean
language sql stable set search_path = public as $$
  select r.status = 'waiting' and now() < least(r.created_at + interval '24 hours', r.starts_at);
$$;

-- Seats taken on one departure. A private vehicle is full once a ride is accepted.
create function public.ride_taken(p_offer uuid, p_starts timestamptz) returns integer
language sql stable security definer set search_path = public as $$
  select case when o.per_person then
      coalesce((select sum(r.people) from public.ride_requests r where r.offer_id = o.id and r.starts_at = p_starts
                 and (r.status in ('confirmed', 'marked', 'completed') or public.ride_open(r))), 0)::int
    when exists (select 1 from public.ride_requests r where r.offer_id = o.id and r.starts_at = p_starts
                  and r.status in ('confirmed', 'marked', 'completed')) then o.seats
    else 0 end
  from public.ride_offers o where o.id = p_offer;
$$;

create function public.ride_offer_json(o public.ride_offers) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('id', o.id, 'provider', p.business_name, 'from', o.from_town, 'to', o.to_town,
    'vehicle', o.vehicle, 'seats', o.seats, 'price_fils', o.price_fils, 'per_person', o.per_person, 'hour', o.hour,
    'pickup', coalesce(o.pickup, ''), 'includes', o.includes, 'days', to_jsonb(o.days),
    'state', case when o.review_status <> 'approved' then 'review' when o.paused then 'paused' else 'on' end,
    'review_status', o.review_status, 'review_note', o.review_note,
    'days_off', coalesce((select jsonb_agg(f.day) from public.ride_days_off f
        where f.provider_id = o.provider_id and f.day >= public.amman_day(now())), '[]'::jsonb),
    'taken', coalesce((select jsonb_agg(jsonb_build_object('day', public.amman_day(x.starts_at), 'n', public.ride_taken(o.id, x.starts_at)))
        from (select distinct starts_at from public.ride_requests r where r.offer_id = o.id and r.starts_at > now()) x), '[]'::jsonb))
  from public.service_providers p where p.id = o.provider_id;
$$;

create function public.ride_json(r public.ride_requests, p_for_provider boolean) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('id', r.id, 'offer', r.offer_id, 'from', r.from_town, 'to', r.to_town, 'start', r.starts_at,
    'provider', (select business_name from public.service_providers where id = r.provider_id),
    'people', r.people, 'seats', r.seats, 'per_person', r.per_person, 'price_fils', r.price_fils, 'status', r.status,
    'created_at', r.created_at, 'notes', r.notes, 'decline_reason', r.reason, 'driver', r.driver,
    'pickup', coalesce(r.pickup, ''),
    'phone', case when p_for_provider and r.status = 'waiting' then null else r.phone end,
    'passenger', case when p_for_provider then public.person_name(r.user_id) else '' end,
    'problem', case when p_for_provider then null else (select s.body from public.service_reports s
        where s.kind = 'ride' and s.ref_id = r.id and s.user_id = r.user_id) end);
$$;

-- ── Everyone ────────────────────────────────────────────────────────────────

create function public.ride_board() returns setof jsonb
language sql stable security definer set search_path = public as $$
  select public.ride_offer_json(o) from public.ride_offers o join public.service_providers p on p.id = o.provider_id
   where o.review_status = 'approved' and not o.paused and p.approval_status = 'approved' and p.provider_type = 'transport'
   order by o.created_at limit 300;
$$;

create function public.request_ride(p_offer uuid, p_day date, p_people integer, p_phone text,
                                    p_pickup text default null, p_notes text default null) returns uuid
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); o public.ride_offers; at timestamptz; new_id uuid;
begin
  select * into o from public.ride_offers where id = p_offer for update;
  if o.id is null or o.review_status <> 'approved' or o.paused or not public.is_provider_approved(o.provider_id) then
    raise exception 'This ride is not available now.' using errcode = '22023';
  end if;
  if o.provider_id = uid then raise exception 'This is your own offer.' using errcode = '22023'; end if;
  at := (p_day + make_interval(hours => o.hour)) at time zone 'Asia/Amman';
  if at is null or at <= now() or p_day > public.amman_day(now()) + 365 or not extract(isodow from p_day)::int = any (o.days)
     or exists (select 1 from public.ride_days_off f where f.provider_id = o.provider_id and f.day = p_day) then
    raise exception 'There is no ride on this date.' using errcode = '22023';
  end if;
  if p_people is null or p_people < 1 or public.ride_taken(o.id, at) + p_people > o.seats then
    raise exception 'There are not enough seats now.' using errcode = '22023';
  end if;
  if coalesce(btrim(p_phone), '') !~ '^\+?[0-9 ]{9,16}$' then raise exception 'Check the phone number.' using errcode = '22023'; end if;
  if not o.per_person and char_length(coalesce(btrim(p_pickup), '')) < 3 then
    raise exception 'Write where the driver should pick you up.' using errcode = '22023';
  end if;
  update public.ride_requests r set pickup = null, phone = null
   where r.status = 'waiting' and r.phone is not null and not public.ride_open(r);
  if exists (select 1 from public.ride_requests r where r.user_id = uid and r.offer_id = o.id and r.starts_at = at
              and (r.status = 'confirmed' or public.ride_open(r))) then
    raise exception 'You already asked for this ride.' using errcode = '22023';
  end if;
  if (select count(*) from public.ride_requests r where r.user_id = uid and public.ride_open(r)) >= 5 then
    raise exception 'Five of your requests are waiting for an answer already.' using errcode = '22023';
  end if;
  insert into public.ride_requests (offer_id, provider_id, user_id, from_town, to_town, starts_at, people, seats, per_person,
                                    price_fils, pickup, phone, notes)
  values (o.id, o.provider_id, uid, o.from_town, o.to_town, at, p_people, o.seats, o.per_person,
          o.price_fils * case when o.per_person then p_people else 1 end,
          case when o.per_person then o.pickup else btrim(p_pickup) end, btrim(p_phone), nullif(btrim(p_notes), ''))
  returning id into new_id;
  perform public.notify(o.provider_id, 'ride_request', 'New ride request', 'Answer within 24 hours.', jsonb_build_object('ride_id', new_id));
  return new_id;
exception when check_violation then
  raise exception 'Check the request.' using errcode = '22023';
end $$;

create function public.my_rides() returns setof jsonb
language sql stable security definer set search_path = public as $$
  select public.ride_json(r, false) from public.ride_requests r where r.user_id = auth.uid() order by r.starts_at desc limit 200;
$$;

create function public.cancel_ride(p_ride uuid) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); r public.ride_requests;
begin
  update public.ride_requests x set status = 'cancelled', pickup = null, phone = null
   where x.id = p_ride and x.user_id = uid and x.status in ('waiting', 'confirmed') and x.starts_at > now() returning * into r;
  if r.id is null then raise exception 'This ride cannot be cancelled.' using errcode = '22023'; end if;
  perform public.notify(r.provider_id, 'ride_cancelled', 'A ride was cancelled', null, jsonb_build_object('ride_id', r.id));
end $$;

create function public.confirm_ride(p_ride uuid) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user();
begin
  update public.ride_requests set status = 'completed', completed_at = now(), pickup = null, phone = null
   where id = p_ride and user_id = uid and status = 'marked';
  if not found then raise exception 'There is nothing to confirm.' using errcode = '22023'; end if;
end $$;

-- ── The provider ────────────────────────────────────────────────────────────

create function public.my_ride_offers() returns setof jsonb
language sql stable security definer set search_path = public as $$
  select public.ride_offer_json(o) from public.ride_offers o where o.provider_id = auth.uid() order by o.created_at;
$$;

create function public.provider_rides() returns setof jsonb
language sql stable security definer set search_path = public as $$
  select public.ride_json(r, true) from public.ride_requests r
   where r.provider_id = auth.uid() and r.status <> 'cancelled' order by r.starts_at desc limit 300;
$$;

create function public.my_ride_days_off() returns setof date
language sql stable security definer set search_path = public as $$
  select day from public.ride_days_off where provider_id = auth.uid() and day >= public.amman_day(now());
$$;

-- Always a new offer. A changed price is a new offer, so it is reviewed.
create function public.add_ride_offer(p_from text, p_to text, p_vehicle text, p_seats integer, p_price_fils integer,
    p_per_person boolean, p_hour integer, p_days integer[], p_pickup text default null, p_includes text default null) returns uuid
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_driver(); new_id uuid;
begin
  if (select count(*) from public.ride_offers where provider_id = uid and review_status = 'pending') >= 10 then
    raise exception 'Ten offers are waiting for review already.' using errcode = '22023';
  end if;
  insert into public.ride_offers (provider_id, from_town, to_town, vehicle, seats, price_fils, per_person, hour, days, pickup, includes)
  values (uid, p_from, p_to, p_vehicle, p_seats, p_price_fils, coalesce(p_per_person, false), p_hour, p_days,
          case when p_per_person then btrim(p_pickup) end, coalesce(btrim(p_includes), ''))
  returning id into new_id;
  return new_id;
exception when check_violation or not_null_violation or foreign_key_violation then
  raise exception 'Check the offer details.' using errcode = '22023';
end $$;

create function public.set_ride_offer_paused(p_offer uuid, p_paused boolean) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_driver();
begin
  update public.ride_offers set paused = p_paused where id = p_offer and provider_id = uid and review_status = 'approved';
  if not found then raise exception 'This offer is not approved yet.' using errcode = '22023'; end if;
end $$;

create function public.set_ride_day_off(p_day date, p_off boolean) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_driver();
begin
  if not p_off then
    delete from public.ride_days_off where provider_id = uid and day = p_day;
    return;
  end if;
  if p_day is null or p_day < public.amman_day(now()) then raise exception 'Choose a day that has not passed.' using errcode = '22023'; end if;
  if exists (select 1 from public.ride_requests r where r.provider_id = uid and r.status in ('confirmed', 'marked')
              and public.amman_day(r.starts_at) = p_day) then
    raise exception 'You accepted a ride for this day.' using errcode = '22023';
  end if;
  insert into public.ride_days_off (provider_id, day) values (uid, p_day) on conflict do nothing;
end $$;

create function public.answer_ride(p_ride uuid, p_accept boolean, p_driver text default null, p_reason text default null) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_driver(); r public.ride_requests;
begin
  -- One answer at a time per provider, so two rides cannot overlap.
  perform 1 from public.service_providers where id = uid for update;
  select * into r from public.ride_requests where id = p_ride and provider_id = uid for update;
  if r.id is null or p_accept is null or not public.ride_open(r) then
    raise exception 'This request is no longer open.' using errcode = '22023';
  end if;
  if p_accept then
    if char_length(coalesce(btrim(p_driver), '')) not between 3 and 80 then
      raise exception 'Write the name of the driver and the plate number.' using errcode = '22023';
    end if;
    if exists (select 1 from public.ride_requests x where x.provider_id = uid and x.id <> r.id
                and x.status in ('confirmed', 'marked')
                and x.starts_at > r.starts_at - interval '4 hours' and x.starts_at < r.starts_at + interval '4 hours'
                and not (r.per_person and x.offer_id = r.offer_id and x.starts_at = r.starts_at)) then
      raise exception 'You already have a ride at this time.' using errcode = '22023';
    end if;
  elsif char_length(coalesce(btrim(p_reason), '')) not between 2 and 200 then
    raise exception 'Say why.' using errcode = '22023';
  end if;
  update public.ride_requests set status = case when p_accept then 'confirmed' else 'declined' end, answered_at = now(),
    driver = case when p_accept then btrim(p_driver) end, reason = case when p_accept then null else btrim(p_reason) end,
    pickup = case when p_accept then pickup end, phone = case when p_accept then phone end
   where id = r.id;
  perform public.notify(r.user_id, case when p_accept then 'ride_accepted' else 'ride_declined' end,
    case when p_accept then 'Your ride is confirmed' else 'The provider could not take your ride' end,
    case when p_accept then btrim(p_driver) else btrim(p_reason) end, jsonb_build_object('ride_id', r.id));
end $$;

create function public.finish_ride(p_ride uuid, p_outcome text) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_driver(); r public.ride_requests;
begin
  if p_outcome is null or p_outcome not in ('done', 'noShow', 'couldNot') then
    raise exception 'Unknown answer.' using errcode = '22023';
  end if;
  select * into r from public.ride_requests where id = p_ride and provider_id = uid and status = 'confirmed' for update;
  if r.id is null then raise exception 'This ride is closed already.' using errcode = '22023'; end if;
  if now() < r.starts_at then raise exception 'You can do this after the ride time.' using errcode = '22023'; end if;
  update public.ride_requests set pickup = null, phone = null,
    status = case p_outcome when 'done' then 'marked' when 'noShow' then 'noShow' else 'notDone' end where id = r.id;
  perform public.notify(r.user_id, 'ride_finished',
    case p_outcome when 'done' then 'How was your ride?' when 'noShow' then 'The driver marked that you did not come'
                   else 'Your ride did not happen' end,
    case p_outcome when 'done' then 'Please confirm that it happened.' when 'noShow' then 'Not correct? Report a problem.' end,
    jsonb_build_object('ride_id', r.id));
end $$;

-- ── The admin ───────────────────────────────────────────────────────────────

create function public.review_ride_offer(p_offer uuid, p_decision text, p_note text default null) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_admin(); o public.ride_offers; note text := nullif(btrim(p_note), '');
begin
  if p_decision is null or p_decision not in ('approved', 'rejected') then raise exception 'Unknown decision.' using errcode = '22023'; end if;
  if p_decision = 'rejected' and note is null then raise exception 'Say why.' using errcode = '22023'; end if;
  update public.ride_offers set review_status = p_decision, review_note = note, reviewed_by = uid, reviewed_at = now()
   where id = p_offer returning * into o;
  if o.id is null then raise exception 'Offer not found.' using errcode = '22023'; end if;
  perform public.notify(o.provider_id, 'ride_offer_review',
    case p_decision when 'approved' then 'Your ride offer was approved' else 'Your ride offer was not approved' end,
    note, jsonb_build_object('offer_id', o.id, 'decision', p_decision));
end $$;

create or replace function public.took_part(p_kind text, p_ref uuid, p_user uuid) returns boolean
language plpgsql stable security definer set search_path = public as $$
begin
  return case p_kind
    when 'activity' then exists (select 1 from public.activity_joins where activity_id = p_ref and user_id = p_user and status = 'joined')
    when 'food' then exists (select 1 from public.food_orders where id = p_ref and user_id = p_user and status in ('accepted', 'cooked', 'onWay', 'delivered'))
    when 'ride' then exists (select 1 from public.ride_requests where id = p_ref and user_id = p_user and status in ('confirmed', 'marked', 'completed', 'noShow', 'notDone'))
    else false end;
end $$;

revoke all on function public.need_driver(), public.ride_open(public.ride_requests), public.ride_taken(uuid, timestamptz),
  public.ride_offer_json(public.ride_offers), public.ride_json(public.ride_requests, boolean) from public, anon, authenticated;
revoke all on function public.ride_board(), public.request_ride(uuid, date, integer, text, text, text), public.my_rides(),
  public.cancel_ride(uuid), public.confirm_ride(uuid), public.my_ride_offers(), public.provider_rides(), public.my_ride_days_off(),
  public.add_ride_offer(text, text, text, integer, integer, boolean, integer, integer[], text, text),
  public.set_ride_offer_paused(uuid, boolean), public.set_ride_day_off(date, boolean),
  public.answer_ride(uuid, boolean, text, text), public.finish_ride(uuid, text),
  public.review_ride_offer(uuid, text, text) from public, anon, authenticated;
grant execute on function public.ride_board() to anon, authenticated;
grant execute on function public.request_ride(uuid, date, integer, text, text, text), public.my_rides(),
  public.cancel_ride(uuid), public.confirm_ride(uuid), public.my_ride_offers(), public.provider_rides(), public.my_ride_days_off(),
  public.add_ride_offer(text, text, text, integer, integer, boolean, integer, integer[], text, text),
  public.set_ride_offer_paused(uuid, boolean), public.set_ride_day_off(date, boolean),
  public.answer_ride(uuid, boolean, text, text), public.finish_ride(uuid, text),
  public.review_ride_offer(uuid, text, text) to authenticated;
