import { createApp } from './_lib/app.js';
import { liveContentSource } from './_lib/content/live.js';
import { readCronSecret } from './_lib/env.js';
import { firebaseDeps } from './_lib/firebase.js';
import { livePush } from './_lib/push.js';

// One Vercel function serves every /api/* path (see the rewrite in
// vercel.json); Hono routes inside it.
const app = createApp({
  ...firebaseDeps(),
  content: liveContentSource(),
  push: livePush(),
  now: () => new Date(),
  cronSecret: readCronSecret(),
});

export default { fetch: app.fetch };
