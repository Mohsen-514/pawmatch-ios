-- PawMatch stage 1: plans (Silver free / Gold / Premium), DEMO payments, 24-hour matches.
-- Run once after schema.sql. Safe to run again.
-- DEMO: nothing is charged. demo_purchase() only records a receipt and turns the plan on.
-- Before charging real money, replace demo_purchase with a payment-provider webhook
-- (and on Google Play, subscriptions must use Google Play Billing).

-- ============ plan on the profile ============
alter table public.profiles add column if not exists tier text not null default 'silver';
alter table public.profiles add column if not exists tier_until bigint;
do $$ begin
  alter table public.profiles add constraint profiles_tier_chk check (tier in ('silver','gold','premium'));
exception when duplicate_object then null; end $$;

-- People may change only their name and city; the plan is changed only by demo_purchase().
revoke insert, update on public.profiles from authenticated;
grant insert (id, name, city) on public.profiles to authenticated;
-- (id is included because the app saves the profile with an upsert, which also writes id;
--  the row level security rule still forces id = the signed-in user)
grant update (id, name, city) on public.profiles to authenticated;

-- The plan someone has right now ('silver' once Gold/Premium has run out).
create or replace function public.tier_of(who uuid) returns text
language sql stable security definer set search_path = public as $$
  select coalesce((select case when tier <> 'silver' and coalesce(tier_until, 0) > public.now_ms() then tier else 'silver' end
                   from profiles where id = who), 'silver')
$$;
create or replace function public.is_gold(who uuid) returns boolean
language sql stable security definer set search_path = public as $$ select public.tier_of(who) in ('gold','premium') $$;

-- ============ receipts ============
create table if not exists public.payments (
  id       text primary key,
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  title    text not null,
  method   text not null,
  total    int  not null,
  status   text not null default 'Paid (demo)',
  at       bigint not null default public.now_ms()
);
alter table public.payments enable row level security;
grant select on public.payments to authenticated;
drop policy if exists "my receipts" on public.payments;
create policy "my receipts" on public.payments for select to authenticated using (owner_id = auth.uid());

-- Plans: same as the demo app. Prices in EGP.
create or replace function public.demo_purchase(plan text, method text) returns public.payments
language plpgsql security definer set search_path = public as $$
declare
  me uuid := auth.uid();
  t text; days int; price int; label text; cur_tier text; cur_until bigint; start bigint; r payments;
begin
  if me is null then raise exception 'not signed in'; end if;
  select x.t, x.d, x.p, x.l into t, days, price, label from (values
    ('m1','gold',30,129,'Gold · 1 month'), ('m3','gold',90,299,'Gold · 3 months'),
    ('p1','premium',30,249,'Premium · 1 month'), ('p3','premium',90,599,'Premium · 3 months')
  ) as x(id, t, d, p, l) where x.id = plan;
  if t is null then raise exception 'unknown plan'; end if;
  if method not in ('Card (demo)','Mobile wallet (demo)','Fawry (demo)') then raise exception 'unknown payment method'; end if;
  insert into profiles (id) values (me) on conflict (id) do nothing;
  select tier, tier_until into cur_tier, cur_until from profiles where id = me for update;
  -- time left on the same plan is kept; switching plan starts from now
  start := case when cur_tier = t and coalesce(cur_until, 0) > now_ms() then cur_until else now_ms() end;
  update profiles set tier = t, tier_until = start + days::bigint * 86400000 where id = me;
  insert into payments (id, owner_id, title, method, total)
  values ('PM-' || upper(substr(md5(random()::text || clock_timestamp()::text), 1, 6)), me, label, method, price)
  returning * into r;
  return r;
end $$;

-- ============ 24-hour matches ============
-- A new match must get its first message within 24 hours, or it expires.
alter table public.matches add column if not exists expires_at bigint;
alter table public.matches add column if not exists extended boolean not null default false;
update public.matches set expires_at = created_at + 86400000 where expires_at is null and last_sender is null;
alter table public.matches alter column expires_at set default (public.now_ms() + 86400000);

create or replace function public.after_message() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update matches set last_text = coalesce(left(new.text, 200), 'Photo'), last_at = new.at, last_sender = new.sender_id,
    read_at = read_at || jsonb_build_object(new.sender_id::text, new.at), expires_at = null
  where id = new.match_id;
  return new;
end $$;

-- Gold and Premium can give a match 24 more hours, once.
create or replace function public.extend_match(match text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_gold(auth.uid()) then raise exception 'Gold needed'; end if;
  update matches set expires_at = greatest(expires_at, now_ms()) + 86400000, extended = true
  where id = match and auth.uid() = any(owner_ids) and expires_at is not null and not extended and status is null;
end $$;

-- ============ who may write ============
-- Bumble-style: the first message of a match needs Gold or Premium. After that anyone can reply.
-- Nobody can write in an expired or closed match.
drop policy if exists "write chat" on public.messages;
create policy "write chat" on public.messages for insert to authenticated with check (
  sender_id = auth.uid()
  and exists (
    select 1 from public.matches m
    where m.id = match_id and auth.uid() = any(m.owner_ids) and m.status is null
      and (m.expires_at is null or m.expires_at > public.now_ms())
      and (m.last_sender is not null or public.is_gold(auth.uid()))
  ));

-- ============ "Liked you" ============
-- Everyone sees how many pets liked them; only Gold and Premium see who.
create or replace function public.liked_you_count(my_pet uuid) returns int
language sql stable security definer set search_path = public as $$
  select count(*)::int from swipes s
  where s.target_pet = my_pet and s.target_owner = auth.uid() and s.liked
    and not exists (select 1 from swipes r where r.swiper_pet = my_pet and r.target_pet = s.swiper_pet)
$$;

create or replace function public.liked_you(my_pet uuid)
returns setof public.pets language sql stable security invoker set search_path = public as $$
  select p.* from swipes s join pets p on p.id = s.swiper_pet
  where public.is_gold(auth.uid())
    and s.target_pet = my_pet and s.target_owner = auth.uid() and s.liked
    and not exists (select 1 from swipes r where r.swiper_pet = my_pet and r.target_pet = s.swiper_pet)
  order by s.at desc limit 100
$$;

revoke all on function public.demo_purchase(text, text), public.extend_match(text), public.liked_you_count(uuid),
  public.tier_of(uuid), public.is_gold(uuid) from public, anon;
grant execute on function public.demo_purchase(text, text), public.extend_match(text), public.liked_you_count(uuid),
  public.tier_of(uuid), public.is_gold(uuid) to authenticated;
