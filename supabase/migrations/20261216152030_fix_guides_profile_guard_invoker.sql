-- The guard must see the role that runs the UPDATE: 'authenticated' for app calls,
-- the function owner inside backend functions (ranking, complaints). So it cannot be security definer.
alter function public.guides_profile_guard() security invoker;