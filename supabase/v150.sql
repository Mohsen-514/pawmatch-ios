-- PawMatch 1.5.0 database changes. Run after schema.sql, plans.sql, business.sql, hardening.sql. Safe to run again.

-- ============ pets: weight, favourites, approximate location, required photo ============
alter table public.pets add column if not exists weight_kg numeric(8,3)
  check (weight_kg is null or (weight_kg > 0 and weight_kg <= 1500));
alter table public.pets add column if not exists fav_activity text
  check (fav_activity is null or char_length(fav_activity) between 2 and 40);
alter table public.pets add column if not exists fav_food text
  check (fav_food is null or char_length(fav_food) between 2 and 40);
-- Approximate place (rounded to about 1 km by the trigger below), Egypt only. Used for distance.
alter table public.pets add column if not exists lat double precision check (lat is null or lat between 22 and 31.8);
alter table public.pets add column if not exists lng double precision check (lng is null or lng between 24.6 and 36.95);
-- Size now comes from the weight; old app versions still send it.
alter table public.pets alter column size drop not null;

-- New pets need a real photo from PawMatch's Cloudinary, weight and favourites. Pets saved by
-- older versions keep working: an edit may not remove these or set a photo from another site.
alter table public.pets drop constraint if exists pets_v150_required;
create or replace function public.pets_check_required() returns trigger
language plpgsql set search_path = public as $$
begin
  if tg_op = 'INSERT' or new.photo is distinct from old.photo then
    if coalesce(new.photo, '') not like 'https://res.cloudinary.com/xdzhbz0f/%' then
      raise exception 'pets_v150_required: photo' using errcode = '23514';
    end if;
  end if;
  if (tg_op = 'INSERT' or old.weight_kg is not null) and new.weight_kg is null
     or (tg_op = 'INSERT' or old.fav_activity is not null) and new.fav_activity is null
     or (tg_op = 'INSERT' or old.fav_food is not null) and new.fav_food is null then
    raise exception 'pets_v150_required: weight and favourites' using errcode = '23514';
  end if;
  if (tg_op = 'INSERT' or new.name is distinct from old.name)
     and (char_length(btrim(new.name)) < 2 or new.name ~ '^[0-9[:space:][:punct:]]+$') then
    raise exception 'pets_v150_required: name' using errcode = '23514';
  end if;
  return new;
end $$;
drop trigger if exists pets_check_required on public.pets;
create trigger pets_check_required before insert or update on public.pets
  for each row execute function public.pets_check_required();

create or replace function public.pets_round_place() returns trigger
language plpgsql set search_path = public as $$
begin
  -- privacy: never keep an exact home location, only about 1 km
  if new.lat is not null then new.lat := round(new.lat::numeric, 2); end if;
  if new.lng is not null then new.lng := round(new.lng::numeric, 2); end if;
  if (new.lat is null) <> (new.lng is null) then new.lat := null; new.lng := null; end if;
  return new;
end $$;
drop trigger if exists pets_round_place on public.pets;
create trigger pets_round_place before insert or update of lat, lng on public.pets
  for each row execute function public.pets_round_place();

-- ============ discover: same species first, then nearest, then newest; filters ============
create or replace function public.km(lat1 float8, lng1 float8, lat2 float8, lng2 float8) returns float8
language sql immutable set search_path = public as $$
  select 6371 * 2 * asin(sqrt(power(sin(radians(lat2 - lat1) / 2), 2)
    + cos(radians(lat1)) * cos(radians(lat2)) * power(sin(radians(lng2 - lng1) / 2), 2)))
$$;

create or replace function public.discover_pets2(my_pet uuid, exclude uuid[] default '{}', lim int default 20,
  want_species text default null, want_gender text default null, want_look text default null, max_km int default null)
