-- NOT APPLIED to the live database. Tested on a local copy only (27 Dec 2026).
--
-- Activities (hikes, walks, bike rides, camping, evenings) organised by local
-- groups that already exist outside the app.
--   * A signed-in person registers one group. An admin approves the group.
--   * An approved group adds activities. An admin approves each one.
--   * People join and leave; the organiser sees who is coming and marks who
--     came. Money is paid to the group directly; the server only stores the
--     price that was shown.
--   * service_reports: a problem with an activity, a food order or a ride.
--
-- Only adds things. To undo: drop the functions of this file, then the tables
-- service_reports, activity_joins, activities, activity_groups.

create table public.activity_groups (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null unique references public.users(id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 3 and 60),
  about text not null check (char_length(btrim(about)) between 20 and 600),
  town text not null references public.towns(id),
  -- Page of the group (Instagram, Facebook, website). Public.
  link text check (link is null or (link ~ '^https://[^\s]+$' and char_length(link) <= 200)),
  -- Seen by an admin, and by the people who joined one of the activities.
  contact_phone text not null check (contact_phone ~ '^\+?[0-9 ]{9,16}$'),
  -- Seen by an admin only. Written by the group, not checked by the server.
  licence text check (licence is null or char_length(licence) <= 80),
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected', 'suspended')),
  review_note text,
  reviewed_by uuid references public.users(id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);
create index activity_groups_town_idx on public.activity_groups (town);
create index activity_groups_reviewed_by_idx on public.activity_groups (reviewed_by);

create table public.activities (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.activity_groups(id) on delete cascade,
  kind text not null check (kind in ('hike', 'walk', 'bike', 'camping', 'evening', 'other')),
  title text not null check (char_length(btrim(title)) between 4 and 80),
  about text not null check (char_length(btrim(about)) between 10 and 1000),
  town text not null references public.towns(id),
  meeting_point text not null check (char_length(btrim(meeting_point)) between 3 and 160),
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  capacity integer not null check (capacity between 2 and 200),
  price_fils integer not null default 0 check (price_fils between 0 and 500000),
  difficulty text check (difficulty in ('easy', 'medium', 'hard')),
  distance_km numeric(5, 1) check (distance_km > 0 and distance_km <= 300),
  min_age integer check (min_age between 1 and 21),
  bring text check (char_length(bring) <= 300),
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected', 'cancelled')),
  review_note text,
  cancel_reason text,
  reviewed_by uuid references public.users(id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  check (ends_at > starts_at and ends_at <= starts_at + interval '10 days')
);
create index activities_group_idx on public.activities (group_id);
create index activities_board_idx on public.activities (starts_at) where status = 'approved';
create index activities_town_idx on public.activities (town);
create index activities_reviewed_by_idx on public.activities (reviewed_by);

create table public.activity_joins (
  id uuid primary key default gen_random_uuid(),
  activity_id uuid not null references public.activities(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  people integer not null check (people between 1 and 10),
  -- Optional, seen by the organiser only.
  phone text check (phone is null or phone ~ '^\+?[0-9 ]{9,16}$'),
  status text not null default 'joined' check (status in ('joined', 'left')),
  attended boolean,
  marked_at timestamptz,
  created_at timestamptz not null default now(),
  unique (activity_id, user_id)
);
create index activity_joins_user_idx on public.activity_joins (user_id);

create table public.service_reports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  kind text not null check (kind in ('activity', 'food', 'ride')),
  ref_id uuid not null,
  body text not null check (char_length(btrim(body)) between 3 and 500),
  status text not null default 'open' check (status in ('open', 'closed')),
  answer text,
  closed_by uuid references public.users(id) on delete set null,
  closed_at timestamptz,
  created_at timestamptz not null default now(),
  unique (user_id, kind, ref_id)
);
create index service_reports_closed_by_idx on public.service_reports (closed_by);

-- Clients never touch the tables. Admins read them; everyone else goes
-- through the functions below.
alter table public.activity_groups enable row level security;
alter table public.activities enable row level security;
alter table public.activity_joins enable row level security;
alter table public.service_reports enable row level security;
revoke all on public.activity_groups, public.activities, public.activity_joins, public.service_reports from anon, authenticated;
grant select on public.activity_groups, public.activities, public.activity_joins, public.service_reports to authenticated;
create policy "admin reads groups" on public.activity_groups for select to authenticated using ((select public.is_admin()));
create policy "admin reads activities" on public.activities for select to authenticated using ((select public.is_admin()));
create policy "admin reads joins" on public.activity_joins for select to authenticated using ((select public.is_admin()));
create policy "admin reads reports" on public.service_reports for select to authenticated using ((select public.is_admin()));

create trigger audit_activity_groups after insert or update or delete on public.activity_groups
  for each row execute function public.audit_row();
create trigger audit_activities after insert or update or delete on public.activities
  for each row execute function public.audit_row();
create trigger audit_service_reports after insert or update or delete on public.service_reports
  for each row execute function public.audit_row();

-- ── Helpers ─────────────────────────────────────────────────────────────────

create function public.need_user() returns uuid
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null or not exists (select 1 from public.users where id = auth.uid()) then
    raise exception 'Please sign in first.' using errcode = '42501';
  end if;
  return auth.uid();
end $$;

create function public.need_admin() returns uuid
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_admin() then
    raise exception 'Only an admin can do this.' using errcode = '42501';
  end if;
  return auth.uid();
end $$;

create function public.person_name(p_id uuid) returns text
language sql stable security definer set search_path = public as $$
  select coalesce(nullif(btrim(coalesce(first_name, '') || ' ' || coalesce(last_name, '')), ''), 'Traveller')
    from public.users where id = p_id;
$$;

create function public.activity_taken(p_id uuid) returns integer
language sql stable security definer set search_path = public as $$
  select coalesce(sum(people), 0)::int from public.activity_joins where activity_id = p_id and status = 'joined';
$$;

-- One activity as the app shows it. No phone number and no names of people.
create function public.activity_json(a public.activities) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'id', a.id, 'kind', a.kind, 'title', a.title, 'about', a.about, 'town', a.town,
    'meeting_point', a.meeting_point, 'starts_at', a.starts_at, 'ends_at', a.ends_at,
    'capacity', a.capacity, 'taken', public.activity_taken(a.id), 'price_fils', a.price_fils,
    'difficulty', a.difficulty, 'distance_km', a.distance_km, 'min_age', a.min_age, 'bring', a.bring,
    'status', a.status, 'cancel_reason', a.cancel_reason,
    'group', jsonb_build_object('id', g.id, 'name', g.name, 'about', g.about, 'town', g.town, 'link', g.link,
      'done', (select count(*) from public.activities d where d.group_id = g.id and d.status = 'approved'
                 and d.ends_at < now()
                 and exists (select 1 from public.activity_joins j where j.activity_id = d.id and j.attended))))
  from public.activity_groups g where g.id = a.group_id;
$$;

-- ── Everyone ────────────────────────────────────────────────────────────────

-- Approved activities of approved groups that have not started. Guests too.
create function public.activity_board() returns setof jsonb
language sql stable security definer set search_path = public as $$
  select public.activity_json(a)
    from public.activities a join public.activity_groups g on g.id = a.group_id
   where a.status = 'approved' and g.status = 'approved' and a.starts_at > now()
   order by a.starts_at limit 200;
$$;

create function public.join_activity(p_activity uuid, p_people integer, p_phone text default null) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); a public.activities; g public.activity_groups; mine int;
begin
  select * into a from public.activities where id = p_activity for update;
  select * into g from public.activity_groups where id = a.group_id;
  if a.id is null or a.status <> 'approved' or g.status <> 'approved' then
    raise exception 'This activity is not open.' using errcode = '22023';
  end if;
  if a.starts_at <= now() then raise exception 'This activity has already started.' using errcode = '22023'; end if;
  if g.owner_id = uid then raise exception 'You organise this activity.' using errcode = '22023'; end if;
  if p_people is null or p_people not between 1 and 10 then
    raise exception 'Choose from 1 to 10 people.' using errcode = '22023';
  end if;
  if nullif(btrim(p_phone), '') is not null and btrim(p_phone) !~ '^\+?[0-9 ]{9,16}$' then
    raise exception 'Check the phone number.' using errcode = '22023';
  end if;
  select coalesce(sum(people), 0) into mine from public.activity_joins
   where activity_id = a.id and user_id = uid and status = 'joined';
  if public.activity_taken(a.id) - mine + p_people > a.capacity then
    raise exception 'There are not enough places left.' using errcode = '22023';
  end if;
  insert into public.activity_joins (activity_id, user_id, people, phone)
  values (a.id, uid, p_people, nullif(btrim(p_phone), ''))
  on conflict (activity_id, user_id) do update
    set people = excluded.people, phone = excluded.phone, status = 'joined';
  if mine = 0 then
    perform public.notify(g.owner_id, 'activity_joined', 'Someone joined your activity', a.title,
      jsonb_build_object('activity_id', a.id));
  end if;
