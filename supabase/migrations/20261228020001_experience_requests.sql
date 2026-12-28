-- NOT APPLIED to the live database. Tested on a local copy only (28 Dec 2026).
-- Needs everything up to 20261227130000. It does not need the two files of
-- 20261228010001 and 20261228010002, and works with or without them.
--
-- "Request an experience". A traveller writes what they want, the town, the
-- day, how many people and a budget for everyone. Approved guides, approved
-- food providers (food is delivered, nobody enters a cook's home) and owners
-- of approved activity groups answer with an offer and one price for everyone.
-- The traveller chooses one offer. Money is paid directly, never in the app.
--
--   * Phone numbers and the meeting place are stored on the offer only. The
--     two people see them after the choice, an admin cannot read them, and
--     they are deleted when the experience is cancelled, removed, confirmed as
--     done, or 7 days old.
--   * A local person sees the first name of the traveller, never the prices of
--     the others.
--
-- What changes for things that exist: service_reports takes one more kind,
-- 'experience', and took_part() answers for it.
--
-- To undo: delete from public.service_reports where kind = 'experience'; put
-- the check back to ('activity', 'food', 'ride'); run took_part() again from
-- 20261227013003; then drop the functions of this file and the tables
-- experience_offers and experience_requests.

create table public.experience_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  body text not null check (char_length(btrim(body)) between 20 and 600),
  audience text not null default 'any' check (audience in ('any', 'guide', 'cook', 'group')),
  town text not null references public.towns(id),
  day date not null,
  -- Two days before or after is fine too.
  flexible boolean not null default false,
  people integer not null check (people between 1 and 20),
  -- For everyone together.
  budget_fils integer not null check (budget_fils between 1000 and 5000000),
  closes_at timestamptz not null,
  status text not null default 'open' check (status in ('open', 'confirmed', 'completed', 'cancelled', 'closed', 'removed')),
  cancelled_by text check (cancelled_by in ('traveller', 'local')),
  -- Why it was cancelled or removed.
  note text check (char_length(note) <= 300),
  ended_at timestamptz,
  created_at timestamptz not null default now()
);
create index experience_requests_user_idx on public.experience_requests (user_id, created_at);
create index experience_requests_open_idx on public.experience_requests (closes_at) where status = 'open';
create index experience_requests_town_idx on public.experience_requests (town);

create table public.experience_offers (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.experience_requests(id) on delete cascade,
  provider_id uuid not null references public.users(id) on delete cascade,
  provider_role text not null check (provider_role in ('guide', 'cook', 'group')),
  body text not null check (char_length(btrim(body)) between 20 and 600),
  included text not null check (char_length(btrim(included)) between 2 and 200),
  starts_at timestamptz not null,
  hours integer not null check (hours between 1 and 72),
  price_fils integer not null check (price_fils between 1000 and 5000000),
  status text not null default 'waiting' check (status in ('waiting', 'chosen', 'not_chosen', 'declined', 'withdrawn')),
  -- Private. See the top of this file.
  provider_phone text check (provider_phone ~ '^\+?[0-9 ]{9,16}$'),
  traveller_phone text check (traveller_phone ~ '^\+?[0-9 ]{9,16}$'),
  place text check (char_length(btrim(place)) between 3 and 200),
  created_at timestamptz not null default now(),
  unique (request_id, provider_id)
);
create unique index experience_offers_one_chosen_idx on public.experience_offers (request_id) where status = 'chosen';
create index experience_offers_provider_idx on public.experience_offers (provider_id);

alter table public.experience_requests enable row level security;
alter table public.experience_offers enable row level security;
revoke all on public.experience_requests, public.experience_offers from anon, authenticated;
grant select on public.experience_requests to authenticated;
-- An admin reads offers without the phone numbers and the place.
grant select (id, request_id, provider_id, provider_role, body, included, starts_at, hours, price_fils, status, created_at)
  on public.experience_offers to authenticated;
create policy "admin reads experience requests" on public.experience_requests for select to authenticated using ((select public.is_admin()));
create policy "admin reads experience offers" on public.experience_offers for select to authenticated using ((select public.is_admin()));

-- No audit on the offers: the log would keep the phone numbers.
create trigger audit_experience_requests after insert or update or delete on public.experience_requests
  for each row execute function public.audit_row();

alter table public.service_reports drop constraint service_reports_kind_check;
alter table public.service_reports add constraint service_reports_kind_check
  check (kind in ('activity', 'food', 'ride', 'experience'));

