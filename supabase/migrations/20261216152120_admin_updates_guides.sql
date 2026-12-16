-- Admins can edit guide rows directly (for example licence_verified after checking the licence).
drop policy if exists "Admin updates guides" on public.guides;
create policy "Admin updates guides" on public.guides for update to authenticated
  using (public.is_admin()) with check (public.is_admin());