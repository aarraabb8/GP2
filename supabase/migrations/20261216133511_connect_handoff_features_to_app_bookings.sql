-- Decision 16 Dec 2026: app_bookings (Design B) is the only booking table.
-- Reviews, complaints, notifications, ranking and guide approval (Design A) now work on it.

-- 1. Link catalogue guides (names inside the app) to real approved guide accounts.
create table if not exists public.catalogue_guides (
  guide_key text primary key,
  guide_id uuid not null references public.guides(id) on delete cascade,
  linked_by uuid references auth.users(id) on delete set null,
  linked_at timestamptz not null default now()
);
alter table public.catalogue_guides enable row level security;
revoke all on public.catalogue_guides from anon;
drop policy if exists "admin manages catalogue links" on public.catalogue_guides;
create policy "admin manages catalogue links" on public.catalogue_guides
  for all using (public.is_admin()) with check (public.is_admin());
drop policy if exists "guide reads own catalogue link" on public.catalogue_guides;
create policy "guide reads own catalogue link" on public.catalogue_guides
  for select using (guide_id = auth.uid());

-- 2. app_bookings knows the real guide account and the guide's answer.
alter table public.app_bookings
  add column if not exists guide_id uuid references auth.users(id) on delete set null,
  add column if not exists responded_at timestamptz,
  add column if not exists decline_reason text;
create index if not exists app_bookings_guide_id_idx on public.app_bookings (guide_id);

create or replace function public.app_bookings_set_guide()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.model = 'group_trip' then
    select guide_id into new.guide_id from public.group_trips where id = new.trip_id;
  else
    select guide_id into new.guide_id from public.catalogue_guides where guide_key = new.guide_key;
  end if;
  return new;
end $$;
revoke execute on function public.app_bookings_set_guide() from public, anon, authenticated;
drop trigger if exists app_bookings_set_guide on public.app_bookings;
create trigger app_bookings_set_guide before insert on public.app_bookings
  for each row execute function public.app_bookings_set_guide();

update public.app_bookings b set guide_id = t.guide_id
  from public.group_trips t where b.model = 'group_trip' and t.id = b.trip_id and b.guide_id is null;
update public.app_bookings b set guide_id = c.guide_id
  from public.catalogue_guides c where b.model = 'private_guide' and c.guide_key = b.guide_key and b.guide_id is null;

drop policy if exists "guides read requests addressed to them" on public.app_bookings;
create policy "guides read requests addressed to them" on public.app_bookings
  for select using (guide_id = auth.uid());

-- When a booking ends (group trip end, or end of the day in Amman for a private guide).
create or replace function public.app_booking_ends_at(b public.app_bookings)
returns timestamptz language sql stable security definer set search_path = public as $$
  select coalesce(
    (select t.ends_at from public.group_trips t where t.id = b.trip_id),
    (((b.starts_at at time zone 'Asia/Amman')::date + 1)::timestamp at time zone 'Asia/Amman'));
$$;
revoke execute on function public.app_booking_ends_at(public.app_bookings) from public, anon;

-- Admin links a catalogue guide name to an approved guide account.
create or replace function public.link_catalogue_guide(p_guide_key text, p_guide_id uuid)
returns int language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if not public.is_admin() then raise exception 'not_allowed'; end if;
  if coalesce(btrim(p_guide_key), '') = '' then raise exception 'guide_key_required'; end if;
  if not exists (select 1 from public.guides where id = p_guide_id and approval_status = 'approved') then
    raise exception 'guide_not_approved';
  end if;
  insert into public.catalogue_guides (guide_key, guide_id, linked_by)
  values (p_guide_key, p_guide_id, auth.uid())
  on conflict (guide_key) do update set guide_id = excluded.guide_id, linked_by = excluded.linked_by, linked_at = now();
  update public.app_bookings set guide_id = p_guide_id
   where model = 'private_guide' and guide_key = p_guide_key
     and status in ('awaiting_guide', 'pending', 'confirmed');
  get diagnostics n = row_count;
  return n;
end $$;
revoke execute on function public.link_catalogue_guide(text, uuid) from public, anon;
grant execute on function public.link_catalogue_guide(text, uuid) to authenticated;

-- 3. Only approved (not suspended) guides create trips; suspended guides' trips disappear.
drop policy if exists "guides insert own trips" on public.group_trips;
create policy "approved guides insert own trips" on public.group_trips
  for insert with check (guide_id = auth.uid() and public.is_approved_guide());