-- ── Helpers ─────────────────────────────────────────────────────────────────

-- What the person may answer as: guide, cook, group. Empty for everyone else.
create function public.experience_roles(p_user uuid) returns text[]
language sql stable security definer set search_path = public as $$
  select array_remove(array[
    case when exists (select 1 from public.guides where id = p_user and approval_status = 'approved') then 'guide' end,
    case when exists (select 1 from public.service_providers where id = p_user and approval_status = 'approved' and provider_type = 'food') then 'cook' end,
    case when exists (select 1 from public.activity_groups where owner_id = p_user and status = 'approved') then 'group' end], null);
$$;

create function public.experience_name(p_user uuid, p_role text) returns text
language sql stable security definer set search_path = public as $$
  select coalesce(case p_role
    when 'cook' then (select nullif(btrim(business_name), '') from public.service_providers where id = p_user)
    when 'group' then (select name from public.activity_groups where owner_id = p_user) end, public.person_name(p_user));
$$;

create function public.first_name_of(p_user uuid) returns text
language sql stable security definer set search_path = public as $$
  select coalesce((select nullif(split_part(btrim(first_name), ' ', 1), '') from public.users where id = p_user), 'Traveller');
$$;

-- A phone number (also in Arabic digits), a mail address or a link.
create function public.has_contact(p_text text) returns boolean
language sql immutable set search_path = public as $$
  select regexp_replace(translate(coalesce(p_text, ''), '٠١٢٣٤٥٦٧٨٩', '0123456789'), '[\s().+_-]', '', 'g') ~ '[0-9]{8,}'
      or coalesce(p_text, '') ~* '(https?:|www\.|@[a-z0-9_.]{2,})';
$$;

-- Still waits for the traveller: open, and offers can come or one can be chosen.
create function public.experience_live(r public.experience_requests) returns boolean
language sql stable security definer set search_path = public as $$
  select r.status = 'open' and (r.closes_at > now() or exists (
    select 1 from public.experience_offers o where o.request_id = r.id and o.status = 'waiting' and o.starts_at > now()));
$$;

create function public.forget_old_experience_contacts() returns void
language sql security definer set search_path = public as $$
  update public.experience_offers set provider_phone = null, traveller_phone = null, place = null
   where starts_at < now() - interval '7 days' and coalesce(provider_phone, traveller_phone, place) is not null;
$$;

-- For the traveller who asked.
create function public.experience_offer_json(o public.experience_offers) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('id', o.id, 'provider_id', o.provider_id, 'role', o.provider_role,
    'name', public.experience_name(o.provider_id, o.provider_role), 'body', o.body, 'included', o.included,
    'starts_at', o.starts_at, 'hours', o.hours, 'price_fils', o.price_fils, 'status', o.status, 'sent_at', o.created_at)
    || case when o.status = 'chosen' then jsonb_build_object('phone', o.provider_phone, 'place', o.place) else '{}'::jsonb end;
$$;

