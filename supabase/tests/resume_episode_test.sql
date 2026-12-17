begin;
select plan(20);

update public.titles set is_published = false where is_published;

insert into auth.users (id, email) values
  ('00000000-0000-0000-0000-00000000a51a', 'resume-a@test.local'),
  ('00000000-0000-0000-0000-00000000a51b', 'resume-b@test.local');

insert into public.titles (type, title, tmdb_id, is_published) values
  ('series', 'R51 X', 900005101, true),
  ('series', 'R51 N', 900005102, true),
  ('series', 'R51 O', 900005103, true),
  ('movie', 'R51 M', 900005104, true),
  ('series', 'R51 D', 900005105, false);

insert into public.seasons (title_id, season_number, name)
  select t.id, v.season_number, t.title || ' season ' || v.season_number
    from public.titles t
    join (values
      (900005101, 0), (900005101, 1), (900005101, 2),
      (900005102, 1), (900005102, 2),
      (900005103, 0),
      (900005105, 1)
    ) v(tmdb_id, season_number) on v.tmdb_id = t.tmdb_id;

insert into public.episodes (season_id, episode_number, name, air_date)
  select s.id, v.n, t.title || ' s' || s.season_number || 'e' || v.n, v.air_date
    from public.seasons s
    join public.titles t on t.id = s.title_id
    join (values
      (900005101, 0, 1, '2020-01-01'::date),
      (900005101, 1, 1, '2020-01-01'), (900005101, 1, 2, '2020-01-08'), (900005101, 1, 3, '2020-01-15'),
      (900005101, 2, 1, '2021-01-01'), (900005101, 2, 2, (now() at time zone 'utc')::date + 30),
      (900005102, 1, 1, '2020-01-01'), (900005102, 2, 1, null),
      (900005103, 0, 1, '2020-01-01'), (900005103, 0, 2, '2020-01-08'),
      (900005105, 1, 1, '2020-01-01')
    ) v(tmdb_id, season_number, n, air_date) on v.tmdb_id = t.tmdb_id and v.season_number = s.season_number;

create temporary table r51 as
  select 't:' || title as k, id from public.titles where tmdb_id between 900005101 and 900005105
  union all
  select 'e:' || name, id from public.episodes where name like 'R51 %';
grant select on r51 to anon, authenticated;

create temporary view r51_expected as
  select r.k, e.id as episode_id, s.season_number, e.episode_number, e.air_date
    from r51 r
    join public.episodes e on e.id = r.id
    join public.seasons s on s.id = e.season_id
   where r.k like 'e:%';
grant select on r51_expected to anon, authenticated;

set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-00000000a51a","role":"authenticated"}';
set local role authenticated;

select results_eq(
  $$select * from public.get_resume_episode((select id from r51 where k = 't:R51 X'))$$,
  $$select episode_id, season_number, episode_number, air_date, 0, false from r51_expected where k = 'e:R51 X s1e1'$$,
  'TC1: no progress → exactly one row S1E1 at 0, not a continuation (special S0E1 skipped)'
);

reset role;
insert into public.watch_progress (user_id, episode_id, position_sec, duration_sec, is_finished, updated_at) values
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 X s1e2'), 300, 1000, false, '2026-01-01 10:00+00');
set local role authenticated;

select results_eq(
  $$select * from public.get_resume_episode((select id from r51 where k = 't:R51 X'))$$,
  $$select episode_id, season_number, episode_number, air_date, 300, true from r51_expected where k = 'e:R51 X s1e2'$$,
  'TC2: latest row S1E2 unfinished at 300 s → S1E2 at 300, continuation'
);

reset role;
delete from public.watch_progress where user_id = '00000000-0000-0000-0000-00000000a51a';
insert into public.watch_progress (user_id, episode_id, position_sec, duration_sec, is_finished, updated_at) values
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 X s1e2'), 950, 1000, true, '2026-01-01 10:00+00');
set local role authenticated;

select results_eq(
  $$select * from public.get_resume_episode((select id from r51 where k = 't:R51 X'))$$,
  $$select episode_id, season_number, episode_number, air_date, 0, true from r51_expected where k = 'e:R51 X s1e3'$$,
  'TC3: latest row S1E2 finished → S1E3 at 0, continuation'
);

reset role;
delete from public.watch_progress where user_id = '00000000-0000-0000-0000-00000000a51a';
insert into public.watch_progress (user_id, episode_id, position_sec, duration_sec, is_finished, updated_at) values
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 X s1e1'), 300, 1000, false, '2026-01-01 10:00+00'),
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 X s1e3'), 950, 1000, true, '2026-01-02 10:00+00');
set local role authenticated;

