# Kitch Notify API contract

Same-origin JSON API under `/api`, served by one Vercel function (Hono). Every
route except `/api/health` and `/api/cron/dispatch` needs
`Authorization: Bearer <Firebase ID token>` from an allowlisted Google account
(401 `unauthorized`, 403 `not_member`). Errors are `{ "error": "<code>" }`;
codes are machine codes, never shown to people verbatim.

Times are ISO-8601 strings in UTC. Ids the client creates are UUID v4
(`^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$`).

## Shared shapes

```ts
type Audience = 'all' | 'android' | 'ios';

// As accepted today by POST /api/payload/preview (api/_lib/notification/tap-target.ts).
type TapTarget =
  | { kind: 'home' } | { kind: 'favourites' }
  | { kind: 'recipe' | 'brand'; en: { id: string } | null; ar: { id: string } | null }
  | { kind: 'chef'; id: string | null }
  | { kind: 'category'; taxonomy: CategoryTaxonomy | null;
      en: { id: string; title: string } | null; ar: { id: string; title: string } | null };

// What the picker showed, kept for display and for "duplicate". Same shape as
// a content search item. Optional on input; validated (id digits, title <= 160,
// imageUrl https or null, taxonomy one of the five or null); defaults to nulls.
type ContentItem = { id: string; title: string; imageUrl: string | null; taxonomy: CategoryTaxonomy | null };
type Picked = { en: ContentItem | null; ar: ContentItem | null };

type PushContent = {
  title: string;          // 1..120 chars after trim (the UI warns past 65)
  body: string;           // 1..1000 chars after trim (the UI warns past 240)
  imageUrl: string | null // https only, <= 1000 chars; shown on Android only
};

type Person = { email: string; name: string };

type CampaignStatus = 'scheduled' | 'sending' | 'sent' | 'failed' | 'cancelled';
type PushMode = 'live' | 'dry_run';

type Campaign = {
  id: string;
  status: CampaignStatus;
  mode: PushMode;              // dry_run: Firebase checked it, nobody received it
  audience: Audience;
  target: TapTarget;
  picked: Picked;
  content: PushContent;
  data: Record<string, string>; // the FCM data map (campaignId added on send)
  sendAt: string | null;        // set for scheduled campaigns
  createdAt: string;
  createdBy: Person;
  sentAt: string | null;
  messageId: string | null;     // FCM's id once sent
  error: string | null;         // a code, e.g. push_failed, when status is failed
                                // (interrupted: cut off before the outcome was saved)
  cancelledAt: string | null;
  cancelledBy: Person | null;
};

type Template = {
  id: string;
  name: string;                 // 1..80 chars after trim
  audience: Audience;
  target: TapTarget;
  picked: Picked;
  content: { title: string; body: string; imageUrl: string | null }; // title/body may be empty
  createdAt: string;
  updatedAt: string;
  updatedBy: Person;
};

type TeamMember = {
  email: string;                // lower-case
  name: string | null;
  role: 'admin' | 'sender';
  bootstrap: boolean;           // admin from BOOTSTRAP_ADMIN_EMAILS: can't be changed here
  addedAt: string | null;
  addedBy: Person | null;
};
```

Audience to FCM target (production project `kitch-app-30fd7`):

| Audience | FCM target |
|---|---|
| `all` | condition `'all_ios_users' in topics \|\| 'all_android_users' in topics` |
| `android` | topic `all_android_users` |
| `ios` | topic `all_ios_users` |
| test send | topic `kitch-testing` (debug builds only), or one device token |

## Push mode

The production deployment on Vercel (`VERCEL_ENV=production`) sends for real.
Everywhere else (preview deployments and the local dev server) sends with FCM
`dryRun`: Firebase validates the message and the key, and nobody receives it.
`KITCH_PUSH_LIVE=false` puts production in dry run; `KITCH_PUSH_LIVE=true`
makes any environment real. Every campaign records the mode it was sent in.

## Routes

