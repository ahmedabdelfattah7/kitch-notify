# Kitch Notify

A small web dashboard for the marketing team to send push notifications to
Kitch app users: compose, preview, choose what the notification opens, send
now or later, and see what was sent. It looks like Kitch Cooks Admin (same
colours, fonts and dark sidebar).

The full plan and milestones are in [docs/PLAN.md](docs/PLAN.md).

## How it fits together

```
Browser (Flutter web, Bloc)                 Vercel
  Google sign-in (Firebase Auth,  ──►  /api/*  (one Node function, Hono)
  project kitch-notify)                   ├─ verifies the Firebase ID token
                                          ├─ checks the team list (Firestore members/{email})
                                          └─ sends through FCM to the Kitch app
                                             projects (milestone 2)
```

- The FCM keys live only in Vercel environment variables. The web bundle
  holds public values only (`config/*.json`).
- Firestore is never read from the browser: `firestore.rules` denies all.
- Scheduled sends (milestone 5) are triggered every minute by cron-job.org,
  because Vercel's free plan only runs cron jobs once a day.

| Folder | What |
|---|---|
| `lib/core` | config, theme, router + guard, API client, shared widgets |
| `lib/features/session` | Google sign-in, team check, login / no-access pages |
| `lib/features/home_layout` | the sidebar shell (ported from Kitch Cooks Admin) |
| `lib/features/*` | one folder per screen (compose, history, …) |
| `api/` | the Vercel function (`index.ts`) and its code (`_lib/`) |
| `config/` | build-time public config per environment |

## Run it locally

Needs Flutter 3.50.1 (`.fvmrc`), Node 24, and the Firebase CLI (with Java for
the Firestore emulator). No real Firebase project is needed: local runs use
the emulators with the `demo-kitch-notify` project.

```bash
npm ci
flutter pub get
```

Terminal 1, the emulators:

```bash
npm run dev:emulators
```

Terminal 2, build the app and serve it with the API on http://localhost:8787:

```bash
flutter build web --dart-define-from-file=config/dev.json
BOOTSTRAP_ADMIN_EMAILS=you@example.com npm run dev:api
```

Sign in with the emulator's fake Google account using the same email as
`BOOTSTRAP_ADMIN_EMAILS`, or add other members in the Firestore emulator
(`members/{email}` with `role: "admin"` or `"sender"`).

## Checks

```bash
dart format lib test
flutter analyze
flutter test
npm run typecheck
npm test
```

CI runs the same checks on every pull request (`.github/workflows/ci.yml`).

## Deploy (Vercel)

Vercel runs `scripts/vercel-build.sh`, which installs Flutter 3.50.1 and
builds with `config/prod.json` for production or `config/preview.json` for
preview deploys.

Vercel's Node runtime refuses `require()` of an ES module, so a package that
does that crashes the API on startup (`FUNCTION_INVOCATION_FAILED` on every
route). `jwks-rsa`, which Firebase Admin uses, requires `jose`, so
`package.json` overrides its `jose` to 5.x, which still ships CommonJS.
`test/api/vercel-runtime.test.ts` loads the API's packages the same way and
fails if a dependency update brings the problem back.

One-time setup (done by a person, in the consoles):

1. **Firebase project `kitch-notify`** (Spark plan): enable Authentication →
   Google, create Firestore, add a web app and copy its config into
   `config/prod.json` (these values are public). Add the Vercel domain to
   Authentication → Authorized domains. Deploy the rules:
   `firebase deploy --only firestore:rules --project kitch-notify`.
2. **Service account for kitch-notify**: Firebase Admin SDK key, base64
   encoded, as `FIREBASE_SA_NOTIFY`.
3. **Vercel project** linked to this repo, with environment variables:

   | Name | Value | Environments |
   |---|---|---|
   | `FIREBASE_SA_NOTIFY` | base64 service account JSON (kitch-notify) | Production |
   | `BOOTSTRAP_ADMIN_EMAILS` | first admin email(s), comma separated | Production |
   | `FIREBASE_SA_KITCH` | base64 of a send-only Kitch app key (`kitch-app-30fd7`, role "Firebase Cloud Messaging API Admin") | Production |
   | `KITCH_API_USER`, `KITCH_API_PASSWORD` | the Kitch app's API login, for the picker | Production |
   | `CRON_SECRET` | random secret the scheduler sends (`openssl rand -hex 32`) | Production |
   | `KITCH_PUSH_LIVE` | optional: production sends for real by default; `false` switches it to FCM dry run | Production |

   Mark them all Sensitive and keep them out of Preview deploys.

   **Locally**, the push sender loads the Kitch app's service account key by
   path (on Vercel it reads `FIREBASE_SA_KITCH` instead): put the JSON in `.secrets/` (git-ignored, listed in
   `.vercelignore`, never under `lib/` or `assets/`) and set
   `GOOGLE_APPLICATION_CREDENTIALS` to that path in `.env.local` (see
   `.env.example`). `npm run fcm:check` then proves the key loads, is not
   in git, the sources or the web build, and that FCM accepts a dry-run
   message. It sends nothing.
4. **cron-job.org** (milestone 5): call `GET /api/cron/dispatch` every minute
   with `Authorization: Bearer <CRON_SECRET>`.
# kitch-notify
