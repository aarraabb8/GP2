-- Two things the admin dashboard already has buttons for but the server could not save.
-- Undo: supabase/manual_setup/UNDO_booking_flow_fixes.sql

-- Private notes admins write on a booking. Travellers and guides can never read them.
create table public.booking_admin_notes (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null references public.app_bookings(id) on delete cascade,
  admin_id uuid not null default auth.uid(),
  note text not null check (length(btrim(note)) between 1 and 2000),
  created_at timestamptz not null default now()
);
create index booking_admin_notes_booking_idx on public.booking_admin_notes (booking_id);
alter table public.booking_admin_notes enable row level security;
revoke all on public.booking_admin_notes from anon, authenticated;
grant select, insert on public.booking_admin_notes to authenticated;
create policy "admin reads booking notes" on public.booking_admin_notes
  for select to authenticated using (public.is_admin());
create policy "admin adds booking notes" on public.booking_admin_notes
  for insert to authenticated with check (public.is_admin() and admin_id = auth.uid());
create trigger audit_booking_admin_notes after insert on public.booking_admin_notes
  for each row execute function public.audit_row();

-- "Flag for re-check" on a restaurant whose source needs checking again.
alter table public.restaurants add column needs_recheck boolean not null default false;
