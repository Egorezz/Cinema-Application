begin;
select plan(30);

-- Isolate the test from seed data: only the fixtures below may be published (rolled back at the end).
update public.titles set is_published = false where is_published;

-- Fixtures: admin (a41a), user A (a41b), user B (a41c)
insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-00000000a41a', 'home-admin@test.local'),
  ('00000000-0000-0000-0000-00000000a41b', 'home-a@test.local'),
  ('00000000-0000-0000-0000-00000000a41c', 'home-b@test.local');
update public.profiles set role = 'admin' where id = '00000000-0000-0000-0000-00000000a41a';

insert into public.titles (type, title, tmdb_id, is_published, rating, year) values
  ('series', 'H41 X', 900004101, true, null, null),
  ('series', 'H41 Y', 900004102, true, null, null),
  ('movie', 'H41 M', 900004103, true, null, null),
  ('movie', 'H41 D3 movie', 900004104, true, null, null),
  ('series', 'H41 D3 series', 900004105, true, null, null),
  ('series', 'H41 S1', 900004201, true, null, null),
  ('series', 'H41 S2', 900004202, true, null, null),
  ('series', 'H41 DS', 900004203, false, null, null),
  ('movie', 'H41 P80', 900004301, true, 8.0, 2020),
  ('movie', 'H41 Pnull', 900004302, true, null, 2020),
  ('movie', 'H41 P91', 900004303, true, 9.1, 2020),
  ('series', 'H41 P75', 900004304, true, 7.5, 2020),
  ('movie', 'H41 P99 draft', 900004305, false, 9.9, 2020),
  ('movie', 'H41 G draft western', 900004401, false, null, null),
  ('series', 'H41 G series', 900004402, true, null, null),
  ('movie', 'H41 G movie', 900004403, true, null, null);

insert into public.seasons (title_id, season_number, name)
  select id, 1, title || ' s1' from public.titles
   where tmdb_id in (900004101, 900004102, 900004105, 900004201, 900004202, 900004203);

insert into public.episodes (season_id, episode_number, name, air_date)
  select s.id, v.n, t.title || ' e' || v.n, v.air_date
    from public.seasons s
    join public.titles t on t.id = s.title_id
    join (values
      (900004101, 1, null::date), (900004101, 2, null),
      (900004102, 1, null), (900004102, 2, null),
      (900004105, 1, null),
      (900004201, 1, (now() at time zone 'utc')::date - 10), (900004201, 2, (now() at time zone 'utc')::date - 2), (900004201, 3, (now() at time zone 'utc')::date - 1),
      (900004201, 4, (now() at time zone 'utc')::date + 3), (900004201, 5, null),
      (900004202, 1, (now() at time zone 'utc')::date - 5),
      (900004203, 1, (now() at time zone 'utc')::date - 1)
    ) v(tmdb_id, n, air_date) on v.tmdb_id = t.tmdb_id;

insert into public.video_sources (episode_id, url, format, is_active)
  select e.id, 'https://h41.test/' || e.id, 'hls', v.is_active
    from public.episodes e
    join (values
      ('H41 S1 e1', true), ('H41 S1 e2', true), ('H41 S1 e3', false), ('H41 S1 e4', true), ('H41 S1 e5', true),
      ('H41 S2 e1', true), ('H41 DS e1', true)
    ) v(name, is_active) on v.name = e.name;

insert into public.title_genres (title_id, genre_id)
  select t.id, v.genre_id
    from public.titles t
    join (values
      (900004303, 18), (900004304, 18),
      (900004401, 37), (900004402, 10765), (900004403, 10765)
    ) v(tmdb_id, genre_id) on v.tmdb_id = t.tmdb_id;

-- Ids resolved as postgres: drafts are invisible to anon / regular users.
create temporary table h41 as
  select 't:' || tmdb_id as k, id from public.titles where tmdb_id between 900004101 and 900004403
  union all
  select 'e:' || name, id from public.episodes where name like 'H41 %';
grant select on h41 to anon, authenticated;

