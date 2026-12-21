-- Share to Sustain: database setup for Supabase.
-- Run once in Supabase → SQL Editor → New query → Run.

create extension if not exists pgcrypto;

-- Contributed habits. Visitors can only add pending pieces; moderators review them.
create table if not exists public.practices (
  id               uuid primary key default gen_random_uuid(),
  created_at       timestamptz not null default now(),
  description      text not null check (char_length(description) between 3 and 1000),
  title            text check (title is null or char_length(title) <= 120),
  primary_category text check (primary_category is null or primary_category ~ '^R[0-9]$'),
  city             text not null check (char_length(city) between 1 and 120),
  country_code     text not null check (country_code ~ '^[A-Z]{2}$'),
  latitude         numeric(5,2) check (latitude between -85 and 85),
  longitude        numeric(6,2) check (longitude between -180 and 180),
  consent          boolean not null check (consent),
  status           text not null default 'pending' check (status in ('pending','approved','rejected')),
  reviewed_at      timestamptz,
  reviewed_by      text
);

-- One reaction per visitor per piece ("same" or "try").
-- client_id is the visitor's anonymous Supabase sign-in, set by the server, never by the page.
create table if not exists public.reactions (
  practice_id uuid not null references public.practices(id) on delete cascade,
  client_id   uuid not null default auth.uid(),
  kind        text not null check (kind in ('same','try')),
  created_at  timestamptz not null default now(),
  primary key (practice_id, client_id)
);

-- People allowed to review pieces, by sign-in email.
create table if not exists public.moderators (
  email text primary key check (email = lower(email))
);

alter table public.practices  enable row level security;
alter table public.reactions  enable row level security;
alter table public.moderators enable row level security;

create or replace function public.is_moderator()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.moderators where email = lower(coalesce(auth.jwt() ->> 'email', '')));
$$;
revoke all on function public.is_moderator() from public;
grant execute on function public.is_moderator() to authenticated;

-- Anyone may submit, but only as a pending, unreviewed piece.
drop policy if exists "submit pending pieces" on public.practices;
create policy "submit pending pieces" on public.practices
  for insert to anon, authenticated
  with check (status = 'pending' and title is null and primary_category is null and reviewed_at is null and reviewed_by is null);

drop policy if exists "moderators read" on public.practices;
create policy "moderators read" on public.practices
  for select to authenticated using (public.is_moderator());

drop policy if exists "moderators update" on public.practices;
create policy "moderators update" on public.practices
  for update to authenticated using (public.is_moderator()) with check (public.is_moderator());

drop policy if exists "moderators delete" on public.practices;
create policy "moderators delete" on public.practices
  for delete to authenticated using (public.is_moderator());

grant insert on public.practices to anon, authenticated;
grant select, update, delete on public.practices to authenticated;
-- reactions and moderators have no policies for visitors: they are reached only through the functions below.

-- What the public site reads: approved pieces with reaction counts. No consent flag, no review details.
create or replace view public.public_practices as
  select p.id, p.created_at, p.title, p.description, p.primary_category,
         p.city, p.country_code, p.latitude, p.longitude,
         count(r.*) filter (where r.kind = 'same') as same_count,
         count(r.*) filter (where r.kind = 'try')  as try_count
  from public.practices p
  left join public.reactions r on r.practice_id = p.id
  where p.status = 'approved'
  group by p.id;
grant select on public.public_practices to anon, authenticated;

-- Add, change or remove the signed-in visitor's own reaction to an approved piece.
-- The visitor is identified by auth.uid() from their (anonymous) sign-in, so nobody can act for someone else.
drop function if exists public.set_reaction(uuid, uuid, text);
create or replace function public.set_reaction(p_practice uuid, p_kind text)
returns void language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'sign-in required';
  end if;
  if not exists (select 1 from public.practices where id = p_practice and status = 'approved') then
    raise exception 'piece not found';
  end if;
  if p_kind is null then
    delete from public.reactions where practice_id = p_practice and client_id = uid;
  elsif p_kind in ('same','try') then
    insert into public.reactions (practice_id, client_id, kind) values (p_practice, uid, p_kind)
    on conflict (practice_id, client_id) do update set kind = excluded.kind, created_at = now();
  else
    raise exception 'unknown reaction';
  end if;
end $$;
revoke all on function public.set_reaction(uuid, text) from public;
grant execute on function public.set_reaction(uuid, text) to authenticated;

-- The signed-in visitor's own reactions, so the page shows what the server really holds.
create or replace function public.my_reactions()
returns table (practice_id uuid, kind text) language sql stable security definer set search_path = public as $$
  select r.practice_id, r.kind from public.reactions r where r.client_id = auth.uid();
$$;
revoke all on function public.my_reactions() from public;
grant execute on function public.my_reactions() to authenticated;

drop policy if exists "moderators read reactions" on public.reactions;
create policy "moderators read reactions" on public.reactions
  for select to authenticated using (public.is_moderator());
grant select on public.reactions to authenticated;

-- Moderators can read reaction totals for the research export.
create or replace view public.research_export as
  select p.*, 
         count(r.*) filter (where r.kind = 'same') as same_count,
         count(r.*) filter (where r.kind = 'try')  as try_count
  from public.practices p
  left join public.reactions r on r.practice_id = p.id
  group by p.id;
alter view public.research_export set (security_invoker = true);
grant select on public.research_export to authenticated;

-- Finally, add your reviewers (lower-case emails), for example:
-- insert into public.moderators (email) values ('name@ozu.edu.tr');