end $$;

create function public.leave_activity(p_activity uuid) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); a public.activities;
begin
  select * into a from public.activities where id = p_activity;
  if a.starts_at <= now() then raise exception 'This activity has already started.' using errcode = '22023'; end if;
  update public.activity_joins set status = 'left', phone = null
   where activity_id = p_activity and user_id = uid and status = 'joined';
  if not found then raise exception 'You have not joined this activity.' using errcode = '22023'; end if;
  perform public.notify((select owner_id from public.activity_groups where id = a.group_id),
    'activity_left', 'Someone left your activity', a.title, jsonb_build_object('activity_id', a.id));
end $$;

-- What the signed-in user joined, with the phone number of the group.
create function public.my_activities() returns setof jsonb
language sql stable security definer set search_path = public as $$
  select public.activity_json(a) || jsonb_build_object(
           'people', j.people, 'attended', j.attended, 'contact_phone', g.contact_phone,
           'reported', exists (select 1 from public.service_reports r
                                where r.user_id = j.user_id and r.kind = 'activity' and r.ref_id = a.id))
    from public.activity_joins j
    join public.activities a on a.id = j.activity_id
    join public.activity_groups g on g.id = a.group_id
   where j.user_id = auth.uid() and j.status = 'joined'
   order by a.starts_at desc limit 200;
