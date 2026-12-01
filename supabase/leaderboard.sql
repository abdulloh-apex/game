-- Powder Rush: player names + leaderboard
-- Run this once in Supabase: SQL Editor -> New query -> paste everything -> Run.
-- Players never sign in. Each browser gets a secret token and a name like "Player 7".
-- Everything goes through the functions below, so the table itself is locked.

create table if not exists public.pr_players (
  id          bigint generated always as identity primary key,
  token       uuid        not null default gen_random_uuid(),
  name        text        not null,
  snow_best   integer     not null default 0,
  snow_ufo    boolean     not null default false,
  desert_best integer     not null default 0,
  desert_ufo  boolean     not null default false,
  gifts       integer     not null default 0,
  coins       bigint      not null default 0,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
alter table public.pr_players add column if not exists verified boolean not null default false;
create index if not exists pr_players_snow   on public.pr_players (snow_best desc);
create index if not exists pr_players_desert on public.pr_players (desert_best desc);
create index if not exists pr_players_gifts  on public.pr_players (gifts desc);
create index if not exists pr_players_coins  on public.pr_players (coins desc);

-- lock the table: nobody can read or write it directly, only through the functions
alter table public.pr_players enable row level security;
revoke all on public.pr_players from anon, authenticated;

-- turns "B1tch!!" into "bitchi" style text so tricks with numbers/symbols don't get past the filter
create or replace function public.pr_norm(t text) returns text
language sql immutable as $$
  select regexp_replace(translate(lower(coalesce(t, '')), '013457@$!|8', 'oieastasiib'), '[^a-z]', '', 'g')
$$;

-- the "same name?" key: lowercase, look-alike characters merged, spaces and symbols dropped,
-- so "Sn0w King", "snowking" and "SNOW_KING" all count as the same name
create or replace function public.pr_key(t text) returns text
language sql immutable as $$
  select regexp_replace(translate(lower(coalesce(t, '')), '01!|3@4$578', 'oiiieaasstb'), '[^a-z0-9]', '', 'g')
$$;
drop index if exists public.pr_players_name_key;
create unique index pr_players_name_key on public.pr_players (public.pr_key(name));

-- returns null if the name is OK, otherwise a short reason
create or replace function public.pr_name_error(n text) returns text
language plpgsql immutable as $$
declare
  t     text := btrim(regexp_replace(coalesce(n, ''), '\s+', ' ', 'g'));
  flat  text;
  sq    text;
  w     text;
  nw    text;
  -- blocked anywhere inside a name
  subs  text[] := array[
    'fuck','fuk','fck','fvck','phuck','shit','bitch','biatch','cunt','dick','cocksuck','pussy','penis','vagina',
    'porn','sex','nigg','nigr','faggot','fagot','retard','raper','rapist','whore','slut','bastard','asshole',
    'dumbass','jackass','fatass','smartass','motherf','wank','twat','hitler','nazi','boob','nude','naked','horny',
    'dildo','blowjob','jerkoff','jizz','testicle','butthole','milf','hentai','xxx','kkk',
    'blyat','blyad','bljad','pizd','ebat','ebal','yebat','eblan','mudak','pidor','pidar','pidr','gandon',
    'zalupa','shluh','dolboeb','jalab','qotaq'];
  -- blocked only as a whole word (so names like "Class" or "Grape" are fine)
  whole text[] := array[
    'ass','arse','cum','tit','tits','hoe','hoes','sexy','damn','crap','cock','cocks','anal','anus','rape',
    'fag','fags','piss','suka','hui','huy','kos','kir','sik','poo','butt'];
begin
  if length(t) < 3 then return 'short'; end if;
  if length(t) > 16 then return 'long'; end if;
  if t !~ '^[A-Za-z0-9 _.-]+$' or t !~ '[A-Za-z]' then return 'chars'; end if;
  if public.pr_key(t) ~ '^player' or public.pr_key(t) in ('admin','owner','moderator','mod','system','powderrush') then
    return 'reserved';
  end if;
  flat := public.pr_norm(t);
  sq   := regexp_replace(flat, '(.)\1+', '\1', 'g');
  foreach w in array subs loop
    if position(w in flat) > 0 or position(w in sq) > 0 then return 'rude'; end if;
  end loop;
  if flat = any(whole) or sq = any(whole) then return 'rude'; end if;
  foreach w in array regexp_split_to_array(lower(t), '[ _.-]+') loop
    nw := public.pr_norm(w);
    if nw = any(whole) or regexp_replace(nw, '(.)\1+', '\1', 'g') = any(whole) then return 'rude'; end if;
  end loop;
  return null;
end $$;

-- a new player joins: gets a secret token and the name "Player <number>"
create or replace function public.pr_join() returns json
language plpgsql security definer set search_path = public as $$
declare r public.pr_players;
begin
  insert into public.pr_players (name) values ('new ' || gen_random_uuid()) returning * into r;
  update public.pr_players set name = 'Player ' || r.id where id = r.id returning * into r;
  return json_build_object('id', r.id, 'token', r.token, 'name', r.name);
end $$;

-- change your name (must be clean and not used by anyone else)
create or replace function public.pr_rename(p_id bigint, p_token uuid, p_name text) returns json
language plpgsql security definer set search_path = public as $$
declare
  t   text := btrim(regexp_replace(coalesce(p_name, ''), '\s+', ' ', 'g'));
  err text;
begin
  perform 1 from public.pr_players where id = p_id and token = p_token;
  if not found then return json_build_object('ok', false, 'error', 'auth'); end if;
  err := public.pr_name_error(t);
  if err is not null then return json_build_object('ok', false, 'error', err); end if;
  begin
    update public.pr_players set name = t, updated_at = now() where id = p_id;
  exception when unique_violation then
    return json_build_object('ok', false, 'error', 'taken');
  end;
  return json_build_object('ok', true, 'name', t);
end $$;

-- save your best scores and how many gifts/coins you have
create or replace function public.pr_submit(p_id bigint, p_token uuid, p_snow bigint, p_snow_ufo boolean,
                                            p_desert bigint, p_desert_ufo boolean, p_gifts bigint, p_coins bigint)
returns json
language plpgsql security definer set search_path = public as $$
begin
  p_snow   := least(greatest(coalesce(p_snow, 0), 0), 5000000);
  p_desert := least(greatest(coalesce(p_desert, 0), 0), 5000000);
  p_gifts  := least(greatest(coalesce(p_gifts, 0), 0), 10000000);
  p_coins  := least(greatest(coalesce(p_coins, 0), 0), 1000000000);
  update public.pr_players set
    snow_ufo    = case when p_snow > snow_best then coalesce(p_snow_ufo, false) else snow_ufo end,
    snow_best   = greatest(snow_best, p_snow::integer),
    desert_ufo  = case when p_desert > desert_best then coalesce(p_desert_ufo, false) else desert_ufo end,
    desert_best = greatest(desert_best, p_desert::integer),
    gifts       = p_gifts::integer,
    coins       = p_coins,
    updated_at  = now()
  where id = p_id and token = p_token;
  if not found then return json_build_object('ok', false, 'error', 'auth'); end if;
  return json_build_object('ok', true);
end $$;

-- your own name and checkmark (used when the game starts)
create or replace function public.pr_me(p_id bigint, p_token uuid) returns json
language plpgsql stable security definer set search_path = public as $$
declare r public.pr_players;
begin
  select * into r from public.pr_players where id = p_id and token = p_token;
  if not found then return json_build_object('ok', false, 'error', 'auth'); end if;
  return json_build_object('ok', true, 'name', r.name, 'verified', r.verified);
end $$;

-- the blue checkmark: only given for the secret code (only its fingerprint is stored here, not the code)
create or replace function public.pr_verify(p_id bigint, p_token uuid, p_code text) returns json
language plpgsql security definer set search_path = public as $$
begin
  perform 1 from public.pr_players where id = p_id and token = p_token;
  if not found then return json_build_object('ok', false, 'error', 'auth'); end if;
  if encode(sha256(convert_to(lower(btrim(coalesce(p_code, ''))), 'UTF8')), 'hex')
     <> '68d46a807c82d9c811b367879905a869e025b4b671d33354c545480cd9f4e5b0' then
    return json_build_object('ok', false, 'error', 'bad');
  end if;
  update public.pr_players set verified = true, updated_at = now() where id = p_id;
  return json_build_object('ok', true, 'verified', true);
end $$;

-- the leaderboard: tab is 'snow', 'desert', 'gifts' or 'coins'
create or replace function public.pr_board(p_tab text, p_limit integer default 50, p_id bigint default null) returns json
language plpgsql stable security definer set search_path = public as $$
declare rows json; me json; total bigint;
begin
  if p_tab is null or p_tab not in ('snow', 'desert', 'gifts', 'coins') then p_tab := 'snow'; end if;
  p_limit := least(greatest(coalesce(p_limit, 50), 1), 100);
  with s as (
    select id, name, verified,
      (case p_tab when 'snow' then snow_best when 'desert' then desert_best when 'gifts' then gifts else coins end)::bigint as v,
      (case p_tab when 'snow' then snow_ufo when 'desert' then desert_ufo else false end) as u
    from public.pr_players
  )
  select
    coalesce((select json_agg(x order by x.rank, x.id) from (
      select rank() over (order by v desc) as rank, id, name, verified, v as value, u as ufo
      from s where v > 0 order by v desc, id limit p_limit) x), '[]'::json),
    (select json_build_object('rank', (select count(*) + 1 from s s2 where s2.v > s1.v), 'value', s1.v, 'ufo', s1.u, 'name', s1.name, 'verified', s1.verified)
       from s s1 where s1.id = p_id),
    (select count(*) from s where v > 0)
  into rows, me, total;
  return json_build_object('tab', p_tab, 'rows', rows, 'me', me, 'total', total);
end $$;

revoke all on function public.pr_join() from public;
revoke all on function public.pr_rename(bigint, uuid, text) from public;
revoke all on function public.pr_submit(bigint, uuid, bigint, boolean, bigint, boolean, bigint, bigint) from public;
revoke all on function public.pr_board(text, integer, bigint) from public;
revoke all on function public.pr_me(bigint, uuid) from public;
revoke all on function public.pr_verify(bigint, uuid, text) from public;
grant execute on function public.pr_join() to anon, authenticated;
grant execute on function public.pr_rename(bigint, uuid, text) to anon, authenticated;
grant execute on function public.pr_submit(bigint, uuid, bigint, boolean, bigint, boolean, bigint, bigint) to anon, authenticated;
grant execute on function public.pr_board(text, integer, bigint) to anon, authenticated;
grant execute on function public.pr_me(bigint, uuid) to anon, authenticated;
grant execute on function public.pr_verify(bigint, uuid, text) to anon, authenticated;