drop policy if exists "approved published trips are public" on public.group_trips;
create policy "approved published trips are public" on public.group_trips
  for select using (
    (published and review_status = 'approved'
      and exists (select 1 from public.guides g where g.id = group_trips.guide_id and g.approval_status = 'approved'))
    or guide_id = auth.uid()
    or public.is_admin()
  );

create or replace function public.book_group_trip(p_trip_id uuid, p_seats integer, p_service_ids text[], p_notes text)
returns jsonb language plpgsql security definer set search_path = public as $function$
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

-- 4. Guide answers a private guide request (same name and inputs as the handoff function).
create or replace function public.respond_to_booking(p_booking_id uuid, p_accept boolean, p_reason text default null)
returns void language plpgsql security definer set search_path = public as $$
declare b public.app_bookings; hrs int;
begin
  if auth.uid() is null then raise exception 'Login required' using errcode = '42501'; end if;
  select * into b from public.app_bookings where id = p_booking_id and guide_id = auth.uid() for update;
  if not found then raise exception 'Booking not found' using errcode = '22023'; end if;
  if b.model <> 'private_guide' or b.status <> 'awaiting_guide' then
    raise exception 'This booking was already answered' using errcode = '22023';
  end if;
  select private_request_response_hours into hrs from public.booking_settings where id = 1;
  if hrs is not null and b.created_at + make_interval(hours => hrs) < now() then
    raise exception 'The response window has expired' using errcode = '22023';
  end if;
  if exists (select 1 from public.booking_cancellations where booking_id = b.id) then
    raise exception 'The tourist cancelled this request' using errcode = '22023';
  end if;
  if p_accept then
    update public.app_bookings set status = 'confirmed', responded_at = now() where id = b.id;
  else
    update public.app_bookings set status = 'declined', responded_at = now(),
           decline_reason = nullif(btrim(p_reason), '') where id = b.id;
  end if;
end $$;

-- 5. Notifications for app bookings.
create or replace function public.trg_app_booking_notify()
returns trigger language plpgsql security definer set search_path = public as $$
declare d jsonb; ttl text := coalesce(new.title_en, 'Your trip');
  tourist uuid := (select id from public.users where id = new.user_id);
  guide uuid := (select id from public.users where id = new.guide_id);
begin
  d := jsonb_build_object('booking_id', new.id, 'trip_id', new.trip_id, 'model', new.model);
  if tg_op = 'INSERT' then
    if new.model = 'private_guide' then
      perform public.notify(guide, 'booking_requested', 'New private guide request',
        ttl || ' needs your answer.', d);
    else
      perform public.notify(guide, 'booking_new', 'New booking',
        new.participants || ' seat(s) booked on ' || ttl || '.', d);
    end if;
  elsif new.status is distinct from old.status then
    if new.status = 'confirmed' and old.status = 'awaiting_guide' then
      perform public.notify(tourist, 'booking_confirmed', 'Booking confirmed', ttl || ' was accepted by the guide.', d);
    elsif new.status = 'declined' then
      perform public.notify(tourist, 'booking_declined', 'Booking declined',
        ttl || ' was not accepted. ' || coalesce(new.decline_reason, ''), d);
    elsif new.status = 'cancelled' then
      perform public.notify(guide, 'booking_cancelled', 'Booking cancelled', ttl || ' was cancelled.', d);
      perform public.notify(tourist, 'booking_cancelled', 'Booking cancelled', ttl || ' was cancelled.', d);
    elsif new.status = 'completed' then
      perform public.notify(tourist, 'review_prompt', 'How was your trip?',
        'Rate your guide, destination, transport and food for ' || ttl || '.', d);
    end if;
  end if;
  return null;
end $$;
revoke execute on function public.trg_app_booking_notify() from public, anon, authenticated;
drop trigger if exists app_bookings_notify on public.app_bookings;
create trigger app_bookings_notify after insert or update of status on public.app_bookings
  for each row execute function public.trg_app_booking_notify();

-- 6. Scheduled job (every 10 min, same name): expire unanswered requests, complete finished bookings.
create or replace function public.run_booking_maintenance()
returns jsonb language plpgsql security definer set search_path = public as $$
declare hrs int; n_expired int; n_finished int; gid uuid;
begin
  select private_request_response_hours into hrs from public.booking_settings where id = 1;
  update public.app_bookings
     set status = 'declined', decline_reason = 'The guide did not answer in time.'
   where status = 'awaiting_guide' and hrs is not null
     and created_at + make_interval(hours => hrs) < now();
  get diagnostics n_expired = row_count;

  with c as (
    update public.app_bookings b set status = 'completed'
     where b.status = 'confirmed' and public.app_booking_ends_at(b) < now()
       and not exists (select 1 from public.booking_cancellations x where x.booking_id = b.id)
    returning b.guide_id)
  select count(*) into n_finished from c;

  for gid in select distinct b.guide_id from public.app_bookings b
              join public.guides g on g.id = b.guide_id
             where b.status = 'completed' loop
    perform public.recalc_guide_ranking(gid);
  end loop;
  return jsonb_build_object('expired', n_expired, 'completed', n_finished);
