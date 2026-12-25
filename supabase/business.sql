-- PawMatch: business listings (vets, groomers, shops...) with location.
-- 2 months free from the day of listing, then Basic or Pro (DEMO payment: nothing is charged).
-- Egypt only. Run after schema.sql and plans.sql. Safe to run again.

create table if not exists public.businesses (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid not null unique default auth.uid() references auth.users(id) on delete cascade, -- one listing per account
  name        text not null check (char_length(name) between 2 and 50),
  type        text not null check (type in ('Pet shop / market','Vet clinic','Grooming','Training','Boarding','Walking','Pet food and supplies','Other')),
  area        text not null check (char_length(area) between 2 and 60),
  address     text not null check (char_length(address) between 5 and 120),
  phone       text not null check (phone ~ '^01[0125][0-9]{8}$'),             -- Egyptian mobile
  link        text check (link is null or (char_length(link) <= 120 and link ~* '^https://')),
  hours       text check (hours is null or char_length(hours) <= 80),
  price_from  int  check (price_from is null or price_from between 0 and 100000),
  about       text not null default '' check (char_length(about) <= 400),
  lat         double precision check (lat is null or lat between 21.5 and 31.8),   -- inside Egypt
  lng         double precision check (lng is null or lng between 24.5 and 37.0),
  plan        text not null default 'trial' check (plan in ('trial','basic','pro')),
  free_until  bigint not null default (public.now_ms() + 60::bigint * 86400000),
  paid_until  bigint,
  verified    boolean not null default false,  -- set by the PawMatch team after checking papers
  hidden      boolean not null default false,  -- set by the PawMatch team if rules are broken
  created_at  bigint not null default public.now_ms()
);
create index if not exists businesses_type_idx on public.businesses (type);

-- A listing is shown while the free period or a paid plan is running (and the team has not hidden it).
create or replace function public.business_live(b public.businesses) returns boolean
language sql stable as $$
  select not b.hidden and greatest(b.free_until, coalesce(b.paid_until, 0)) > public.now_ms()
$$;

alter table public.businesses enable row level security;
grant select on public.businesses to authenticated;
-- owners may change only these fields; plan, dates, verified and hidden are set by the server / team
grant insert (name, type, area, address, phone, link, hours, price_from, about, lat, lng) on public.businesses to authenticated;
grant update (name, type, area, address, phone, link, hours, price_from, about, lat, lng) on public.businesses to authenticated;
grant delete on public.businesses to authenticated;

drop policy if exists "see live listings" on public.businesses;
create policy "see live listings" on public.businesses for select to authenticated
  using (owner_id = auth.uid() or public.business_live(businesses));
drop policy if exists "add my listing" on public.businesses;
create policy "add my listing" on public.businesses for insert to authenticated with check (owner_id = auth.uid());
drop policy if exists "edit my listing" on public.businesses;
create policy "edit my listing" on public.businesses for update to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
drop policy if exists "remove my listing" on public.businesses;
create policy "remove my listing" on public.businesses for delete to authenticated using (owner_id = auth.uid());

-- Business plans (DEMO): Basic 299 / Pro 599 EGP a month. Time starts after the free period ends.
create or replace function public.business_demo_purchase(plan text, method text) returns public.payments
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); price int; label text; b businesses; r payments; start bigint;
begin
  if me is null then raise exception 'not signed in'; end if;
  select x.p, x.l into price, label from (values ('basic', 299, 'Business Basic · 1 month'), ('pro', 599, 'Business Pro · 1 month'))
    as x(id, p, l) where x.id = plan;
  if price is null then raise exception 'unknown plan'; end if;
  if method not in ('Card (demo)','Mobile wallet (demo)','Fawry (demo)') then raise exception 'unknown payment method'; end if;
  select * into b from businesses where owner_id = me for update;
  if b.id is null then raise exception 'list your business first'; end if;
  start := greatest(b.free_until, coalesce(b.paid_until, 0), now_ms());
  update businesses set plan = business_demo_purchase.plan, paid_until = start + 30::bigint * 86400000 where id = b.id;
  insert into payments (id, owner_id, title, method, total)
  values ('PM-' || upper(substr(md5(random()::text || clock_timestamp()::text), 1, 6)), me, label, method, price)
  returning * into r;
  return r;
end $$;
revoke all on function public.business_demo_purchase(text, text) from public, anon;
grant execute on function public.business_demo_purchase(text, text) to authenticated;
