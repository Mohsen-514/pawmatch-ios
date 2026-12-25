-- PawMatch 1.5.1 — Explore: post kinds (question, contest, sitter, adoption, lost), post edit, who liked,
-- comment replies / likes / edit, vet badge on answers, weekly contest winners, place check-ins, photo reviews.
-- Safe to run more than once.

-- ============ posts: kinds, edit, species, place ============
alter table public.posts add column if not exists kind text not null default 'moment';
alter table public.posts drop constraint if exists posts_kind_ok;
alter table public.posts add constraint posts_kind_ok check (kind in ('moment','question','contest','sitter','adoption','lost'));
alter table public.posts add column if not exists details text not null default '' check (char_length(details) <= 300);
alter table public.posts add column if not exists edited boolean not null default false;
alter table public.posts add column if not exists resolved boolean not null default false;
alter table public.posts add column if not exists pet_species text not null default '';
alter table public.posts add column if not exists contest_week int;
alter table public.posts add column if not exists lat float8;
alter table public.posts add column if not exists lng float8;
create index if not exists posts_kind_idx on public.posts (kind, at desc);

-- Cairo week number like 202651 (ISO year + week); the contest theme changes every week.
create or replace function public.cairo_week(ms bigint default public.now_ms()) returns int
language sql immutable as $$
  select (to_char(to_timestamp(ms / 1000.0) at time zone 'Africa/Cairo', 'IYYY')::int * 100
        + to_char(to_timestamp(ms / 1000.0) at time zone 'Africa/Cairo', 'IW')::int) $$;

-- The server fills name, species, place and week, so a changed app cannot fake them.
create or replace function public.before_post() returns trigger
language plpgsql security definer set search_path = public as $$
declare p pets;
begin
  select * into p from pets where id::text = new.pet_id and owner_id = new.owner_id;
  if p.id is null then raise exception 'Choose one of your pets for this post'; end if;
  new.pet_name := p.name;
  new.pet_species := p.species;
  new.owner_name := coalesce((select name from profiles where id = new.owner_id), new.owner_name);
  new.lat := p.lat; new.lng := p.lng;          -- already rounded to about 1 km
  new.contest_week := case when new.kind = 'contest' then cairo_week() end;
  new.edited := false; new.resolved := false; new.at := now_ms();
  if new.kind = 'contest' and new.photo is null then raise exception 'Contest posts need a photo'; end if;
  if new.kind = 'adoption' and new.text ~* '(\megp\M|\mle\M|جنيه|ج\.م|\mprice\M|سعر|\$)' then
    raise exception 'Adoption on PawMatch is free. Remove the price.';
  end if;
  if new.kind = 'lost' and new.lat is null then raise exception 'Set your pet''s area first so neighbours can help'; end if;
  return new;
end $$;
drop trigger if exists posts_before on public.posts;
create trigger posts_before before insert on public.posts for each row execute function public.before_post();

-- Owners may change only the text, details and "found / done" (edits are marked).
revoke update on public.posts from authenticated;
grant update (text, details, resolved) on public.posts to authenticated;
drop policy if exists "edit own post" on public.posts;
create policy "edit own post" on public.posts for update to authenticated using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create or replace function public.before_post_edit() returns trigger
language plpgsql set search_path = public as $$
begin
  if new.text is distinct from old.text or new.details is distinct from old.details then new.edited := true; end if;
  if new.kind = 'adoption' and new.text ~* '(\megp\M|\mle\M|جنيه|ج\.م|\mprice\M|سعر|\$)' then
    raise exception 'Adoption on PawMatch is free. Remove the price.';
  end if;
  return new;
end $$;
drop trigger if exists posts_before_edit on public.posts;
create trigger posts_before_edit before update of text, details on public.posts for each row execute function public.before_post_edit();

-- Who liked a post (names only).
create or replace function public.post_likers(post uuid) returns table (name text)
language sql stable security definer set search_path = public as $$
  select coalesce(nullif(pr.name, ''), 'PawMatch user') from posts p join profiles pr on pr.id = any(p.likes) where p.id = post order by 1 $$;

-- ============ comments: replies, likes, edit, vet badge ============
alter table public.post_comments add column if not exists parent_id uuid references public.post_comments(id) on delete cascade;
alter table public.post_comments add column if not exists likes uuid[] not null default '{}';
alter table public.post_comments add column if not exists edited boolean not null default false;
alter table public.post_comments add column if not exists is_vet boolean not null default false;

create or replace function public.before_comment() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.owner_name := coalesce((select name from profiles where id = new.owner_id), '');
  new.at := public.now_ms();
  new.likes := '{}'; new.edited := false;
  -- a reply must belong to the same post, and replies stay one level deep
  if new.parent_id is not null then
    select coalesce(c.parent_id, c.id) into new.parent_id from post_comments c where c.id = new.parent_id and c.post_id = new.post_id;
    if new.parent_id is null then raise exception 'That comment is gone'; end if;
  end if;
  -- answers from a verified vet clinic owner get the vet badge
  new.is_vet := exists (select 1 from businesses b where b.owner_id = new.owner_id and b.type = 'Vet clinic' and b.verified and not b.hidden);
  return new;
end $$;

grant update (text) on public.post_comments to authenticated;
drop policy if exists "edit own comment" on public.post_comments;
create policy "edit own comment" on public.post_comments for update to authenticated using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create or replace function public.before_comment_edit() returns trigger
language plpgsql set search_path = public as $$
begin
  if char_length(btrim(new.text)) not between 1 and 500 then raise exception 'Comments are 1 to 500 characters'; end if;
  if new.text is distinct from old.text then new.edited := true; end if;
  return new;
