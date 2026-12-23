-- "Burqu Forest Camp" was placeholder data: there is no forest at Burqu and the entry had no sources or photos.
-- The real place is now the 'qasr-burqu' row. Nothing referenced this row (checked 2026-12-23).
delete from public.destinations
 where title = 'Burqu Forest Camp' and slug is null;
