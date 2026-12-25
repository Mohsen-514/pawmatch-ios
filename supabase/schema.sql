-- PawMatch database for Supabase (free plan).
-- Run once in Supabase: SQL Editor -> New query -> paste all -> Run.
-- Safe to run again: it drops nothing that holds data unless you uncomment the reset block.

-- ============ helpers ============
create or replace function public.now_ms() returns bigint
language sql stable as $$ select (extract(epoch from clock_timestamp()) * 1000)::bigint $$;

-- ============ tables ============
create table if not exists public.profiles (
  id         uuid primary key references auth.users(id) on delete cascade,
  name       text not null default '' check (char_length(name) <= 60),
  city       text not null default '' check (char_length(city) <= 60),
  created_at bigint not null default public.now_ms()
);

create table if not exists public.pets (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  owner_name  text not null default '' check (char_length(owner_name) <= 60),
  name        text not null check (char_length(name) between 1 and 40),
  species     text not null check (species in ('Dog','Cat','Rabbit','Bird','Hamster','Turtle','Fish','Horse','Other')),
  kind        text check (kind is null or char_length(kind) <= 24),
  breed       text not null default '' check (char_length(breed) <= 60),
  age         int  not null check (age between 0 and 60),
  gender      text not null check (gender in ('Female','Male')),
  size        text not null check (size in ('Small','Medium','Large')),
  looking_for text not null check (looking_for in ('Playdates','Friends')),
  tags        text[] not null default '{}' check (cardinality(tags) <= 12),
  vaccinated  boolean not null default false,
  about       text not null default '' check (char_length(about) <= 600),
  prompts     jsonb not null default '[]',
  -- a photo URL (Cloudinary). Old-style small data URLs are still accepted while moving over.
  photo       text check (photo is null or char_length(photo) <= 400000),
  art         jsonb not null default '{}',
  city        text not null default '' check (char_length(city) <= 60),
  hidden      boolean not null default false,
  created_at  bigint not null default public.now_ms()
);
create index if not exists pets_new_idx   on public.pets (created_at desc);
create index if not exists pets_owner_idx on public.pets (owner_id);

create table if not exists public.swipes (
  swiper_pet   uuid not null references public.pets(id) on delete cascade,
  target_pet   uuid not null references public.pets(id) on delete cascade,
  swiper_owner uuid not null default auth.uid() references auth.users(id) on delete cascade,
  target_owner uuid not null references auth.users(id) on delete cascade,
  liked        boolean not null,
  at           bigint not null default public.now_ms(),
  primary key (swiper_pet, target_pet)
);
create index if not exists swipes_target_idx on public.swipes (target_pet) where liked;

create table if not exists public.matches (
  id          text primary key,                -- "<smaller pet id>_<bigger pet id>"
  pet_ids     uuid[] not null,
  owner_ids   uuid[] not null,
  created_at  bigint not null default public.now_ms(),
  last_text   text,
  last_at     bigint not null default public.now_ms(),
  last_sender uuid,
  read_at     jsonb not null default '{}',
  status      text check (status is null or status = 'closed')
);
create index if not exists matches_owners_idx on public.matches using gin (owner_ids);

create table if not exists public.messages (
  id        uuid primary key default gen_random_uuid(),
  match_id  text not null references public.matches(id) on delete cascade,
  sender_id uuid not null default auth.uid(),
  text      text check (text is null or char_length(text) <= 2000),
  image     text check (image is null or char_length(image) <= 400000),
  at        bigint not null default public.now_ms(),
  check (text is not null or image is not null)
);
create index if not exists messages_match_idx on public.messages (match_id, at desc);

create table if not exists public.reports (
  id          uuid primary key default gen_random_uuid(),
  reporter_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  pet_id      uuid,
  match_id    text,
  reason      text not null check (char_length(reason) <= 500),
  at          bigint not null default public.now_ms()
);

create table if not exists public.bookings (
  id            uuid primary key default gen_random_uuid(),
  owner_id      uuid not null default auth.uid() references auth.users(id) on delete cascade,
  provider_id   text not null, provider_name text not null, category text not null,
  pet_id        text not null, pet_name text not null, day text not null, time text not null,
  location      text not null default '', price numeric not null default 0,
  at            bigint not null default public.now_ms()
);