-- For a local person: first name only, how many offers, never their prices.
create function public.experience_request_json(r public.experience_requests, p_viewer uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('id', r.id, 'body', r.body, 'audience', r.audience, 'town', r.town, 'day', r.day,
    'flexible', r.flexible, 'people', r.people, 'budget_fils', r.budget_fils, 'closes_at', r.closes_at,
    'status', r.status, 'live', public.experience_live(r), 'cancelled_by', r.cancelled_by, 'note', r.note,
    'created_at', r.created_at,
    'offers_count', (select count(*) from public.experience_offers o where o.request_id = r.id and o.status in ('waiting', 'chosen', 'not_chosen')),
    'reported', exists (select 1 from public.service_reports s where s.user_id = p_viewer and s.kind = 'experience' and s.ref_id = r.id))
    || case when r.user_id = p_viewer then '{}'::jsonb else jsonb_build_object('name', public.first_name_of(r.user_id)) end;
$$;

-- ── The traveller ───────────────────────────────────────────────────────────

create function public.send_experience_request(p_body text, p_audience text, p_town text, p_day date, p_flexible boolean,
    p_people integer, p_budget_fils integer) returns uuid
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); closes timestamptz; r public.experience_requests; t text; who record;
begin
  -- One at a time for each person, so that the limits below hold.
  perform 1 from public.users where id = uid for update;
  if p_day is null then raise exception 'Choose a day.' using errcode = '22023'; end if;
  if p_day > public.amman_day(now()) + 180 then raise exception 'Choose a day within six months.' using errcode = '22023'; end if;
  closes := least(now() + interval '7 days', ((p_day - 1) + time '18:00') at time zone 'Asia/Amman');
  if closes < now() + interval '2 hours' then
    raise exception 'Choose a later day, so that people have time to answer.' using errcode = '22023';
  end if;
  if public.has_contact(p_body) then
    raise exception 'Leave phone numbers and links out of the text.' using errcode = '22023';
  end if;
  if (select count(*) from public.experience_requests x where x.user_id = uid and public.experience_live(x)) >= 3 then
    raise exception 'You have three open requests already.' using errcode = '22023';
  end if;
  if (select count(*) from public.experience_requests x where x.user_id = uid and x.created_at > now() - interval '1 day') >= 5 then
    raise exception 'You can send five requests a day.' using errcode = '22023';
  end if;
  insert into public.experience_requests (user_id, body, audience, town, day, flexible, people, budget_fils, closes_at)
  values (uid, btrim(p_body), coalesce(p_audience, 'any'), p_town, p_day, coalesce(p_flexible, false), p_people, p_budget_fils, closes)
  returning * into r;
  -- Tell the local people of this town. The others find it on the board.
  select name_en into t from public.towns where id = r.town;
  for who in
    select g.id from public.guides g where r.audience in ('any', 'guide') and g.approval_status = 'approved'
       and exists (select 1 from unnest(g.regions) x where char_length(btrim(x)) >= 3
                    and (lower(x) = lower(r.town) or position(lower(btrim(x)) in lower(t)) > 0))
    union select k.cook_id from public.cook_kitchens k join public.service_providers p on p.id = k.cook_id
     where r.audience in ('any', 'cook') and p.approval_status = 'approved' and p.provider_type = 'food' and k.town = r.town
    union select a.owner_id from public.activity_groups a
     where r.audience in ('any', 'group') and a.status = 'approved' and a.town = r.town
    limit 100
  loop
    if who.id <> uid then
      perform public.notify(who.id, 'experience_request', 'A traveller is looking for an experience', t,
        jsonb_build_object('request_id', r.id));
    end if;
  end loop;
  return r.id;
exception
  when check_violation or not_null_violation or foreign_key_violation then
    raise exception 'Check the details of your request.' using errcode = '22023';
end $$;

create function public.my_experience_requests() returns setof jsonb
language sql stable security definer set search_path = public as $$
  select public.experience_request_json(r, r.user_id) || jsonb_build_object('offers', coalesce((
      select jsonb_agg(public.experience_offer_json(o) order by o.price_fils, o.created_at)
        from public.experience_offers o where o.request_id = r.id
         and (o.status = 'chosen' or (r.status = 'open' and o.status = 'waiting' and o.starts_at > now()))), '[]'::jsonb))
    from public.experience_requests r where r.user_id = auth.uid()
   order by r.created_at desc limit 100;
$$;

create function public.decline_experience_offer(p_offer uuid) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user();
begin
  update public.experience_offers o set status = 'declined', provider_phone = null
    from public.experience_requests r
   where o.id = p_offer and r.id = o.request_id and r.user_id = uid and r.status = 'open' and o.status = 'waiting';
  if not found then raise exception 'This offer is not open any more.' using errcode = '22023'; end if;
end $$;

create function public.choose_experience_offer(p_offer uuid, p_phone text, p_place text) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); r public.experience_requests; o public.experience_offers; x record; t text;
begin
  select q.* into r from public.experience_requests q join public.experience_offers f on f.request_id = q.id
   where f.id = p_offer and q.user_id = uid for update of q;
  select * into o from public.experience_offers where id = p_offer for update;
  if r.id is null or r.status <> 'open' or o.status <> 'waiting' or o.starts_at <= now() then
    raise exception 'This offer is not open any more.' using errcode = '22023';
  end if;
  if not o.provider_role = any (public.experience_roles(o.provider_id)) then
    raise exception 'This person cannot take requests now. Choose another offer.' using errcode = '22023';
  end if;
  if coalesce(btrim(p_phone), '') !~ '^\+?[0-9 ]{9,16}$' then raise exception 'Check the phone number.' using errcode = '22023'; end if;
  if char_length(coalesce(btrim(p_place), '')) not between 3 and 200 then raise exception 'Write the place.' using errcode = '22023'; end if;
  update public.experience_offers set status = 'chosen', traveller_phone = btrim(p_phone), place = btrim(p_place) where id = o.id;
  update public.experience_requests set status = 'confirmed' where id = r.id;
  select name_en into t from public.towns where id = r.town;
  perform public.notify(o.provider_id, 'experience_chosen', 'A traveller chose your offer', t, jsonb_build_object('request_id', r.id));
  for x in update public.experience_offers set status = 'not_chosen', provider_phone = null
            where request_id = r.id and status = 'waiting' returning provider_id loop
    perform public.notify(x.provider_id, 'experience_not_chosen', 'The traveller chose another offer', t, jsonb_build_object('request_id', r.id));
  end loop;