end $$;

-- 7. Ranking trend counts completed app bookings.
create or replace function public.recalc_guide_ranking(p_guide uuid)
returns void language plpgsql security definer set search_path = public as $$
declare
  g public.guides;
  base numeric := public.setting('rank_base');
  lang numeric; svc numeric; rating numeric; trend numeric; total numeric;
  n_lang int; n_done int;
begin
  select * into g from public.guides where id = p_guide;
  if not found then return; end if;
  if g.approval_status <> 'approved' then
    delete from public.guide_ranking where guide_id = p_guide;
    update public.guides set top_guide_status = false where id = p_guide and top_guide_status;
    return;
  end if;
  select count(distinct lower(trim(x))) into n_lang
    from unnest(coalesce(g.languages, '{}'::text[])) x
   where trim(x) <> '' and lower(trim(x)) not in ('arabic', 'العربية');
  lang := least(n_lang, public.setting('rank_language_cap')::int) * public.setting('rank_language_points');
  svc := (case when g.offers_food then public.setting('rank_food_points') else 0 end)
       + (case when g.offers_transport then public.setting('rank_transport_points') else 0 end);
  rating := round(coalesce(g.average_rating, 0) * public.setting('rank_rating_multiplier'), 2);
  select count(*) into n_done from public.app_bookings b
   where b.guide_id = p_guide and b.status = 'completed'
     and b.starts_at >= now() - make_interval(days => public.setting('rank_trend_days')::int);
  trend := least(n_done * public.setting('rank_trend_points'), public.setting('rank_trend_cap'));
  total := base + lang + svc + rating + trend;
  insert into public.guide_ranking (guide_id, base_score, language_bonus, service_bonus, rating_score,
     trend_score, total_score, is_top_guide, updated_at)
  values (p_guide, base, lang, svc, rating, trend, total, total >= public.setting('rank_top_threshold'), now())
  on conflict (guide_id) do update
    set base_score = excluded.base_score, language_bonus = excluded.language_bonus,
        service_bonus = excluded.service_bonus, rating_score = excluded.rating_score,
        trend_score = excluded.trend_score, total_score = excluded.total_score,
        is_top_guide = excluded.is_top_guide, updated_at = now();
  update public.guides set top_guide_status = (total >= public.setting('rank_top_threshold'))
   where id = p_guide and top_guide_status is distinct from (total >= public.setting('rank_top_threshold'));
end $$;

-- 8. Reviews point at app_bookings.
alter table public.reviews drop constraint if exists reviews_booking_id_fkey;
alter table public.reviews add constraint reviews_booking_id_fkey
  foreign key (booking_id) references public.app_bookings(id) on delete cascade;
alter table public.reviews alter column guide_id drop not null;
alter table public.reviews add column if not exists destination_name text;

