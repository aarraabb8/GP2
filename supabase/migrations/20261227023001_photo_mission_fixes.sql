-- NOT APPLIED to the live database. Tested on a local copy only (27 Dec 2026).
--
-- 1. Six photo missions point at the wrong spot. The server accepts a photo within
-- radius_m (150 m), so somebody standing at the real place is refused:
--   royal-tombs 391 m off, high-place 275 m, monastery 208 m, um-fruth 6.5 km,
--   ajloun-forest 380 m, mujib-siq 436 m.
-- New values: OpenStreetMap, read 27 Dec 2026 (not checked on site). The app has
-- the same values in lib/features/missions/data/mission_catalog.dart.
--
-- 2. submit_discovery_visit() failed with "malformed array literal" for every
--    photo that gets a warning (mock location, impossible travel, reused session
--    and three more). The visit was never stored and stayed pending for ever,
--    instead of going to review. Six lines now add ::text; nothing else differs
--    from 20261216123045_discovery_missions.sql.
--
-- To undo: run the update with the old values in the comment of each line, and
-- create the function again from 20261216123045_discovery_missions.sql.

update public.discovery_points p
set latitude = v.lat, longitude = v.lng
from (values
  ('royal-tombs',         30.3276, 35.4493), -- node 2437205310 Urn Tomb.            Old: 30.3247, 35.4470
  ('high-place',          30.3215, 35.4470), -- way 40995686 High Place of Sacrifice. Old: 30.3193, 35.4483
  ('monastery-viewpoint', 30.3382, 35.4310), -- way 41032088 Ad Deir.                 Old: 30.3365, 35.4319
  ('um-fruth-arch',       29.4687, 35.4492), -- node 1025849115 Um Fruth.             Old: 29.5262, 35.4630
  ('ajloun-forest-trail', 32.3802, 35.7636), -- node 1095654602 reserve reception.    Old: 32.3797, 35.7676
  ('mujib-siq-entrance',  31.4671, 35.5731)  -- way 631863551 visitors centre.        Old: 31.4672, 35.5685
) as v (id, lat, lng)
where p.id = v.id;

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
  select * into v_existing from discovery_visits where visit_id = p_visit_id;
  if found then
    if v_existing.user_id <> v_user then
      return jsonb_build_object('status','rejected','reason','visit_id_conflict');
    end if;
    return jsonb_build_object('status', v_existing.status, 'reason', v_existing.reason,
                              'verified_at', v_existing.verified_at);
  end if;
  if (select count(*) from discovery_visits where user_id = v_user and received_at > now() - interval '1 hour') >= 30 then
    return jsonb_build_object('status','retry_later','reason','too_many_attempts');
  end if;
  select * into v_point from discovery_points where id = p_point_id and is_active;
  if not found then
    return jsonb_build_object('status','rejected','reason','unknown_point');
  end if;
  select * into v_existing from discovery_visits
   where user_id = v_user and point_id = p_point_id and status <> 'rejected'
   order by received_at limit 1;
  if found then
    return jsonb_build_object('status', v_existing.status, 'reason', 'already_submitted',
                              'verified_at', v_existing.verified_at, 'duplicate_of', v_existing.visit_id);
  end if;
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
  v_skew := p_client_now - now();
  if abs(extract(epoch from v_skew)) > 86400 then
    v_flags := v_flags || 'clock_skew'::text;
    v_skew := interval '0';
  end if;
  v_capture := p_captured_at - v_skew;
  if v_capture > now() + interval '5 minutes' then
    v_status := 'rejected'; v_reason := 'capture_in_future';
  elsif v_capture < now() - interval '30 days' then
    v_status := 'rejected'; v_reason := 'capture_too_old';
  end if;
  if v_obj.created_at < v_capture - interval '10 minutes' then
    v_flags := v_flags || 'photo_before_capture'::text;
  end if;
  if p_photo_bytes is not null and v_obj.size is not null and v_obj.size <> p_photo_bytes then
    v_flags := v_flags || 'photo_size_mismatch'::text;
  end if;
  v_dist := _haversine_m(p_lat, p_lng, v_point.latitude, v_point.longitude);
  if v_status is null then
    if p_accuracy is null or p_accuracy > v_point.max_accuracy_m then
      v_status := 'rejected'; v_reason := 'location_too_inaccurate';
    elsif v_dist > v_point.radius_m then
      v_status := 'rejected'; v_reason := 'too_far';
    end if;
  end if;
  if coalesce(p_is_mocked, false) then
    v_flags := v_flags || 'mock_location'::text;
  end if;
  if exists (select 1 from discovery_visits
              where user_id = v_user and capture_session_id = p_capture_session_id and point_id <> p_point_id) then
    v_flags := v_flags || 'session_reuse'::text;
  end if;
  select d.latitude, d.longitude, d.captured_at_server into v_prev
    from discovery_visits d
   where d.user_id = v_user and d.captured_at_server <= v_capture
   order by d.captured_at_server desc limit 1;
  if found and extract(epoch from (v_capture - v_prev.captured_at_server)) > 0 then
    if _haversine_m(p_lat, p_lng, v_prev.latitude, v_prev.longitude)
       / extract(epoch from (v_capture - v_prev.captured_at_server)) > 69.4 then
      v_flags := v_flags || 'impossible_travel'::text;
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
    return jsonb_build_object('status','retry_later','reason','concurrent_submit');
end;
$$;
