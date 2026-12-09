import { spawnSync } from 'node:child_process';

import { describe, expect, it } from 'vitest';

/**
 * Vercel's Node runtime loads modules through its own loader, which refuses
 * `require()` of an ES module (ERR_REQUIRE_ESM) even on Node versions that
 * allow it elsewhere. A dependency that does that crashes the function on
 * startup, so every route fails. Node's `--no-experimental-require-module`
 * behaves the same way, so this test loads the API's packages with it.
 */
const NO_REQUIRE_ESM = '--no-experimental-require-module';

/** Every package `api/` imports. Keep in step with the imports there. */
const API_PACKAGES = [
  'firebase-admin/app',
  'firebase-admin/auth',
  'firebase-admin/firestore',
  'firebase-admin/messaging',
  'hono',
  'hono/body-limit',
  'hono/factory',
  'zod',
];

describe('loading on Vercel', () => {
  it.skipIf(!process.allowedNodeEnvironmentFlags.has(NO_REQUIRE_ESM))(
    "loads the API's packages without require() of an ES module",
    () => {
      const script = API_PACKAGES.map((name) => `await import(${JSON.stringify(name)});`).join('\n');
      const result = spawnSync(
        process.execPath,
        [NO_REQUIRE_ESM, '--input-type=module', '--eval', script],
        { encoding: 'utf8', timeout: 60_000 },
      );

      expect(result.stderr).not.toContain('ERR_REQUIRE_ESM');
      expect(result.status).toBe(0);
    },
  );
});