returns setof public.pets language sql stable security invoker set search_path = public as $$
  with me as (select species, lat, lng from pets where id = my_pet and owner_id = auth.uid())
  select p.* from pets p, me
  where p.owner_id <> auth.uid() and not p.hidden
    and not (p.id = any(coalesce(exclude, '{}')))
    and not exists (select 1 from swipes s where s.swiper_pet = my_pet and s.target_pet = p.id)
    and (want_species is null or p.species = want_species)
    and (want_gender is null or p.gender = want_gender)
    and (want_look is null or p.looking_for = want_look)
    and (max_km is null or (me.lat is not null and p.lat is not null and km(me.lat, me.lng, p.lat, p.lng) <= max_km))
  order by (p.species = me.species) desc,
           (me.lat is null or p.lat is null),
           case when me.lat is not null and p.lat is not null then floor(km(me.lat, me.lng, p.lat, p.lng) / 5) end,
           p.created_at desc
  limit least(greatest(lim, 1), 50)
$$;

-- Refresh: bring back pets my pet passed on (likes and matches stay).
create or replace function public.reset_passes(my_pet uuid) returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  delete from swipes s where s.swiper_pet = my_pet and s.swiper_owner = auth.uid() and not s.liked
    and exists (select 1 from pets p where p.id = my_pet and p.owner_id = auth.uid());
  get diagnostics n = row_count;
  return n;
end $$;

-- ============ bookings: real start time (for reminders) and cancel ============
alter table public.bookings add column if not exists starts_at bigint;
alter table public.bookings add column if not exists status text not null default 'booked';
alter table public.bookings drop constraint if exists bookings_status_ok;
alter table public.bookings add constraint bookings_status_ok check (status in ('booked', 'cancelled'));

-- ============ comments on community posts ============
alter table public.posts add column if not exists comment_count int not null default 0;
create table if not exists public.post_comments (
  id         uuid primary key default gen_random_uuid(),
  post_id    uuid not null references public.posts(id) on delete cascade,
  owner_id   uuid not null default auth.uid() references auth.users(id) on delete cascade,
  owner_name text not null default '' check (char_length(owner_name) <= 60),
  text       text not null check (char_length(btrim(text)) between 1 and 500),
  at         bigint not null default public.now_ms()
);
create index if not exists post_comments_post_idx on public.post_comments (post_id, at);
revoke all on public.post_comments from anon;
grant select, insert, delete on public.post_comments to authenticated;
alter table public.post_comments enable row level security;
drop policy if exists "see comments" on public.post_comments;
create policy "see comments" on public.post_comments for select to authenticated using (true);
drop policy if exists "add comment" on public.post_comments;
create policy "add comment" on public.post_comments for insert to authenticated with check (owner_id = auth.uid());
drop policy if exists "remove comment" on public.post_comments;
create policy "remove comment" on public.post_comments for delete to authenticated using (
  owner_id = auth.uid() or exists (select 1 from public.posts p where p.id = post_id and p.owner_id = auth.uid()));

-- The name and time on a comment come from the server, so nobody can post under another name.
create or replace function public.before_comment() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.owner_name := coalesce((select name from profiles where id = new.owner_id), '');
  new.at := public.now_ms();
  return new;
end $$;
drop trigger if exists post_comments_before on public.post_comments;
create trigger post_comments_before before insert on public.post_comments for each row execute function public.before_comment();

create or replace function public.count_comments() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update posts set comment_count = (select count(*) from post_comments c where c.post_id = coalesce(new.post_id, old.post_id))
  where id = coalesce(new.post_id, old.post_id);
  return null;
end $$;
drop trigger if exists post_comments_count on public.post_comments;
create trigger post_comments_count after insert or delete on public.post_comments for each row execute function public.count_comments();

do $$ begin
  begin alter publication supabase_realtime add table public.post_comments; exception when duplicate_object then null; end;
end $$;

-- ============ who may call what ============
revoke all on function public.pets_round_place(), public.pets_check_required(), public.before_comment(), public.count_comments() from public, anon, authenticated;
revoke all on function public.discover_pets2(uuid, uuid[], int, text, text, text, int), public.reset_passes(uuid),
  public.km(float8, float8, float8, float8) from public, anon;
grant execute on function public.discover_pets2(uuid, uuid[], int, text, text, text, int), public.reset_passes(uuid),
  public.km(float8, float8, float8, float8) to authenticated;
