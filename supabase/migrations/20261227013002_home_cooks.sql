-- NOT APPLIED to the live database. Tested on a local copy only (27 Dec 2026).
-- Needs 20261227013001_activities_and_groups.sql.
--
-- Home cooks. A cook is an approved food provider (service_providers) who
-- opened a kitchen page. The cook's address is never asked for or stored.
-- Payment is cash on delivery, between the two people.
--
-- Only adds things. To undo: drop the functions of this file, the tables
-- food_orders, cook_days_off, cook_dishes, cook_kitchens, and run the
-- took_part function of the file before again.

create table public.cook_kitchens (
  cook_id uuid primary key references public.service_providers(id) on delete cascade,
  town text not null references public.towns(id),
  words text not null default '' check (char_length(words) <= 200),
  delivers boolean not null default true,
  delivery_fee_fils integer not null default 2000 check (delivery_fee_fils between 0 and 20000),
  days_before integer not null default 1 check (days_before between 1 and 7),
  created_at timestamptz not null default now()
);
create index cook_kitchens_town_idx on public.cook_kitchens (town);

create table public.cook_dishes (
  id uuid primary key default gen_random_uuid(),
  cook_id uuid not null references public.cook_kitchens(cook_id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 2 and 60),
  about text not null default '' check (char_length(about) <= 120),
  price_fils integer not null check (price_fils between 500 and 100000),
  facts text[] not null default '{}' check (facts <@ array['meat', 'gluten', 'nuts', 'dairy', 'vegetarian']),
  max_per_day integer not null default 20 check (max_per_day between 1 and 100),
  available boolean not null default true,
  created_at timestamptz not null default now()
);
create index cook_dishes_cook_idx on public.cook_dishes (cook_id);

create table public.cook_days_off (
  cook_id uuid not null references public.cook_kitchens(cook_id) on delete cascade,
  day date not null,
  primary key (cook_id, day)
);

create sequence public.food_order_number start 1001;