create table if not exists public.posts (
  id         uuid primary key default gen_random_uuid(),
  owner_id   uuid not null default auth.uid() references auth.users(id) on delete cascade,
  owner_name text not null default '', pet_id text not null default '', pet_name text not null default '',
  text       text not null check (char_length(text) <= 1000),
  photo      text check (photo is null or char_length(photo) <= 400000),
  likes      uuid[] not null default '{}',
  at         bigint not null default public.now_ms()
);
create index if not exists posts_new_idx on public.posts (at desc);

-- ============ who may use the API ============
-- Only signed-in users ("authenticated"); logged-out visitors ("anon") get nothing.
-- Rows are then limited by the row level security rules below.
grant usage on schema public to authenticated;
revoke all on all tables in schema public from anon;
grant select, insert, update, delete on public.profiles, public.pets, public.swipes, public.bookings, public.posts to authenticated;
grant select on public.matches to authenticated;
grant select, insert on public.messages to authenticated;
grant insert on public.reports to authenticated;

-- ============ row level security (who can read / write what) ============
alter table public.profiles enable row level security;
alter table public.pets     enable row level security;
alter table public.swipes   enable row level security;
alter table public.matches  enable row level security;
alter table public.messages enable row level security;
alter table public.reports  enable row level security;
alter table public.bookings enable row level security;
alter table public.posts    enable row level security;

drop policy if exists "own profile" on public.profiles;
create policy "own profile" on public.profiles for all to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists "see pets" on public.pets;
create policy "see pets" on public.pets for select to authenticated using (not hidden or owner_id = auth.uid());
drop policy if exists "own pets" on public.pets;
create policy "own pets" on public.pets for all to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid() and hidden = false);

drop policy if exists "see my swipes" on public.swipes;
create policy "see my swipes" on public.swipes for select to authenticated
  using (swiper_owner = auth.uid() or (target_owner = auth.uid() and liked));
drop policy if exists "swipe as my pet" on public.swipes;
create policy "swipe as my pet" on public.swipes for insert to authenticated with check (
  swiper_owner = auth.uid()
  and exists (select 1 from public.pets p where p.id = swiper_pet and p.owner_id = auth.uid())
  and exists (select 1 from public.pets p where p.id = target_pet and p.owner_id = target_owner and p.owner_id <> auth.uid()));
drop policy if exists "change my swipe" on public.swipes;
create policy "change my swipe" on public.swipes for update to authenticated
  using (swiper_owner = auth.uid()) with check (swiper_owner = auth.uid());

-- matches are created only by the database (trigger below); members can read them.
drop policy if exists "see my matches" on public.matches;
create policy "see my matches" on public.matches for select to authenticated using (auth.uid() = any(owner_ids));

drop policy if exists "read chat" on public.messages;
create policy "read chat" on public.messages for select to authenticated using (
  exists (select 1 from public.matches m where m.id = match_id and auth.uid() = any(m.owner_ids)));
drop policy if exists "write chat" on public.messages;
create policy "write chat" on public.messages for insert to authenticated with check (
  sender_id = auth.uid()
  and exists (select 1 from public.matches m where m.id = match_id and auth.uid() = any(m.owner_ids) and m.status is null));

drop policy if exists "send report" on public.reports;
create policy "send report" on public.reports for insert to authenticated with check (reporter_id = auth.uid());

drop policy if exists "own bookings" on public.bookings;
create policy "own bookings" on public.bookings for all to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());

drop policy if exists "see posts" on public.posts;
create policy "see posts" on public.posts for select to authenticated using (true);
drop policy if exists "add post" on public.posts;
create policy "add post" on public.posts for insert to authenticated with check (owner_id = auth.uid() and likes = '{}');
drop policy if exists "remove post" on public.posts;
create policy "remove post" on public.posts for delete to authenticated using (owner_id = auth.uid());