-- Progress (inserted while every target is still published; updated_at set explicitly)
insert into public.watch_progress (user_id, episode_id, title_id, position_sec, duration_sec, is_finished, updated_at)
  select u.user_id, (select id from h41 where k = u.ep), (select id from h41 where k = u.movie),
         u.pos, 100, u.fin, u.ts
    from (values
      ('00000000-0000-0000-0000-00000000a41b'::uuid, 'e:H41 X e1', null, 95, true, '2026-01-01 10:00+00'::timestamptz),
      ('00000000-0000-0000-0000-00000000a41b'::uuid, 'e:H41 X e2', null, 30, false, '2026-01-02 10:00+00'),
      ('00000000-0000-0000-0000-00000000a41b'::uuid, 'e:H41 Y e1', null, 30, false, '2026-01-01 11:00+00'),
      ('00000000-0000-0000-0000-00000000a41b'::uuid, 'e:H41 Y e2', null, 95, true, '2026-01-03 10:00+00'),
      ('00000000-0000-0000-0000-00000000a41b'::uuid, null, 't:900004103', 30, false, '2026-01-04 10:00+00'),
      ('00000000-0000-0000-0000-00000000a41b'::uuid, null, 't:900004104', 30, false, '2026-01-05 10:00+00'),
      ('00000000-0000-0000-0000-00000000a41b'::uuid, 'e:H41 D3 series e1', null, 30, false, '2026-01-05 11:00+00'),
      ('00000000-0000-0000-0000-00000000a41a'::uuid, null, 't:900004104', 30, false, '2026-01-05 10:00+00'),
      ('00000000-0000-0000-0000-00000000a41a'::uuid, 'e:H41 D3 series e1', null, 30, false, '2026-01-05 11:00+00')
    ) u(user_id, ep, movie, pos, fin, ts);

update public.titles set is_published = false where tmdb_id in (900004104, 900004105);

-- TC1: latest row per title, finished latest hides the title, movie + series
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-00000000a41b","role":"authenticated"}';
select is(
  (select array_agg(r.title_id order by r.ordinality)
     from public.get_continue_watching() with ordinality r
    where r.title_id in (select id from h41 where k like 't:%')),
  array[(select id from h41 where k = 't:900004103'), (select id from h41 where k = 't:900004101')],
  'TC1: user A gets exactly M then X; Y (finished latest) is absent'
);
select ok(
  (select r.episode_id is null and r.season_number is null and r.episode_number is null and r.episode_name is null
     from public.get_continue_watching() r
    where r.title_id = (select id from h41 where k = 't:900004103')),
  'TC1: movie row has null episode fields'
);
select is(
  (select row(r.episode_id, r.season_number, r.episode_number, r.position_sec)::text
     from public.get_continue_watching() r
    where r.title_id = (select id from h41 where k = 't:900004101')),
  row((select id from h41 where k = 'e:H41 X e2'), 1, 2, 30)::text,
  'TC1: series X row is its latest unfinished episode (s1e2) with its position'
);

-- TC3 (user path): draft episode hidden by RLS → NULL title group, dropped; draft movie dropped
select is(
  (select count(*)::int from public.get_continue_watching() r
    where r.title_id in (select id from h41 where k in ('t:900004104', 't:900004105'))),
  0,
  'TC3: user A does not get unpublished titles in continue watching'
);

-- TC4: limit
select is(
  (select count(*)::int from public.get_continue_watching(1)),
  1,
  'TC4: get_continue_watching(1) returns one row'
);
select throws_ok($$select * from public.get_continue_watching(0)$$, '22023', null,
  'TC4: p_limit 0 is rejected');
select throws_ok($$select * from public.get_continue_watching(51)$$, '22023', null,
  'TC4: p_limit 51 is rejected');
select throws_ok($$select * from public.get_continue_watching(null)$$, '22023', null,
  'TC4: p_limit null is rejected');
select throws_ok($$select * from public.get_new_episodes(0)$$, '22023', null,
  'TC4: get_new_episodes p_limit 0 is rejected');
select throws_ok($$select * from public.get_popular_titles(null, null, 0)$$, '22023', null,
  'TC4: get_popular_titles p_limit 0 is rejected');

-- TC6: a regular user can call get_new_episodes
select lives_ok($$select * from public.get_new_episodes()$$,
  'TC6: authenticated user can call get_new_episodes');

-- TC2: only the caller's own progress
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-00000000a41c","role":"authenticated"}';
select is(
  (select count(*)::int from public.get_continue_watching(50) r
    where r.title_id in (select id from h41 where k like 't:%')),
  0,
  'TC2: user B gets none of user A''s titles'
);

-- TC3 (admin path): RLS shows the draft, the explicit is_published filter drops it
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-00000000a41a","role":"authenticated"}';
select is(
  (select count(*)::int from public.get_continue_watching(50) r
    where r.title_id in (select id from h41 where k in ('t:900004104', 't:900004105'))),
  0,
  'TC3: admin does not get unpublished titles in continue watching'
);

