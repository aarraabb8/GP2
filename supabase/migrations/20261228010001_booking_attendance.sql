-- NOT APPLIED to the live database. Tested on a local copy only (28 Dec 2026).
-- Needs everything up to 20261227130000. This is the attendance of K19.
--
-- Who came on a trip. Every confirmed booking gets a secret code of six
-- letters and numbers. Only the traveller can read it (as a QR code or as
-- text). The guide scans or types it when they meet, and only that makes the
-- booking "present". A guide cannot mark somebody as present without the code.
-- The guide can mark "did not come" after the start; a correct code later
-- replaces that.
--
-- What changes for things that exist: one line in points_ledger(). Trip points
-- (100 group, 150 private) are on again, but only for a booking whose guide
-- took the code, and only after the trip ended. Booking, cancelling, completing
-- and reviewing work as before.
--
-- To undo: run points_ledger() again from 20261227120000, then
--   drop function public.my_booking_code(uuid), public.check_in_booking(text),
--     public.mark_booking_absent(uuid, boolean), public.guide_attendance(),
--     public.booking_is_on(public.app_bookings);
--   drop table public.check_in_misses, public.booking_attendance, public.booking_codes;

create table public.booking_codes (
  booking_id uuid primary key references public.app_bookings(id) on delete cascade,
  code text not null unique check (code ~ '^[A-HJKMNP-Z2-9]{6}$'),
  created_at timestamptz not null default now()
);

create table public.booking_attendance (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null unique references public.app_bookings(id) on delete cascade,
  status text not null check (status in ('present', 'absent')),
  marked_by uuid references public.users(id) on delete set null,
  marked_at timestamptz not null default now()
);
create index booking_attendance_marked_by_idx on public.booking_attendance (marked_by);

-- Wrong codes of the last day, to stop guessing.
create table public.check_in_misses (
  id bigint generated always as identity primary key,
  guide_id uuid not null references public.users(id) on delete cascade,
  at timestamptz not null default now()
);
create index check_in_misses_guide_idx on public.check_in_misses (guide_id, at);

alter table public.booking_codes enable row level security;
alter table public.booking_attendance enable row level security;
alter table public.check_in_misses enable row level security;
revoke all on public.booking_codes, public.booking_attendance, public.check_in_misses from anon, authenticated;
-- The app uses the functions below. An admin reads the result, never a code.
grant select on public.booking_attendance to authenticated;
create policy "admin reads attendance" on public.booking_attendance for select to authenticated using ((select public.is_admin()));
create trigger audit_booking_attendance after insert or update or delete on public.booking_attendance
  for each row execute function public.audit_row();

-- ── Helpers ─────────────────────────────────────────────────────────────────

-- Accepted and not cancelled. A cancellation the admin rejected does not count.
create function public.booking_is_on(b public.app_bookings) returns boolean
language sql stable security definer set search_path = public as $$
  select b.status in ('confirmed', 'completed') and not exists (
    select 1 from public.booking_cancellations x where x.booking_id = b.id and x.status <> 'rejected');
$$;

-- ── The traveller ───────────────────────────────────────────────────────────

-- Null when there is nothing to show: the booking is not accepted, was
-- cancelled, or its guide has no account that could take the code.
create function public.my_booking_code(p_booking uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); b public.app_bookings; a public.booking_attendance; c text;
  letters constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; raw bytea;
begin
  select * into b from public.app_bookings where id = p_booking and user_id = uid;
  if b.id is null then raise exception 'Booking not found.' using errcode = '22023'; end if;
  if b.guide_id is null or not public.booking_is_on(b) then return null; end if;
  select code into c from public.booking_codes where booking_id = b.id;
  while c is null loop
    raw := decode(replace(gen_random_uuid()::text, '-', ''), 'hex');
    select string_agg(substr(letters, 1 + get_byte(raw, i) % length(letters), 1), '') into c from generate_series(0, 5) i;
    -- Two screens at once, or a code that exists already: read or try again.
    insert into public.booking_codes (booking_id, code) values (b.id, c) on conflict do nothing;
    select code into c from public.booking_codes where booking_id = b.id;
  end loop;
  select * into a from public.booking_attendance where booking_id = b.id;
  return jsonb_build_object('code', c, 'opens_at', b.starts_at - interval '2 hours',
    'closes_at', public.app_booking_ends_at(b) + interval '12 hours', 'status', a.status, 'marked_at', a.marked_at);
