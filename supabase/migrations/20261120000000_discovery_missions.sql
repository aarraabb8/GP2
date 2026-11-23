-- =============================================================================
-- JordanSide · Offline Discovery Missions — schema proposal
-- =============================================================================
-- STATUS: NOT APPLIED. Prepared for review only. Apply AFTER
-- 20261119000000_digital_passport.sql (it references passport_regions,
-- passport_stamps, passport_check_ins and passport_user_stamps).
--
-- Purely additive and non-destructive:
--   * creates two tables, two functions, one private storage bucket and
--     row-level-security policies;
--   * WIDENS (never narrows) the passport_check_ins.method check to accept
--     'photo_mission';
--   * inserts two new catalogue stamps and the discovery points
--     (ON CONFLICT DO NOTHING). No existing row, column or policy is
--     dropped, altered destructively or deleted.
--
-- Rules (from the product brief):
--   * Only the server awards an official stamp. The app can't write to
--     discovery_visits or passport_user_stamps; submit_discovery_visit() is
--     the only way in, and it decides from evidence, not from the client.
--   * GPS alone is not proof. The server also checks: authenticated owner,
--     point validity, idempotent visit id, one live visit per point, the
--     uploaded photo object (owner, path, size, upload time), capture-time
--     plausibility against its own clock, mock-location flag, camera-session
--     reuse and impossible travel. Suspicious visits go to 'review' and stay
--     provisional; they are never silently approved.
--   * Mission photos are private: a private bucket, one folder per user,
--     owner-only read/insert/delete, no update, no public URL, no sharing.
--   * Location is stored once per visit for auditing the decision. There is
--     no tracking table.
-- =============================================================================

-- ---------------------------------------------------------------- catalogue
insert into public.passport_stamps (id, region_id, name_en, name_ar, theme, place_id) values
  ('royal-tombs', 'petra', 'Royal Tombs', 'الأضرحة الملكية', 'heritage', null),
  ('high-place', 'petra', 'High Place of Sacrifice', 'المذبح', 'nature', null)
on conflict (id) do nothing;

create table if not exists public.discovery_points (
  id             text primary key,
  region_id      text not null references public.passport_regions(id),
  stamp_id       text not null unique references public.passport_stamps(id),
  name_en        text not null,
  name_ar        text not null,
  mission_type   text not null check (mission_type in ('scenic','heritage','nature','hidden')),
  latitude       double precision not null check (latitude between -90 and 90),
  longitude      double precision not null check (longitude between -180 and 180),
  radius_m       int  not null default 150 check (radius_m between 25 and 1000),
  max_accuracy_m int  not null default 50  check (max_accuracy_m between 5 and 200),
  is_active      boolean not null default true
);

-- ---------------------------------------------------------------- user data
create table if not exists public.discovery_visits (
  visit_id            uuid primary key,                 -- client-generated idempotency key
  user_id             uuid not null references auth.users(id) on delete cascade,
  point_id            text not null references public.discovery_points(id),
  trip_id             text,                             -- device-local trip plan id (trips are not in Supabase yet)
  capture_session_id  uuid not null,
  captured_at         timestamptz not null,             -- device clock, as reported
  captured_at_server  timestamptz not null,             -- captured_at corrected by the measured clock skew
  clock_skew_s        int not null default 0,
  latitude            double precision not null,
  longitude           double precision not null,
  accuracy_m          double precision not null,
  distance_m          double precision not null,
  is_mocked           boolean not null default false,
  photo_path          text not null,
  photo_bytes         int,
  photo_sha256        text,
  status              text not null check (status in ('verifying','review','official','rejected')),
  reason              text,
  flags               text[] not null default '{}',
  received_at         timestamptz not null default now(),
  verified_at         timestamptz,
  reviewed_by         uuid references auth.users(id)
);
create index if not exists discovery_visits_user_time on public.discovery_visits (user_id, captured_at_server desc);
-- One live (non-rejected) visit per traveller and point: no duplicate stamps.
create unique index if not exists discovery_visits_one_live
  on public.discovery_visits (user_id, point_id) where status <> 'rejected';

-- Accept the new verification method in the passport audit log (widening only).
alter table public.passport_check_ins drop constraint if exists passport_check_ins_method_check;
alter table public.passport_check_ins add constraint passport_check_ins_method_check
  check (method in ('venue_qr','location','staff_code','photo_mission'));