$$;

-- ── The organiser ───────────────────────────────────────────────────────────

create function public.my_activity_group() returns jsonb
language sql stable security definer set search_path = public as $$
  select to_jsonb(g) - 'owner_id' - 'reviewed_by' || jsonb_build_object('activities', coalesce((
      select jsonb_agg(public.activity_json(a) || jsonb_build_object('review_note', a.review_note) order by a.starts_at desc)
        from public.activities a where a.group_id = g.id), '[]'::jsonb))
    from public.activity_groups g where g.owner_id = auth.uid();
$$;

create function public.save_activity_group(p_name text, p_about text, p_town text, p_phone text,
                                           p_link text default null, p_licence text default null) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); g public.activity_groups;
begin
  select * into g from public.activity_groups where owner_id = uid for update;
  if g.status = 'suspended' then
    raise exception 'This group is suspended. Please contact support.' using errcode = '42501';
  end if;
  insert into public.activity_groups (owner_id, name, about, town, contact_phone, link, licence)
  values (uid, btrim(p_name), btrim(p_about), p_town, btrim(p_phone), nullif(btrim(p_link), ''), nullif(btrim(p_licence), ''))
  on conflict (owner_id) do update
    set name = excluded.name, about = excluded.about, town = excluded.town, contact_phone = excluded.contact_phone,
        link = excluded.link, licence = excluded.licence,
        -- A new phone number or town needs no second look. The rest does.
        status = case when activity_groups.status = 'approved'
                       and (excluded.name, excluded.about) = (activity_groups.name, activity_groups.about)
                       and excluded.link is not distinct from activity_groups.link
                       and excluded.licence is not distinct from activity_groups.licence
                      then 'approved' else 'pending' end,
        review_note = null;