end $$;
drop trigger if exists post_comments_before_edit on public.post_comments;
create trigger post_comments_before_edit before update of text on public.post_comments for each row execute function public.before_comment_edit();

create or replace function public.toggle_comment_like(comment uuid, liked boolean) returns void
language sql security definer set search_path = public as $$
  update post_comments set likes = case when liked then array_remove(likes, auth.uid())
    else array_append(array_remove(likes, auth.uid()), auth.uid()) end where id = comment and auth.uid() is not null $$;

-- ============ weekly photo contest ============
-- Winners of the last 4 finished weeks: the contest photo with the most likes (oldest wins a tie).
create or replace function public.contest_winners() returns table (week int, pet_id text, post_id uuid, likes int)
language sql stable security definer set search_path = public as $$
  select distinct on (p.contest_week) p.contest_week, p.pet_id, p.id, coalesce(array_length(p.likes, 1), 0)
  from posts p
  where p.kind = 'contest' and p.contest_week < cairo_week() and p.contest_week >= cairo_week(now_ms() - 35 * 86400000::bigint)
    and coalesce(array_length(p.likes, 1), 0) > 0
  order by p.contest_week, coalesce(array_length(p.likes, 1), 0) desc, p.at $$;

-- ============ places: "who's going today?" ============
create table if not exists public.place_checkins (
  id       uuid primary key default gen_random_uuid(),
  place_id text not null check (char_length(place_id) <= 40),
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  species  text not null default '',
  day      date not null default (now() at time zone 'Africa/Cairo')::date,
  slot     text not null check (slot ~ '^([01][0-9]|2[0-3]):00$'),
  at       bigint not null default public.now_ms(),
  unique (place_id, owner_id, day)
);
revoke all on public.place_checkins from anon;
grant select, insert, delete on public.place_checkins to authenticated;
alter table public.place_checkins enable row level security;
drop policy if exists "my checkins" on public.place_checkins;
create policy "my checkins" on public.place_checkins for select to authenticated using (owner_id = auth.uid());
drop policy if exists "add checkin" on public.place_checkins;
create policy "add checkin" on public.place_checkins for insert to authenticated with check (owner_id = auth.uid());
drop policy if exists "remove checkin" on public.place_checkins;
create policy "remove checkin" on public.place_checkins for delete to authenticated using (owner_id = auth.uid());
create or replace function public.before_checkin() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.day := (now() at time zone 'Africa/Cairo')::date;
  new.at := now_ms();
  if new.species not in ('Dog','Cat','Rabbit','Bird','Other') then new.species := 'Other'; end if;
  return new;
end $$;
drop trigger if exists place_checkins_before on public.place_checkins;
create trigger place_checkins_before before insert on public.place_checkins for each row execute function public.before_checkin();

-- Counts only (no names), for today in Cairo.
create or replace function public.place_going(place text) returns table (slot text, species text, n int)
language sql stable security definer set search_path = public as $$
  select c.slot, c.species, count(*)::int from place_checkins c
  where c.place_id = place and c.day = (now() at time zone 'Africa/Cairo')::date
  group by c.slot, c.species order by c.slot $$;

-- ============ reviews with photos ============
create table if not exists public.reviews (
  id         uuid primary key default gen_random_uuid(),
  target_id  text not null check (char_length(target_id) <= 60),
  owner_id   uuid not null default auth.uid() references auth.users(id) on delete cascade,
  owner_name text not null default '',
  rating     int not null check (rating between 1 and 5),
  text       text not null default '' check (char_length(text) <= 500),
  photo      text check (photo is null or photo like 'https://res.cloudinary.com/xdzhbz0f/%'),
  booked     boolean not null default false,
  at         bigint not null default public.now_ms(),
  unique (target_id, owner_id)
);
create index if not exists reviews_target_idx on public.reviews (target_id, at desc);
revoke all on public.reviews from anon;
grant select, insert, delete on public.reviews to authenticated;
alter table public.reviews enable row level security;
drop policy if exists "see reviews" on public.reviews;
create policy "see reviews" on public.reviews for select to authenticated using (true);
drop policy if exists "add review" on public.reviews;
create policy "add review" on public.reviews for insert to authenticated with check (owner_id = auth.uid());
drop policy if exists "remove review" on public.reviews;
create policy "remove review" on public.reviews for delete to authenticated using (owner_id = auth.uid());
create or replace function public.before_review() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.owner_name := coalesce((select name from profiles where id = new.owner_id), '');
  new.at := now_ms();
  -- "Booked here": the reviewer had a booking with this provider that has already started
  new.booked := exists (select 1 from bookings b where b.owner_id = new.owner_id and b.provider_id = new.target_id
                        and b.status = 'booked' and coalesce(b.starts_at, b.at) <= now_ms());
  -- you cannot review your own business
  if exists (select 1 from businesses b where b.id::text = new.target_id and b.owner_id = new.owner_id) then
    raise exception 'You cannot review your own business';
  end if;
  return new;
end $$;
drop trigger if exists reviews_before on public.reviews;
create trigger reviews_before before insert on public.reviews for each row execute function public.before_review();

do $$ begin
  begin alter publication supabase_realtime add table public.reviews; exception when duplicate_object then null; end;
end $$;

-- ============ who may call what ============
revoke all on function public.before_post(), public.before_post_edit(), public.before_comment_edit(), public.before_checkin(),
  public.before_review() from public, anon, authenticated;
revoke all on function public.post_likers(uuid), public.toggle_comment_like(uuid, boolean), public.contest_winners(),
  public.place_going(text), public.cairo_week(bigint) from public, anon;
grant execute on function public.post_likers(uuid), public.toggle_comment_like(uuid, boolean), public.contest_winners(),
  public.place_going(text), public.cairo_week(bigint) to authenticated;