create table public.food_orders (
  id uuid primary key default gen_random_uuid(),
  number text not null unique default 'F-' || nextval('public.food_order_number'),
  cook_id uuid not null references public.cook_kitchens(cook_id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  -- Names and prices at the time of ordering: [{id, name, n, price}]
  lines jsonb not null,
  food_fils integer not null check (food_fils > 0),
  delivery_fils integer not null check (delivery_fils >= 0),
  deliver_at timestamptz not null,
  -- Both are removed when the order is over (see below).
  place text check (char_length(place) <= 200),
  phone text check (phone is null or phone ~ '^\+?[0-9 ]{9,16}$'),
  notes text check (char_length(notes) <= 300),
  status text not null default 'waiting'
    check (status in ('waiting', 'accepted', 'cooked', 'onWay', 'delivered', 'declined', 'cancelled')),
  reason text,
  created_at timestamptz not null default now(),
  answered_at timestamptz
);
create index food_orders_cook_idx on public.food_orders (cook_id, deliver_at);
create index food_orders_user_idx on public.food_orders (user_id, created_at);

alter table public.cook_kitchens enable row level security;
alter table public.cook_dishes enable row level security;
alter table public.cook_days_off enable row level security;
alter table public.food_orders enable row level security;
revoke all on public.cook_kitchens, public.cook_dishes, public.cook_days_off, public.food_orders from anon, authenticated;
revoke all on sequence public.food_order_number from anon, authenticated;
-- An admin sees orders without the address and the phone number.
grant select on public.cook_kitchens, public.cook_dishes to authenticated;
grant select (id, number, cook_id, user_id, lines, food_fils, delivery_fils, deliver_at, status, reason, created_at, answered_at)
  on public.food_orders to authenticated;
create policy "admin reads kitchens" on public.cook_kitchens for select to authenticated using ((select public.is_admin()));
create policy "admin reads dishes" on public.cook_dishes for select to authenticated using ((select public.is_admin()));
create policy "admin reads food orders" on public.food_orders for select to authenticated using ((select public.is_admin()));

create trigger audit_cook_dishes after insert or update or delete on public.cook_dishes
  for each row execute function public.audit_row();

-- ── Helpers ─────────────────────────────────────────────────────────────────

create function public.amman_day(p timestamptz) returns date
language sql immutable set search_path = public as $$ select (p at time zone 'Asia/Amman')::date $$;

-- The approved food provider who is calling.
create function public.need_cook() returns uuid
language plpgsql stable security definer set search_path = public as $$
begin
  if coalesce(public.my_approved_provider_type(), '') <> 'food' then
    raise exception 'Only approved food providers can do this.' using errcode = '42501';
  end if;
  return auth.uid();
end $$;

-- An order nobody answered ends after 24 hours, or when the meal time comes.
create function public.food_open(o public.food_orders) returns boolean
language sql stable set search_path = public as $$
  select o.status = 'waiting' and now() < least(o.created_at + interval '24 hours', o.deliver_at);
$$;

-- Portions of a dish promised on a day.
create function public.dish_promised(p_dish uuid, p_day date) returns integer
language sql stable security definer set search_path = public as $$
  select coalesce(sum((l ->> 'n')::int), 0)::int
    from public.cook_dishes d
    join public.food_orders o on o.cook_id = d.cook_id and public.amman_day(o.deliver_at) = p_day
         and (o.status in ('accepted', 'cooked', 'onWay', 'delivered') or public.food_open(o))
    cross join jsonb_array_elements(o.lines) l
   where d.id = p_dish and l ->> 'id' = p_dish::text;
$$;

create function public.kitchen_json(k public.cook_kitchens, p_own boolean) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('id', k.cook_id, 'name', p.business_name, 'town', k.town, 'words', k.words,
    'delivers', k.delivers, 'fee', k.delivery_fee_fils, 'days_before', k.days_before,
    'dishes', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'name', d.name, 'about', d.about,
        'price', d.price_fils, 'facts', d.facts, 'max', d.max_per_day, 'on', d.available) order by d.created_at)
        from public.cook_dishes d where d.cook_id = k.cook_id and (p_own or d.available)), '[]'::jsonb),
    'days_off', coalesce((select jsonb_agg(f.day order by f.day) from public.cook_days_off f
        where f.cook_id = k.cook_id and f.day >= public.amman_day(now())), '[]'::jsonb),
    -- How many are promised, so the app can say a day is full. No names.
    'promised', coalesce((select jsonb_agg(jsonb_build_object('dish', x.dish, 'day', x.day, 'n', x.n)) from (
        select l ->> 'id' as dish, public.amman_day(o.deliver_at) as day, sum((l ->> 'n')::int) as n
          from public.food_orders o cross join jsonb_array_elements(o.lines) l
         where o.cook_id = k.cook_id and o.deliver_at > now()
           and (o.status in ('accepted', 'cooked', 'onWay') or public.food_open(o)) group by 1, 2) x), '[]'::jsonb))
  from public.service_providers p where p.id = k.cook_id;
$$;

create function public.food_order_json(o public.food_orders, p_for_cook boolean) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('id', o.id, 'number', o.number, 'cook_id', o.cook_id, 'lines', o.lines,
    'delivery', o.delivery_fils, 'when', o.deliver_at, 'created_at', o.created_at, 'status', o.status,
    'reason', o.reason, 'notes', coalesce(o.notes, ''),
    'cook_name', (select business_name from public.service_providers where id = o.cook_id),
    -- The cook sees the address and the phone number only after accepting.
    'place', case when p_for_cook and o.status = 'waiting' then '' else coalesce(o.place, '') end,
    'phone', case when p_for_cook and o.status = 'waiting' then '' else coalesce(o.phone, '') end,
    'person', case when p_for_cook then public.person_name(o.user_id) else '' end,
    'problem', (select r.body from public.service_reports r where r.kind = 'food' and r.ref_id = o.id and r.user_id = o.user_id
                  and not p_for_cook));
$$;

-- ── Everyone ────────────────────────────────────────────────────────────────

-- Kitchens of approved cooks with at least one dish. Guests too.
create function public.home_cooks() returns setof jsonb
language sql stable security definer set search_path = public as $$
  select public.kitchen_json(k, false)
    from public.cook_kitchens k join public.service_providers p on p.id = k.cook_id
   where p.approval_status = 'approved' and p.provider_type = 'food'
     and exists (select 1 from public.cook_dishes d where d.cook_id = k.cook_id and d.available)
   order by k.created_at limit 200;
