/**
 * Checks the push sender's setup and sends nothing to anyone:
 *
 *  1. the Kitch service account key loads from GOOGLE_APPLICATION_CREDENTIALS;
 *  2. it is git-ignored, untracked, never committed, and private to you;
 *  3. no copy of it is in the app's sources, assets or web build;
 *  4. Google accepts it, and FCM accepts a dry-run message (never delivered,
 *     and addressed to a topic no device subscribes to).
 *
 *   npm run fcm:check
 *
 * It never prints the key. Exits 1 when a check fails.
 */
import { execFileSync } from 'node:child_process';
import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { join, relative } from 'node:path';

import { buildFcmMessage } from '../api/_lib/notification/fcm-message.js';
import { createFcmSender, readSenderKeyPath } from '../api/_lib/notification/fcm-sender.js';
import { buildNotificationData } from '../api/_lib/notification/tap-target.js';

const ROOT = process.cwd();
/** No Kitch app subscribes to this topic. */
const DRY_RUN_TOPIC = 'kitch-notify-dry-run';
/** Where a copy of the key must never be. */
const SCAN = ['lib', 'assets', 'web', 'build/web', 'api', 'scripts', 'test', 'docs', 'config'];
const SCAN_FILES = ['pubspec.yaml', 'vercel.json', 'package.json', '.env.example', 'README.md'];

let failed = false;
const ok = (message: string) => console.log(`  ok    ${message}`);
const warn = (message: string) => console.log(`  warn  ${message}`);
const fail = (message: string) => {
  failed = true;
  console.log(`  FAIL  ${message}`);
};

if (existsSync('.env.local')) process.loadEnvFile('.env.local');

console.log('Key file');
let keyPath: string;
try {
  keyPath = readSenderKeyPath();
} catch (error) {
  console.log(`  FAIL  ${(error as Error).message}`);
  process.exit(1);
}
const shownPath = relative(ROOT, keyPath).startsWith('..') ? keyPath : relative(ROOT, keyPath);
if (!existsSync(keyPath)) {
  console.log(`  FAIL  ${shownPath} does not exist`);
  process.exit(1);
}
ok(`found by path: ${shownPath}`);
const mode = statSync(keyPath).mode & 0o777;
if (mode & 0o077) {
  warn(`readable by other users (mode ${mode.toString(8)}); run: chmod 600 ${shownPath}`);
} else {
  ok(`private to you (mode ${mode.toString(8)})`);
}

const sender = (() => {
  try {
    return createFcmSender({ from: 'file', path: keyPath });
  } catch (error) {
    console.log(`  FAIL  ${(error as Error).message}`);
    process.exit(1);
  }
})();
ok(`loads: project ${sender.projectId}, account ${sender.clientEmail}`);

console.log('Git');
const git = (...args: string[]) => {
  try {
    return { ok: true, out: execFileSync('git', args, { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim() };
  } catch {
    return { ok: false, out: '' };
  }
};
const insideRepo = !relative(ROOT, keyPath).startsWith('..');
if (!insideRepo) {
  ok('the key lives outside the project');
} else {
  if (git('check-ignore', '-q', '--', shownPath).ok) ok('git-ignored');
  else fail(`${shownPath} is not git-ignored`);
  if (git('ls-files', '--', shownPath).out === '') ok('not tracked');
  else fail(`${shownPath} is tracked by git: remove it with git rm --cached`);
  if (git('log', '--all', '--format=%h', '--', shownPath).out === '') ok('never committed');
  else fail(`${shownPath} is in git history: rotate the key now`);
}

console.log('No copies in the app');
// Fingerprints of this key, searched for as plain text; never printed.
const key = JSON.parse(readFileSync(keyPath, 'utf8')) as Record<string, string>;
const body = (key['private_key'] ?? '').replace(/-----[A-Z ]+-----|\s/g, '');
const ownPrints = [key['private_key_id'], body.slice(100, 160)].filter(
  (value): value is string => typeof value === 'string' && value.length >= 16,
);
/** What ships to browsers must hold no private key of any kind. */
const APP_DIRS = new Set(['lib', 'assets', 'web', 'build/web']);
const ANY_KEY = 'PRIVATE KEY-----';
const SKIP = new Set(['node_modules', '.git', '.dart_tool', '.secrets']);
const hits: string[] = [];
let scanned = 0;
const scanFile = (path: string, inApp: boolean) => {
  if (statSync(path).size > 50 * 1024 * 1024) return;
  scanned++;
  const text = readFileSync(path, 'latin1');
  if (ownPrints.some((print) => text.includes(print)) || (inApp && text.includes(ANY_KEY))) {
    hits.push(relative(ROOT, path));
  }
};
const walk = (dir: string, inApp: boolean) => {
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    if (SKIP.has(entry.name)) continue;
    const path = join(dir, entry.name);
    if (entry.isDirectory()) walk(path, inApp);
    else if (entry.isFile()) scanFile(path, inApp);
  }
};
for (const dir of SCAN) if (existsSync(dir)) walk(join(ROOT, dir), APP_DIRS.has(dir));
for (const file of SCAN_FILES) if (existsSync(file)) scanFile(join(ROOT, file), false);
if (hits.length === 0) ok(`no copy in ${scanned} files (${SCAN.filter((dir) => existsSync(dir)).join(', ')})`);
else for (const path of hits) fail(`key material found in ${path}`);
if (!existsSync('build/web')) warn('no web build to check yet (flutter build web)');
const pubspec = existsSync('pubspec.yaml') ? readFileSync('pubspec.yaml', 'utf8') : '';
if (/\.secrets/.test(pubspec)) fail('pubspec.yaml lists .secrets as an asset');
else ok('pubspec.yaml bundles nothing from .secrets');
if (existsSync('.vercelignore') && /^\.secrets\/?$/m.test(readFileSync('.vercelignore', 'utf8'))) {
  ok('.vercelignore keeps .secrets out of Vercel uploads');
} else {
  warn('.vercelignore does not list .secrets/');
}

console.log('Google and FCM (dry run)');
try {
  await sender.verifyKey();
  ok('Google accepts the key (access token issued)');
  const messageId = await sender.send(
    buildFcmMessage({
      target: { topic: DRY_RUN_TOPIC },
      content: { title: 'Kitch Notify dry run', body: 'Validation only. Never delivered.' },
      data: buildNotificationData({ kind: 'home' }),
    }),
    { dryRun: true },
  );
  ok(`FCM accepted a dry-run message to topic "${DRY_RUN_TOPIC}" (${messageId})`);
} catch (error) {
  const { code, message } = error as { code?: string; message?: string };
  fail(`${code ?? 'error'}: ${(message ?? '').slice(0, 200)}`);
}

console.log(failed ? '\nSome checks failed.' : '\nAll checks passed. Nothing was sent.');
process.exit(failed ? 1 : 0);
