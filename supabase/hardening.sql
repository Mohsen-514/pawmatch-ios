-- Security hardening after the Supabase Security Advisor check (18 Dec 2026). Safe to run again.

-- 1) Trigger functions must never be called through the API (they still run as triggers).
revoke all on function public.make_match(), public.after_message() from public, anon, authenticated;

-- 2) Fixed search_path on helper functions.
alter function public.now_ms() set search_path = public;
alter function public.business_live(public.businesses) set search_path = public;

-- 3) Nobody can look up another person's plan: tier_of/is_gold answer only for yourself.
create or replace function public.tier_of(who uuid) returns text
language sql stable security definer set search_path = public as $$
  select case when who is distinct from auth.uid() then 'silver' else
    coalesce((select case when tier <> 'silver' and coalesce(tier_until, 0) > public.now_ms() then tier else 'silver' end
              from profiles where id = who), 'silver') end
$$;
