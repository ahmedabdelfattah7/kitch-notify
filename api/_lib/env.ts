import { z } from 'zod';

const EnvSchema = z.object({
  /** Base64 of the kitch-notify service account JSON (auth + Firestore). */
  FIREBASE_SA_NOTIFY: z.string().optional(),
  /** Comma-separated emails that are admins without an allowlist entry. */
  BOOTSTRAP_ADMIN_EMAILS: z.string().default(''),
  /** Set by the local dev setup only; never on Vercel. */
  FIREBASE_AUTH_EMULATOR_HOST: z.string().optional(),
  GCLOUD_PROJECT: z.string().optional(),
  VERCEL_ENV: z.string().optional(),
});

const ContentEnvSchema = z.object({
  /** The Kitch WordPress site the app reads content from. */
  KITCH_SITE_URL: z.string().default('https://gokitch.com'),
  /** The Kitch app's API login, for the app's `kitch/` endpoints (categories, brands, chefs). */
  KITCH_API_USER: z.string().optional(),
  KITCH_API_PASSWORD: z.string().optional(),
});

export type ContentConfig = {
  siteUrl: string;
  apiLogin: { user: string; password: string } | null;
};

/** Reads the content-lookup settings. Throws on a bad configuration. */
export function readContentConfig(env: NodeJS.ProcessEnv = process.env): ContentConfig {
  const parsed = ContentEnvSchema.parse(env);
  let site: URL;
  try {
    site = new URL(parsed.KITCH_SITE_URL);
  } catch {
    throw new ConfigError('KITCH_SITE_URL is not a URL');
  }
  if (site.protocol !== 'https:') throw new ConfigError('KITCH_SITE_URL must use https');

  const user = parsed.KITCH_API_USER?.trim() || undefined;
  const password = parsed.KITCH_API_PASSWORD || undefined;
  if ((user === undefined) !== (password === undefined)) {
    throw new ConfigError('Set both KITCH_API_USER and KITCH_API_PASSWORD, or neither');
  }
  return {
    siteUrl: site.origin,
    apiLogin: user && password ? { user, password } : null,
  };
}

/** A deployment configuration problem; its message is safe to log. */
export class ConfigError extends Error {
  override name = 'ConfigError';
}

export type ApiConfig = {
  serviceAccount: Record<string, unknown> | null;
  emulatorProjectId: string | null;
  bootstrapAdmins: ReadonlySet<string>;
};

/** Reads and checks the API's environment. Throws on a bad configuration. */
export function readConfig(env: NodeJS.ProcessEnv = process.env): ApiConfig {
  const parsed = EnvSchema.parse(env);
  const bootstrapAdmins = new Set(
    parsed.BOOTSTRAP_ADMIN_EMAILS.split(',')
      .map((email) => email.trim().toLowerCase())
      .filter(Boolean),
  );

  if (parsed.FIREBASE_AUTH_EMULATOR_HOST) {
    if (parsed.VERCEL_ENV) {
      throw new ConfigError('Firebase emulators must not be used on Vercel');
    }
    return {
      serviceAccount: null,
      emulatorProjectId: parsed.GCLOUD_PROJECT ?? 'demo-kitch-notify',
      bootstrapAdmins,
    };
  }

  if (!parsed.FIREBASE_SA_NOTIFY) {
    throw new ConfigError('FIREBASE_SA_NOTIFY is not set');
  }
  let serviceAccount: unknown;
  try {
    serviceAccount = JSON.parse(
      Buffer.from(parsed.FIREBASE_SA_NOTIFY, 'base64').toString('utf8'),
    );
  } catch {
    throw new ConfigError('FIREBASE_SA_NOTIFY is not base64 JSON');
  }
  if (typeof serviceAccount !== 'object' || serviceAccount === null) {
    throw new ConfigError('FIREBASE_SA_NOTIFY is not a service account JSON');
  }
  return {
    serviceAccount: serviceAccount as Record<string, unknown>,
    emulatorProjectId: null,
    bootstrapAdmins,
  };
}

/**
 * Whether sends reach phones. The production deployment on Vercel sends for
 * real; everywhere else (previews, a developer machine) sends with FCM's dry
 * run, checked and never delivered. `KITCH_PUSH_LIVE=true` or `false`
 * overrides that.
 */
export function readPushMode(env: NodeJS.ProcessEnv = process.env): 'live' | 'dry_run' {
  const flag = env['KITCH_PUSH_LIVE']?.trim();
  if (flag === 'true') return 'live';
  if (flag === 'false') return 'dry_run';
  return env['VERCEL_ENV'] === 'production' ? 'live' : 'dry_run';
}

/** The secret the external timer sends to /api/cron/dispatch; null when unset. */
export function readCronSecret(env: NodeJS.ProcessEnv = process.env): string | null {
  const secret = env['CRON_SECRET']?.trim();
  return secret ? secret : null;
}
