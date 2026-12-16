-- Tourists cannot read public.guides (it holds private fields), so the old
-- EXISTS check on guides inside the group_trips policy always failed for them
-- and approved trips were hidden from everyone except their own guide.
-- This helper answers only "is this guide approved?" and nothing else.
create or replace function public.guide_is_approved(p_guide_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.guides
    where id = p_guide_id and approval_status = 'approved'
  );
$$;

revoke all on function public.guide_is_approved(uuid) from public;
grant execute on function public.guide_is_approved(uuid) to anon, authenticated;

drop policy if exists "approved published trips are public" on public.group_trips;
create policy "approved published trips are public" on public.group_trips
  for select
  using (
    (published and review_status = 'approved' and public.guide_is_approved(guide_id))
    or guide_id = auth.uid()
    or public.is_admin()
  );