exception
  when check_violation or not_null_violation or foreign_key_violation then
    raise exception 'Check the group details.' using errcode = '22023';
end $$;

-- p_id null adds an activity. Any change goes back to the admin; people who
-- joined are told when the time, the place or the price changed.
create function public.save_activity(p_id uuid, p_kind text, p_title text, p_about text, p_town text,
    p_meeting text, p_starts timestamptz, p_ends timestamptz, p_capacity integer, p_price_fils integer,
    p_difficulty text default null, p_distance_km numeric default null, p_min_age integer default null,
    p_bring text default null) returns uuid
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); g public.activity_groups; a public.activities; j record; out_id uuid;
begin
  select * into g from public.activity_groups where owner_id = uid;
  if g.id is null or g.status <> 'approved' then
    raise exception 'Your group must be approved first.' using errcode = '42501';
  end if;
  if p_starts is null or p_starts <= now() then raise exception 'Choose a time that has not passed.' using errcode = '22023'; end if;
  if p_starts > now() + interval '1 year' then raise exception 'Choose a date within a year.' using errcode = '22023'; end if;

  if p_id is null then
    if (select count(*) from public.activities where group_id = g.id and status = 'pending') >= 10 then
      raise exception 'Ten activities are waiting for review already.' using errcode = '22023';
    end if;
    insert into public.activities (group_id, kind, title, about, town, meeting_point, starts_at, ends_at, capacity,
                                   price_fils, difficulty, distance_km, min_age, bring)
    values (g.id, p_kind, btrim(p_title), btrim(p_about), p_town, btrim(p_meeting), p_starts, p_ends, p_capacity,
            coalesce(p_price_fils, 0), p_difficulty, p_distance_km, p_min_age, nullif(btrim(p_bring), ''))
    returning id into out_id;
    return out_id;
  end if;

  select * into a from public.activities where id = p_id and group_id = g.id for update;
  if a.id is null or a.status = 'cancelled' or a.starts_at <= now() then
    raise exception 'This activity cannot be changed.' using errcode = '22023';
  end if;
  if public.activity_taken(a.id) > 0 then
    if p_capacity < public.activity_taken(a.id) then
      raise exception 'More people than that have already joined.' using errcode = '22023';
    end if;
    if coalesce(p_price_fils, 0) > a.price_fils then
      raise exception 'People have joined at this price. It can only go down.' using errcode = '22023';
    end if;
  end if;
  update public.activities
     set kind = p_kind, title = btrim(p_title), about = btrim(p_about), town = p_town, meeting_point = btrim(p_meeting),
         starts_at = p_starts, ends_at = p_ends, capacity = p_capacity, price_fils = coalesce(p_price_fils, 0),
         difficulty = p_difficulty, distance_km = p_distance_km, min_age = p_min_age, bring = nullif(btrim(p_bring), ''),
         status = 'pending', review_note = null
   where id = a.id;
  if (a.starts_at, a.meeting_point, a.town, a.price_fils)
     is distinct from (p_starts, btrim(p_meeting), p_town, coalesce(p_price_fils, 0)) then
    for j in select user_id from public.activity_joins where activity_id = a.id and status = 'joined' loop
      perform public.notify(j.user_id, 'activity_changed', 'An activity you joined has changed', btrim(p_title),
        jsonb_build_object('activity_id', a.id));
    end loop;
  end if;
  return a.id;
exception
  when check_violation or not_null_violation or foreign_key_violation then
    raise exception 'Check the activity details.' using errcode = '22023';
end $$;

