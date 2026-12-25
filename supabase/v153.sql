-- PawMatch 1.6.0: iPhone (iOS) version.
-- The app and the database are the same for Android and iPhone. This adds one small thing:
-- each profile remembers which phone type and app version the person last used, so you can
-- see in Supabase how many people are on iPhone and who still has an old version.
-- Safe to run more than once.

alter table public.profiles add column if not exists platform text not null default '';
alter table public.profiles add column if not exists app_version text not null default '';
alter table public.profiles add column if not exists last_seen bigint;

do $$ begin
  alter table public.profiles add constraint profiles_platform_chk check (platform in ('', 'ios', 'android', 'web'));
exception when duplicate_object then null; end $$;
do $$ begin
  alter table public.profiles add constraint profiles_app_version_chk check (app_version ~ '^[0-9.]{0,20}$');
exception when duplicate_object then null; end $$;

-- The app calls this after sign-in. People can only set their own row, and only these 3 columns
-- (the column grants from plans.sql still block tier changes).
create or replace function public.report_device(p text, v text)
returns void language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid();
begin
  if me is null then raise exception 'not signed in'; end if;
  if p not in ('ios', 'android', 'web') then raise exception 'bad platform'; end if;
  if v !~ '^[0-9.]{1,20}$' then raise exception 'bad version'; end if;
  insert into profiles (id) values (me) on conflict (id) do nothing;
  update profiles set platform = p, app_version = v, last_seen = now_ms() where id = me;
end $$;
revoke all on function public.report_device(text, text) from public, anon;
grant execute on function public.report_device(text, text) to authenticated;

-- For you in the Supabase dashboard: people per phone type and version.
create or replace view public.app_users_by_platform with (security_invoker = true) as
  select platform, app_version, count(*) as people
  from public.profiles group by platform, app_version order by people desc;
revoke all on public.app_users_by_platform from public, anon, authenticated;