end $$;

-- ── The guide ───────────────────────────────────────────────────────────────

-- Guests of the caller's trips, from a day before the start until the check-in
-- closes. Never a code or a phone number.
create function public.guide_attendance() returns setof jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('booking', b.id, 'trip', b.trip_id, 'title_en', b.title_en, 'title_ar', b.title_ar,
      'start', b.starts_at, 'opens_at', b.starts_at - interval '2 hours',
      'closes_at', public.app_booking_ends_at(b) + interval '12 hours',
      'name', public.person_name(b.user_id), 'people', b.participants, 'status', a.status, 'marked_at', a.marked_at)
    from public.app_bookings b left join public.booking_attendance a on a.booking_id = b.id
   where b.guide_id = auth.uid() and public.booking_is_on(b)
     and now() between b.starts_at - interval '24 hours' and public.app_booking_ends_at(b) + interval '12 hours'
   order by b.starts_at, b.created_at;
$$;

-- Answers {result, ...} and does not raise for a wrong code, so that the wrong
-- try is really counted. result: ok, already, unknown, early, late, wait.
create function public.check_in_booking(p_code text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); b public.app_bookings; a public.booking_attendance; answer jsonb;
  c text := right(upper(regexp_replace(coalesce(p_code, ''), '[^A-Za-z0-9]', '', 'g')), 6);
begin
  delete from public.check_in_misses where guide_id = uid and at < now() - interval '1 day';
  if (select count(*) from public.check_in_misses where guide_id = uid and at > now() - interval '1 hour') >= 20 then
    return jsonb_build_object('result', 'wait');
  end if;
  select x.* into b from public.booking_codes k join public.app_bookings x on x.id = k.booking_id
   where k.code = c and x.guide_id = uid for update of x;
  if b.id is null or not public.booking_is_on(b) then
    insert into public.check_in_misses (guide_id) values (uid);
    return jsonb_build_object('result', 'unknown');
  end if;
  answer := jsonb_build_object('booking', b.id, 'name', public.person_name(b.user_id), 'people', b.participants,
    'title_en', b.title_en, 'title_ar', b.title_ar, 'opens_at', b.starts_at - interval '2 hours');
  if now() < b.starts_at - interval '2 hours' then return answer || '{"result": "early"}'; end if;
  if now() > public.app_booking_ends_at(b) + interval '12 hours' then return answer || '{"result": "late"}'; end if;
  select * into a from public.booking_attendance where booking_id = b.id;
  if a.status = 'present' then return answer || '{"result": "already"}'; end if;
  insert into public.booking_attendance (booking_id, status, marked_by) values (b.id, 'present', uid)
  on conflict (booking_id) do update set status = 'present', marked_by = uid, marked_at = now();
  perform public.notify(b.user_id, 'checked_in', 'You are checked in', coalesce(b.title_en, 'Your trip'),
    jsonb_build_object('booking_id', b.id));
  return answer || '{"result": "ok"}';
end $$;

-- "Did not come", and taking that back. Nobody is marked present here.
create function public.mark_booking_absent(p_booking uuid, p_absent boolean) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); b public.app_bookings;
begin
  select * into b from public.app_bookings where id = p_booking and guide_id = uid for update;
  if b.id is null or not public.booking_is_on(b) then raise exception 'Booking not found.' using errcode = '22023'; end if;
  if now() < b.starts_at then raise exception 'You can do this once the trip starts.' using errcode = '22023'; end if;
  if now() > public.app_booking_ends_at(b) + interval '12 hours' then
    raise exception 'It is too late to change this.' using errcode = '22023';
  end if;
  if exists (select 1 from public.booking_attendance where booking_id = b.id and status = 'present') then
    raise exception 'This person checked in already.' using errcode = '22023';
  end if;
  if coalesce(p_absent, false) then
    insert into public.booking_attendance (booking_id, status, marked_by) values (b.id, 'absent', uid) on conflict (booking_id) do nothing;
  else
    delete from public.booking_attendance where booking_id = b.id and status = 'absent';
  end if;
