# Kitch Notify — push-notification dashboard for the marketing team

## Context

Today marketing sends Kitch App pushes from the Firebase Console by hand-typing
"Custom data" keys (`type`, `recipeId`, `categoryId_ar`, …) — see
`Kitch-App/firebase_test_payloads.md`. It is slow, error-prone (a wrong key or
topic silently does nothing, or reaches only iOS), and has no history, templates
or scheduling.

**Kitch Notify** is a small Flutter web app (Bloc) hosted on Vercel where a
marketer signs in with Google, picks *what to open* (recipe / chef / category /
brand / favourites / home) from a searchable picker, writes the text, previews
it, and sends now or schedules it — to iOS, Android or both, in staging or
production. Every send is recorded.

It looks and is built exactly like **Kitch Cooks Admin** (`kitch_admin`): same
theme, fonts, dark sidebar shell, Cubits + get_it + go_router + Clean layers,
EN/AR with RTL, Vercel deploy.

### Decisions already made
| Question | Decision |
|---|---|
| Where the FCM service-account key lives | **Vercel API functions** (`/api`) in the same Vercel project. Never in the Flutter bundle. |
| Backend language | **TypeScript** (Node + Hono + zod + `firebase-admin`), chosen over FastAPI: Firebase's primary Admin SDK, Vercel's default runtime with no extra config next to the Flutter build, faster start after idle, familiar to Dart developers. |
| Hosting cost | **Free**: Vercel Hobby for web + API, Firebase Spark for the dashboard project, free external timer for scheduled sends. |
| Sign-in | **Firebase Auth – Google**, only for emails on an allowlist managed in the app. |
| v1 scope | Compose + preview + send (iOS / Android / both), **content picker, campaign history, templates, scheduled sends**. |
| Look & structure | Copy of `kitch_admin` design system and architecture. |

---

## What the Kitch app expects (source of truth: `Kitch-App/lib/notifications/notification_navigator.dart`, `lib/services/app_init_service.dart`)

**Topics** (no per-language or per-user targeting exists today):
| Environment | Firebase project | Topic(s) |
|---|---|---|
| Production | `kitch-app-30fd7` | `all_ios_users`, `all_android_users` (both ⇒ FCM *condition* `'all_ios_users' in topics \|\| 'all_android_users' in topics`) |
| Staging (TestFlight / staging builds) | `kitch-staging-f359e` | `kitch-staging` |
| Debug builds | `kitch-staging-f359e` | `kitch-testing` |