$$;

-- p_items: {"<dish id>": count}
create function public.place_food_order(p_cook uuid, p_items jsonb, p_when timestamptz, p_place text,
                                        p_phone text, p_notes text default null) returns uuid
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); k public.cook_kitchens; it record; d public.cook_dishes; n int;
        day date := public.amman_day(p_when); lines jsonb := '[]'; food int := 0; new_id uuid;
begin
  -- One order at a time per kitchen, so two people cannot take the last portion.
  select * into k from public.cook_kitchens where cook_id = p_cook for update;
  if k.cook_id is null or not public.is_provider_approved(p_cook) then
    raise exception 'This cook is not available.' using errcode = '22023';
  end if;
  if p_cook = uid then raise exception 'You cannot order from yourself.' using errcode = '22023'; end if;
  if not k.delivers then raise exception 'This cook does not deliver now.' using errcode = '22023'; end if;
  if p_when is null or p_when <= now() or day < public.amman_day(now()) + k.days_before then
    raise exception 'Order at least % day(s) before.', k.days_before using errcode = '22023';
  end if;
  if day > public.amman_day(now()) + 90 then raise exception 'Choose a closer date.' using errcode = '22023'; end if;
  if exists (select 1 from public.cook_days_off f where f.cook_id = p_cook and f.day = amman_day(p_when)) then
    raise exception 'The cook does not work on this day.' using errcode = '22023';
  end if;
  if char_length(coalesce(btrim(p_place), '')) < 3 then raise exception 'Say where to deliver.' using errcode = '22023'; end if;
  if coalesce(btrim(p_phone), '') !~ '^\+?[0-9 ]{9,16}$' then raise exception 'Check the phone number.' using errcode = '22023'; end if;
  -- Orders that ended without an answer: their address is not needed any more.
  update public.food_orders o set place = null, phone = null
   where o.status = 'waiting' and o.place is not null and not public.food_open(o);
  if (select count(*) from public.food_orders o where o.user_id = uid and public.food_open(o)) >= 5 then
    raise exception 'Five of your orders are waiting for an answer already.' using errcode = '22023';
  end if;
  if p_items is null or jsonb_typeof(p_items) <> 'object' then raise exception 'Choose at least one dish.' using errcode = '22023'; end if;

  for it in select key, value from jsonb_each_text(p_items) loop
    if it.value !~ '^[0-9]{1,3}$' then raise exception 'Check the portions.' using errcode = '22023'; end if;
    n := it.value::int;
    continue when n = 0;
    select * into d from public.cook_dishes x where x.id::text = it.key and x.cook_id = p_cook and x.available;
    if d.id is null then raise exception 'A dish is no longer on the menu.' using errcode = '22023'; end if;
    if public.dish_promised(d.id, day) + n > d.max_per_day then
      raise exception 'The cook cannot make that many on this day.' using errcode = '22023';
    end if;
    lines := lines || jsonb_build_object('id', d.id, 'name', d.name, 'n', n, 'price', d.price_fils);
    food := food + d.price_fils * n;
  end loop;
  if food = 0 then raise exception 'Choose at least one dish.' using errcode = '22023'; end if;

  insert into public.food_orders (cook_id, user_id, lines, food_fils, delivery_fils, deliver_at, place, phone, notes)
  values (p_cook, uid, lines, food, k.delivery_fee_fils, p_when, btrim(p_place), btrim(p_phone), nullif(btrim(p_notes), ''))
  returning id into new_id;
  perform public.notify(p_cook, 'food_order', 'New food order', 'Answer within 24 hours.', jsonb_build_object('order_id', new_id));
  return new_id;
exception when check_violation then
  raise exception 'Check the order.' using errcode = '22023';
end $$;

create function public.my_food_orders() returns setof jsonb
language sql stable security definer set search_path = public as $$
  select public.food_order_json(o, false) from public.food_orders o
   where o.user_id = auth.uid() order by o.created_at desc limit 200;
$$;

