import { createMiddleware } from 'hono/factory';

import type { ApiEnv, AppDeps, Member, VerifiedUser } from './types.js';

/**
 * Requires `Authorization: Bearer <Firebase ID token>` from a verified Google
 * account on the team allowlist, and puts the caller in `c.var.member`.
 *
 * 401 `unauthorized`: missing, invalid, revoked or non-Google token.
 * 403 `not_member`: valid Google account that isn't on the list.
 */
export const requireMember = (deps: AppDeps) =>
  createMiddleware<ApiEnv>(async (c, next) => {
    const token = bearerToken(c.req.header('Authorization'));
    if (!token) return c.json({ error: 'unauthorized' }, 401);

    let user: VerifiedUser;
    try {
      user = await deps.verifyIdToken(token);
    } catch (err) {
      // Log the error code only: never the token.
      console.warn('[auth] token rejected:', errorCode(err));
      return c.json({ error: 'unauthorized' }, 401);
    }

    const email = user.email?.trim().toLowerCase();
    if (!email || !user.emailVerified || user.provider !== 'google.com') {
      return c.json({ error: 'unauthorized' }, 401);
    }

    const member = await resolveMember(deps, user, email);
    if (!member) return c.json({ error: 'not_member' }, 403);

    c.set('member', member);
    await next();
  });

async function resolveMember(
  deps: AppDeps,
  user: VerifiedUser,
  email: string,
): Promise<Member | null> {
  const record = await deps.findMember(email);
  if (record?.disabled) return null;
  const role = deps.isBootstrapAdmin(email) ? 'admin' : record?.role;
  if (!role) return null;
  return {
    uid: user.uid,
    email,
    name: record?.name?.trim() || user.name?.trim() || email,
    photoUrl: user.picture?.startsWith('https://') ? user.picture : null,
    role,
  };
}

function bearerToken(header: string | undefined): string | null {
  const match = /^Bearer\s+(\S+)$/i.exec(header ?? '');
  return match?.[1] ?? null;
}

function errorCode(err: unknown): string {
  if (typeof err === 'object' && err !== null && 'code' in err) {
    return String((err as { code: unknown }).code);
  }
  return err instanceof Error ? err.name : 'unknown';
}
