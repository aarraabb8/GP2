-- Undo for the migration admin_send_notification. Run by hand only if you want it removed.
-- Notifications and audit rows already sent stay as they are.
-- Remove the send button in admin_web first, or it will show an error.
-- Also delete supabase/migrations/20261225212434_admin_send_notification.sql, or db push will add it again.
drop function if exists public.admin_send_notification(uuid, text, text);
delete from supabase_migrations.schema_migrations where name = 'admin_send_notification';
