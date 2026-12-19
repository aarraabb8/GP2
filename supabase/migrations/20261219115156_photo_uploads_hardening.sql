-- Security scanner follow-up for photo_uploads.
alter function public.photo_url_prefix() set search_path = public;
alter function public.is_app_asset(text) set search_path = public;

-- Trigger functions are not meant to be called through the API.
revoke execute on function public.place_photos_guard() from public, anon, authenticated;
revoke execute on function public.users_photo_guard() from public, anon, authenticated;
revoke execute on function public.guide_photos_url_guard() from public, anon, authenticated;
revoke execute on function public.group_trips_image_guard() from public, anon, authenticated;
