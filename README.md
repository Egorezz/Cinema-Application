# cinema_app

Online cinema — a Flutter **Web PWA**: catalog of movies and series, HLS/MP4 player with watch progress, series subscriptions with a daily Web Push digest, and an admin panel. Backend: **Supabase** (Postgres + RLS + RPC, Auth, Storage, Edge Functions, pg_cron).

## Tech stack

| Area | Choice | Why |
|---|---|---|
| Platform | Flutter Web (PWA) | Web is the only target for now; `android/` and `ios/` exist but are not maintained |
| Architecture | Feature-first, layers `data` / `domain` / `presentation` | Features stay isolated; dependency direction is checked automatically |
| State management | **Bloc / Cubit** (`flutter_bloc`) | Explicit, testable state transitions (`bloc_test`), one immutable state per screen, a standard pattern every contributor knows. **Cubit by default**; `Bloc` + `bloc_concurrency` only where event transformers are needed (search debounce, player events) |
| Routing | `go_router` + path URL strategy | Deep links without `#`, guards via `redirect` |
| Backend SDK | `supabase_flutter` (added in card 3.5) | Auth, Postgres, Storage, Functions in one client; session persisted in `localStorage` |
| Hosting | Firebase Hosting | HTTPS and SPA rewrite configured in `firebase.json`, deployed manually, see [Web hosting](#web-hosting-firebase) |
| Models | **`equatable` + manual `fromJson`/`toJson` mapping** | No code generation to maintain; revisit `json_serializable` only if DTO mapping gets heavy |
| Lints | `very_good_analysis` | Strict casts/inference/raw types and ~200 rules; `public_member_api_docs` is off (app, not a package) |
| Tests | `flutter_test`, `bloc_test`, `mocktail`, `integration_test` | |

## Project structure

```
lib/
  main.dart              bootstrap only: URL strategy, BlocObserver, Supabase init, runApp
  app/                   CinemaApp widget (root providers), router factory, DI (di.dart)
  core/
    bloc/                AppBlocObserver (debug logging of state changes/errors)
    config/              env config (String.fromEnvironment)
    errors/              domain failures
    l10n/                AppStrings — all user-facing (Russian) strings
    router/              AppRoutes — single source of route paths
    supabase/            Supabase client init
    ui/                  shared widgets (NotFoundPage; theme, breakpoints, ui-kit later)
    utils/
  features/
    <feature>/           auth, catalog, title, player, subscriptions,
      data/              profile, admin, push, about
      domain/
      presentation/      <screen>/{bloc,ui}/, shared/{bloc,ui}/
test/                    mirrors lib/
integration_test/        critical e2e flows (one file per flow)
test_driver/             integration_test driver for web
```

Every feature has all three layer folders from the start. Empty folders contain an empty `.gitkeep`; the card that adds the first real file to a folder deletes it.

### Layer rules

Dependency direction: `presentation → domain ← data`.

| Layer | May import | Must not import |
|---|---|---|
| `domain` | own domain, `core` (non-UI), `package:flutter/foundation.dart` | Flutter UI, `data`, `presentation`, backend SDKs, bloc packages |
| `data` | `domain`, own `data`, `core`, `core/supabase`, backend SDKs | Flutter UI, `presentation`, bloc packages |
| `presentation` cubit/bloc | `domain`, `core`, bloc packages | `data`, Flutter UI, backend SDKs |
| `presentation` pages/widgets | `domain`, cubits/blocs, `core`, `core/ui`, Flutter, `go_router` | `data`, backend SDKs, `Supabase.instance` |
| `core` (non-UI) | `core`, backend SDKs | `features/`, `app/`, `core/ui` |

- A feature never imports another feature's `data/` or `presentation/`; share through `core/` or a domain interface.
- Only `main.dart` and `app/` import `app/`.
- `dart:html`, `dart:js`, `package:js` are forbidden — use `dart:js_interop` + `package:web`.
- Blocs depend on domain use cases (`domain/usecases/`) injected via constructor; use cases depend on repository interfaces; pages are thin.
- Rules are enforced by `node ~/.claude/scripts/arch-check.js` (local hooks and the gate).

## Routing

- `usePathUrlStrategy()` in `main.dart`: URLs look like `/about`, not `/#/about`.
- All paths are constants in `lib/core/router/app_routes.dart` (`AppRoutes`); the router is built by `AppRouter` in `lib/app/app_router.dart`, whose route builders provide screen cubits from the get_it locator wired in `lib/app/di.dart`. Unknown paths render `NotFoundPage`.
- Hosting must rewrite every path to `index.html` (SPA fallback), otherwise a direct URL or reload returns 404. The rewrite lives in `firebase.json`.
- Filter and season state lives in query parameters; auth/admin guards are added via the router `redirect`.

## HLS playback spike (6.1)

Both options were prototyped in Flutter Web 3.47.9 using the same hls.js 1.7.4 bundle served from the test origin and the same Mux Big Buck Bunny seed manifest. Each test required decoded video, advancing playback, and a completed seek to 20 seconds. [Test manifest](https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8)

| Option | Integration and trade-offs |
| --- | --- |
| `video_player` 2.14.1 + `video_player_web_hls` 1.3.0 | Provides `VideoPlayerController` for play, pause, seek and position. The community web plugin replaces the standard `VideoPlayerPlatform` implementation and also requires a separately loaded hls.js script. It generally tries native HLS first when the browser advertises support, and can retry with hls.js on `MEDIA_ERR_SRC_NOT_SUPPORTED`. Version 1.3.0 calls `stopLoad()` on dispose but does not call `destroy()`. |
| `dart:js_interop` + hls.js + `HtmlElementView` | Lets the app choose the playback path from the source format and feature detection, forward media and HLS errors, and explicitly destroy the HLS instance. The app owns the Flutter adapter, event subscriptions, controls and cleanup. |

The two prototypes use the approaches documented by the package maintainer and Flutter. [Plugin setup](https://pub.dev/packages/video_player_web_hls), [Flutter platform views](https://docs.flutter.dev/platform-integration/web/web-content-in-flutter)

| Browser | `video_player` + HLS plugin | Direct interop |
| --- | --- | --- |
| Chrome 158 on Windows | Passed via native HLS | Passed via hls.js |
| Firefox 159 on Windows (Playwright build) | Passed via hls.js | Passed via hls.js |
| Safari on iPhone (manual check) | Passed | Passed |
| Chrome 145 on Android 17 (emulator) | Passed via native HLS on retry | Passed via hls.js on both runs |

Chrome 158 and Android Chrome 145 played this manifest natively. On Android the plugin produced no advancing frames within the initial 1.2-second observation window, then played and completed the seek on a repeat test that allowed up to 12 seconds for playback to advance. Firefox's video element reported no native HLS support. The Safari result comes from a manual iPhone check over HTTPS. The direct prototype enabled the HTML video element's built-in controls. Both iPhone pages also provided the same play and seek test buttons.

Use the direct interop approach for card 6.2. Embed a `<video playsinline>` via `HtmlElementView` and `package:web`. Prefer hls.js when `Hls.isSupported()` is true and fall back to `video.src` when the browser reports native HLS support. Use `video.src` directly for MP4. Surface playback errors and call `destroy()` when changing sources or leaving the player. This gives the Web-only app control of engine selection, errors and disposal. [hls.js setup and browser caveats](https://github.com/video-dev/hls.js#using-the-default-setup)

The test stream played and could seek in Chrome, Firefox, Safari on iPhone and Android Chrome. Card 6.14 checked CORS and Chrome playback for every seed source, see [Seed media and CORS (6.14)](#seed-media-and-cors-614).

### Player (6.2)

The player screen (`lib/features/player/`) plays the first source returned by `get_video_sources`. The web engine (`data/engine/web_playback_engine_impl.dart`) owns one `<video playsinline>` element per page and picks the path per source: MP4 goes to `video.src`; HLS uses hls.js when `Hls.isSupported()`, otherwise `video.src` if the browser reports native HLS support, otherwise an error. Fatal hls.js errors and the video `error` event show the error state with «Повторить»; non-fatal hls.js errors are only logged. Leaving the page destroys the hls.js instance and releases the video element.

hls.js is vendored, not loaded from a CDN: `web/vendor/hls/hls.min.js` (version 1.7.4) with its `LICENSE`. The script is injected on the first HLS playback, so other pages never download it. To update it, run `npm pack hls.js@<version>` in an empty temporary directory outside the repo, extract the archive and copy `package/dist/hls.min.js` and `package/LICENSE` into `web/vendor/hls/`, then update the version here. hls.js is not a dependency in `package.json`.

On iPhone and iPad (also when iPadOS reports itself as a Mac) inline Safari ignores `video.volume`, and hardware buttons do not lift `muted`. There the player hides the volume slider and the mute button and shows a fullscreen button instead: it opens the native iOS player (`webkitEnterFullscreen()`), which has the system volume, mute and hardware-button control.

### Seek preview (6.16)

Hovering or dragging the seek bar shows the frame and the time of that point above it. The frame comes from a second, muted `<video>` element (`data/engine/web_frame_preview_engine_impl.dart`) that never plays and only seeks, so the main video keeps its position, sound and progress. The preview source is opened on the first hover or drag, 120 ms after the pointer rests, and is dropped when the episode changes or the page closes. HLS previews load only the lowest quality level and about one segment per point; MP4 previews use `video.src`. If the preview source loads nothing for 10 seconds, or keeps loading but gives no frame for one point within 30 seconds, only the time stays and the next hover tries again with a full wait. When a point falls into a gap at the start of a loaded HLS segment, the preview shows the first frame after the gap, at most 3 seconds ahead. On iPhone and iPad the preview shows the time only.

## Seed media and CORS (6.14)

Every source in `supabase/seed.sql` is served with `Access-Control-Allow-Origin: *`, so the player can load it from any origin (local `http://localhost:3000` and the production host alike). No source had to be moved, and the app has no `videos` Storage bucket.

CORS was checked beyond the entry URL on a sample of every resource kind the player requests: master and media playlists, alternate audio and subtitle renditions, `EXT-X-MAP` init segments, the first media segment of each playlist and the Sintel AES-128 key (`key0.bin`). The playback runs below then loaded the remaining playlists and segments they needed without a CORS error.

Playback was tested in headless Chrome for Testing 158 on Windows with hls.js 1.7.4, following the 6.1 decision: hls.js for HLS, `video.src` for MP4. Each run had to start playback, seek to 20 seconds (MP4: to its end minus 2 seconds) and keep advancing. Errors were recorded until that check passed, not while tearing the player down. Three runs in a row: all six sources passed every time with no fatal error and no CORS error. Only Chrome was tested: Firefox, and Safari with native HLS (including the Sintel AES key), are not verified for the seed sources yet.

The resolution column is the hls.js quality level that was playing when the check passed, not the highest rendition of the stream.

| Code | Host | Format | Engine | Resolution at check | Non-fatal hls.js events (3 runs) |
| --- | --- | --- | --- | --- | --- |
| `MUX_BBB` | test-streams.mux.dev | HLS, TS | hls.js | 1280x720 | `bufferSeekOverHole` in 2 runs |
| `MUX_TOS` | test-streams.mux.dev | HLS, fMP4, separate audio and TTML subtitles | hls.js | 1920x800 | `aborted` during the seek |
| `US_TOS` | demo.unified-streaming.com | HLS, TS | hls.js | 1680x750 | `bufferSeekOverHole` |
| `SINTEL` | storage.googleapis.com | HLS, fMP4, AES-128 video | hls.js | 640x273 | `aborted` during the seek, `bufferSeekOverHole` |
| `MUX_PTS` | test-streams.mux.dev | HLS, TS with shifted PTS | hls.js | 864x486 | `bufferNudgeOnStall` or `bufferSeekOverHole` |
| `FLOWER` | interactive-examples.mdn.mozilla.net | MP4, 5 seconds | `video.src` | 960x540 | — |

`aborted` is hls.js cancelling the segment it was loading for the old position when a seek starts; a separate run that tagged each event found it firing while the video was seeking, on `tos_1080p/3.m4s` and Sintel `seg-2.m4s`. The buffer events are stalls and gaps that hls.js skips on its own. Card 6.2 should therefore log non-fatal errors and only show an error state on fatal ones. `MUX_BBB`, `US_TOS` and `MUX_PTS` usually took 19–21 seconds to pass because of these stalls (the fMP4 sources took 3–4 seconds), so they are the sources to use when testing stall and seek handling in 6.2.

All hosts are third-party demo servers outside our control. If one stops sending CORS headers or removes a file, upload that stream to a public Supabase Storage bucket `videos` (new migration) and ask the `seed.sql` owner to replace the URL. `video_sources.url` accepts only `https://`.

## About page posters

The poster wall on `/about` uses 16 film posters of 1921–1929 from Wikimedia Commons, all marked public domain there. They are bundled in `assets/images/posters/` at 330 px wide.

| File | Commons file |
| --- | --- |
| `the_cheat.jpg` | The Cheat LCCN2010649713-restored.jpg |
| `with_wings_outspread.jpg` | With Wings Outspread-restored.jpg |
| `mighty_lak_a_rose.jpg` | Mighty Lak a Rose - 1923 movieposter-restored.jpg |
| `wings.jpg` | Wings poster.jpg |
| `alraune.jpg` | Alraune poster (Eric Rohman, 1928).jpg |
| `the_kid.jpg` | The Kid (1921) poster.jpg |
| `the_finishing_touch.jpg` | L&H The Finishing Touch 1928.jpg |
| `the_trespasser.jpg` | Trespasser Poster.jpg |
| `son_of_the_golden_west.jpg` | Son of the Golden West.jpg |
| `wine_of_youth.jpg` | Wine of Youth.jpg |
| `brawn_of_the_north.jpg` | BRAWN OF THE NORTH poster.jpg |
| `mans_law_and_gods.jpg` | Man's Law and God's 1922 film poster.jpg |
| `the_thirteenth_chair.jpg` | The Thirteenth Chair FilmPoster.jpeg |
| `alibi.jpg` | Alibiposter.jpg |
| `a_sailor_made_man.jpg` | Asailormademan-1921-movieposter.jpg |
| `the_bond_boy.jpg` | Bondboy poster.jpg |

## App icon

| SVG source in `design/icon/` | PNG files in `web/` | Size, px |
| --- | --- | --- |
| `icon.svg` | `icons/Icon-192.png`, `icons/Icon-512.png` | 192, 512 |
| `icon-full-bleed.svg` | `icons/Icon-maskable-192.png`, `icons/Icon-maskable-512.png`, `icons/apple-touch-icon.png` | 192, 512, 180 |
| `favicon.svg` | `favicon.png` | 48 |

The PNG files are rendered from the SVG sources in Chrome and must be rendered again when a source changes. The files in `web/icons/` are then reduced to a 256-color palette (for example with `pngquant`), which makes them about 4–5 times smaller; `design/` is not shipped with the app.

## Environments

Config is baked in at compile time via `--dart-define-from-file` and read only in `lib/core/config/` (`EnvConfig`). Keys: `SUPABASE_URL`, `SUPABASE_ANON_KEY`.

| Env | File | Target |
|---|---|---|
| dev | `env/dev.json` | local Supabase `http://127.0.0.1:54321` |
| prod | `env/prod.json` | Supabase Cloud |

- `env/dev.json` and `env/prod.json` are gitignored; only `env/example.json` (placeholders) is tracked. Copy `env/example.json` to `env/dev.json` / `env/prod.json` and fill the values.
- Values come from `npx supabase status -o env` (local, see [Local backend](#local-backend-supabase)) and Supabase dashboard → **Connect** button or Project Settings → API Keys (prod).
- Fill `env/prod.json` as described in [Production deploy](#production-deploy-supabase-cloud), step 6.
- Only the public anon key goes here. Service role, TMDB and VAPID private keys never.
- Running without defines does not crash; in debug mode a warning names the missing keys.

## Local backend (Supabase)

The backend runs locally in Docker via the Supabase CLI (pinned in `package.json`).

**Prerequisites:** Docker Desktop running (Windows: WSL 2 backend), Node 18+, Flutter SDK 3.50+ (Dart 3.14; CI uses 3.50.3).

**First-time setup** (from the repo root):

1. Install the pinned Supabase CLI: `npm ci` (installs exactly what `package-lock.json` pins and never rewrites it).
2. Start the stack: `npx supabase start`. The first run pulls several GB of images and can take much longer than 10 minutes on a slow network; later starts take about a minute.
3. Create the dev config from the template (the file is gitignored, so a fresh clone has only `env/example.json`):
   ```bash
   cp env/example.json env/dev.json                # bash / macOS / Linux
   Copy-Item env\example.json env\dev.json         # Windows PowerShell
   ```
4. Print the local values: `npx supabase status -o env`. Open `env/dev.json` (never edit `env/example.json` — it is the committed template) and set `SUPABASE_URL` to the `API_URL` value and `SUPABASE_ANON_KEY` to the `ANON_KEY` value.
5. Run the app: `flutter pub get`, then `flutter run -d chrome --web-port=3000 --dart-define-from-file=env/dev.json`.

| Service | URL |
|---|---|
| API | http://127.0.0.1:54321 |
| Postgres | `postgresql://postgres:postgres@127.0.0.1:54322/postgres` |
| Studio | http://localhost:54323 |
| Mailpit (formerly Inbucket) | http://localhost:54324 — all auth emails land here |

**Daily commands:**

```bash
npx supabase start | stop | status
npx supabase db reset              # re-apply all migrations + supabase/seed.sql
npx supabase test db               # pgTAP tests from supabase/tests/
npx supabase migration new <name>  # new migration
```

**Seed data** (`supabase/seed.sql`, applied by `db reset`):
- 3 published movies + 1 draft movie, 2 series (2 seasons x 3 episodes each), all with open video sources.
- 40 filler movies and 40 filler series (`Тестовый фильм NN` / `Тестовый сериал NN`) for catalog pagination: no video sources, no seasons, ratings below the real titles.
- Dev logins (local only): `admin@cinema.local` / `admin12345` (admin), `user@cinema.local` / `user12345` (regular user). Never run `supabase db push --include-seed` against the cloud project.
- Sources are third-party demo hosts (Mux, Unified Streaming, Shaka, MDN) that send CORS headers; see [Seed media and CORS (6.14)](#seed-media-and-cors-614).

**Auth (local):**
- Email confirmation is on: a new user must open the link from the email before password sign-in works.
- The dev app must run on a fixed origin: `flutter run -d chrome --web-port=3000 ...`. `site_url` is `http://localhost:3000`; redirects are allowed to any path on `http://localhost:3000` and `http://127.0.0.1:3000` only. If port 3000 is busy Flutter does not fall back — find the process with `netstat -ano | findstr :3000`. Open the app at `http://localhost:3000`, not `127.0.0.1`: emails link to `site_url`, and the PKCE code verifier is stored per origin, so a sign-in started on `127.0.0.1` cannot finish on `localhost`.
- All emails land in Mailpit: http://localhost:54324.
- Russian templates (confirm signup, magic link, password reset) live in `supabase/templates/` and are wired in `supabase/config.toml`. To change one: edit the file, then `npx supabase stop` and `npx supabase start`.
- Known gap: invite, email change and reauthentication emails still use the default English templates.

**Auth (client):**
- `AppBootstrap` / `AppInitializer` (`lib/app/`) initialise Supabase via `lib/core/supabase/supabase_initializer.dart` before `runApp`. The app must be built with `--dart-define-from-file=env/dev.json` (or prod); with missing keys it fails fast with a `StateError` naming them (startup error screen + console error).
- The session is persisted by the SDK in browser `localStorage` (key `sb-<host>-auth-token`, e.g. `sb-127-auth-token` locally) and restored before `runApp`, so a page reload keeps the user signed in.
- App-wide session state: `SessionRepository` (`lib/features/auth/data/repositories/session_repository_impl.dart`) is the single source of truth (user + `UserAccess` + password-recovery phase), read through use cases by the root `AuthCubit` and by the router guards. Supabase auth errors are mapped to typed `AuthFailure`s with Russian messages in `lib/features/auth/data/mappers/`.
- Auth uses the PKCE flow (SDK default on web): open the email-confirmation link in the same browser where sign-up started.

**Auth (screens):**
- `/login` and `/register` (email + password); the home header shows «Войти», or the user's email and «Выйти» when signed in.
- Log in locally with the seed user `user@cinema.local` / `user12345`.
- Register locally: open `http://localhost:3000/register`, submit a new email (password ≥ 6 chars) → «Проверьте почту». Open Mailpit http://localhost:54324 and click the link **in the same browser** (PKCE) → the app opens on `/` signed in. A link opened in another browser confirms the email but gives no session: log in manually.

- Login keeps browser autofill (save and fill passwords) and has the show-password toggle; toggling it on a focused field drops and restores focus to dodge a Flutter web autofill bug (the field locked up after repeated toggles). Register password fields opt out of autofill, so no strong-password generation.

**Prod auth checklist:**
- Set Site URL to `https://the-double-cinema.web.app` and Redirect URLs to `https://the-double-cinema.web.app/**` (no localhost entries by default). `https://the-double-cinema.firebaseapp.com` is deliberately not allowed: the PKCE code verifier and the session are stored per origin, so `web/index.html` redirects that host to `web.app`, keeping the path and query.
- Configure custom SMTP **before the templates**: on the Free plan newer projects cannot edit templates without it. The default Supabase SMTP sends 2 emails per hour and only to organization members. Letters go through a dedicated Gmail account, because the project has no own domain:
  1. Create a separate Google account for the project (not a personal or work one), turn on 2-Step Verification and create an app password at https://myaccount.google.com/apppasswords. Store it in a password manager, never in git, env files or chat. Changing the Google account password revokes it.
  2. Dashboard -> Authentication -> Emails -> SMTP Settings -> Enable custom SMTP:

     | Field | Value |
     |---|---|
     | Sender email address | the full address of that Gmail account |
     | Sender name | `Дубль` |
     | Host | `smtp.gmail.com` |
     | Port number | `465` (or `587`) |
     | Minimum interval per user | `60` |
     | Username | the same Gmail address |
     | Password | the app password, without spaces |

  3. Authentication -> Rate Limits: custom SMTP raises the limit to 30 emails per hour. Gmail itself allows about 500 emails per day. If the project gets its own domain, switch to a transactional mail service.
- Paste the templates in Dashboard -> Auth -> Email Templates (subjects from `supabase/config.toml`, bodies from `supabase/templates/`). Do **not** run `npx supabase config push` with this file as is: it uploads the whole `[auth]` section and would reset prod Site URL and Redirect URLs to localhost.
- Enable email confirmations.
- Check with an address outside the Supabase organization: register and open the letter in the same browser → signed in on the `web.app` site; then request a password reset and open that letter in the same browser → `/reset-password` on the `web.app` site. Check the spam folder too. If a letter does not arrive, see Dashboard -> Logs -> Auth.

**Rules:** the schema changes only through migrations (`supabase/migrations/`), never through Studio.

**Troubleshooting:**
- `Cannot connect to the Docker daemon` / `docker ... not running` — start Docker Desktop.
- `ports are not available` on 54321–54327 — another process or another Supabase project holds the port: `npx supabase stop --all`, or find the process with `netstat -ano | findstr :54321`. On Windows also check Hyper-V excluded ranges: `netsh int ipv4 show excludedportrange protocol=tcp`.

## Production deploy (Supabase Cloud)

**Where to run:** run `npx supabase login`, `npx supabase secrets set`, `npx supabase db push --remote`, `npx supabase functions deploy` and any command that prompts for a password in a separate terminal, never through an AI assistant's shell (e.g. `! ` in Claude Code), so tokens, keys and passwords never land in a chat transcript. Commands that change the cloud project ask for confirmation (the default is No): read what they list, then answer `y`. Do not skip the question with `--yes`. Never type secret values on the command line; the examples use env files. Run everything from the repo root after `npm ci`.

1. **Create the project (once).** supabase.com → your organization → New project. Name it `cinema-app`, pick the region closest to users (for example Central EU, Frankfurt `eu-central-1`; the region cannot be changed later), generate a strong database password and store it in a password manager, never in git, env files or chat. Note the project ref (Project Settings → General). Then give the second developer access: the project owner invites them to the Supabase organization (Dashboard → Organization settings → Team → Invite), and they do step 2 on their machine; without the invite their `link` and `db push` fail.
2. **Log in and link (once per machine).** In a separate terminal, `cd` into the repo root (the existing `cinema_app` folder; no new app or project is created locally). `login` opens the browser to create the access token.
   ```bash
   npx supabase login
   npx supabase link {project-ref}
   npx supabase projects list
   ```
   The project ref is the id in the project URL `https://{project-ref}.supabase.co`. You can also find it in Dashboard → Project Settings → General → Project ID, or in the REFERENCE ID column of `npx supabase projects list`. That list marks the linked project: check it is the right one, since an account may also hold old or paused projects. The link is stored in `supabase/.temp/` (gitignored). If the CLI asks for the database password (from step 1), answer the prompt or set `SUPABASE_DB_PASSWORD` in that terminal session only, never in a file.
3. **Apply migrations.** Preview first:
   ```bash
   npx supabase db push --remote --dry-run
   ```
   Check that the "Would push these migrations" list matches the new files in `supabase/migrations/` and that no seed is listed. Then push and verify that every row has both LOCAL and REMOTE:
   ```bash
   npx supabase db push --remote
   npx supabase migration list --remote
   ```
   Never pass `--include-seed` (`supabase/seed.sql` is dev data with known passwords). Never use `--include-all` or `migration repair` without agreeing with the other developer.
4. **Set function secrets.** The functions read these secrets:

   | Name | Used by | Value |
   |---|---|---|
   | `TMDB_API_KEY` | `import-title` | TMDB **v3 API Key**, not the Read Access Token (it is sent as the `api_key` query parameter) |

   `SUPABASE_URL` and `SUPABASE_ANON_KEY` are provided by Supabase; do not set them. Put the prod values in `supabase/functions/.env.prod.local`, a prod-only file (gitignored by `supabase/.gitignore`). `supabase/functions/.env` stays dev-only for `functions serve`; never upload it, because once VAPID keys exist, a dev key uploaded by mistake breaks every prod push subscription. The prod file must contain only function secrets: every line is uploaded and overwrites the prod secret of the same name. Then:
   ```bash
   npx supabase secrets set --env-file supabase/functions/.env.prod.local --remote
   npx supabase secrets list --remote
   ```
   The list shows the names; values are never shown. A new function that reads a new secret adds its name to this table in the same PR.
5. **Deploy functions.** Pass `--no-verify-jwt` only for functions with `verify_jwt = false` in `supabase/config.toml` (today only `import-title`, which checks the caller itself); deploy other functions without it.
   ```bash
   npx supabase functions deploy import-title --no-verify-jwt --remote
   npx supabase functions list --remote
   ```
   The list must show `import-title` as ACTIVE. Smoke check (on Windows PowerShell use `curl.exe`):
   ```bash
   curl -i -X POST https://{project-ref}.supabase.co/functions/v1/import-title
   ```
   Expected: `401` with body `{"error":{"code":"unauthorized"}}`. A `401` with a different body means JWT verification is still on.
6. **Fill `env/prod.json`.** The file is `env/prod.json` in the repo root (gitignored; if it does not exist, copy `env/example.json`). Set `SUPABASE_URL` to `https://{project-ref}.supabase.co` and `SUPABASE_ANON_KEY` to the publishable key `sb_publishable_...`: Dashboard → your project → **Connect** button (top), or Project Settings → API Keys. The anon / public key `eyJ...` from the Legacy API keys tab also works. Never use the secret / service_role key. Build:
   ```bash
   flutter build web --release --dart-define-from-file=env/prod.json
   ```
7. **Auth settings.** Set them in the Dashboard, not from `config.toml`: see «Prod auth checklist» in [Local backend](#local-backend-supabase). Until Site URL is set, prod email links point to the default Site URL.
8. **Per-release routine.** After a merged PR that changes migrations, functions or function secrets, its author updates `main`:
   ```bash
   git switch main
   git pull --ff-only
   ```
   Then apply what the PR changed, always in the order migrations → secrets → functions → [web build](#web-hosting-firebase), and tell the other developer:
   - migrations: step 3;
   - a new or changed secret: step 4 (from `supabase/functions/.env.prod.local`, never the dev `.env`);
   - a changed function: step 5 for that function;
   - a change in `supabase/functions/_shared/`: step 5 for every function that imports it.

   If `db push` reports remote migrations missing locally or local ones out of order, stop and ask the other developer.

   Keep migrations backward compatible. They ship before the web build, and PWA clients may run an old version for a while, so expand first (add columns or RPCs) and remove or rename the old parts only in a later release. Before a migration that deletes or rewrites data, dump the data to a file outside the repo (it holds user data; needs Docker running), or take a Dashboard backup if the plan provides one:
   ```bash
   npx supabase db dump --remote --data-only --file ../cinema-prod-data.sql
   ```

   Prod applies migrations in timestamp order. Before opening a PR, merge `origin/main`; if it contains a migration with a later timestamp than one of yours that is not merged yet, rename yours to a fresh timestamp (create a new file with `npx supabase migration new <name>`, move the SQL, delete the old file) and run `npx supabase db reset` locally.
9. **First admin (once).** Create the account on prod (Dashboard → Authentication → Add user, auto-confirm), then run in Dashboard → SQL editor:
   ```sql
   update public.profiles set role = 'admin'
   where id = (select id from auth.users where email = lower('{email}'))
   returning id, role;
   ```
   The result must show one row with `role = admin`; zero rows means a typo in the email. This is a data change, not a schema change.

**Never:**
- run `npx supabase config push`: it resets prod auth to localhost;
- run `db push --include-seed`;
- connect Supabase MCP to prod (it is configured for the local stack only);
- change the schema in prod Studio;
- put TMDB, service role or VAPID private keys into Flutter code, `env/*.json` or git (they live only in `supabase secrets` and the gitignored local env files: `supabase/functions/.env` for dev, `supabase/functions/.env.prod.local` for prod).

## Web hosting (Firebase)

The web app is served by Firebase Hosting at `https://the-double-cinema.web.app`. `firebase.json` holds the rules: every unknown path returns `index.html` (SPA rewrite) and every file is sent with `Cache-Control: no-cache`, because Flutter file names have no content hash and a cached copy would mix old and new files. The headers also forbid embedding the app in other sites (`frame-ancestors`) and MIME sniffing (`nosniff`). Deploys are manual. Run every command from the repo root.

**First-time setup (once per machine):**

1. Install Node 22+ (needed only for the Firebase CLI, which is run through `npx` and is not a project dependency).
2. Get access to the Firebase project: the owner invites the second developer in Firebase console → Project settings → Users and permissions.
3. Fill `env/prod.json` as described in [Production deploy](#production-deploy-supabase-cloud), step 6.
4. In a separate terminal (not an AI assistant's shell), log in:
   ```bash
   npx firebase-tools@16 login
   ```

The project id is stored in `.firebaserc` in the repo root (public, not a secret):

```json
{
  "projects": { "default": "the-double-cinema" }
}
```

**Deploy** from an up-to-date `main` with a clean working tree, after the backend changes of the release are deployed:

```bash
git switch main
git pull --ff-only
git status
npx firebase-tools@16 deploy --only hosting
```

The `predeploy` hook first runs `node tool/check_prod_env.js`: it stops the deploy if `env/prod.json` is missing, `SUPABASE_URL` does not start with `https://` or the key is still the placeholder. Then it runs `flutter build web --release --dart-define-from-file env/prod.json`, so a dev or phone build left in `build/web` is never uploaded. Keep the space in the hook: with `=` the Firebase CLI on Windows takes the whole command for a variable assignment, silently skips the build and uploads the old `build/web`. The deploy log must show `Built build\web`.

**Check after deploy:** open `/`, open `/title/123` directly (the app renders its own page, not a hosting 404), then reload the tab.

**Check the hosting rules locally** after any web build (the emulator does not run `predeploy`; it serves what is in `build/web`, by default at http://localhost:5000):

```bash
npx firebase-tools@16 emulators:start --only hosting --project demo-cinema
```

**Rollback:** Firebase console → Hosting → release history → pick the previous release → Rollback.

**Free-plan limits:** 10 GB of storage and 10 GB of data transfer per month (the Firebase pricing page states the transfer limit as 360 MB per day; plan for the stricter one). Over the transfer limit the site is disabled until the next month; over the storage limit new deploys fail until old releases are deleted. Video, TMDB images and Supabase requests do not go through the hosting.

**Known behavior:** a request for a missing file also returns `index.html` with status 200.

## Lints

`analysis_options.yaml` includes `package:very_good_analysis/analysis_options.yaml`. Generated files (`*.g.dart`, `*.freezed.dart`) and platform folders are excluded. Code must pass `flutter analyze` with no issues. Deviations from `very_good_analysis`: `public_member_api_docs` is off (app code, not a package) and `unnecessary_type_name_in_constructor` is off — constructors use the classic `const ClassName({super.key})` form, not the Dart 3.13 `const new(...)` form. All other Dart 3.13 features are fine to use.

## Commands

```bash
flutter pub get
flutter run -d chrome --web-port=3000 --dart-define-from-file=env/dev.json   # dev
flutter analyze
dart format .
flutter test                                            # unit + widget tests
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/app_smoke_test.dart -d chrome   # e2e (needs chromedriver on :4444)
flutter build web --release --dart-define-from-file=env/prod.json   # production build
npx firebase-tools@16 deploy --only hosting            # build + deploy to Firebase Hosting
npx supabase start                                      # local backend
npx supabase db reset                                   # re-apply migrations + seed
```

## Contributing

- One Trello card = one branch = one PR. Branches: `feature/<card>-<slug>`, `fix/<card>-<slug>`, `chore/<slug>`.
- Commits follow Conventional Commits (`feat(scope): ...`, `fix`, `refactor`, `test`, `docs`, `chore`, `build`); the body references the card.
- Never commit directly to `main`.
- Each PR description lists the card, acceptance criteria and test cases (see `.github/pull_request_template.md`).
- Every database change is a new migration; applied migrations are never edited.
- Prod applies migrations in timestamp order: if `origin/main` has a migration newer than one of your unmerged ones, rename yours to a fresh timestamp before opening the PR (see [Production deploy](#production-deploy-supabase-cloud), step 8).
- UI text is Russian and lives in `lib/core/l10n/`; code, comments and docs are English.
- Secrets never go into the Flutter code or git; `env/*.json` is gitignored (only `env/example.json` is committed).
