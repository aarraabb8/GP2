-- Lets a signed-in admin send one in-app notification to one user.
-- notify() stays closed to app users and no table policy changes: this function checks
-- is_admin() itself. Each send is recorded in audit_logs, which is also how the admin
-- dashboard can list sent messages (admins cannot read other users' notifications).
create function public.admin_send_notification(p_user_id uuid, p_title text, p_body text)
returns uuid
language plpgsql
security definer
set search_path to 'public'
as $fn$
declare
  v_title text := btrim(coalesce(p_title, ''));
  v_body  text := btrim(coalesce(p_body, ''));
  n public.notifications;
begin
  if not public.is_admin() then
    raise exception 'Only admins can send notifications' using errcode = '42501';
  end if;
  if v_title = '' then
    raise exception 'Write a title' using errcode = '22023';
  end if;
  if length(v_title) > 120 then
    raise exception 'The title can be up to 120 characters' using errcode = '22023';
  end if;
  if v_body = '' then
    raise exception 'Write the message' using errcode = '22023';
  end if;
  if length(v_body) > 2000 then
    raise exception 'The message can be up to 2000 characters' using errcode = '22023';
  end if;
  if p_user_id is null or not exists (select 1 from public.users where id = p_user_id) then
    raise exception 'User not found' using errcode = '22023';
  end if;

  insert into public.notifications (user_id, type, title, body)
  values (p_user_id, 'admin_message', v_title, v_body)
  returning * into n;

  insert into public.audit_logs (actor_id, actor_role, action, table_name, record_id, new_values)
  values (auth.uid(), 'admin', 'INSERT', 'notifications', n.id::text, to_jsonb(n));

  return n.id;
end;
$fn$;

revoke all on function public.admin_send_notification(uuid, text, text) from public, anon;
grant execute on function public.admin_send_notification(uuid, text, text) to authenticated;
