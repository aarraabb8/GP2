-- Photos for guides and tourists.
-- Every user uploads into their own folder of the public "photos" bucket
-- (photos/<user id>/...). Wherever a photo is attached, the database checks
-- that the URL points into the right person's folder, so nobody can attach
-- another user's file or an outside link.

-- Public URL prefix of the photos bucket in this project.
create or replace function public.photo_url_prefix()
returns text language sql immutable as $$
  select 'https://nwtrhomjfaazotlvnjju.supabase.co/storage/v1/object/public/photos/'::text
$$;

-- True when p_url is a file inside p_owner's folder of the photos bucket.
create or replace function public.is_own_photo_url(p_url text, p_owner uuid)
returns boolean language sql immutable set search_path = public as $$
  select p_url is not null and p_owner is not null
     and length(p_url) <= 500
     and position('..' in p_url) = 0
     and left(p_url, length(public.photo_url_prefix()) + 37) = public.photo_url_prefix() || p_owner::text || '/'
     and length(p_url) > length(public.photo_url_prefix()) + 37
$$;

-- True for an image that ships inside the app (assets/images/...).
create or replace function public.is_app_asset(p_path text)
returns boolean language sql immutable as $$
  select p_path ~ '^assets/images/[A-Za-z0-9_/.-]+\.(png|jpg|jpeg|webp)$' and position('..' in p_path) = 0
$$;

-- 1. Profile photo: must be in the user's own folder.
create or replace function public.users_photo_guard()
returns trigger language plpgsql set search_path = public as $$
begin
  if auth.uid() is null or public.is_admin() then
    return new;
  end if;
  if new.profile_photo is not null
     and (tg_op = 'INSERT' or new.profile_photo is distinct from old.profile_photo)
     and not public.is_own_photo_url(new.profile_photo, new.id) then
    raise exception 'Profile photo must be uploaded to your own photos folder' using errcode = '22023';
  end if;
  return new;
end $$;

create trigger users_photo_guard before insert or update of profile_photo on public.users
  for each row execute function public.users_photo_guard();

-- 2. Guide gallery: each photo must be in that guide's own folder.
create or replace function public.guide_photos_url_guard()
returns trigger language plpgsql set search_path = public as $$
begin
  if auth.uid() is null or public.is_admin() then
    return new;
  end if;
  if not public.is_own_photo_url(new.url, new.guide_id) then
    raise exception 'Guide photos must be uploaded to the guide''s own photos folder' using errcode = '22023';
  end if;
  return new;
end $$;

create trigger guide_photos_url_guard before insert or update of url, guide_id on public.guide_photos
  for each row execute function public.guide_photos_url_guard();

-- 3. Group trip cover: an app image or a photo in the guide's own folder.
--    Changing it already sends the trip back to admin review.
create or replace function public.group_trips_image_guard()
returns trigger language plpgsql set search_path = public as $$
begin
  if auth.uid() is null or public.is_admin() then
    return new;
  end if;
  if new.image is not null
     and (tg_op = 'INSERT' or new.image is distinct from old.image)
     and not (public.is_app_asset(new.image) or public.is_own_photo_url(new.image, new.guide_id)) then
    raise exception 'Trip photo must be an app image or a photo in your own photos folder' using errcode = '22023';
  end if;
  return new;
end $$;

create trigger group_trips_image_guard before insert or update of image on public.group_trips
  for each row execute function public.group_trips_image_guard();

