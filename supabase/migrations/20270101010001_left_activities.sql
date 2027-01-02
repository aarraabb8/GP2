-- What the signed-in user joined and then left, for Bookings > Cancelled.
--
-- my_activities() answers only what is still joined, so an activity that
-- somebody left was nowhere in the app. This adds one read-only function. It
-- changes no table, no row and no other function, and it does not give the
-- phone number of the group.
--
-- Needs 20261227013001_activities_and_groups.
-- Undo: drop function public.my_left_activities();

create function public.my_left_activities() returns setof jsonb
language sql stable security definer set search_path = public as $$
  select public.activity_json(a) || jsonb_build_object('people', j.people)
    from public.activity_joins j
    join public.activities a on a.id = j.activity_id
   where j.user_id = auth.uid() and j.status = 'left'
   order by a.starts_at desc limit 100;
$$;

revoke all on function public.my_left_activities() from public, anon, authenticated;
grant execute on function public.my_left_activities() to authenticated;