create function public.cancel_food_order(p_order uuid) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_user(); o public.food_orders;
begin
  update public.food_orders x set status = 'cancelled', place = null, phone = null
   where x.id = p_order and x.user_id = uid and x.status = 'waiting' returning * into o;
  if o.id is null then raise exception 'The cook has answered already.' using errcode = '22023'; end if;
  perform public.notify(o.cook_id, 'food_cancelled', 'A food order was cancelled', o.number, jsonb_build_object('order_id', o.id));
end $$;

-- ── The cook ────────────────────────────────────────────────────────────────

-- Null when the caller has no kitchen page yet.
create function public.my_kitchen() returns jsonb
language sql stable security definer set search_path = public as $$
  select public.kitchen_json(k, true) from public.cook_kitchens k where k.cook_id = auth.uid();
$$;

create function public.save_kitchen(p_town text, p_words text, p_delivers boolean, p_fee_fils integer, p_days_before integer) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_cook();
begin
  insert into public.cook_kitchens (cook_id, town, words, delivers, delivery_fee_fils, days_before)
  values (uid, p_town, coalesce(btrim(p_words), ''), p_delivers, p_fee_fils, p_days_before)
  on conflict (cook_id) do update set town = excluded.town, words = excluded.words, delivers = excluded.delivers,
    delivery_fee_fils = excluded.delivery_fee_fils, days_before = excluded.days_before;
exception when check_violation or not_null_violation or foreign_key_violation then
  raise exception 'Check the kitchen details.' using errcode = '22023';
end $$;

-- p_id null adds a dish. Orders keep the name and price they were made with.
create function public.save_dish(p_id uuid, p_name text, p_about text, p_price_fils integer, p_facts text[],
                                 p_max integer, p_available boolean) returns uuid
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_cook(); out_id uuid;
begin
  if not exists (select 1 from public.cook_kitchens where cook_id = uid) then
    raise exception 'Open your kitchen page first.' using errcode = '22023';
  end if;
  if 'meat' = any (p_facts) and 'vegetarian' = any (p_facts) then
    raise exception 'A dish cannot be vegetarian and have meat.' using errcode = '22023';
  end if;
  if p_id is null then
    if (select count(*) from public.cook_dishes where cook_id = uid) >= 40 then
      raise exception 'Forty dishes is the most.' using errcode = '22023';
    end if;
    insert into public.cook_dishes (cook_id, name, about, price_fils, facts, max_per_day, available)
    values (uid, btrim(p_name), coalesce(btrim(p_about), ''), p_price_fils, coalesce(p_facts, '{}'), p_max, coalesce(p_available, true))
    returning id into out_id;
  else
    update public.cook_dishes set name = btrim(p_name), about = coalesce(btrim(p_about), ''), price_fils = p_price_fils,
      facts = coalesce(p_facts, '{}'), max_per_day = p_max, available = coalesce(p_available, true)
     where id = p_id and cook_id = uid returning id into out_id;
    if out_id is null then raise exception 'Dish not found.' using errcode = '22023'; end if;
  end if;
  return out_id;
exception when check_violation or not_null_violation then
  raise exception 'Check the dish details.' using errcode = '22023';
end $$;

create function public.set_cook_day_off(p_day date, p_off boolean) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_cook();
begin
  if not p_off then
    delete from public.cook_days_off where cook_id = uid and day = p_day;
    return;
  end if;
  if p_day is null or p_day < public.amman_day(now()) then raise exception 'Choose a day that has not passed.' using errcode = '22023'; end if;
  if exists (select 1 from public.food_orders o where o.cook_id = uid and o.status in ('accepted', 'cooked', 'onWay')
              and public.amman_day(o.deliver_at) = p_day) then
    raise exception 'You accepted an order for this day.' using errcode = '22023';
  end if;
  insert into public.cook_days_off (cook_id, day) values (uid, p_day) on conflict do nothing;
exception when foreign_key_violation then
  raise exception 'Open your kitchen page first.' using errcode = '22023';
end $$;

create function public.cook_orders() returns setof jsonb
language sql stable security definer set search_path = public as $$
  select public.food_order_json(o, true) from public.food_orders o
   where o.cook_id = auth.uid() and o.status <> 'cancelled' order by o.deliver_at desc limit 300;
$$;