-- 4. Photos of places, added by tourists and guides, checked by an admin.
create table public.place_photos (
  id uuid primary key default gen_random_uuid(),
  target_type text not null check (target_type in ('destination', 'restaurant', 'hidden_gem', 'group_trip')),
  target_id text not null,              -- destinations.id / group_trips.id as text, or the restaurant / gem id
  url text not null check (length(url) <= 500),
  caption_en text check (char_length(caption_en) <= 280),
  caption_ar text check (char_length(caption_ar) <= 280),
  uploaded_by uuid not null default auth.uid() references public.users(id) on delete cascade,
  -- The uploader confirms they took the photo. Photos from elsewhere (admin only)
  -- need full credit instead.
  rights_confirmed boolean not null default false,
  author text,
  license text,
  source_url text,
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  review_note text,
  reviewed_by uuid references public.users(id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  check (rights_confirmed or (author is not null and license is not null and source_url is not null))
);
create index place_photos_target_idx on public.place_photos (target_type, target_id) where status = 'approved';
create index place_photos_uploader_idx on public.place_photos (uploaded_by);
create index place_photos_pending_idx on public.place_photos (created_at) where status = 'pending';

create or replace function public.place_photos_guard()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := auth.uid();
  v_ok boolean;
begin
  if v_uid is null or public.is_admin() then
    return new;
  end if;

  if tg_op = 'UPDATE' then
    raise exception 'Only an admin can change a photo after it is added' using errcode = '42501';
  end if;

  new.uploaded_by := v_uid;
  new.status := 'pending';
  new.review_note := null;
  new.reviewed_by := null;
  new.reviewed_at := null;

  if not new.rights_confirmed then
    raise exception 'Confirm that you took this photo' using errcode = '22023';
  end if;
  if not public.is_own_photo_url(new.url, v_uid) then
    raise exception 'Upload the photo to your own photos folder first' using errcode = '22023';
  end if;

  v_ok := case new.target_type
    when 'destination' then exists (
      select 1 from public.destinations d where d.id::text = new.target_id and d.status = 'approved')
    when 'restaurant' then exists (
      select 1 from public.restaurants r where r.id = new.target_id and r.is_active)
    when 'hidden_gem' then exists (
      select 1 from public.hidden_gems g where g.id = new.target_id and g.is_active)
    when 'group_trip' then exists (
      select 1 from public.group_trips t
      where t.id::text = new.target_id
        and (t.guide_id = v_uid or exists (
          select 1 from public.app_bookings b
          where b.trip_id = t.id and b.user_id = v_uid and b.status in ('pending', 'confirmed', 'completed'))))
    else false
  end;
  if not v_ok then
    raise exception 'You cannot add a photo to this place' using errcode = '42501';
  end if;

  if (select count(*) from public.place_photos p where p.uploaded_by = v_uid and p.status = 'pending') >= 30 then
    raise exception 'You have 30 photos waiting for review. Please wait before adding more' using errcode = '54000';
  end if;

  return new;
end $$;

create trigger place_photos_guard before insert or update on public.place_photos
  for each row execute function public.place_photos_guard();

alter table public.place_photos enable row level security;

create policy "approved photos are public, own photos visible to owner" on public.place_photos
  for select using (status = 'approved' or uploaded_by = auth.uid() or public.is_admin());
create policy "signed-in users add own photos" on public.place_photos
  for insert to authenticated with check (uploaded_by = auth.uid() or public.is_admin());
create policy "owner or admin deletes photos" on public.place_photos
  for delete to authenticated using (uploaded_by = auth.uid() or public.is_admin());
create policy "admin updates photos" on public.place_photos
  for update to authenticated using (public.is_admin()) with check (public.is_admin());

revoke all on public.place_photos from anon, authenticated;
grant select on public.place_photos to anon, authenticated;
grant insert, update, delete on public.place_photos to authenticated;

-- Admin approves or rejects a photo.
create or replace function public.review_place_photo(p_photo_id uuid, p_decision text, p_note text default null)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then
    raise exception 'Only admins can review photos' using errcode = '42501';
  end if;
  if p_decision not in ('approved', 'rejected') then
    raise exception 'Decision must be approved or rejected' using errcode = '22023';
  end if;
  update public.place_photos
     set status = p_decision, review_note = p_note, reviewed_by = auth.uid(), reviewed_at = now()
   where id = p_photo_id;
  if not found then
    raise exception 'Photo not found' using errcode = 'P0002';
  end if;
end $$;

revoke all on function public.review_place_photo(uuid, text, text) from public, anon;
grant execute on function public.review_place_photo(uuid, text, text) to authenticated;

-- 5. Stop anyone from listing every file in the photos bucket. Photos still
--    load from their public URL; listing is limited to your own folder.
drop policy if exists "Anyone reads photos" on storage.objects;
create policy "Owners and admins list photos" on storage.objects
  for select to authenticated
  using (bucket_id = 'photos' and ((storage.foldername(name))[1] = (auth.uid())::text or public.is_admin()));
