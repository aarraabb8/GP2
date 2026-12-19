-- Tables for the content the app still keeps in Dart files, so the frontend
-- can read it from Supabase. Everyone can read active rows; only admins write.

-- Towns used by restaurants, transport and the planner (JordanTown in Dart).
create table public.towns (
  id text primary key,
  name_en text not null,
  name_ar text not null,
  latitude double precision not null,
  longitude double precision not null,
  sort_order integer not null default 0
);

-- Researched restaurants (RestaurantCatalog in Dart).
create table public.restaurants (
  id text primary key,
  name_en text not null check (char_length(name_en) between 2 and 120),
  name_ar text,
  town_id text not null references public.towns(id),
  address_en text not null,
  kind text not null check (kind in ('restaurant', 'street_food', 'sweets', 'cafe', 'cooking_class')),
  cuisine_en text not null,
  cuisine_ar text not null,
  about_en text not null,
  about_ar text not null,
  dishes_en text[] not null default '{}',   -- only dishes a cited source names
  dishes_ar text[] not null default '{}',
  price_level smallint check (price_level between 1 and 3),  -- null = not verified
  price_note_en text,
  hours_reported text,                      -- "as reported" by a source, may be out of date
  phone_reported text,
  website text,
  vegetarian_friendly boolean not null default false,
  near_en text,
  near_ar text,
  latitude double precision,                -- null = use the town centre
  longitude double precision,
  sources jsonb not null default '[]'::jsonb check (jsonb_typeof(sources) = 'array'),
  verified_on date,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index restaurants_town_idx on public.restaurants (town_id) where is_active;

-- Hidden gems with their narrated story (GemStory in Dart).
create table public.hidden_gems (
  id text primary key,                      -- the app's place id, e.g. 'amra'
  name_en text not null,
  name_ar text not null,
  area_en text not null,
  area_ar text not null,
  region text not null check (region in ('North', 'Central', 'South')),
  cover_image text,                         -- app asset path or a photos-bucket URL
  about_en text not null,
  about_ar text not null,
  history_en text not null,
  history_ar text not null,
  significance_en text not null,
  significance_ar text not null,
  latitude double precision,
  longitude double precision,
  verified boolean not null default false,  -- false = show "Sample, awaiting verification"
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.hidden_gem_chapters (
  id uuid primary key default gen_random_uuid(),
  gem_id text not null references public.hidden_gems(id) on delete cascade,
  sort_order integer not null,
  title_en text not null,
  title_ar text not null,
  text_en text not null,
  text_ar text not null,
  unique (gem_id, sort_order)
);

-- Optional passport rewards (PassportAchievement in Dart).
create table public.passport_achievements (
  id text primary key,
  name_en text not null,
  name_ar text not null,
  rule text not null check (rule in ('any_stamp', 'region_complete', 'heritage', 'nature', 'adventure', 'hidden')),
  threshold integer not null check (threshold > 0),
  sort_order integer not null default 0
);

-- Downloadable offline map areas (OfflineRegion in Dart).
create table public.offline_regions (
  id text primary key,
  name_en text not null,
  name_ar text not null,
  south double precision not null,
  west double precision not null,
  north double precision not null,
  east double precision not null,
  center_lat double precision not null,
  center_lng double precision not null,
  initial_zoom double precision not null default 14,
  estimated_bytes bigint not null check (estimated_bytes > 0),
  image text,
  sort_order integer not null default 0,
  check (south < north and west < east)
);

-- Missing display fields on tables that already exist.
alter table public.passport_regions
  add column ink_light text check (ink_light ~ '^#[0-9A-F]{6}$'),
  add column ink_dark text check (ink_dark ~ '^#[0-9A-F]{6}$');

alter table public.discovery_points
  add column place_en text,
  add column place_ar text,
  add column description_en text,
  add column description_ar text,
  add column prompt_en text,
  add column prompt_ar text,
  add column map_label_en text,
  add column map_label_ar text;

-- Keep updated_at current.
create or replace function public.touch_updated_at()
returns trigger language plpgsql set search_path = public as $$
begin
  new.updated_at := now();
  return new;
end $$;

create trigger restaurants_touch before update on public.restaurants
  for each row execute function public.touch_updated_at();
create trigger hidden_gems_touch before update on public.hidden_gems
  for each row execute function public.touch_updated_at();

-- Access: public read, admin write.
alter table public.towns enable row level security;
alter table public.restaurants enable row level security;
alter table public.hidden_gems enable row level security;
alter table public.hidden_gem_chapters enable row level security;
alter table public.passport_achievements enable row level security;
alter table public.offline_regions enable row level security;

create policy "anyone reads towns" on public.towns for select using (true);
create policy "anyone reads active restaurants" on public.restaurants for select using (is_active or public.is_admin());
create policy "anyone reads active hidden gems" on public.hidden_gems for select using (is_active or public.is_admin());
create policy "anyone reads chapters of active gems" on public.hidden_gem_chapters for select
  using (exists (select 1 from public.hidden_gems g where g.id = gem_id and (g.is_active or public.is_admin())));
create policy "anyone reads achievements" on public.passport_achievements for select using (true);
create policy "anyone reads offline regions" on public.offline_regions for select using (true);

create policy "admin writes towns" on public.towns for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admin writes restaurants" on public.restaurants for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admin writes hidden gems" on public.hidden_gems for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admin writes chapters" on public.hidden_gem_chapters for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admin writes achievements" on public.passport_achievements for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admin writes offline regions" on public.offline_regions for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Table privileges: read for everyone, write only through the admin policies.
revoke all on public.towns, public.restaurants, public.hidden_gems, public.hidden_gem_chapters,
  public.passport_achievements, public.offline_regions from anon, authenticated;
grant select on public.towns, public.restaurants, public.hidden_gems, public.hidden_gem_chapters,
  public.passport_achievements, public.offline_regions to anon, authenticated;
grant insert, update, delete on public.towns, public.restaurants, public.hidden_gems, public.hidden_gem_chapters,
  public.passport_achievements, public.offline_regions to authenticated;