**`data` payload** (all values strings; `_en` / `_ar` variants because WPML ids differ per language — the app picks by the user's language, then falls back to the plain key):
| Destination | `type` | Keys |
|---|---|---|
| Home | *(omit data)* | — |
| Recipe | `recipe` | `recipeId_en`, `recipeId_ar` (or `recipeId`) |
| Category | `category` | `categoryId_en/_ar`, `taxonomyTerm`, `title_en`, `title_ar` |
| Chef | `chef` | `chefId_en/_ar` |
| Brand | `brand` | `brandId_en/_ar` |
| Favourites | `favourite` | — |
| All categories / chefs / brands list | `category` / `chef` / `brand` | no id |

**Notification block:** `title`, `body`, optional image. Android must target channel
`high_importance_channel` and icon `ic_stat_ic_notification` (matches the app).
iOS has **no Notification Service Extension**, so images show on Android only — the
UI says so.

The API also adds `campaignId` to `data` (ignored by the app today; enables open
tracking later).

---

## Architecture

```
 Browser (Flutter web, Bloc)                    Vercel (same project / domain)
 ┌───────────────────────────┐   HTTPS /api/*   ┌────────────────────────────────────┐
 │ Login (Google popup) ─────┼── Firebase Auth  │ api/[[...route]].ts  (Hono + zod)  │
 │ Compose / Picker / Preview│   ID token ────► │  ├ verify ID token  (kitch-notify) │
 │ History / Templates       │                  │  ├ allowlist check  (Firestore)    │
 │ Scheduled / Team          │ ◄── JSON ─────── │  ├ FCM send ──► kitch-app-30fd7    │
 └───────────────────────────┘                  │  │           └► kitch-staging-…    │
                                                │  ├ content proxy ──► gokitch.com   │
                         Vercel Cron ─────────► │  └ /api/cron/dispatch (scheduled)  │
                                                └────────────────────────────────────┘
                                                 Firestore (kitch-notify project):
                                                 members · campaigns · templates
```

- **New Firebase project `kitch-notify`** (free Spark plan) holds dashboard Auth +
  Firestore. Staff accounts never mix with Kitch consumer accounts, and a bug here
  can't touch app user data.
- The API reaches the two Kitch projects with **send-only service accounts**
  (role *Firebase Cloud Messaging API Admin*) — they can send pushes, nothing else.
- Flutter never talks to Firestore or FCM directly; one Dio client → same-origin
  `/api` (no CORS). Firestore rules: deny all client access.
- Preview deployments get **no production key** (env var scoped to Production), so
  a preview build physically cannot push to real users.

### API (single Vercel function, Hono router, zod-validated)
| Method & path | Role | Purpose |
|---|---|---|
| `GET /api/me` | any member | email, name, role → drives router guard |
| `POST /api/campaigns` | sender | create & send now, or schedule (`sendAt`). Client-generated `campaignId` = Firestore doc id ⇒ double-submit safe (409 on duplicate) |
| `POST /api/campaigns/test` | sender | same message to `kitch-staging` (or a pasted device token) |
| `GET /api/campaigns?status=&cursor=` | member | history / scheduled, cursor-paged |
| `GET /api/campaigns/:id` | member | detail (payload, FCM message id, sender, error) |
| `POST /api/campaigns/:id/cancel` | sender | scheduled → cancelled (transaction) |
| `GET/POST/PUT/DELETE /api/templates[/:id]` | sender | reusable drafts |
| `GET /api/content/search?type=&q=&lang=` | member | proxy to gokitch.com WP endpoints, normalised `{id,title,imageUrl}`, edge-cached |
| `GET/POST/DELETE /api/members[/:email]` | admin | allowlist |
| `GET /api/cron/dispatch` | `CRON_SECRET` | claim due scheduled campaigns (`scheduled→sending` in a transaction), send, mark `sent`/`failed` |

`buildFcmMessage(campaign)` is one pure function — the only place that knows the
payload table above — and is unit-tested per destination type.

**Scheduling (free):** Vercel Hobby crons run at most once a day (±59 min), and a
per-minute expression in `vercel.json` fails the deploy. So a free external timer
(**cron-job.org**) calls `GET /api/cron/dispatch` every minute with
`Authorization: Bearer <CRON_SECRET>`. The endpoint is idempotent (transactional
claim), so a late or duplicate tick never double-sends. If the team later moves to
Vercel Pro, replace the external timer with a `crons` entry — the endpoint is unchanged.
Times are stored UTC, shown in the browser's zone with a "Cairo time" label.

---

## Flutter app (mirrors `kitch_admin`)

**New repo:** `/Users/ahmed/StudioProjects/kitch_notify` (sibling of `kitch_admin`), own Git repo + Vercel project.

**Packages** (same versions line as kitch_admin): `flutter_bloc`, `bloc_concurrency`,
`get_it`, `go_router`, `dio`, `intl`, `flutter_localizations`, `firebase_core`,
`firebase_auth`, `uuid`, `equatable` (optional); dev: `bloc_test`, `flutter_test`,
`flutter_lints` (+ the suite's stricter `analysis_options.yaml`).

**Copied from `kitch_admin` as-is** (then trimmed): `core/theme/app_colors.dart`,
`core/theme/app_theme.dart`, `home_layout/…/sidebar_palette.dart`, the whole
`features/home_layout` shell (side panel, brand header "K · Kitch Notify", top bar,
collapse cubit, mobile drawer), `core/constants/breakpoints.dart`,
`core/widgets/{app_text_field, app_primary_button, app_snackbar, hover_scale, language_toggle, responsive_auth_scaffold}`,
`core/usecase/usecase.dart` (`Result` / `UseCase`), `core/error/failure.dart`,
`assets/fonts/*` (Inter, IBM Plex Sans Arabic, Roboto→Inter mapping), `l10n.yaml`,
`web/index.html` pattern, `AppBlocObserver`.

**Deliberate improvements over kitch_admin** (from the skills):
- `TextEditingController`s / `FocusNode`s live in widget `State`, not in cubits (FORM / ARCH-109).
- Form submit status is one sealed state; one-time effects via `BlocListener(listenWhen:)`.
- Dio timeouts 15 s / 30 s (not 120 s); logging interceptor only in `kDebugMode`, never bodies/headers.
- Flutter version pinned (`.fvmrc` + Vercel build), not "latest stable".

```
lib/
  app/kitch_notify_app.dart           MaterialApp.router, theme by locale (like KitchAdminApp)
  main.dart                           Firebase.initializeApp, Bloc.observer, initServiceLocator
  core/
    config/app_config.dart            env name + Firebase web options from --dart-define-from-file
    di/service_locator.dart           get_it registrations per feature
    network/                          api_client.dart (one Dio), auth_interceptor.dart (ID token,
                                      401→force refresh once, 403→no-access), api_exceptions.dart
    router/app_router.dart, app_routes.dart
    services/auth_service.dart        FirebaseAuth stream + /api/me → ValueNotifier<AuthStatus>
    theme/  widgets/  error/  usecase/  constants/
  features/
    auth/            login (Google button), no-access page
    home_layout/     copied shell; nav catalog below
    overview/        KPIs: sent this week, next scheduled, last 5 campaigns
    compose/         compose page, ComposeCubit, preview widget, confirm dialog
    content_picker/  ContentSearchBloc (debounce + restartable), picker dialog
    campaigns/       history list + detail, scheduled list + cancel
    templates/       list, TemplateFormCubit
    team/            members list, add/remove (admin only)
  l10n/app_en.arb, app_ar.arb
api/
  [[...route]].ts                     Hono app (handle from hono/vercel)
  _lib/ auth.ts firebase.ts fcm.ts content.ts campaigns.ts templates.ts members.ts schema.ts
  _test/ *.test.ts                    vitest
config/ staging.json prod.json        PUBLIC values only (Firebase web config, env label)
vercel.json  package.json  tsconfig.json  .fvmrc  firestore.rules
```

**Side panel** (sections like kitch_admin; branch order = `navDestinationsInOrder`):
- Overview → **Overview**
- Notifications → **New notification**, **Scheduled**, **History**, **Templates**
- System → **Team** (admins only)

**Routes & guard:** `/login`, `/no-access`, `/overview`, `/compose?template=<id>` or
`?from=<campaignId>` (ids validated, unknown → empty form), `/scheduled`,
`/history`, `/history/:id`, `/templates`, `/team`. `redirect` reads
`AuthService.status` (unknown → splash, signedOut → `/login`, notMember →
`/no-access`, member on `/login` → `/overview`, non-admin on `/team` → `/overview`);
`refreshListenable: AuthService.status`. `errorBuilder` → not-found page.
`debugLogDiagnostics: kDebugMode`.

### Compose screen (the main one)
Two columns on desktop (form | live preview), stacked on mobile:
1. **Environment**: Staging / Production (production shows a red badge).
2. **Audience**: All users · Android only · iOS only.
3. **Opens**: Home · Recipe · Chef · Category · Brand · Favourites · All-X list.
   For an item: **Pick** opens the content picker with EN / AR tabs (search the
   gokitch API per language; WPML ids differ). If only one language is picked, a
   warning explains the other language falls back to it. "Enter ID manually" escape hatch.
4. **Text**: title (soft limit 65, counter), body (soft limit 240), optional image URL (https only, "Android only" hint).
5. **When**: Now · Schedule (date + time, ≥ 5 min ahead).
6. Actions: **Send test** (to staging topic) · **Save as template** · **Send / Schedule**.
   Production sends open a confirmation dialog summarising environment, audience,
   destination and text. Button disabled while in flight; server rejects duplicate `campaignId`.

`ComposeCubit` state: `ComposeDraft` (immutable) + sealed `SubmitStatus`
(`Idle | Sending | Sent(campaign) | Scheduled(campaign) | Failed(failure)`).
Validation = pure functions returning typed errors, mapped to l10n text in the view;
the API re-validates everything with zod (4 KB FCM payload limit included).

---

## Delivery milestones (each ends deployable)

1. **Skeleton & deploy** — `flutter create` (web only), copy design system + shell, Firebase
   project + Google sign-in, `/api/me` + allowlist, router guard, Vercel project with
   pinned Flutter build, security headers. *Done when:* an allowlisted Google account
   lands on an empty Overview on the Vercel URL; others see "No access".
2. **Compose & send** — compose form, preview, `buildFcmMessage`, send now, test send,
   campaign doc written. *Done when:* each destination type opens the right screen on a
   staging build (cases from `firebase_test_payloads.md`: recipe 9634, category 316 /
   occasion, chef 1710, brand 807, favourites).
3. **Content picker** — `/api/content/search` proxy for recipes (`wp/v2/search`), chefs
   (`kitch/getChefs`), categories (`kitch/category/terms` per taxonomy), brands
   (`kitch/pageSections/all-brands-page`), EN + AR. First task: curl each endpoint and
   pin the response shapes in fixtures.
4. **History & templates** — paged history, detail, "duplicate into compose"; templates CRUD.
5. **Scheduling** — schedule from compose, Scheduled page with cancel, cron dispatch with
   transactional claim; Overview KPIs.
6. **Team & hardening** — Team page, per-user send rate limit (e.g. 20/hour), CI workflow,
   README for the marketing team (how to send, what each option does).

## Setup only you can do (secrets stay out of chat and the repo)
- Create Firebase project **kitch-notify**: enable Google sign-in, Firestore, add a Web app;
  add the Vercel domain to *Authorized domains*.
- In **kitch-app-30fd7** and **kitch-staging-f359e**: create a service account with only
  *Firebase Cloud Messaging API Admin*; download the keys.
- Vercel project (same team as kitch_admin): connect the GitHub repo; add env vars as
  *Sensitive*: `FIREBASE_SA_NOTIFY`, `FIREBASE_SA_KITCH_STAGING` (all envs),
  `FIREBASE_SA_KITCH_PROD` (**Production only**), `CRON_SECRET`.
- Free **cron-job.org** account: one job, every minute, `GET https://<prod-domain>/api/cron/dispatch`
  with header `Authorization: Bearer <CRON_SECRET>` (milestone 5).
- Add yourself as the first admin (one Firestore doc `members/<your email>` with `role: admin`,
  or `BOOTSTRAP_ADMIN_EMAILS` env var).

## Release to Vercel (`flutter-release`)
- `vercel.json`:
  `buildCommand`: clone Flutter **pinned** (`-b 3.50.1`, same as `.fvmrc`) then
  `flutter build web --release --no-web-resources-cdn --dart-define-from-file=config/prod.json`
  (self-hosted CanvasKit, no gstatic dependency); `outputDirectory: build/web`;
  `rewrites: [{ "/(.*)" → "/index.html" }]` (applies only when no file/function matches, so `/api/*` keeps working);
  no `crons` entry on Hobby (the external timer calls `/api/cron/dispatch`);
  headers: CSP (self + Firebase Auth/Google hosts, `'wasm-unsafe-eval'`),
  `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer`, `X-Robots-Tag: noindex`,
  `Cross-Origin-Opener-Policy: same-origin-allow-popups` (Google popup).
- Preview deployments behind Vercel Deployment Protection; previews talk to staging only.
- GitHub Actions on `pull_request` (`permissions: contents: read`): `flutter analyze`,
  `flutter test`, `npm run typecheck`, `npm test`. Vercel Git integration deploys previews
  and `main` → production.

## Verification
- **Dart:** `bloc_test` for `ComposeCubit` (validation, no double submit, schedule rules),
  `ContentSearchBloc` (debounce, stale results dropped), history pagination guard,
  router redirect tests with a fake `AuthService`; widget tests for compose validation and
  preview; repositories over fake data sources. `dart format`, `flutter analyze` clean.
- **API:** vitest snapshots of `buildFcmMessage` for every destination type (must match the
  table above), auth middleware (no token 401, non-member 403, sender on `/members` 403),
  dispatch idempotency against the Firestore emulator.
- **End to end:** on the preview URL, send each destination type to `kitch-staging`, tap on an
  Android staging build and a TestFlight build, confirm the screen; schedule one 5 min out and
  watch it fire once; cancel another and confirm it never fires.
- Run the suite checkers (`dart-flutter-review/scripts/review.sh`) before the first prod release.

## Later (changes in Kitch-App, not this repo)
- **Per-language text:** subscribe devices to `lang_en` / `lang_ar` topics so one campaign can
  send Arabic text to Arabic users and English to English users.
- **Images on iOS:** add a Notification Service Extension.
- **Open tracking:** log an analytics event with `campaignId` when a push is tapped, then show
  open counts in History.