end $$;

-- Before an offer is chosen.
create function public.close_experience_request(p_request uuid) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); r public.experience_requests; x record;
begin
  update public.experience_requests set status = 'closed', ended_at = now()
   where id = p_request and user_id = uid and status = 'open' returning * into r;
  if r.id is null then raise exception 'This request is not open any more.' using errcode = '22023'; end if;
  for x in update public.experience_offers set status = 'not_chosen', provider_phone = null
            where request_id = r.id and status = 'waiting' returning provider_id loop
    perform public.notify(x.provider_id, 'experience_closed', 'The traveller closed the request',
      (select name_en from public.towns where id = r.town), jsonb_build_object('request_id', r.id));
  end loop;
end $$;

-- "Yes, it happened." From the start time on.
create function public.confirm_experience(p_request uuid) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); r public.experience_requests; o public.experience_offers;
begin
  select * into r from public.experience_requests where id = p_request and user_id = uid and status = 'confirmed' for update;
  select * into o from public.experience_offers where request_id = r.id and status = 'chosen';
  if o.id is null then raise exception 'This experience is not confirmed.' using errcode = '22023'; end if;
  if o.starts_at > now() then raise exception 'You can do this once the experience starts.' using errcode = '22023'; end if;
  update public.experience_requests set status = 'completed', ended_at = now() where id = r.id;
  update public.experience_offers set provider_phone = null, traveller_phone = null, place = null where id = o.id;
  perform public.notify(o.provider_id, 'experience_done', 'The traveller says it happened',
    (select name_en from public.towns where id = r.town), jsonb_build_object('request_id', r.id));
end $$;

-- ── Both sides ──────────────────────────────────────────────────────────────

-- After the choice and before the start. The local person says why.
create function public.cancel_experience(p_request uuid, p_reason text default null) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); r public.experience_requests; o public.experience_offers; by_local boolean; why text := nullif(btrim(p_reason), '');
begin
  select * into r from public.experience_requests where id = p_request and status = 'confirmed' for update;
  select * into o from public.experience_offers where request_id = r.id and status = 'chosen';
  if o.id is null or uid not in (r.user_id, o.provider_id) then
    raise exception 'This experience cannot be cancelled.' using errcode = '22023';
  end if;
  if o.starts_at <= now() then raise exception 'The experience has already started.' using errcode = '22023'; end if;
  by_local := uid = o.provider_id;
  if by_local and char_length(coalesce(why, '')) < 3 then raise exception 'Say why it is cancelled.' using errcode = '22023'; end if;
  if char_length(why) > 200 then raise exception 'Use up to 200 letters.' using errcode = '22023'; end if;
  update public.experience_requests set status = 'cancelled', cancelled_by = case when by_local then 'local' else 'traveller' end,
    note = why, ended_at = now() where id = r.id;
  update public.experience_offers set provider_phone = null, traveller_phone = null, place = null where id = o.id;
  perform public.notify(case when by_local then r.user_id else o.provider_id end, 'experience_cancelled', 'An experience was cancelled',
    coalesce(why, (select name_en from public.towns where id = r.town)), jsonb_build_object('request_id', r.id));
end $$;

-- ── The local person ────────────────────────────────────────────────────────

-- Open requests that the caller may answer. Nothing for everyone else.
create function public.experience_board() returns setof jsonb
language sql stable security definer set search_path = public as $$
  select public.experience_request_json(r, auth.uid()) || jsonb_build_object('mine', (
      select o.status from public.experience_offers o where o.request_id = r.id and o.provider_id = auth.uid()))
    from public.experience_requests r, (select public.experience_roles(auth.uid()) roles) me
   where cardinality(me.roles) > 0 and r.status = 'open' and r.closes_at > now() and r.user_id <> auth.uid()
     and (r.audience = 'any' or r.audience = any (me.roles))
   order by r.day, r.created_at limit 200;