select results_eq(
  $$select * from public.get_resume_episode((select id from r51 where k = 't:R51 X'))$$,
  $$select episode_id, season_number, episode_number, air_date, 0, true from r51_expected where k = 'e:R51 X s2e1'$$,
  'TC4: newer finished S1E3 beats older unfinished S1E1 → S2E1 across the season boundary'
);

reset role;
delete from public.watch_progress where user_id = '00000000-0000-0000-0000-00000000a51a';
insert into public.watch_progress (user_id, episode_id, position_sec, duration_sec, is_finished, updated_at) values
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 X s2e1'), 950, 1000, true, '2026-01-01 10:00+00'),
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 N s1e1'), 950, 1000, true, '2026-01-01 10:00+00');
set local role authenticated;

select results_eq(
  $$select * from public.get_resume_episode((select id from r51 where k = 't:R51 X'))$$,
  $$select episode_id, season_number, episode_number, air_date, 0, true from r51_expected where k = 'e:R51 X s2e1'$$,
  'TC5: finished S2E1, next S2E2 airs in the future → the finished S2E1 at 0, continuation'
);
select results_eq(
  $$select * from public.get_resume_episode((select id from r51 where k = 't:R51 N'))$$,
  $$select episode_id, season_number, episode_number, air_date, 0, true from r51_expected where k = 'e:R51 N s1e1'$$,
  'TC5: finished N S1E1, next S2E1 has a null air_date → the finished S1E1 at 0, continuation'
);

reset role;
delete from public.watch_progress where user_id = '00000000-0000-0000-0000-00000000a51a';
insert into public.watch_progress (user_id, episode_id, position_sec, duration_sec, is_finished, updated_at) values
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 X s1e2'), 300, 1000, false, '2026-01-01 10:00+00'),
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 X s2e2'), 950, 1000, true, '2026-01-02 10:00+00');
set local role authenticated;

select results_eq(
  $$select * from public.get_resume_episode((select id from r51 where k = 't:R51 X'))$$,
  $$select episode_id, season_number, episode_number, air_date, 0, false from r51_expected where k = 'e:R51 X s1e1'$$,
  'TC6: finished the last episode S2E2 → S1E1 at 0, not a continuation'
);

select is(
  (select count(*)::int from public.get_resume_episode((select id from r51 where k = 't:R51 D')))
  + (select count(*)::int from public.get_resume_episode((select id from r51 where k = 't:R51 M')))
  + (select count(*)::int from public.get_resume_episode(-1)),
  0,
  'TC8: unpublished series, movie and unknown id → 0 rows each'
);

set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-00000000a51b","role":"authenticated"}';

select results_eq(
  $$select * from public.get_resume_episode((select id from r51 where k = 't:R51 X'))$$,
  $$select episode_id, season_number, episode_number, air_date, 0, false from r51_expected where k = 'e:R51 X s1e1'$$,
  'TC7: user B ignores user A''s progress → S1E1, not a continuation'
);

set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-00000000a51a","role":"authenticated"}';

select results_eq(
  $$select * from public.get_resume_episode((select id from r51 where k = 't:R51 O'))$$,
  $$select episode_id, season_number, episode_number, air_date, 0, false from r51_expected where k = 'e:R51 O s0e1'$$,
  'TC11: series with only specials and no progress → S0E1, not a continuation'
);

reset role;
delete from public.watch_progress where user_id = '00000000-0000-0000-0000-00000000a51a';
insert into public.watch_progress (user_id, episode_id, position_sec, duration_sec, is_finished, updated_at) values
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 O s0e1'), 950, 1000, true, '2026-01-01 10:00+00'),
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 X s0e1'), 950, 1000, true, '2026-01-02 10:00+00');
set local role authenticated;

select results_eq(
  $$select * from public.get_resume_episode((select id from r51 where k = 't:R51 O'))$$,
  $$select episode_id, season_number, episode_number, air_date, 0, true from r51_expected where k = 'e:R51 O s0e2'$$,
  'TC14: finished S0E1 on O → next special S0E2, continuation'
);
select results_eq(
  $$select * from public.get_resume_episode((select id from r51 where k = 't:R51 X'))$$,
  $$select episode_id, season_number, episode_number, air_date, 0, false from r51_expected where k = 'e:R51 X s1e1'$$,
  'TC14: finished the only special S0E1 on X → fallback S1E1, not a continuation'
);