create or replace function public.submit_review(p_booking_id uuid, p_guide_rating integer default null,
  p_destination_rating integer default null, p_transport_rating integer default null, p_food_rating integer default null,
  p_guide_comment text default null, p_destination_comment text default null,
  p_transport_comment text default null, p_food_comment text default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare b public.app_bookings; gid uuid; did uuid; rid uuid;
begin
  if auth.uid() is null then raise exception 'Login required' using errcode = '42501'; end if;
  select * into b from public.app_bookings where id = p_booking_id and user_id = auth.uid() for update;
  if not found then raise exception 'Booking not found' using errcode = '22023'; end if;
  if b.status <> 'completed' then
    raise exception 'You can review a trip only after it is completed' using errcode = '22023';
  end if;
  if exists (select 1 from public.reviews where booking_id = b.id) then
    raise exception 'This trip was already reviewed' using errcode = '22023';
  end if;
  if p_guide_rating is null and p_destination_rating is null and p_transport_rating is null and p_food_rating is null then
    raise exception 'Give at least one rating' using errcode = '22023';
  end if;
  if coalesce(p_guide_rating, 1) not between 1 and 5 or coalesce(p_destination_rating, 1) not between 1 and 5
     or coalesce(p_transport_rating, 1) not between 1 and 5 or coalesce(p_food_rating, 1) not between 1 and 5 then
    raise exception 'Ratings must be from 1 to 5' using errcode = '22023';
  end if;
  p_guide_comment := nullif(trim(p_guide_comment), '');
  p_destination_comment := nullif(trim(p_destination_comment), '');
  p_transport_comment := nullif(trim(p_transport_comment), '');
  p_food_comment := nullif(trim(p_food_comment), '');
  if (p_guide_comment is not null and p_guide_rating is null)
     or (p_destination_comment is not null and p_destination_rating is null)
     or (p_transport_comment is not null and p_transport_rating is null)
     or (p_food_comment is not null and p_food_rating is null) then
    raise exception 'A comment needs its rating' using errcode = '22023';
  end if;
  if length(coalesce(p_guide_comment, '')) > 1000 or length(coalesce(p_destination_comment, '')) > 1000
     or length(coalesce(p_transport_comment, '')) > 1000 or length(coalesce(p_food_comment, '')) > 1000 then
    raise exception 'Comments can be up to 1000 characters' using errcode = '22023';
  end if;

  select id into gid from public.guides where id = b.guide_id;
  if p_guide_rating is not null and gid is null then
    raise exception 'This guide has no account yet, so the guide cannot be rated' using errcode = '22023';
  end if;
  if p_transport_rating is not null and not exists
     (select 1 from jsonb_array_elements(b.services) s where s->>'kind' = 'transport') then
    raise exception 'This trip had no transport to rate' using errcode = '22023';
  end if;
  if p_food_rating is not null and not exists
     (select 1 from jsonb_array_elements(b.services) s where s->>'kind' = 'food') then
    raise exception 'This trip had no food to rate' using errcode = '22023';
  end if;
  select id into did from public.destinations where lower(title) = lower(b.destination_en) limit 1;

  insert into public.reviews (booking_id, tourist_id, guide_id, destination_id, destination_name,
     guide_rating, destination_rating, transport_rating, food_rating,
     guide_comment, destination_comment, transport_comment, food_comment)
  values (b.id, b.user_id, gid, did, b.destination_en,
     p_guide_rating, p_destination_rating, p_transport_rating, p_food_rating,
     p_guide_comment, p_destination_comment, p_transport_comment, p_food_comment)
  returning id into rid;
  perform public.recalc_review_ratings(gid, did, null, null);
  if gid is not null then perform public.recalc_guide_ranking(gid); end if;
  return rid;
end $$;

-- 9. Complaints point at app_bookings.
alter table public.complaints drop constraint if exists complaints_booking_id_fkey;
alter table public.complaints add constraint complaints_booking_id_fkey
  foreign key (booking_id) references public.app_bookings(id) on delete cascade;
alter table public.complaints alter column target_id drop not null;

create or replace function public.file_complaint(p_booking_id uuid, p_target_type text, p_description text,
  p_evidence text[] default '{}'::text[])
returns uuid language plpgsql security definer set search_path = public as $$
declare
  b public.app_bookings; target uuid; cid uuid; adm record; n_open int; n1 int; desc_t text; ev text;
  win_h int := public.setting('complaint_window_hours')::int;
  adm_h int := public.setting('complaint_admin_hours')::int;
  thr int := public.setting('complaint_suspend_threshold')::int;
begin
  if auth.uid() is null then raise exception 'Login required' using errcode = '42501'; end if;
  select * into b from public.app_bookings where id = p_booking_id and user_id = auth.uid();
  if not found then raise exception 'Booking not found' using errcode = '22023'; end if;
  if b.status not in ('confirmed', 'completed') then
    raise exception 'You can complain only about a confirmed or completed trip' using errcode = '22023';
  end if;
  if b.starts_at > now() then raise exception 'The trip has not started yet' using errcode = '22023'; end if;
  if now() > public.app_booking_ends_at(b) + make_interval(hours => win_h) then
    raise exception 'The % hour complaint window has passed', win_h using errcode = '22023';
  end if;
  if p_target_type is null or p_target_type not in ('guide', 'transport', 'food') then
    raise exception 'Choose guide, transport or food' using errcode = '22023';
  end if;
  if p_target_type = 'guide' then
    target := b.guide_id;
  elsif not exists (select 1 from jsonb_array_elements(b.services) s where s->>'kind' = p_target_type) then
    raise exception 'This trip had no % service', p_target_type using errcode = '22023';
  end if;
  desc_t := trim(coalesce(p_description, ''));
  if length(desc_t) < 10 or length(desc_t) > 2000 then
    raise exception 'Describe the problem in 10 to 2000 characters' using errcode = '22023';
  end if;
  if cardinality(coalesce(p_evidence, '{}'::text[])) > 5 then
    raise exception 'You can attach up to 5 photos' using errcode = '22023';
  end if;
  foreach ev in array coalesce(p_evidence, '{}'::text[]) loop
    if left(ev, length(auth.uid()::text) + 1) <> auth.uid()::text || '/' then
      raise exception 'Invalid evidence file' using errcode = '22023';
    end if;
  end loop;
  begin
    insert into public.complaints (booking_id, tourist_id, target_type, target_id, description, evidence)
    values (b.id, auth.uid(), p_target_type, target, desc_t, coalesce(p_evidence, '{}'::text[]))
    returning id into cid;
  exception when unique_violation then
    raise exception 'You already filed a complaint about this provider for this trip' using errcode = '22023';
  end;
  for adm in select id from public.users where role = 'admin' loop
    perform public.notify(adm.id, 'new_complaint', 'New complaint',
      'A tourist filed a complaint about a ' || p_target_type || ' on ' || coalesce(b.title_en, 'a trip')
        || '. Review it within ' || adm_h || ' hours.',
      jsonb_build_object('complaint_id', cid, 'booking_id', b.id, 'target_id', target, 'target_type', p_target_type));
  end loop;
  if target is not null then
    select count(*) into n_open from public.complaints where target_id = target and status = 'open';
    if n_open >= thr then
      update public.guides set approval_status = 'suspended' where id = target and approval_status = 'approved';
      get diagnostics n1 = row_count;
      if n1 > 0 then
        perform public.notify(target, 'account_suspended', 'Account suspended',
          'Your account was suspended because of unresolved complaints. Please contact support.',
          jsonb_build_object('reason', 'complaints'));
        for adm in select id from public.users where role = 'admin' loop
          perform public.notify(adm.id, 'provider_suspended', 'Account suspended automatically',
            'An account reached ' || thr || ' unresolved complaints and was suspended. Review it.',
            jsonb_build_object('target_id', target, 'open_complaints', n_open));
        end loop;
      end if;
    end if;
  end if;
  return cid;
end $$;

create or replace function public.resolve_complaint(p_complaint_id uuid, p_resolution text,
  p_refund_percent integer default null, p_note text default null)
returns void language plpgsql security definer set search_path = public as $$
declare
  c public.complaints; b public.app_bookings; pct int; amount numeric;
  note_t text := nullif(trim(coalesce(p_note, '')), ''); msg text; ttl text;
begin
  if not public.is_admin() then raise exception 'Only admins can resolve complaints' using errcode = '42501'; end if;
  select * into c from public.complaints where id = p_complaint_id for update;
  if not found then raise exception 'Complaint not found' using errcode = '22023'; end if;
  if c.status <> 'open' then raise exception 'This complaint was already resolved' using errcode = '22023'; end if;
  if p_resolution = 'full_refund' then pct := 100;
  elsif p_resolution = 'partial_refund' then
    if p_refund_percent is null or p_refund_percent < 1 or p_refund_percent > 99 then
      raise exception 'A partial refund needs a percent from 1 to 99' using errcode = '22023';
    end if;
    pct := p_refund_percent;
  elsif p_resolution = 'no_refund' then
    if note_t is null then raise exception 'A note is required when no refund is given' using errcode = '22023'; end if;
    pct := 0;
  else raise exception 'Choose full_refund, partial_refund or no_refund' using errcode = '22023';
  end if;
  select * into b from public.app_bookings where id = c.booking_id;
  amount := round(b.amount_fils * pct / 100.0 / 1000.0, 3);  -- JOD
  ttl := coalesce(b.title_en, 'your trip');
  update public.complaints set status = 'resolved', resolution = p_resolution, resolution_note = note_t,
         refund_percent = pct, refund_amount = amount, resolved_by = auth.uid(), resolved_at = now()
   where id = c.id;
  msg := case p_resolution
    when 'full_refund' then 'Your complaint about ' || ttl || ' was upheld. You get a full refund.'
    when 'partial_refund' then 'Your complaint about ' || ttl || ' was upheld. You get a ' || pct || ' percent refund.'
    else 'Your complaint about ' || ttl || ' was reviewed. No refund was issued.' end;
  if note_t is not null then msg := msg || ' Note: ' || note_t; end if;
  perform public.notify(c.tourist_id, 'complaint_resolved', 'Complaint resolved', msg,
    jsonb_build_object('complaint_id', c.id, 'booking_id', c.booking_id,
                       'resolution', p_resolution, 'refund_percent', pct, 'refund_amount', amount));
end $$;