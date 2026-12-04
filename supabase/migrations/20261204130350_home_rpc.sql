-- 4.1: home page RPCs — continue watching, new episodes, popular / genre rows, genres in use.
-- Every carousel of the home page (4.3) is loaded with exactly one call.

-- No (user_id, updated_at) index on watch_progress: get_continue_watching reads all of the caller's rows
-- anyway (latest row per title), found via the (user_id, ...) unique indexes, and an index on updated_at
-- would turn every 15-second progress save into a non-HOT update.

-- 1) Continue watching: one row per title (series or movie) = the caller's latest progress row of that title,
--    hidden if that latest row is finished. Ordered by progress updated_at desc.
-- security invoker: reads only the caller's own progress (owner RLS); user_id and is_published are filtered
-- explicitly as well, because admins see drafts through RLS.
create or replace function public.get_continue_watching(p_limit integer default 20)
returns table (
  title_id bigint, title_type text, title text, poster_path text, backdrop_path text,
  episode_id bigint, season_number smallint, episode_number smallint, episode_name text, still_path text,
  position_sec integer, duration_sec integer, updated_at timestamptz
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
begin
  if p_limit is null or p_limit not between 1 and 50 then
    raise exception 'p_limit must be between 1 and 50' using errcode = 'invalid_parameter_value';
  end if;

  -- The latest row is picked before the finished filter: a finished latest row hides the title,
  -- an older unfinished episode does not bring it back.
  -- For a regular user RLS hides episodes/seasons of unpublished titles, so their progress rows get a NULL
  -- title id here; that group is then dropped by the inner join to published titles.
  return query
  with latest as (
    select distinct on (coalesce(w.title_id, s.title_id))
           coalesce(w.title_id, s.title_id) as latest_title_id,
           w.episode_id   as latest_episode_id,
           w.position_sec as latest_position_sec,
           w.duration_sec as latest_duration_sec,
           w.is_finished  as latest_is_finished,
           w.updated_at   as latest_updated_at
      from public.watch_progress w
      left join public.episodes e on e.id = w.episode_id
      left join public.seasons  s on s.id = e.season_id
     where w.user_id = (select auth.uid())
     order by coalesce(w.title_id, s.title_id), w.updated_at desc, w.id desc
  )
  select t.id, t.type, t.title, t.poster_path, t.backdrop_path,
         e.id, s.season_number, e.episode_number, e.name, e.still_path,
         l.latest_position_sec, l.latest_duration_sec, l.latest_updated_at
    from latest l
    join public.titles t on t.id = l.latest_title_id and t.is_published
    left join public.episodes e on e.id = l.latest_episode_id
    left join public.seasons  s on s.id = e.season_id
   where not l.latest_is_finished
   order by l.latest_updated_at desc, l.latest_title_id desc
   limit p_limit;
end;
$$;

revoke execute on function public.get_continue_watching(integer) from public, anon, authenticated;
grant execute on function public.get_continue_watching(integer) to authenticated;

comment on function public.get_continue_watching(integer) is
  'Home «Продолжить просмотр»: caller''s unfinished titles (latest progress row per title), published only, updated_at desc. p_limit 1..50.';

-- 2) New episodes: per published series its latest aired episode (air_date <= current_date, UTC)
--    that has at least one active video source. Ordered air_date desc.
-- security definer: clients have no SELECT on video_sources; the function only checks that an active source
-- exists, returns no URL and filters published titles explicitly (definer bypasses RLS).
create or replace function public.get_new_episodes(p_limit integer default 20)
returns table (
  episode_id bigint, title_id bigint, title text, poster_path text, backdrop_path text,
  season_number smallint, episode_number smallint, episode_name text, still_path text,
  air_date date, runtime smallint
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if p_limit is null or p_limit not between 1 and 50 then
    raise exception 'p_limit must be between 1 and 50' using errcode = 'invalid_parameter_value';
  end if;

  return query
  with latest as (
    select distinct on (t.id)
           e.id as latest_episode_id, t.id as latest_title_id, t.title as latest_title,
           t.poster_path as latest_poster_path, t.backdrop_path as latest_backdrop_path,
           s.season_number as latest_season_number, e.episode_number as latest_episode_number,
           e.name as latest_episode_name, e.still_path as latest_still_path,
           e.air_date as latest_air_date, e.runtime as latest_runtime
      from public.episodes e
      join public.seasons s on s.id = e.season_id
      join public.titles  t on t.id = s.title_id
     where t.is_published
       and t.type = 'series'
       and e.air_date is not null
       and e.air_date <= (now() at time zone 'utc')::date
       and exists (select 1 from public.video_sources v where v.episode_id = e.id and v.is_active)
     order by t.id, e.air_date desc, s.season_number desc, e.episode_number desc
  )
  select l.latest_episode_id, l.latest_title_id, l.latest_title, l.latest_poster_path, l.latest_backdrop_path,
         l.latest_season_number, l.latest_episode_number, l.latest_episode_name, l.latest_still_path,
         l.latest_air_date, l.latest_runtime
    from latest l
   order by l.latest_air_date desc, l.latest_title_id desc
   limit p_limit;
end;
$$;

revoke execute on function public.get_new_episodes(integer) from public, anon, authenticated;
grant execute on function public.get_new_episodes(integer) to anon, authenticated;

comment on function public.get_new_episodes(integer) is
  'Home «Новые серии»: per published series its latest aired episode with an active source (no URL), air_date desc. p_limit 1..50.';

-- 3) Popular titles: published titles by rating (nulls last), optionally of one genre and/or type.
--    One contract for «Популярное» (no genre) and every genre row.
create or replace function public.get_popular_titles(
  p_genre_id integer default null,
  p_type     text    default null,
  p_limit    integer default 20
)
returns table (
  id bigint, type text, title text, poster_path text, backdrop_path text, year smallint, rating numeric
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
begin
  if p_limit is null or p_limit not between 1 and 50 then
    raise exception 'p_limit must be between 1 and 50' using errcode = 'invalid_parameter_value';
  end if;
  if p_type is not null and p_type not in ('movie', 'series') then
    raise exception 'p_type must be movie or series' using errcode = 'invalid_parameter_value';
  end if;

  return query
  select t.id, t.type, t.title, t.poster_path, t.backdrop_path, t.year, t.rating
    from public.titles t
   where t.is_published
     and (p_type is null or t.type = p_type)
     and (p_genre_id is null or exists (
           select 1 from public.title_genres tg where tg.title_id = t.id and tg.genre_id = p_genre_id))
   order by t.rating desc nulls last, t.year desc nulls last, t.id desc
   limit p_limit;
end;
$$;

revoke execute on function public.get_popular_titles(integer, text, integer) from public, anon, authenticated;
grant execute on function public.get_popular_titles(integer, text, integer) to anon, authenticated;

comment on function public.get_popular_titles(integer, text, integer) is
  'Home «Популярное» and genre rows: published titles by rating desc nulls last, optional genre/type filter. p_limit 1..50, p_type movie|series.';

-- 4) Genres used by at least one published title (of the type, if given), most used first.
create or replace function public.get_catalog_genres(p_type text default null)
returns table (id integer, name text, title_count bigint)
language plpgsql
stable
security invoker
set search_path = ''
as $$
begin
  if p_type is not null and p_type not in ('movie', 'series') then
    raise exception 'p_type must be movie or series' using errcode = 'invalid_parameter_value';
  end if;

  return query
  select g.id, g.name, count(*)
    from public.genres g
    join public.title_genres tg on tg.genre_id = g.id
    join public.titles t on t.id = tg.title_id and t.is_published and (p_type is null or t.type = p_type)
   group by g.id, g.name
   order by count(*) desc, g.name, g.id;
end;
$$;

revoke execute on function public.get_catalog_genres(text) from public, anon, authenticated;
grant execute on function public.get_catalog_genres(text) to anon, authenticated;

comment on function public.get_catalog_genres(text) is
  'Genres with at least one published title (of p_type, if given) and their title count, most used first. p_type movie|series.';