-- ---------------------------------------------------------------- RLS
alter table public.discovery_points enable row level security;
alter table public.discovery_visits enable row level security;

create policy "discovery points readable" on public.discovery_points
  for select to anon, authenticated using (is_active);
-- Travellers can read their own visits only. No insert/update/delete policy:
-- writes happen exclusively inside the security-definer functions below.
create policy "own discovery visits" on public.discovery_visits
  for select to authenticated using (user_id = auth.uid());

-- ---------------------------------------------------------------- private photo bucket
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('mission-photos', 'mission-photos', false, 10485760, array['image/jpeg'])
on conflict (id) do nothing;

-- Objects live at '<auth.uid()>/<visit_id>.jpg'. Owner-only; no UPDATE policy,
-- so an uploaded photo can't be replaced after the fact.
create policy "mission photos: owner can upload" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'mission-photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "mission photos: owner can read" on storage.objects
  for select to authenticated
  using (bucket_id = 'mission-photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "mission photos: owner can delete" on storage.objects
  for delete to authenticated
  using (bucket_id = 'mission-photos' and (storage.foldername(name))[1] = auth.uid()::text);

-- ---------------------------------------------------------------- helpers
create or replace function public._haversine_m(lat1 double precision, lng1 double precision,
                                               lat2 double precision, lng2 double precision)
returns double precision language sql immutable as $$
  select 2 * 6371000 * asin(sqrt(
    power(sin(radians(lat2 - lat1) / 2), 2) +
    cos(radians(lat1)) * cos(radians(lat2)) * power(sin(radians(lng2 - lng1) / 2), 2)));
$$;

-- Awards the stamp (idempotent). Called only from the functions below.
create or replace function public._award_mission_stamp(p_user uuid, p_visit public.discovery_visits)
returns void language plpgsql security definer set search_path = public as $$
declare
  v_stamp text;
  v_check uuid;
begin
  select stamp_id into v_stamp from discovery_points where id = p_visit.point_id;
  if exists (select 1 from passport_user_stamps where user_id = p_user and stamp_id = v_stamp) then
    return;
  end if;
  insert into passport_check_ins (user_id, stamp_id, method, status, distance_m, accuracy_m)
  values (p_user, v_stamp, 'photo_mission', 'accepted', p_visit.distance_m::int, p_visit.accuracy_m::int)
  returning id into v_check;
  insert into passport_user_stamps (user_id, stamp_id, collected_at, check_in_id)
  values (p_user, v_stamp, coalesce(p_visit.captured_at_server, now()), v_check)
  on conflict do nothing;
end;
$$;
revoke all on function public._award_mission_stamp(uuid, public.discovery_visits) from public, anon, authenticated;

-- ---------------------------------------------------------------- submit + verify
create or replace function public.submit_discovery_visit(
  p_visit_id           uuid,
  p_point_id           text,
  p_trip_id            text,
  p_capture_session_id uuid,
  p_captured_at        timestamptz,
  p_client_now         timestamptz,
  p_lat                double precision,
  p_lng                double precision,
  p_accuracy           double precision,
  p_is_mocked          boolean,
  p_photo_path         text,
  p_photo_bytes        int,
  p_photo_sha256       text
) returns jsonb
language plpgsql
security definer
set search_path = public, storage
as $$
declare
  v_user      uuid := auth.uid();
  v_point     public.discovery_points%rowtype;
  v_existing  public.discovery_visits%rowtype;
  v_obj       record;
  v_skew      interval;
  v_capture   timestamptz;
  v_dist      double precision;
  v_flags     text[] := '{}';
  v_status    text;
  v_reason    text;
  v_prev      record;
  v_row       public.discovery_visits%rowtype;
begin
  if v_user is null then
    return jsonb_build_object('status','retry_later','reason','not_signed_in');
  end if;

  -- Idempotency: the same visit id always returns the recorded decision.
  select * into v_existing from discovery_visits where visit_id = p_visit_id;
  if found then
    if v_existing.user_id <> v_user then
      return jsonb_build_object('status','rejected','reason','visit_id_conflict');
    end if;
    return jsonb_build_object('status', v_existing.status, 'reason', v_existing.reason,
                              'verified_at', v_existing.verified_at);
  end if;

  -- Gentle rate limit: 30 submissions per hour per traveller.
  if (select count(*) from discovery_visits where user_id = v_user and received_at > now() - interval '1 hour') >= 30 then
    return jsonb_build_object('status','retry_later','reason','too_many_attempts');
  end if;

  select * into v_point from discovery_points where id = p_point_id and is_active;
  if not found then
    return jsonb_build_object('status','rejected','reason','unknown_point');
  end if;

  -- One live visit per point: report the existing decision instead of a duplicate.
  select * into v_existing from discovery_visits
   where user_id = v_user and point_id = p_point_id and status <> 'rejected'
   order by received_at limit 1;
  if found then
    return jsonb_build_object('status', v_existing.status, 'reason', 'already_submitted',
                              'verified_at', v_existing.verified_at, 'duplicate_of', v_existing.visit_id);
  end if;

  -- The photo must already be in the owner's private folder.
  if p_photo_path is null or split_part(p_photo_path, '/', 1) <> v_user::text then
    return jsonb_build_object('status','retry_upload','reason','bad_photo_path');
  end if;
  select o.created_at, (o.metadata->>'size')::bigint as size
    into v_obj
    from storage.objects o
   where o.bucket_id = 'mission-photos' and o.name = p_photo_path;
  if not found then
    return jsonb_build_object('status','retry_upload','reason','photo_missing');
  end if;

  -- Clock plausibility: correct the device time by the skew measured now.
  v_skew := p_client_now - now();
  if abs(extract(epoch from v_skew)) > 86400 then
    v_flags := v_flags || 'clock_skew';
    v_skew := interval '0';
  end if;
  v_capture := p_captured_at - v_skew;
  if v_capture > now() + interval '5 minutes' then
    v_status := 'rejected'; v_reason := 'capture_in_future';
  elsif v_capture < now() - interval '30 days' then
    v_status := 'rejected'; v_reason := 'capture_too_old';
  end if;
  -- A photo can't be uploaded before it was taken.
  if v_obj.created_at < v_capture - interval '10 minutes' then
    v_flags := v_flags || 'photo_before_capture';
  end if;
  if p_photo_bytes is not null and v_obj.size is not null and v_obj.size <> p_photo_bytes then
    v_flags := v_flags || 'photo_size_mismatch';
  end if;

  -- Location evidence, against the server's copy of the point.
  v_dist := _haversine_m(p_lat, p_lng, v_point.latitude, v_point.longitude);
  if v_status is null then
    if p_accuracy is null or p_accuracy > v_point.max_accuracy_m then
      v_status := 'rejected'; v_reason := 'location_too_inaccurate';
    elsif v_dist > v_point.radius_m then
      v_status := 'rejected'; v_reason := 'too_far';
    end if;
  end if;

  if coalesce(p_is_mocked, false) then
    v_flags := v_flags || 'mock_location';
  end if;

  -- The same camera session used at a different point.
  if exists (select 1 from discovery_visits
              where user_id = v_user and capture_session_id = p_capture_session_id and point_id <> p_point_id) then
    v_flags := v_flags || 'session_reuse';
  end if;

  -- Impossible travel: faster than 250 km/h from the nearest earlier visit.
  select d.latitude, d.longitude, d.captured_at_server into v_prev
    from discovery_visits d
   where d.user_id = v_user and d.captured_at_server <= v_capture
   order by d.captured_at_server desc limit 1;
  if found and extract(epoch from (v_capture - v_prev.captured_at_server)) > 0 then
    if _haversine_m(p_lat, p_lng, v_prev.latitude, v_prev.longitude)
       / extract(epoch from (v_capture - v_prev.captured_at_server)) > 69.4 then
      v_flags := v_flags || 'impossible_travel';
    end if;
  end if;

  if v_status is null then
    if array_length(v_flags, 1) is not null then
      v_status := 'review';
      v_reason := v_flags[1];
    else
      v_status := 'official';
    end if;
  end if;

  insert into discovery_visits (
    visit_id, user_id, point_id, trip_id, capture_session_id, captured_at, captured_at_server,
    clock_skew_s, latitude, longitude, accuracy_m, distance_m, is_mocked, photo_path,
    photo_bytes, photo_sha256, status, reason, flags, verified_at)
  values (
    p_visit_id, v_user, p_point_id, p_trip_id, p_capture_session_id, p_captured_at, v_capture,
    extract(epoch from v_skew)::int, p_lat, p_lng, p_accuracy, v_dist, coalesce(p_is_mocked, false), p_photo_path,
    p_photo_bytes, p_photo_sha256, v_status, v_reason, v_flags,
    case when v_status in ('official','rejected') then now() end)
  returning * into v_row;

  if v_status = 'official' then
    perform _award_mission_stamp(v_user, v_row);
  end if;

  return jsonb_build_object('status', v_status, 'reason', v_reason, 'verified_at', v_row.verified_at);
exception
  when unique_violation then
    -- A concurrent submission of the same visit or point won the race.
    return jsonb_build_object('status','retry_later','reason','concurrent_submit');
end;
$$;

revoke all on function public.submit_discovery_visit(uuid,text,text,uuid,timestamptz,timestamptz,double precision,double precision,double precision,boolean,text,int,text) from public, anon;
grant execute on function public.submit_discovery_visit(uuid,text,text,uuid,timestamptz,timestamptz,double precision,double precision,double precision,boolean,text,int,text) to authenticated;

-- ---------------------------------------------------------------- manual review (no client access)
-- JordanSide has no admin app yet. A reviewer with the service role (SQL
-- editor / a future admin tool) resolves visits flagged 'review'.
create or replace function public.review_discovery_visit(p_visit_id uuid, p_approve boolean, p_reason text default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  v_row public.discovery_visits%rowtype;
begin
  update discovery_visits
     set status = case when p_approve then 'official' else 'rejected' end,
         reason = coalesce(p_reason, reason),
         verified_at = now()
   where visit_id = p_visit_id and status = 'review'
  returning * into v_row;
  if not found then
    return jsonb_build_object('status','not_found_or_not_in_review');
  end if;
  if p_approve then
    perform _award_mission_stamp(v_row.user_id, v_row);
  end if;
  return jsonb_build_object('status', v_row.status);
end;
$$;
revoke all on function public.review_discovery_visit(uuid, boolean, text) from public, anon, authenticated;
grant execute on function public.review_discovery_visit(uuid, boolean, text) to service_role;

-- ---------------------------------------------------------------- seed (catalogue only)
-- Coordinates mirror lib/features/missions/data/mission_catalog.dart. They are
-- approximate public locations: survey every point on site before launch.
insert into public.discovery_points (id, region_id, stamp_id, name_en, name_ar, mission_type, latitude, longitude) values
  ('petra-siq-walk',      'petra',   'petra-siq',     'The Siq',                 'السيق',            'hidden',   30.3227, 35.4560),
  ('treasury-viewpoint',  'petra',   'treasury',      'Treasury Viewpoint',      'إطلالة الخزنة',    'scenic',   30.3222, 35.4516),
  ('royal-tombs',         'petra',   'royal-tombs',   'Royal Tombs',             'الأضرحة الملكية',  'heritage', 30.3247, 35.4470),
  ('high-place',          'petra',   'high-place',    'High Place of Sacrifice', 'المذبح',           'nature',   30.3193, 35.4483),
  ('monastery-viewpoint', 'petra',   'monastery',     'Monastery Viewpoint',     'إطلالة الدير',     'heritage', 30.3365, 35.4319),
  ('um-fruth-arch',       'wadirum', 'um-fruth',      'Um Fruth Arch',           'جسر أم فرث',       'nature',   29.5262, 35.4630),
  ('rum-village-camp',    'wadirum', 'rum-camp',      'Desert Camp',             'مخيم الصحراء',     'scenic',   29.5762, 35.4199),
  ('citadel-hill',        'amman',   'amman-citadel', 'Amman Citadel',           'جبل القلعة',       'heritage', 31.9545, 35.9349),
  ('roman-theatre-steps', 'amman',   'roman-theatre', 'Roman Theatre',           'المدرج الروماني',  'heritage', 31.9517, 35.9393),
  ('ajloun-castle-walls', 'ajloun',  'ajloun-castle', 'Ajloun Castle',           'قلعة عجلون',       'heritage', 32.3255, 35.7272),
  ('ajloun-forest-trail', 'ajloun',  'ajloun-forest', 'Ajloun Forest',           'غابات عجلون',      'nature',   32.3797, 35.7676),
  ('mujib-siq-entrance',  'deadsea', 'mujib-siq',     'Mujib Siq',               'سيق الموجب',       'nature',   31.4672, 35.5685)
on conflict (id) do nothing;