| Method & path | Who | Body / query | Response |
|---|---|---|---|
| `GET /api/me` | member | | `{ email, name, photoUrl, role, push: { mode: PushMode, ready: boolean } }` (`ready`: the push key loads) |
| `POST /api/campaigns` | member | `{ id, audience, target, picked?, content, sendAt? }` | 201 `{ campaign }` |
| `POST /api/campaigns/test` | member | `{ target, content, token? }` | 200 `{ messageId, mode, sentTo: 'kitch-testing' \| 'device' }` |
| `GET /api/campaigns` | member | `?view=history&cursor=&limit=` or `?view=scheduled` | `{ items: Campaign[], nextCursor: string \| null }` |
| `GET /api/campaigns/:id` | member | | `{ campaign }` |
| `POST /api/campaigns/:id/cancel` | member | | `{ campaign }` |
| `GET /api/overview` | member | | `{ sentLast7Days: number, scheduledCount: number, nextScheduled: Campaign \| null, recent: Campaign[] }` (recent: newest 5) |
| `GET /api/templates` | member | | `{ items: Template[] }` (newest `updatedAt` first) |
| `GET /api/templates/:id` | member | | `{ template }` |
| `POST /api/templates` | member | `{ id, name, audience, target, picked?, content }` | 201 `{ template }` |
| `PUT /api/templates/:id` | member | `{ name, audience, target, picked?, content }` | `{ template }` |
| `DELETE /api/templates/:id` | member | | `{ ok: true }` |
| `GET /api/members` | admin | | `{ items: TeamMember[] }` (sorted by email) |
| `PUT /api/members/:email` | admin | `{ role, name? }` | `{ member: TeamMember }` |
| `DELETE /api/members/:email` | admin | | `{ ok: true }` |
| `GET` or `POST /api/cron/dispatch` | `Authorization: Bearer <CRON_SECRET>` | | `{ claimed, sent, failed }` |

### `POST /api/campaigns`

- No `sendAt`: sends now. The campaign is written as `sending` first (a
  duplicate `id` is 409 `duplicate`, so a double click never sends twice),
  then becomes `sent` (with `messageId`, `sentAt`) or `failed` (with `error`).
  A failed send still answers 201 with the failed campaign.
- With `sendAt`: must be at least 5 minutes and at most 60 days ahead
  (400 `send_at_too_soon` / `send_at_too_far`); stored as `scheduled`.
- 400 `invalid_request` for a body that fails validation, 400
  `payload_too_large` when the FCM message would exceed 4 KB.
- 429 `rate_limited`: more than 20 campaigns by the same member in the last
  hour.
- 503 `push_not_configured`: the push key isn't set or doesn't load.

### `POST /api/campaigns/test`

Sends the message to the `kitch-testing` topic, or to `token` (an FCM
registration token, 20..4096 chars of `[A-Za-z0-9_:-]`). Not recorded. Errors:
400 `invalid_request` / `payload_too_large`, 502 `push_failed` or
`token_not_registered`, 503 `push_not_configured`.

### `GET /api/campaigns`

- `view=history` (default): every campaign, newest `createdAt` first, `limit`
  1..50 (default 20); `nextCursor` is opaque, pass it back as `cursor`.
- `view=scheduled`: campaigns with status `scheduled`, soonest `sendAt` first,
  not paged (`nextCursor` null).

### `POST /api/campaigns/:id/cancel`

Scheduled to cancelled, in a transaction. 404 `not_found`, 409
`not_scheduled` when it already went out or was cancelled.

### Members

Admins only (403 `forbidden` for senders). `:email` is URL-encoded and
lower-cased; 400 `invalid_request` when it isn't an email. `PUT` of yourself
is 409 `cannot_change_self` and `DELETE` of yourself 409 `cannot_remove_self`;
`PUT`/`DELETE` of a bootstrap admin is 409 `bootstrap_admin`.

### Cron dispatch

Called every minute by an external timer (see `docs/PLAN.md`). Claims each
due scheduled campaign (`sendAt <= now`) by moving it `scheduled -> sending`
in a transaction, so two overlapping ticks never send twice, then sends and
marks it `sent` or `failed`. Before that, campaigns still `sending` 10 minutes
after their send time (or creation, for send-now) are marked `failed` with
`interrupted`: whether they went out is unknown, so they are never resent.
Returns `{ claimed, sent, failed, interrupted }`. 401 `unauthorized` for a wrong secret, 503
`cron_not_configured` when `CRON_SECRET` is unset. The local dev server runs a
tick every minute itself.

## Firestore (kitch-notify project)

`campaigns/{id}`, `templates/{id}`, `members/{email}` (`role`, `name?`,
`disabled?`, `addedAt?`, `addedBy?`). Queries avoid composite indexes:
history orders by `createdAt` only; scheduled and due campaigns query
`status == 'scheduled'` (stuck sends `status == 'sending'`) and sort in memory.
