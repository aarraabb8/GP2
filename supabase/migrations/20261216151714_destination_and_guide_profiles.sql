-- Rich destination pages and public guide profiles (2026-12-16).
-- Only adds columns, tables, policies and one function. Nothing is removed.

-- 1. Destinations: bilingual text, visiting info, prices with their source.
alter table public.destinations
  add column if not exists slug text unique,
  add column if not exists title_ar text,
  add column if not exists summary_en text,
  add column if not exists summary_ar text,
  add column if not exists description_ar text,
  add column if not exists visit_duration_en text,
  add column if not exists visit_duration_ar text,
  add column if not exists best_time_en text,
  add column if not exists best_time_ar text,
  add column if not exists tips_en text[] not null default '{}',
  add column if not exists tips_ar text[] not null default '{}',
  add column if not exists opening_hours jsonb,
  add column if not exists ticket_prices jsonb,
  add column if not exists prices_source text,
  add column if not exists prices_checked_on date,
  add column if not exists prices_confirmed boolean not null default false,
  add column if not exists is_sample boolean not null default false,
  add column if not exists updated_at timestamptz not null default now();

comment on column public.destinations.ticket_prices is
  'Array of {audience_en, audience_ar, price_fils (null = unknown), note_en}. 1 JOD = 1000 fils.';
comment on column public.destinations.is_sample is
  'true = made-up demo content. Real places are false.';

-- 2. Photos with credit (author, licence, source page).
create table if not exists public.destination_photos (
  id uuid primary key default gen_random_uuid(),
  destination_id uuid not null references public.destinations(id) on delete cascade,
  url text not null check (url ~ '^https://'),
  caption_en text,
  caption_ar text,
  author text,
  license text,
  source_url text,
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);
create index if not exists destination_photos_dest_idx on public.destination_photos (destination_id, sort_order);

-- 3. Things to do at a destination.
create table if not exists public.destination_activities (
  id uuid primary key default gen_random_uuid(),
  destination_id uuid not null references public.destinations(id) on delete cascade,
  name_en text not null,
  name_ar text,
  description_en text,
  description_ar text,
  duration_minutes int check (duration_minutes > 0),
  difficulty text check (difficulty in ('easy', 'moderate', 'hard')),
  price_fils int check (price_fils >= 0),
  price_note_en text,
  sort_order int not null default 0
);
create index if not exists destination_activities_dest_idx on public.destination_activities (destination_id, sort_order);

alter table public.destination_photos enable row level security;
alter table public.destination_activities enable row level security;

create policy "read photos of visible destinations" on public.destination_photos for select
  using (public.is_admin() or exists (select 1 from public.destinations d
         where d.id = destination_id and (d.status = 'approved' or d.created_by = (select auth.uid()))));
create policy "admin or creator of pending destination writes photos" on public.destination_photos for all to authenticated
  using (public.is_admin() or exists (select 1 from public.destinations d
         where d.id = destination_id and d.created_by = (select auth.uid()) and d.status = 'pending'))
  with check (public.is_admin() or exists (select 1 from public.destinations d
         where d.id = destination_id and d.created_by = (select auth.uid()) and d.status = 'pending'));

create policy "read activities of visible destinations" on public.destination_activities for select
  using (public.is_admin() or exists (select 1 from public.destinations d
         where d.id = destination_id and (d.status = 'approved' or d.created_by = (select auth.uid()))));
create policy "admin or creator of pending destination writes activities" on public.destination_activities for all to authenticated
  using (public.is_admin() or exists (select 1 from public.destinations d
         where d.id = destination_id and d.created_by = (select auth.uid()) and d.status = 'pending'))
  with check (public.is_admin() or exists (select 1 from public.destinations d
         where d.id = destination_id and d.created_by = (select auth.uid()) and d.status = 'pending'));

revoke all on public.destination_photos, public.destination_activities from anon, authenticated;
grant select on public.destination_photos, public.destination_activities to anon, authenticated;
grant insert, update, delete on public.destination_photos, public.destination_activities to authenticated;

