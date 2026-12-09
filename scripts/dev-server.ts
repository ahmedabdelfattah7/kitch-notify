/**
 * Local stand-in for Vercel: serves the built web app from build/web and the
 * API under /api, with the same security headers as vercel.json (plus the
 * Firebase emulator origins in the CSP).
 *
 *   npm run dev:emulators   # terminal 1: Auth + Firestore emulators
 *   flutter build web --dart-define-from-file=config/dev.json
 *   npm run dev:api         # terminal 2: http://localhost:8787
 */
import { existsSync, readFileSync } from 'node:fs';

import { serve } from '@hono/node-server';
import { serveStatic } from '@hono/node-server/serve-static';
import { Hono } from 'hono';

// Local settings, git-ignored: KITCH_API_USER / KITCH_API_PASSWORD and
// GOOGLE_APPLICATION_CREDENTIALS (the push key's path; see .env.example).
if (existsSync('.env.local')) process.loadEnvFile('.env.local');

process.env['FIREBASE_AUTH_EMULATOR_HOST'] ??= '127.0.0.1:9099';
process.env['FIRESTORE_EMULATOR_HOST'] ??= '127.0.0.1:8085';
process.env['GCLOUD_PROJECT'] ??= 'demo-kitch-notify';

const { createApp } = await import('../api/_lib/app.js');
const { firebaseDeps } = await import('../api/_lib/firebase.js');
const { liveContentSource } = await import('../api/_lib/content/live.js');
const { createFcmSender, readSenderKeySource } = await import('../api/_lib/notification/fcm-sender.js');
const { livePush } = await import('../api/_lib/push.js');
const { readCronSecret } = await import('../api/_lib/env.js');
const { dispatchDue } = await import('../api/_lib/cron.js');

/** Loads the push key, so a bad setup shows at start. Sends nothing. */
function senderStatus(): string {
  if (!process.env['GOOGLE_APPLICATION_CREDENTIALS'] && !process.env['FIREBASE_SA_KITCH']) {
    return 'not configured (GOOGLE_APPLICATION_CREDENTIALS in .env.local)';
  }
  try {
    const sender = createFcmSender(readSenderKeySource());
    return `${sender.projectId} key loaded (check it: npm run fcm:check)`;
  } catch (error) {
    return `key not loaded: ${(error as Error).message}`;
  }
}

const PORT = Number(process.env['PORT'] ?? 8787);
const EMULATOR_ORIGINS = 'http://localhost:9099 http://127.0.0.1:9099';

type HeaderRule = { source: string; headers: { key: string; value: string }[] };
const vercel = JSON.parse(readFileSync('vercel.json', 'utf8')) as {
  headers: HeaderRule[];
};
const siteHeaders = (vercel.headers.find((rule) => rule.source === '/(.*)')?.headers ?? [])
  // HSTS on localhost would pin the browser to https for every local port.
  .filter(({ key }) => key !== 'Strict-Transport-Security')
  .map(({ key, value }) =>
    key === 'Content-Security-Policy'
      ? {
          key,
          value: value
            .replace('connect-src ', `connect-src ${EMULATOR_ORIGINS} `)
            .replace('frame-src ', `frame-src ${EMULATOR_ORIGINS} `),
        }
      : { key, value },
  );

const app = new Hono();
app.use('*', async (c, next) => {
  await next();
  for (const { key, value } of siteHeaders) c.res.headers.set(key, value);
  // Revalidate the app on every load, so a rebuild shows up on reload.
  if (!c.req.path.startsWith('/api/')) c.res.headers.set('Cache-Control', 'no-cache');
});
const deps = {
  ...firebaseDeps(),
  content: liveContentSource(),
  push: livePush(),
  now: () => new Date(),
  cronSecret: readCronSecret(),
};
app.route('/', createApp(deps));
app.all('/api/*', (c) => c.json({ error: 'not_found' }, 404));
app.use('*', serveStatic({ root: 'build/web' }));
app.get('*', serveStatic({ path: 'build/web/index.html' }));

serve({ fetch: app.fetch, port: PORT }, (info) => {
  console.log(`Kitch Notify dev server on http://localhost:${info.port}`);
  console.log('Bootstrap admins:', process.env['BOOTSTRAP_ADMIN_EMAILS'] || '(none)');
  console.log(
    'Kitch API login:',
    process.env['KITCH_API_PASSWORD']
      ? 'set'
      : 'not set (.env.local): categories, brands and chefs need it',
  );
  console.log('Push sender:', senderStatus());
  console.log(
    'Push mode:',
    deps.push.mode === 'live'
      ? 'LIVE: sends reach real phones'
      : 'dry run (nothing is delivered)',
  );
  console.log('Scheduled sends: checked every minute by this server');
});

// Stands in for the external timer that calls /api/cron/dispatch on Vercel.
const DISPATCH_EVERY_MS = 60 * 1000;
setInterval(() => {
  dispatchDue(deps)
    .then((result) => {
      if (result.claimed > 0) console.log('[cron] dispatched', result);
    })
    .catch((error: unknown) => {
      console.warn('[cron] dispatch failed:', error instanceof Error ? error.name : 'unknown');
    });
}, DISPATCH_EVERY_MS).unref();