create function public.answer_food_order(p_order uuid, p_accept boolean, p_reason text default null) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_cook(); o public.food_orders;
begin
  select * into o from public.food_orders where id = p_order and cook_id = uid for update;
  if o.id is null or p_accept is null or not (public.food_open(o) or (not p_accept and o.status = 'accepted' and o.deliver_at > now())) then
    raise exception 'This order is no longer open.' using errcode = '22023';
  end if;
  if not p_accept and char_length(coalesce(btrim(p_reason), '')) not between 2 and 200 then
    raise exception 'Say why.' using errcode = '22023';
  end if;
  if p_accept and exists (select 1 from public.cook_days_off f where f.cook_id = uid and f.day = public.amman_day(o.deliver_at)) then
    raise exception 'This is one of your days off.' using errcode = '22023';
  end if;
  update public.food_orders set status = case when p_accept then 'accepted' else 'declined' end, answered_at = now(),
    reason = case when p_accept then null else btrim(p_reason) end,
    place = case when p_accept then place end, phone = case when p_accept then phone end
   where id = o.id;
  perform public.notify(o.user_id, case when p_accept then 'food_accepted' else 'food_declined' end,
    case when p_accept then 'Your food order was accepted' else 'The cook cannot make your order' end,
    case when p_accept then o.number else btrim(p_reason) end, jsonb_build_object('order_id', o.id));
end $$;

-- accepted → cooked → on its way → delivered, from the day before the meal.
create function public.advance_food_order(p_order uuid) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid := public.need_cook(); o public.food_orders; nxt text;
begin
  select * into o from public.food_orders where id = p_order and cook_id = uid for update;
  nxt := case o.status when 'accepted' then 'cooked' when 'cooked' then 'onWay' when 'onWay' then 'delivered' end;
  if nxt is null then raise exception 'Nothing is left to do here.' using errcode = '22023'; end if;
  if o.deliver_at > now() + interval '24 hours' then raise exception 'It is too early for this.' using errcode = '22023'; end if;
  -- The address and the phone number are not needed after the delivery.
  update public.food_orders set status = nxt, place = case when nxt <> 'delivered' then place end,
    phone = case when nxt <> 'delivered' then phone end where id = o.id;
  perform public.notify(o.user_id, 'food_' || lower(nxt),
    case nxt when 'cooked' then 'Your food is ready' when 'onWay' then 'Your food is on its way' else 'Your food was delivered' end,
    o.number, jsonb_build_object('order_id', o.id));
end $$;

create or replace function public.took_part(p_kind text, p_ref uuid, p_user uuid) returns boolean
language plpgsql stable security definer set search_path = public as $$
begin
  return case p_kind
    when 'activity' then exists (select 1 from public.activity_joins where activity_id = p_ref and user_id = p_user and status = 'joined')
    when 'food' then exists (select 1 from public.food_orders where id = p_ref and user_id = p_user and status in ('accepted', 'cooked', 'onWay', 'delivered'))
    else false end;
end $$;

revoke all on function public.amman_day(timestamptz), public.need_cook(), public.food_open(public.food_orders),
  public.dish_promised(uuid, date), public.kitchen_json(public.cook_kitchens, boolean),
  public.food_order_json(public.food_orders, boolean) from public, anon, authenticated;
revoke all on function public.home_cooks(), public.place_food_order(uuid, jsonb, timestamptz, text, text, text),
  public.my_food_orders(), public.cancel_food_order(uuid), public.my_kitchen(),
  public.save_kitchen(text, text, boolean, integer, integer), public.save_dish(uuid, text, text, integer, text[], integer, boolean),
  public.set_cook_day_off(date, boolean), public.cook_orders(), public.answer_food_order(uuid, boolean, text),
  public.advance_food_order(uuid) from public, anon, authenticated;
grant execute on function public.home_cooks() to anon, authenticated;
grant execute on function public.place_food_order(uuid, jsonb, timestamptz, text, text, text),
  public.my_food_orders(), public.cancel_food_order(uuid), public.my_kitchen(),
  public.save_kitchen(text, text, boolean, integer, integer), public.save_dish(uuid, text, text, integer, text[], integer, boolean),
  public.set_cook_day_off(date, boolean), public.cook_orders(), public.answer_food_order(uuid, boolean, text),
  public.advance_food_order(uuid) to authenticated;