$$;

-- Guests may call this one too: the app learns from it that the service exists.
create function public.my_experience_roles() returns text[]
language sql stable security definer set search_path = public as $$ select public.experience_roles(auth.uid()); $$;

create function public.my_experience_offers() returns setof jsonb
language sql stable security definer set search_path = public as $$
  select public.experience_request_json(r, auth.uid()) || jsonb_build_object('offer', jsonb_build_object(
      'id', o.id, 'role', o.provider_role, 'body', o.body, 'included', o.included, 'starts_at', o.starts_at,
      'hours', o.hours, 'price_fils', o.price_fils, 'status', o.status, 'sent_at', o.created_at)
      || case when o.status = 'chosen' and r.status = 'confirmed'
              then jsonb_build_object('phone', o.traveller_phone, 'place', o.place) else '{}'::jsonb end)
    from public.experience_offers o join public.experience_requests r on r.id = o.request_id
   where o.provider_id = auth.uid() and o.status <> 'withdrawn'
   order by o.created_at desc limit 200;
$$;

create function public.send_experience_offer(p_request uuid, p_role text, p_body text, p_included text, p_starts timestamptz,
    p_hours integer, p_price_fils integer, p_phone text) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); r public.experience_requests; o public.experience_offers; spare integer;
begin
  perform public.forget_old_experience_contacts();
  select * into r from public.experience_requests where id = p_request for update;
  if r.id is null or r.status <> 'open' or r.closes_at <= now() then
    raise exception 'This request is not open any more.' using errcode = '22023';
  end if;
  if r.user_id = uid then raise exception 'This is your own request.' using errcode = '22023'; end if;
  if p_role is null or not p_role = any (public.experience_roles(uid)) or r.audience not in ('any', p_role) then
    raise exception 'You cannot answer this request.' using errcode = '42501';
  end if;
  select * into o from public.experience_offers where request_id = r.id and provider_id = uid;
  if o.id is not null and o.status <> 'withdrawn' then
    raise exception 'You sent an offer for this request already.' using errcode = '22023';
  end if;
  if (select count(*) from public.experience_offers where request_id = r.id and status = 'waiting') >= 10 then
    raise exception 'This request has ten offers already.' using errcode = '22023';
  end if;
  if public.has_contact(p_body) or public.has_contact(p_included) then
    raise exception 'Leave phone numbers and links out of the text.' using errcode = '22023';
  end if;
  if coalesce(btrim(p_phone), '') !~ '^\+?[0-9 ]{9,16}$' then raise exception 'Check the phone number.' using errcode = '22023'; end if;
  spare := case when r.flexible then 2 else 0 end;
  if p_starts is null or public.amman_day(p_starts) not between r.day - spare and r.day + spare then
    raise exception 'Choose a day that fits the request.' using errcode = '22023';
  end if;
  if p_starts <= now() then raise exception 'Choose a time that has not passed.' using errcode = '22023'; end if;
  insert into public.experience_offers (request_id, provider_id, provider_role, body, included, starts_at, hours, price_fils, provider_phone)
  values (r.id, uid, p_role, btrim(p_body), btrim(p_included), p_starts, p_hours, p_price_fils, btrim(p_phone))
  on conflict (request_id, provider_id) do update set provider_role = excluded.provider_role, body = excluded.body,
    included = excluded.included, starts_at = excluded.starts_at, hours = excluded.hours, price_fils = excluded.price_fils,
    provider_phone = excluded.provider_phone, status = 'waiting', created_at = now();
  -- Sending again after taking an offer back does not send a second notification.
  if o.id is null then
    perform public.notify(r.user_id, 'experience_offer', 'You have a new offer', public.experience_name(uid, p_role),
      jsonb_build_object('request_id', r.id));
  end if;
exception
  when check_violation or not_null_violation then
    raise exception 'Check the details of your offer.' using errcode = '22023';
end $$;

create function public.withdraw_experience_offer(p_request uuid) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user();
begin
  -- Same order of locks as choosing, so that only one of the two wins.
  perform 1 from public.experience_requests where id = p_request for update;
  update public.experience_offers set status = 'withdrawn', provider_phone = null
   where request_id = p_request and provider_id = uid and status = 'waiting';
  if not found then raise exception 'This offer is not open any more.' using errcode = '22023'; end if;