-- 4. Guide profile fields. Guides may edit their own profile text, never their status or scores.
alter table public.guides
  add column if not exists headline_en text,
  add column if not exists headline_ar text,
  add column if not exists bio_ar text,
  add column if not exists regions text[] not null default '{}',
  add column if not exists years_experience int check (years_experience between 0 and 60),
  add column if not exists price_per_day_fils int check (price_per_day_fils >= 0),
  add column if not exists licence_number text,
  add column if not exists licence_verified boolean not null default false,
  add column if not exists is_sample boolean not null default false;
comment on column public.guides.licence_number is 'Private. Only the guide and admins can read it.';

create table if not exists public.guide_photos (
  id uuid primary key default gen_random_uuid(),
  guide_id uuid not null references public.guides(id) on delete cascade,
  url text not null check (url ~ '^https://'),
  caption_en text,
  caption_ar text,
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);
create index if not exists guide_photos_guide_idx on public.guide_photos (guide_id, sort_order);
alter table public.guide_photos enable row level security;
create policy "guide manages own photos" on public.guide_photos for all to authenticated
  using (guide_id = (select auth.uid()) or public.is_admin())
  with check (guide_id = (select auth.uid()) or public.is_admin());
revoke all on public.guide_photos from anon, authenticated;
grant select, insert, update, delete on public.guide_photos to authenticated;

create or replace function public.guides_profile_guard()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  -- Only direct app updates are limited. Admins and backend functions keep full control.
  if current_user not in ('authenticated', 'anon') or public.is_admin() then
    return new;
  end if;
  new.approval_status := old.approval_status;
  new.average_rating := old.average_rating;
  new.top_guide_status := old.top_guide_status;
  new.licence_verified := old.licence_verified;
  new.is_sample := old.is_sample;
  if new.licence_number is distinct from old.licence_number then
    new.licence_verified := false;
  end if;
  return new;
end $$;
revoke execute on function public.guides_profile_guard() from public, anon, authenticated;
drop trigger if exists guides_profile_guard on public.guides;
create trigger guides_profile_guard before update on public.guides
  for each row execute function public.guides_profile_guard();

drop policy if exists "Guide updates own profile" on public.guides;
create policy "Guide updates own profile" on public.guides for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- 5. Public guide profiles: approved guides only, no private fields.
create or replace function public.guide_profiles(p_guide_id uuid default null)
returns table (
  id uuid, first_name text, last_name text, profile_photo text,
  headline_en text, headline_ar text, bio text, bio_ar text,
  languages text[], specialities text[], regions text[],
  years_experience int, price_per_day_fils int,
  offers_food boolean, offers_transport boolean,
  average_rating numeric, review_count int, top_guide_status boolean,
  licence_verified boolean, is_sample boolean, photos jsonb)
language sql stable security definer set search_path = public as $$
  select g.id, u.first_name, u.last_name, u.profile_photo,
         g.headline_en, g.headline_ar, g.bio, g.bio_ar,
         g.languages, g.specialities, g.regions,
         g.years_experience, g.price_per_day_fils,
         g.offers_food, g.offers_transport,
         g.average_rating,
         (select count(*)::int from public.reviews r where r.guide_id = g.id and r.guide_rating is not null),
         g.top_guide_status, g.licence_verified, g.is_sample,
         coalesce((select jsonb_agg(jsonb_build_object('url', p.url, 'caption_en', p.caption_en, 'caption_ar', p.caption_ar)
                                    order by p.sort_order)
                   from public.guide_photos p where p.guide_id = g.id), '[]'::jsonb)
  from public.guides g
  join public.users u on u.id = g.id
  where g.approval_status = 'approved'
    and (p_guide_id is null or g.id = p_guide_id)
  order by g.top_guide_status desc, g.average_rating desc nulls last;
$$;
revoke execute on function public.guide_profiles(uuid) from public;
grant execute on function public.guide_profiles(uuid) to anon, authenticated;

-- 6. Tighten table rights the API never needs (RLS already blocked these, this removes them).
revoke truncate, trigger, references on public.destinations, public.guides from anon, authenticated;
revoke insert, update, delete on public.guides from anon;