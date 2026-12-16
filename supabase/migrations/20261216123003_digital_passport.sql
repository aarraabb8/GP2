create extension if not exists pgcrypto;

create table if not exists public.passport_regions (
  id         text primary key,
  name_en    text not null,
  name_ar    text not null,
  sort_order int  not null default 0
);

create table if not exists public.passport_stamps (
  id          text primary key,
  region_id   text not null references public.passport_regions(id),
  name_en     text not null,
  name_ar     text not null,
  theme       text not null check (theme in ('heritage','nature','adventure','hidden')),
  place_id    text,
  latitude    double precision,
  longitude   double precision,
  geofence_m  int  not null default 300 check (geofence_m between 50 and 2000),
  is_active   boolean not null default true
);

create table if not exists public.passport_venue_codes (
  id          uuid primary key default gen_random_uuid(),
  stamp_id    text not null references public.passport_stamps(id) on delete cascade,
  kind        text not null check (kind in ('qr','staff')),
  code_hash   text not null,
  valid_from  timestamptz not null default now(),
  valid_until timestamptz,
  created_by  uuid references auth.users(id)
);

create table if not exists public.passport_check_ins (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users(id) on delete cascade,
  stamp_id    text not null references public.passport_stamps(id),
  method      text not null check (method in ('venue_qr','location','staff_code')),
  status      text not null check (status in ('accepted','rejected')),
  reason      text,
  distance_m  int,
  accuracy_m  int,
  created_at  timestamptz not null default now()
);
create index if not exists passport_check_ins_user_time on public.passport_check_ins (user_id, created_at desc);

create table if not exists public.passport_user_stamps (
  user_id      uuid not null references auth.users(id) on delete cascade,
  stamp_id     text not null references public.passport_stamps(id),
  collected_at timestamptz not null default now(),
  check_in_id  uuid not null references public.passport_check_ins(id),
  memory       text check (memory is null or char_length(memory) <= 280),
  primary key (user_id, stamp_id)
);

alter table public.passport_regions      enable row level security;
alter table public.passport_stamps       enable row level security;
alter table public.passport_venue_codes  enable row level security;
alter table public.passport_check_ins    enable row level security;
alter table public.passport_user_stamps  enable row level security;

create policy "regions readable"  on public.passport_regions for select to anon, authenticated using (true);
create policy "stamps readable"   on public.passport_stamps  for select to anon, authenticated using (is_active);
create policy "own check-ins"     on public.passport_check_ins for select to authenticated using (user_id = auth.uid());
create policy "own stamps"        on public.passport_user_stamps for select to authenticated using (user_id = auth.uid());
create policy "edit own memory"   on public.passport_user_stamps for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
revoke update on public.passport_user_stamps from authenticated;
grant  update (memory) on public.passport_user_stamps to authenticated;

