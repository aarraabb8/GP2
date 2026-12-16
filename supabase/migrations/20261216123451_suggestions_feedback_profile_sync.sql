-- 1. Place suggestions (app: place_suggestions + private bucket place-suggestion-photos)
create table if not exists public.place_suggestions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  place_name text not null check (char_length(place_name) between 3 and 140),
  area text not null,
  description text not null check (char_length(description) >= 20),
  story text default '',
  latitude double precision check (latitude between -90 and 90),
  longitude double precision check (longitude between -180 and 180),
  guide_name text,
  guide_contact text,
  contact_email text not null,
  photo_count smallint not null default 0 check (photo_count between 0 and 5),
  status text not null default 'submitted'
    check (status in ('submitted', 'under_review', 'info_needed', 'approved', 'rejected')),
  review_note text,
  created_at timestamptz not null default now()
);
create index if not exists place_suggestions_user_idx on public.place_suggestions (user_id, created_at desc);
alter table public.place_suggestions enable row level security;
create policy "users read own suggestions" on public.place_suggestions for select to authenticated using (user_id = auth.uid());
create policy "admin reads suggestions" on public.place_suggestions for select to authenticated using (public.is_admin());
create policy "admin reviews suggestions" on public.place_suggestions for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "users submit suggestions" on public.place_suggestions for insert to authenticated
  with check (user_id = auth.uid() and status = 'submitted' and review_note is null);

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('place-suggestion-photos', 'place-suggestion-photos', false, 8388608, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;
create policy "owner uploads suggestion photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'place-suggestion-photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "owner reads suggestion photos" on storage.objects for select to authenticated
  using (bucket_id = 'place-suggestion-photos' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()));

-- 2. App feedback -> existing feedback table (keeps admin review + daily limit in one place)
alter table public.feedback add column if not exists topic text
  check (topic is null or topic in ('idea', 'problem', 'booking', 'content', 'other'));

create or replace view public.app_feedback with (security_invoker = true) as
select id, user_id, topic, message, created_at from public.feedback;

create or replace function public.app_feedback_insert() returns trigger
language plpgsql security definer set search_path = public as $$
declare fid uuid;
begin
  if auth.uid() is null or new.user_id is distinct from auth.uid() then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  fid := public.submit_feedback(new.message);   -- same validation + daily limit as the RPC
  update public.feedback set topic = lower(new.topic) where id = fid;
  new.id := fid;
  return new;
end $$;
revoke all on function public.app_feedback_insert() from public, anon, authenticated;
drop trigger if exists app_feedback_insert on public.app_feedback;
create trigger app_feedback_insert instead of insert on public.app_feedback
  for each row execute function public.app_feedback_insert();
revoke all on public.app_feedback from anon;
grant select, insert on public.app_feedback to authenticated;

-- 3. Edit profile (auth.updateUser metadata / email) -> public.users
create or replace function public.handle_user_updated() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update public.users u set
    email        = new.email,
    first_name   = coalesce(new.raw_user_meta_data->>'first_name', u.first_name),
    last_name    = coalesce(new.raw_user_meta_data->>'last_name', u.last_name),
    phone_number = coalesce(nullif(new.raw_user_meta_data->>'phone_number', ''),
                            nullif(new.raw_user_meta_data->>'phone', ''), u.phone_number)
  where u.id = new.id;
  return new;
end $$;
revoke all on function public.handle_user_updated() from public, anon, authenticated;
drop trigger if exists on_auth_user_updated on auth.users;
create trigger on_auth_user_updated
  after update of raw_user_meta_data, email on auth.users
  for each row
  when (old.raw_user_meta_data is distinct from new.raw_user_meta_data or old.email is distinct from new.email)
  execute function public.handle_user_updated();