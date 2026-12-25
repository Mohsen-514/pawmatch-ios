-- PawMatch 1.5.3: up to 5 extra photos per pet (PawMatch's own Cloudinary storage only). Safe to run again.
create or replace function public.photos_ok(a text[]) returns boolean
language sql immutable as $$
  select coalesce(cardinality(a), 0) <= 5
     and coalesce((select bool_and(p like 'https://res.cloudinary.com/xdzhbz0f/%') from unnest(a) p), true) $$;
alter table public.pets add column if not exists photos text[] not null default '{}';
alter table public.pets drop constraint if exists pets_photos_ok;
alter table public.pets add constraint pets_photos_ok check (public.photos_ok(photos));
