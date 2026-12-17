-- 5.1: get_resume_episode(title_id) — which episode of a series the «Смотреть / Продолжить» button opens
-- and at which second. At most one row; no row for an unknown / unpublished title or a movie.
--
-- Order of rules (first match wins):
--   1. scope: episodes of a published series (is_published / type filtered explicitly: admins see drafts via RLS);
--   2. latest = the caller's progress row on this title with the greatest (updated_at, id), regular-season rows
--      first: a special (season 0) counts only if the caller has no regular-season rows, so watching a special
--      never moves the resume point away from the regular seasons;
--   3. latest not finished → that episode at its saved position (is_continuation = true);
--   4. latest finished → next aired episode in the same group as get_next_episode (specials / regular seasons
--      are separate groups), crossing season boundaries, at the caller's saved position on it if that row exists
--      and is not finished, else 0 (is_continuation = true);
--   5. latest finished, later episodes exist but none has aired yet (ongoing series) → the latest finished
--      episode itself at 0 (is_continuation = true), so the button never points to an episode without video;
--   6. fallback (no progress / whole group finished) → first episode, regular seasons before specials,
--      position 0 (is_continuation = false).
-- Aired = air_date <= current UTC date (same rule as get_new_episodes); a null air_date counts as not aired.
-- Only the fallback may return an unaired episode (a series whose first episode has not aired yet).
--
-- security invoker: reads only the caller's own progress (owner RLS); user_id is filtered explicitly as well.
-- anon has no SELECT on watch_progress and privileges are checked for every referenced table, so the anon
-- path is a separate statement that never references watch_progress (step 6 only).
-- get_next_episode is not called (plain SQL function call is not inlinable here); its group logic is repeated.
create or replace function public.get_resume_episode(p_title_id bigint)
returns table (
  episode_id bigint,
  season_number smallint,
  episode_number smallint,
  air_date date,
  position_sec integer,
  is_continuation boolean
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    return query
    with eps as (
      select e.id as ep_id, s.season_number as ep_season, e.episode_number as ep_number, e.air_date as ep_air_date
        from public.titles t
        join public.seasons s  on s.title_id = t.id
        join public.episodes e on e.season_id = s.id
       where t.id = p_title_id
         and t.is_published
         and t.type = 'series'
    )
    select x.ep_id, x.ep_season, x.ep_number, x.ep_air_date, 0, false
      from eps x
     order by (x.ep_season = 0), x.ep_season, x.ep_number
     limit 1;
    return;
  end if;

  return query
  with eps as (
    select e.id as ep_id, s.season_number as ep_season, e.episode_number as ep_number, e.air_date as ep_air_date
      from public.titles t
      join public.seasons s  on s.title_id = t.id
      join public.episodes e on e.season_id = s.id
     where t.id = p_title_id
       and t.is_published
       and t.type = 'series'
  ),
  latest as (
    select x.ep_id as l_ep_id, x.ep_season as l_season, x.ep_number as l_number,
           w.position_sec as l_position, w.is_finished as l_finished
      from public.watch_progress w
      join eps x on x.ep_id = w.episode_id
     where w.user_id = (select auth.uid())
     order by (x.ep_season = 0), w.updated_at desc, w.id desc
     limit 1
  ),
  candidates as (
    select 1 as c_prio, x.ep_id as c_ep_id, x.ep_season as c_season, x.ep_number as c_number,
           x.ep_air_date as c_air_date, l.l_position as c_position, true as c_continuation
      from latest l
      join eps x on x.ep_id = l.l_ep_id
     where not l.l_finished
    union all
    (select 2, x.ep_id, x.ep_season, x.ep_number, x.ep_air_date,
            coalesce(case when not w.is_finished then w.position_sec end, 0), true
       from latest l
       join eps x on (x.ep_season = 0) = (l.l_season = 0)
                 and (x.ep_season, x.ep_number) > (l.l_season, l.l_number)
       left join public.watch_progress w on w.episode_id = x.ep_id
                                        and w.user_id = (select auth.uid())
      where l.l_finished
        and x.ep_air_date <= (now() at time zone 'utc')::date
      order by x.ep_season, x.ep_number
      limit 1)
    union all
    select 3, x.ep_id, x.ep_season, x.ep_number, x.ep_air_date, 0, true
      from latest l
      join eps x on x.ep_id = l.l_ep_id
     where l.l_finished
       and exists (
         select 1 from eps n
          where (n.ep_season = 0) = (l.l_season = 0)
            and (n.ep_season, n.ep_number) > (l.l_season, l.l_number)
       )
    union all
    (select 4, x.ep_id, x.ep_season, x.ep_number, x.ep_air_date, 0, false
       from eps x
      order by (x.ep_season = 0), x.ep_season, x.ep_number
      limit 1)
  )
  select c.c_ep_id, c.c_season, c.c_number, c.c_air_date, c.c_position, c.c_continuation
    from candidates c
   order by c.c_prio
   limit 1;
end;
$$;

revoke execute on function public.get_resume_episode(bigint) from public, anon, authenticated;
grant execute on function public.get_resume_episode(bigint) to anon, authenticated;

comment on function public.get_resume_episode(bigint) is
  'Title page «Смотреть / Продолжить»: episode to open for the caller and the second to seek to. Latest own progress row (regular seasons before specials): unfinished → it; finished → next aired episode (specials separate) at its saved unfinished position or 0, or the finished episode itself if later ones have not aired; otherwise first episode (is_continuation = false). 0 rows for unknown / unpublished / movie titles.';