end $$;

-- ── The admin ───────────────────────────────────────────────────────────────

create function public.remove_experience_request(p_request uuid, p_reason text) returns void
language plpgsql security definer set search_path = public as $$
declare r public.experience_requests; x record; why text := btrim(coalesce(p_reason, ''));
begin
  perform public.need_admin();
  if char_length(why) not between 3 and 300 then raise exception 'Say why.' using errcode = '22023'; end if;
  update public.experience_requests set status = 'removed', note = why, ended_at = now()
   where id = p_request and status in ('open', 'confirmed') returning * into r;
  if r.id is null then raise exception 'This request is not open any more.' using errcode = '22023'; end if;
  perform public.notify(r.user_id, 'experience_removed', 'Your request was removed', why, jsonb_build_object('request_id', r.id));
  for x in select provider_id from public.experience_offers where request_id = r.id and status in ('waiting', 'chosen') loop
    perform public.notify(x.provider_id, 'experience_removed', 'A request you answered was removed',
      (select name_en from public.towns where id = r.town), jsonb_build_object('request_id', r.id));
  end loop;
  update public.experience_offers set status = case status when 'waiting' then 'not_chosen' else status end,
    provider_phone = null, traveller_phone = null, place = null where request_id = r.id;
end $$;

-- As in 20261227013003, and the last kind is new: the traveller after a choice,
-- and any local person who may answer the request or has answered it.
create or replace function public.took_part(p_kind text, p_ref uuid, p_user uuid) returns boolean
language plpgsql stable security definer set search_path = public as $$
begin
  return case p_kind
    when 'activity' then exists (select 1 from public.activity_joins where activity_id = p_ref and user_id = p_user and status = 'joined')
    when 'food' then exists (select 1 from public.food_orders where id = p_ref and user_id = p_user and status in ('accepted', 'cooked', 'onWay', 'delivered'))
    when 'ride' then exists (select 1 from public.ride_requests where id = p_ref and user_id = p_user and status in ('confirmed', 'marked', 'completed', 'noShow', 'notDone'))
    when 'experience' then exists (select 1 from public.experience_requests r where r.id = p_ref and (
        (r.user_id = p_user and exists (select 1 from public.experience_offers o where o.request_id = r.id and o.status = 'chosen'))
        or exists (select 1 from public.experience_offers o where o.request_id = r.id and o.provider_id = p_user)
        or (r.user_id <> p_user and r.status = 'open' and cardinality(public.experience_roles(p_user)) > 0
            and (r.audience = 'any' or r.audience = any (public.experience_roles(p_user))))))
    else false end;
end $$;

-- ── Who may call what ───────────────────────────────────────────────────────

revoke all on function public.experience_roles(uuid), public.experience_name(uuid, text), public.first_name_of(uuid),
  public.has_contact(text), public.experience_live(public.experience_requests), public.forget_old_experience_contacts(),
  public.experience_offer_json(public.experience_offers), public.experience_request_json(public.experience_requests, uuid),
  public.took_part(text, uuid, uuid) from public, anon, authenticated;
revoke all on function public.send_experience_request(text, text, text, date, boolean, integer, integer), public.my_experience_requests(),
  public.decline_experience_offer(uuid), public.choose_experience_offer(uuid, text, text), public.close_experience_request(uuid),
  public.confirm_experience(uuid), public.cancel_experience(uuid, text), public.experience_board(), public.my_experience_roles(),
  public.my_experience_offers(), public.send_experience_offer(uuid, text, text, text, timestamptz, integer, integer, text),
  public.withdraw_experience_offer(uuid), public.remove_experience_request(uuid, text) from public, anon, authenticated;
grant execute on function public.send_experience_request(text, text, text, date, boolean, integer, integer), public.my_experience_requests(),
  public.decline_experience_offer(uuid), public.choose_experience_offer(uuid, text, text), public.close_experience_request(uuid),
  public.confirm_experience(uuid), public.cancel_experience(uuid, text), public.experience_board(), public.my_experience_roles(),
  public.my_experience_offers(), public.send_experience_offer(uuid, text, text, text, timestamptz, integer, integer, text),
  public.withdraw_experience_offer(uuid), public.remove_experience_request(uuid, text) to authenticated;
grant execute on function public.my_experience_roles() to anon;