-- ============ server-side logic ============
-- A mutual like creates the match (users can't fake one).
create or replace function public.make_match() returns trigger
language plpgsql security definer set search_path = public as $$
declare a uuid; b uuid;
begin
  if new.liked and exists (select 1 from swipes s where s.swiper_pet = new.target_pet and s.target_pet = new.swiper_pet and s.liked) then
    a := least(new.swiper_pet, new.target_pet); b := greatest(new.swiper_pet, new.target_pet);
    insert into matches (id, pet_ids, owner_ids)
    values (a::text || '_' || b::text, array[a, b],
            array[(select owner_id from pets where id = a), (select owner_id from pets where id = b)])
    on conflict (id) do nothing;
  end if;
  return new;
end $$;
drop trigger if exists swipes_make_match on public.swipes;
create trigger swipes_make_match after insert or update of liked on public.swipes
  for each row execute function public.make_match();

-- A new message updates the chat summary in the same transaction.
create or replace function public.after_message() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update matches set last_text = coalesce(left(new.text, 200), 'Photo'), last_at = new.at, last_sender = new.sender_id,
    read_at = read_at || jsonb_build_object(new.sender_id::text, new.at)
  where id = new.match_id;
  return new;
end $$;
drop trigger if exists messages_after on public.messages;
create trigger messages_after after insert on public.messages for each row execute function public.after_message();

-- Pets my pet hasn't swiped yet, newest first; pass the created_at of the last pet to get the next page.
create or replace function public.discover_pets(my_pet uuid, before bigint default null, lim int default 20)
returns setof public.pets language sql stable security invoker set search_path = public as $$
  select p.* from pets p
  where p.owner_id <> auth.uid() and not p.hidden
    and (before is null or p.created_at < before)
    and not exists (select 1 from swipes s where s.swiper_pet = my_pet and s.target_pet = p.id)
  order by p.created_at desc limit least(lim, 50)
$$;

-- Pets that liked my pet and that my pet hasn't answered yet.
create or replace function public.liked_you(my_pet uuid)
returns setof public.pets language sql stable security invoker set search_path = public as $$
  select p.* from swipes s join pets p on p.id = s.swiper_pet
  where s.target_pet = my_pet and s.target_owner = auth.uid() and s.liked
    and not exists (select 1 from swipes r where r.swiper_pet = my_pet and r.target_pet = s.swiper_pet)
  order by s.at desc limit 100
$$;

create or replace function public.mark_read(match text) returns void
language sql security definer set search_path = public as $$
  update matches set read_at = read_at || jsonb_build_object(auth.uid()::text, public.now_ms())
  where id = match and auth.uid() = any(owner_ids)
$$;

create or replace function public.close_match(match text) returns void
language sql security definer set search_path = public as $$
  update matches set status = 'closed' where id = match and auth.uid() = any(owner_ids)
$$;

create or replace function public.toggle_like(post uuid, liked boolean) returns void
language sql security definer set search_path = public as $$
  update posts set likes = case when liked then array_remove(likes, auth.uid())
                                else array_append(array_remove(likes, auth.uid()), auth.uid()) end
  where id = post and auth.uid() is not null
$$;

-- Google Play: users must be able to delete their account and data.
create or replace function public.delete_my_account() returns void
language plpgsql security definer set search_path = public, auth as $$
declare me uuid := auth.uid();
begin
  if me is null then raise exception 'not signed in'; end if;
  update public.matches set status = 'closed' where me = any(owner_ids);
  delete from auth.users where id = me;   -- profiles, pets, swipes, posts, bookings go with it (cascade)
end $$;

revoke all on function public.delete_my_account(), public.mark_read(text), public.close_match(text),
  public.toggle_like(uuid, boolean), public.discover_pets(uuid, bigint, int), public.liked_you(uuid) from public, anon;
grant execute on function public.delete_my_account(), public.mark_read(text), public.close_match(text),
  public.toggle_like(uuid, boolean), public.discover_pets(uuid, bigint, int), public.liked_you(uuid) to authenticated;

-- ============ live updates (chats, matches, community) ============
do $$ begin
  begin alter publication supabase_realtime add table public.matches;  exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.messages; exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.posts;    exception when duplicate_object then null; end;
end $$;