create or replace function public.verify_check_in(
  p_stamp_id  text,
  p_method    text,
  p_code      text default null,
  p_lat       double precision default null,
  p_lng       double precision default null,
  p_accuracy  double precision default null
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user     uuid := auth.uid();
  v_stamp    public.passport_stamps%rowtype;
  v_dist     double precision;
  v_ok       boolean := false;
  v_reason   text;
  v_check_in uuid;
begin
  if v_user is null then
    return jsonb_build_object('status','rejected','reason','not_signed_in');
  end if;
  if (select count(*) from passport_check_ins
       where user_id = v_user and created_at > now() - interval '1 hour') >= 10 then
    return jsonb_build_object('status','rejected','reason','too_many_attempts');
  end if;
  select * into v_stamp from passport_stamps where id = p_stamp_id and is_active;
  if not found then
    return jsonb_build_object('status','rejected','reason','unknown_stamp');
  end if;
  if exists (select 1 from passport_user_stamps where user_id = v_user and stamp_id = p_stamp_id) then
    return jsonb_build_object('status','already_collected');
  end if;
  if p_method = 'location' then
    if v_stamp.latitude is null or p_lat is null or p_lng is null then
      v_reason := 'location_not_available';
    elsif p_accuracy is null or p_accuracy > 150 then
      v_reason := 'location_too_inaccurate';
    else
      v_dist := 2 * 6371000 * asin(sqrt(
        power(sin(radians(p_lat - v_stamp.latitude) / 2), 2) +
        cos(radians(v_stamp.latitude)) * cos(radians(p_lat)) *
        power(sin(radians(p_lng - v_stamp.longitude) / 2), 2)));
      v_ok := v_dist <= v_stamp.geofence_m + least(p_accuracy, 100);
      if not v_ok then v_reason := 'too_far'; end if;
    end if;
  elsif p_method in ('venue_qr','staff_code') then
    v_ok := exists (
      select 1 from passport_venue_codes c
       where c.stamp_id = p_stamp_id
         and c.kind = case p_method when 'venue_qr' then 'qr' else 'staff' end
         and now() >= c.valid_from
         and (c.valid_until is null or now() < c.valid_until)
         and p_code is not null
         and c.code_hash = crypt(p_code, c.code_hash));
    if not v_ok then v_reason := 'invalid_code'; end if;
  else
    return jsonb_build_object('status','rejected','reason','unknown_method');
  end if;
  insert into passport_check_ins (user_id, stamp_id, method, status, reason, distance_m, accuracy_m)
  values (v_user, p_stamp_id, p_method,
          case when v_ok then 'accepted' else 'rejected' end,
          v_reason, v_dist::int, p_accuracy::int)
  returning id into v_check_in;
  if not v_ok then
    return jsonb_build_object('status','rejected','reason',v_reason);
  end if;
  insert into passport_user_stamps (user_id, stamp_id, check_in_id)
  values (v_user, p_stamp_id, v_check_in)
  on conflict do nothing;
  return jsonb_build_object('status','collected','stamp_id',p_stamp_id,'collected_at',now());
end;
$$;

revoke all on function public.verify_check_in(text,text,text,double precision,double precision,double precision) from public, anon;
grant execute on function public.verify_check_in(text,text,text,double precision,double precision,double precision) to authenticated;

insert into public.passport_regions (id, name_en, name_ar, sort_order) values
  ('amman', 'Amman', 'عمّان', 0),
  ('ajloun', 'Ajloun', 'عجلون', 1),
  ('jerash', 'Jerash', 'جرش', 2),
  ('petra', 'Petra', 'البترا', 3),
  ('wadirum', 'Wadi Rum', 'وادي رم', 4),
  ('aqaba', 'Aqaba', 'العقبة', 5),
  ('deadsea', 'Dead Sea', 'البحر الميت', 6),
  ('more', 'More of Jordan', 'المزيد من الأردن', 7)
on conflict (id) do nothing;

insert into public.passport_stamps (id, region_id, name_en, name_ar, theme, place_id) values
  ('amman-citadel', 'amman', 'Amman Citadel', 'جبل القلعة', 'heritage', null),
  ('roman-theatre', 'amman', 'Roman Theatre', 'المدرج الروماني', 'heritage', null),
  ('rainbow-street', 'amman', 'Rainbow Street', 'شارع الرينبو', 'hidden', 'rainbow'),
  ('ajloun-castle', 'ajloun', 'Ajloun Castle', 'قلعة عجلون', 'heritage', null),
  ('ajloun-forest', 'ajloun', 'Ajloun Forest', 'غابات عجلون', 'nature', 'ajloun'),
  ('oval-plaza', 'jerash', 'Oval Plaza', 'الساحة البيضاوية', 'heritage', null),
  ('hadrians-arch', 'jerash', 'Hadrian''s Arch', 'قوس هادريان', 'heritage', null),
  ('treasury', 'petra', 'The Treasury', 'الخزنة', 'heritage', null),
  ('monastery', 'petra', 'The Monastery', 'الدير', 'adventure', null),
  ('petra-siq', 'petra', 'Hidden Siq', 'السيق الخفي', 'hidden', 'petra'),
  ('rum-camp', 'wadirum', 'Desert Camp', 'مخيم الصحراء', 'adventure', 'rum'),
  ('um-fruth', 'wadirum', 'Um Fruth Arch', 'جسر أم فرث', 'adventure', null),
  ('aqaba-reef', 'aqaba', 'Coral Reef', 'الشعاب المرجانية', 'nature', null),
  ('aqaba-gulf', 'aqaba', 'Gulf Shore', 'شاطئ الخليج', 'nature', null),
  ('deadsea-shore', 'deadsea', 'Salt Shore', 'شاطئ الملح', 'nature', 'deadsea'),
  ('mujib-siq', 'deadsea', 'Mujib Siq', 'سيق الموجب', 'adventure', 'mujib'),
  ('dana-village', 'more', 'Dana Village', 'قرية ضانا', 'nature', 'dana'),
  ('qusayr-amra', 'more', 'Qusayr Amra', 'قصير عمرة', 'hidden', 'amra'),
  ('salt-old-town', 'more', 'As-Salt Old Town', 'السلط القديمة', 'hidden', 'touqan')
on conflict (id) do nothing;