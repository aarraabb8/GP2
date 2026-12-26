-- Applied to the live database on 26 Dec 2026 with the owner's approval.
--
-- 1. Messages between a traveller and the guide of a confirmed booking
--    (GP1 FR-11.2). No phone number or e-mail is shared by the server.
-- 2. The service details a guide or partner types at sign-up are kept with
--    the application, so the admin can read them.
--
-- Only adds things. To undo: drop the three functions, the table
-- booking_messages and the column registration_requests.details.

create table public.booking_messages (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null references public.app_bookings(id) on delete cascade,
  sender_id uuid not null references public.users(id) on delete cascade,
  body text not null check (char_length(btrim(body)) between 1 and 1000),
  created_at timestamptz not null default now(),
  read_at timestamptz
);
create index booking_messages_booking_idx on public.booking_messages (booking_id, created_at);
create index booking_messages_sender_idx on public.booking_messages (sender_id);

alter table public.booking_messages enable row level security;
revoke all on public.booking_messages from anon, authenticated;
grant select on public.booking_messages to authenticated;

-- The two people talk through the functions below. An admin reads a
-- conversation only when there is a complaint about that booking.
create policy "admin reads messages of a complaint" on public.booking_messages
  for select to authenticated
  using ((select public.is_admin()) and exists (
    select 1 from public.complaints c where c.booking_id = booking_messages.booking_id));

-- Every booking the signed-in user may talk about or has talked about, newest
-- message first.
create function public.my_conversations()
returns table (booking_id uuid, trip_id uuid, title_en text, title_ar text, starts_at timestamptz,
               other_name text, i_am_guide boolean, can_send boolean,
               last_body text, last_at timestamptz, unread integer)
language sql stable security definer set search_path = public
as $$
  select b.id, b.trip_id, b.title_en, b.title_ar, b.starts_at,
         case when b.guide_id = auth.uid()
              then coalesce(nullif(btrim(concat_ws(' ', t.first_name, t.last_name)), ''), 'Traveller')
              else b.guide_name end,
         b.guide_id = auth.uid(),
         b.starts_at > now() - interval '3 days'
           and not exists (select 1 from booking_cancellations c where c.booking_id = b.id and c.status <> 'rejected'),
         m.body, m.created_at,
         (select count(*)::int from booking_messages x
           where x.booking_id = b.id and x.sender_id <> auth.uid() and x.read_at is null)
  from app_bookings b
  left join users t on t.id = b.user_id
  left join lateral (select body, created_at from booking_messages x
                      where x.booking_id = b.id order by x.created_at desc limit 1) m on true
  where auth.uid() in (b.user_id, b.guide_id) and b.user_id <> b.guide_id
    and (m.body is not null or (b.status in ('confirmed', 'completed') and b.starts_at > now() - interval '3 days'
         and not exists (select 1 from booking_cancellations c where c.booking_id = b.id and c.status <> 'rejected')))
  order by m.created_at desc nulls last, b.starts_at desc
  limit 200;
$$;

-- The latest 200 messages of one booking, oldest first. Marks the other
-- side's messages as read.
create function public.booking_conversation(p_booking_id uuid)
returns table (id uuid, body text, created_at timestamptz, mine boolean, is_read boolean)
language plpgsql security definer set search_path = public
as $$
begin
  if not exists (select 1 from app_bookings b where b.id = p_booking_id and auth.uid() in (b.user_id, b.guide_id)) then
    raise exception 'Booking not found' using errcode = '22023';
  end if;
  update booking_messages m set read_at = now()
   where m.booking_id = p_booking_id and m.sender_id <> auth.uid() and m.read_at is null;
  return query
    select x.id, x.body, x.created_at, x.sender_id = auth.uid(), x.read_at is not null
    from (select * from booking_messages m where m.booking_id = p_booking_id
           order by m.created_at desc limit 200) x
    order by x.created_at;
end $$;

create function public.send_booking_message(p_booking_id uuid, p_body text)
returns void
language plpgsql security definer set search_path = public
as $$
declare b app_bookings; other uuid; txt text := btrim(coalesce(p_body, ''));
begin
  if auth.uid() is null then raise exception 'Login required' using errcode = '42501'; end if;
  -- Locked, so that two sends at once cannot both pass the limit below.
  select * into b from app_bookings where id = p_booking_id and auth.uid() in (user_id, guide_id) for update;
  if not found or b.guide_id is null or b.user_id = b.guide_id then
    raise exception 'Booking not found' using errcode = '22023';
  end if;
  if b.status not in ('confirmed', 'completed') or b.starts_at <= now() - interval '3 days'
     or exists (select 1 from booking_cancellations c where c.booking_id = b.id and c.status <> 'rejected') then
    raise exception 'Messages are closed for this booking' using errcode = '22023';
  end if;
  if char_length(txt) not between 1 and 1000 then
    raise exception 'Write between 1 and 1000 characters' using errcode = '22023';
  end if;
  if (select count(*) from booking_messages m
       where m.booking_id = b.id and m.sender_id = auth.uid() and m.created_at > now() - interval '1 hour') >= 30 then
    raise exception 'Too many messages. Try again in an hour' using errcode = '22023';
  end if;

  other := case when b.user_id = auth.uid() then b.guide_id else b.user_id end;
  insert into booking_messages (booking_id, sender_id, body) values (b.id, auth.uid(), txt);
  -- One waiting notification per booking, without the text of the message.
  if exists (select 1 from users where id = other) and not exists (
       select 1 from notifications n where n.user_id = other and n.type = 'booking_message'
          and not n.is_read and n.data->>'booking_id' = b.id::text) then
    perform notify(other, 'booking_message', 'New message', 'About ' || coalesce(b.title_en, 'your trip') || '.',
                   jsonb_build_object('booking_id', b.id));
  end if;
end $$;

revoke all on function public.my_conversations() from public, anon;
revoke all on function public.booking_conversation(uuid) from public, anon;
revoke all on function public.send_booking_message(uuid, text) from public, anon;
grant execute on function public.my_conversations() to authenticated;
grant execute on function public.booking_conversation(uuid) to authenticated;
grant execute on function public.send_booking_message(uuid, text) to authenticated;

alter table public.registration_requests
  add column details jsonb not null default '{}'::jsonb
  check (jsonb_typeof(details) = 'object' and pg_column_size(details) < 8000);
grant insert (details) on public.registration_requests to authenticated;