-- TC6: drafts excluded from new episodes also for admins
select is(
  (select count(*)::int from public.get_new_episodes(50) r
    where r.title_id = (select id from h41 where k = 't:900004203')),
  0,
  'TC6: admin does not get a draft series in new episodes'
);

-- TC7: popular titles (as admin)
select is(
  (select array_agg(r.id order by r.ordinality)
     from public.get_popular_titles(null, null, 50) with ordinality r
    where r.id in (select id from h41 where k like 't:9000043%')),
  array[
    (select id from h41 where k = 't:900004303'), (select id from h41 where k = 't:900004301'),
    (select id from h41 where k = 't:900004304'), (select id from h41 where k = 't:900004302')
  ],
  'TC7: published fixtures ordered 9.1, 8.0, 7.5, null; draft absent'
);
select is(
  (select array_agg(r.id order by r.ordinality)
     from public.get_popular_titles(null, 'series', 50) with ordinality r
    where r.id in (select id from h41 where k like 't:9000043%')),
  array[(select id from h41 where k = 't:900004304')],
  'TC7: p_type series returns only the series'
);
select is(
  (select array_agg(r.id order by r.ordinality)
     from public.get_popular_titles(18, null, 50) with ordinality r),
  array[(select id from h41 where k = 't:900004303'), (select id from h41 where k = 't:900004304')],
  'TC7: p_genre_id returns only titles with that genre'
);
select throws_ok($$select * from public.get_popular_titles(null, 'cartoon', 20)$$, '22023', null,
  'TC7: unknown p_type is rejected');

-- TC8: genres in use (as admin)
select is(
  (select count(*)::int from public.get_catalog_genres() r where r.id = 37),
  0,
  'TC8: a genre used only by a draft is absent'
);
select is(
  (select r.title_count from public.get_catalog_genres() r where r.id = 10765),
  2::bigint,
  'TC8: genre 10765 counts both published titles'
);
select is(
  (select r.title_count from public.get_catalog_genres('movie') r where r.id = 10765),
  1::bigint,
  'TC8: p_type movie counts only the movie'
);
select is(
  (select r.title_count from public.get_catalog_genres('series') r where r.id = 10765),
  1::bigint,
  'TC8: p_type series counts only the series'
);
select throws_ok($$select * from public.get_catalog_genres('cartoon')$$, '22023', null,
  'TC8: unknown p_type is rejected');

-- anon
set local role anon;
reset request.jwt.claims;

-- TC2: anon cannot call continue watching
select throws_ok($$select * from public.get_continue_watching()$$, '42501', null,
  'TC2: anon get_continue_watching is rejected');

-- TC5: latest aired episode with an active source per series
select is(
  (select array_agg(r.episode_id order by r.ordinality)
     from public.get_new_episodes(50) with ordinality r
    where r.title_id in (select id from h41 where k in ('t:900004201', 't:900004202'))),
  array[(select id from h41 where k = 'e:H41 S1 e2'), (select id from h41 where k = 'e:H41 S2 e1')],
  'TC5: anon gets S1 e2 (D-2) then S2 e1 (D-5); inactive, future and undated episodes are skipped'
);

-- TC7 / TC8: anon can call
select lives_ok($$select * from public.get_popular_titles()$$, 'TC7: anon can call get_popular_titles');
select lives_ok($$select * from public.get_catalog_genres()$$, 'TC8: anon can call get_catalog_genres');
reset role;

-- TC9: privileges, no url in new episodes, progress index
select ok(
  not has_function_privilege('anon', 'public.get_continue_watching(integer)', 'execute')
  and has_function_privilege('authenticated', 'public.get_continue_watching(integer)', 'execute'),
  'TC9: get_continue_watching is executable by authenticated only'
);
select ok(
  has_function_privilege('anon', 'public.get_new_episodes(integer)', 'execute')
  and has_function_privilege('authenticated', 'public.get_new_episodes(integer)', 'execute')
  and has_function_privilege('anon', 'public.get_popular_titles(integer,text,integer)', 'execute')
  and has_function_privilege('authenticated', 'public.get_popular_titles(integer,text,integer)', 'execute')
  and has_function_privilege('anon', 'public.get_catalog_genres(text)', 'execute')
  and has_function_privilege('authenticated', 'public.get_catalog_genres(text)', 'execute'),
  'TC9: anon and authenticated can execute the three public home RPCs'
);
select ok(
  pg_get_function_result('public.get_new_episodes(integer)'::regprocedure) not like '%url%',
  'TC9: get_new_episodes returns no url column'
);

select * from finish();
rollback;