reset role;
delete from public.watch_progress where user_id = '00000000-0000-0000-0000-00000000a51a';
insert into public.watch_progress (user_id, episode_id, position_sec, duration_sec, is_finished, updated_at) values
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 X s1e1'), 950, 1000, true, '2026-01-01 10:00+00'),
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 X s1e2'), 950, 1000, true, '2026-01-02 10:00+00'),
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 X s1e3'), 950, 1000, true, '2026-01-03 10:00+00'),
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 X s2e1'), 300, 1000, false, '2026-01-04 10:00+00');
set local role authenticated;

delete from public.watch_progress w
 using public.episodes e, public.seasons s
 where e.id = w.episode_id
   and s.id = e.season_id
   and s.title_id = (select id from r51 where k = 't:R51 X')
   and s.season_number = 2;

select results_eq(
  $$select * from public.get_resume_episode((select id from r51 where k = 't:R51 X'))$$,
  $$select episode_id, season_number, episode_number, air_date, 0, true from r51_expected where k = 'e:R51 X s2e1'$$,
  'TC13: own S2 rows deleted → S2E1 from 0 after the finished S1E3, continuation'
);

delete from public.watch_progress w
 using public.episodes e, public.seasons s
 where e.id = w.episode_id
   and s.id = e.season_id
   and s.title_id = (select id from r51 where k = 't:R51 X');

select results_eq(
  $$select * from public.get_resume_episode((select id from r51 where k = 't:R51 X'))$$,
  $$select episode_id, season_number, episode_number, air_date, 0, false from r51_expected where k = 'e:R51 X s1e1'$$,
  'TC13: all own rows of X deleted → S1E1, not a continuation'
);

reset role;
insert into public.watch_progress (user_id, episode_id, position_sec, duration_sec, is_finished, updated_at) values
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 X s1e2'), 300, 1000, false, '2026-01-01 10:00+00'),
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 X s0e1'), 950, 1000, true, '2026-01-02 10:00+00');
set local role authenticated;

select results_eq(
  $$select * from public.get_resume_episode((select id from r51 where k = 't:R51 X'))$$,
  $$select episode_id, season_number, episode_number, air_date, 300, true from r51_expected where k = 'e:R51 X s1e2'$$,
  'TC15: newer finished special S0E1 does not override unfinished S1E2 → S1E2 at 300, continuation'
);

reset role;
delete from public.watch_progress where user_id = '00000000-0000-0000-0000-00000000a51a';
insert into public.watch_progress (user_id, episode_id, position_sec, duration_sec, is_finished, updated_at) values
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 X s1e3'), 600, 1000, false, '2026-01-01 10:00+00'),
  ('00000000-0000-0000-0000-00000000a51a', (select id from r51 where k = 'e:R51 X s1e2'), 950, 1000, true, '2026-01-02 10:00+00');
set local role authenticated;

select results_eq(
  $$select * from public.get_resume_episode((select id from r51 where k = 't:R51 X'))$$,
  $$select episode_id, season_number, episode_number, air_date, 600, true from r51_expected where k = 'e:R51 X s1e3'$$,
  'TC16: finished S1E2, next S1E3 already started at 600 s → S1E3 at 600, continuation'
);

set local role anon;
reset request.jwt.claims;

select results_eq(
  $$select * from public.get_resume_episode((select id from r51 where k = 't:R51 X'))$$,
  $$select episode_id, season_number, episode_number, air_date, 0, false from r51_expected where k = 'e:R51 X s1e1'$$,
  'TC9: anon → S1E1, not a continuation, no error'
);
select is(
  (select count(*)::int from public.get_resume_episode((select id from r51 where k = 't:R51 D')))
  + (select count(*)::int from public.get_resume_episode((select id from r51 where k = 't:R51 M'))),
  0,
  'TC9: anon gets 0 rows for an unpublished series and a movie'
);
reset role;

select ok(
  has_function_privilege('anon', 'public.get_resume_episode(bigint)', 'execute')
  and has_function_privilege('authenticated', 'public.get_resume_episode(bigint)', 'execute'),
  'TC10: anon and authenticated can execute get_resume_episode'
);
select ok(
  not exists (
    select 1
      from pg_proc p, aclexplode(p.proacl) a
     where p.oid = 'public.get_resume_episode(bigint)'::regprocedure
       and a.grantee = 0
       and a.privilege_type = 'EXECUTE'
  ),
  'TC10: public has no EXECUTE on get_resume_episode'
);

select * from finish();
rollback;