end $$;

-- ── Points ──────────────────────────────────────────────────────────────────

-- The function of 20261227120000 with one change, the first "select 'trip:'".
create or replace function public.points_ledger(p_user uuid)
returns table (id text, kind text, points integer, at timestamptz, title_en text, title_ar text)
language sql stable security definer set search_path = public as $$
  with st as (
    select s.stamp_id, s.collected_at, c.region_id, c.theme, c.name_en, c.name_ar, r.name_en as region_en, r.name_ar as region_ar,
           row_number() over (order by s.collected_at, s.stamp_id) as n,
           row_number() over (partition by c.region_id order by s.collected_at, s.stamp_id) as in_region,
           row_number() over (partition by c.theme order by s.collected_at, s.stamp_id) as in_kind,
           (select count(*) from public.passport_stamps x where x.region_id = c.region_id) as region_size
      from public.passport_user_stamps s
      join public.passport_stamps c on c.id = s.stamp_id
      join public.passport_regions r on r.id = c.region_id
     where s.user_id = p_user),
  firsts as (
    select st.*, row_number() over (partition by (in_region = 1) order by n) as region_no,
           row_number() over (partition by (in_kind = 1) order by n) as kind_no from st)
  select 'trip:' || b.id, case b.model when 'private_guide' then 'privateGuide' else 'groupTrip' end,
         case b.model when 'private_guide' then 150 else 100 end, public.app_booking_ends_at(b), b.title_en, b.title_ar
    from public.app_bookings b join public.booking_attendance h on h.booking_id = b.id and h.status = 'present'
   where b.user_id = p_user and public.booking_is_on(b) and public.app_booking_ends_at(b) < now()
  union all
  select 'ride:' || r.id, 'ride', 50, coalesce(r.completed_at, r.starts_at),
         'Ride, ' || f.name_en || ' to ' || t.name_en, 'مشوار ' || f.name_ar || ' إلى ' || t.name_ar
    from public.ride_requests r join public.towns f on f.id = r.from_town join public.towns t on t.id = r.to_town
   where r.user_id = p_user and r.status = 'completed'
  union all
  select 'activity:' || a.id, 'activity', 50, coalesce(j.marked_at, a.starts_at), a.title, a.title
    from public.activity_joins j join public.activities a on a.id = j.activity_id
   where j.user_id = p_user and j.status = 'joined' and j.attended and a.status = 'approved'
  union all
  select 'stamp:' || stamp_id, 'stamp', 10, collected_at, name_en, name_ar from st
  union all
  select 'firstInRegion:' || region_id, 'firstInRegion', 10, collected_at, region_en, region_ar from st where in_region = 1
  union all
  select 'regionComplete:' || region_id, 'regionComplete', 15, collected_at, region_en, region_ar from st where in_region = region_size
  union all
  select 'challenge:first-steps', 'challenge', 20, collected_at, 'First steps', 'الخطوات الأولى' from st where n = 2
  union all
  select 'challenge:beyond-one-city', 'challenge', 30, collected_at, 'Beyond one city', 'أبعد من مدينة واحدة'
    from firsts where in_region = 1 and region_no = 3
  union all
  select 'challenge:many-sides', 'challenge', 30, collected_at, 'Many sides of Jordan', 'وجوه الأردن المتعددة'
    from firsts where in_kind = 1 and kind_no = 3
  union all
  select 'spent:' || v.id, 'spent', -v.cost, v.taken_at, w.title_en, w.title_ar
    from public.reward_vouchers v join public.rewards w on w.id = v.reward_id where v.user_id = p_user;
$$;


revoke all on function public.booking_is_on(public.app_bookings), public.points_ledger(uuid) from public, anon, authenticated;
revoke all on function public.my_booking_code(uuid), public.guide_attendance(), public.check_in_booking(text),
  public.mark_booking_absent(uuid, boolean) from public, anon, authenticated;
grant execute on function public.my_booking_code(uuid), public.guide_attendance(), public.check_in_booking(text),
  public.mark_booking_absent(uuid, boolean) to authenticated;