create function public.cancel_activity(p_activity uuid, p_reason text) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); a public.activities; j record;
begin
  if char_length(coalesce(btrim(p_reason), '')) not between 3 and 200 then
    raise exception 'Say why it is cancelled.' using errcode = '22023';
  end if;
  update public.activities x set status = 'cancelled', cancel_reason = btrim(p_reason)
    from public.activity_groups g
   where x.id = p_activity and g.id = x.group_id and (g.owner_id = uid or public.is_admin())
     and x.status <> 'cancelled' and x.starts_at > now()
  returning x.* into a;
  if a.id is null then raise exception 'This activity cannot be cancelled.' using errcode = '22023'; end if;
  for j in select user_id from public.activity_joins where activity_id = a.id and status = 'joined' loop
    perform public.notify(j.user_id, 'activity_cancelled', 'An activity you joined was cancelled',
      a.title || ': ' || btrim(p_reason), jsonb_build_object('activity_id', a.id));
  end loop;
end $$;

create function public.activity_people(p_activity uuid)
returns table (user_id uuid, name text, people integer, phone text, attended boolean)
language plpgsql stable security definer set search_path = public as $$
begin
  if not exists (select 1 from public.activities a join public.activity_groups g on g.id = a.group_id
                  where a.id = p_activity and (g.owner_id = auth.uid() or public.is_admin())) then
    raise exception 'Only the organiser can see this.' using errcode = '42501';
  end if;
  return query select j.user_id, public.person_name(j.user_id), j.people, j.phone, j.attended
    from public.activity_joins j where j.activity_id = p_activity and j.status = 'joined' order by j.created_at;
end $$;

-- From the start until seven days after the end.
create function public.mark_attendance(p_activity uuid, p_user uuid, p_attended boolean) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); a public.activities;
begin
  select x.* into a from public.activities x join public.activity_groups g on g.id = x.group_id
   where x.id = p_activity and g.owner_id = uid and g.status = 'approved' and x.status = 'approved';
  if a.id is null then raise exception 'Only the organiser can do this.' using errcode = '42501'; end if;
  if now() < a.starts_at then raise exception 'You can do this once the activity starts.' using errcode = '22023'; end if;
  if now() > a.ends_at + interval '7 days' then raise exception 'It is too late to change this.' using errcode = '22023'; end if;
  update public.activity_joins set attended = p_attended, marked_at = now()
   where activity_id = a.id and user_id = p_user and status = 'joined';
  if not found then raise exception 'This person did not join.' using errcode = '22023'; end if;
end $$;

-- ── The admin ───────────────────────────────────────────────────────────────

create function public.review_activity_group(p_group uuid, p_decision text, p_note text default null) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_admin(); g public.activity_groups; note text := nullif(btrim(p_note), '');
begin
  if p_decision is null or p_decision not in ('approved', 'rejected', 'suspended') then
    raise exception 'Unknown decision.' using errcode = '22023';
  end if;
  if p_decision <> 'approved' and note is null then raise exception 'Say why.' using errcode = '22023'; end if;
  update public.activity_groups set status = p_decision, review_note = note, reviewed_by = uid, reviewed_at = now()
   where id = p_group returning * into g;
  if g.id is null then raise exception 'Group not found.' using errcode = '22023'; end if;
  perform public.notify(g.owner_id, 'group_review',
    case p_decision when 'approved' then 'Your group was approved' when 'rejected' then 'Your group was not approved'
                    else 'Your group was suspended' end,
    coalesce(note, g.name), jsonb_build_object('group_id', g.id, 'decision', p_decision));
end $$;

