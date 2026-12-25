-- Run in Supabase SQL Editor. Execute the final owner-registration statement separately
-- with the UUID of a user created in Authentication > Users. Never expose service_role.
create table if not exists public.wishes (
  id uuid primary key,
  visitor_id uuid not null,
  name text not null default '' check (char_length(name) <= 24),
  wish text not null check (char_length(btrim(wish)) between 1 and 160),
  kind text not null check (kind in ('star','ball','heart','gift','snowflake')),
  color text not null check (color in ('gold','ruby','ice','emerald','rose')),
  created_at timestamptz not null default now()
);
create index if not exists wishes_created_idx on public.wishes(created_at desc);
create index if not exists wishes_visitor_idx on public.wishes(visitor_id,created_at desc);
create table if not exists public.wish_admins (user_id uuid primary key references auth.users(id) on delete cascade);
alter table public.wishes enable row level security;
alter table public.wish_admins enable row level security;
revoke all on public.wishes from public,anon,authenticated;
revoke all on public.wish_admins from public,anon,authenticated;
grant usage on schema public to anon,authenticated;
grant select on public.wishes to authenticated;
create or replace function public.is_wish_admin() returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.wish_admins where user_id=auth.uid())
$$;
revoke all on function public.is_wish_admin() from public,anon;
grant execute on function public.is_wish_admin() to authenticated;
drop policy if exists "Only registered owner can read private wishes" on public.wishes;
create policy "Only registered owner can read private wishes" on public.wishes for select to authenticated using(public.is_wish_admin());

create or replace function public.submit_wish(p_id uuid,p_visitor uuid,p_name text,p_wish text,p_kind text,p_color text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare w public.wishes%rowtype;
begin
 if p_id is null or p_visitor is null or p_wish is null or char_length(btrim(p_wish)) not between 1 and 160
 or p_kind is null or p_color is null or p_kind not in ('star','ball','heart','gift','snowflake') or p_color not in ('gold','ruby','ice','emerald','rose') then
  raise exception 'Invalid wish' using errcode='22023'; end if;
 -- Serialize submissions from a browser, support retries and avoid duplicate ornaments.
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_visitor::text,0));
 select * into w from public.wishes where id=p_id;
 if found then
  if w.visitor_id<>p_visitor then raise exception 'Invalid wish identifier'; end if;
  return jsonb_build_object('id',w.id,'kind',w.kind,'color',w.color,'created_at',w.created_at);
 end if;
 if (select count(*) from public.wishes where visitor_id=p_visitor and created_at>now()-interval '1 minute')>=12 then
  raise exception 'Please wait a minute before wishing again' using errcode='22023'; end if;
 insert into public.wishes(id,visitor_id,name,wish,kind,color)
 values(p_id,p_visitor,left(btrim(coalesce(p_name,'')),24),btrim(p_wish),p_kind,p_color) returning * into w;
 return jsonb_build_object('id',w.id,'kind',w.kind,'color',w.color,'created_at',w.created_at);
end $$;
revoke all on function public.submit_wish(uuid,uuid,text,text,text,text) from public;
grant execute on function public.submit_wish(uuid,uuid,text,text,text,text) to anon,authenticated;

create or replace function public.list_ornaments(p_visitor uuid) returns jsonb language sql stable security definer set search_path='' as $$
 select jsonb_build_object('total',(select count(*) from public.wishes),'personal',(select count(*) from public.wishes where visitor_id=p_visitor),
  'ornaments',coalesce((select jsonb_agg(jsonb_build_object('id',id,'kind',kind,'color',color,'created_at',created_at) order by created_at asc)
  from (select id,kind,color,created_at from public.wishes order by created_at desc limit 180) x),'[]'::jsonb));
$$;
revoke all on function public.list_ornaments(uuid) from public;
grant execute on function public.list_ornaments(uuid) to anon,authenticated;

-- OWNER SETUP (replace only in the private SQL editor, not in GitHub):
-- insert into public.wish_admins(user_id) values ('YOUR_AUTH_USER_UUID') on conflict do nothing;