create function public.review_activity(p_activity uuid, p_decision text, p_note text default null) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_admin(); a public.activities; note text := nullif(btrim(p_note), '');
begin
  if p_decision is null or p_decision not in ('approved', 'rejected') then
    raise exception 'Unknown decision.' using errcode = '22023';
  end if;
  if p_decision = 'rejected' and note is null then raise exception 'Say why.' using errcode = '22023'; end if;
  update public.activities set status = p_decision, review_note = note, reviewed_by = uid, reviewed_at = now()
   where id = p_activity and status <> 'cancelled' returning * into a;
  if a.id is null then raise exception 'Activity not found.' using errcode = '22023'; end if;
  perform public.notify((select owner_id from public.activity_groups where id = a.group_id), 'activity_review',
    case p_decision when 'approved' then 'Your activity was approved' else 'Your activity was not approved' end,
    coalesce(note, a.title), jsonb_build_object('activity_id', a.id, 'decision', p_decision));
end $$;

create function public.close_service_report(p_report uuid, p_answer text) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_admin(); r public.service_reports;
begin
  if char_length(coalesce(btrim(p_answer), '')) not between 3 and 500 then
    raise exception 'Write an answer.' using errcode = '22023';
  end if;
  update public.service_reports set status = 'closed', answer = btrim(p_answer), closed_by = uid, closed_at = now()
   where id = p_report and status = 'open' returning * into r;
  if r.id is null then raise exception 'This report is closed already.' using errcode = '22023'; end if;
  perform public.notify(r.user_id, 'report_answer', 'Your report was answered', r.answer,
    jsonb_build_object('kind', r.kind, 'ref_id', r.ref_id));
end $$;

-- Food and rides are added to this function by the next two files.
create function public.report_service_problem(p_kind text, p_ref uuid, p_body text) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user();
begin
  if char_length(coalesce(btrim(p_body), '')) not between 3 and 500 then
    raise exception 'Write what went wrong.' using errcode = '22023';
  end if;
  if not public.took_part(p_kind, p_ref, uid) then
    raise exception 'You did not take part in this.' using errcode = '42501';
  end if;
  insert into public.service_reports (user_id, kind, ref_id, body) values (uid, p_kind, p_ref, btrim(p_body))
  on conflict (user_id, kind, ref_id) do update set body = excluded.body, status = 'open', answer = null, closed_at = null, closed_by = null;
end $$;

create function public.took_part(p_kind text, p_ref uuid, p_user uuid) returns boolean
language plpgsql stable security definer set search_path = public as $$
begin
  return p_kind = 'activity' and exists (
    select 1 from public.activity_joins where activity_id = p_ref and user_id = p_user and status = 'joined');
end $$;

-- ── Who may call what ───────────────────────────────────────────────────────

revoke all on function public.need_user(), public.need_admin(), public.person_name(uuid), public.activity_taken(uuid),
  public.activity_json(public.activities), public.took_part(text, uuid, uuid) from public, anon, authenticated;
revoke all on function public.activity_board(), public.join_activity(uuid, integer, text), public.leave_activity(uuid),
  public.my_activities(), public.my_activity_group(), public.save_activity_group(text, text, text, text, text, text),
  public.save_activity(uuid, text, text, text, text, text, timestamptz, timestamptz, integer, integer, text, numeric, integer, text),
  public.cancel_activity(uuid, text), public.activity_people(uuid), public.mark_attendance(uuid, uuid, boolean),
  public.review_activity_group(uuid, text, text), public.review_activity(uuid, text, text),
  public.close_service_report(uuid, text), public.report_service_problem(text, uuid, text) from public, anon, authenticated;
grant execute on function public.activity_board() to anon, authenticated;
grant execute on function public.join_activity(uuid, integer, text), public.leave_activity(uuid),
  public.my_activities(), public.my_activity_group(), public.save_activity_group(text, text, text, text, text, text),
  public.save_activity(uuid, text, text, text, text, text, timestamptz, timestamptz, integer, integer, text, numeric, integer, text),
  public.cancel_activity(uuid, text), public.activity_people(uuid), public.mark_attendance(uuid, uuid, boolean),
  public.review_activity_group(uuid, text, text), public.review_activity(uuid, text, text),
  public.close_service_report(uuid, text), public.report_service_problem(text, uuid, text) to authenticated;
