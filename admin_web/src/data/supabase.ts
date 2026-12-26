// A small client for the live Supabase project: email + password sign-in,
// table reads and RPC calls over plain fetch. No secret key is used: every
// request carries the signed-in admin's own token, so the database's
// row-level security and is_admin() decide what the admin may see and do.

import { SUPABASE_KEY, SUPABASE_URL } from './supabaseConfig';

export interface Session {
  accessToken: string;
  refreshToken: string;
  /** Seconds since 1970 when the access token stops working. */
  expiresAt: number;
  userId: string;
  email: string;
}

/** An error from the server, with its message kept as the server wrote it. */
export class ServerError extends Error {
  constructor(message: string, readonly status: number, readonly code?: string) {
    super(message);
  }
}

const SESSION_KEY = 'jordanside-admin-session';

let session: Session | null = (() => {
  try {
    const raw = localStorage.getItem(SESSION_KEY);
    return raw ? (JSON.parse(raw) as Session) : null;
  } catch {
    return null;
  }
})();

export const getSession = () => session;

function save(next: Session | null) {
  session = next;
  if (next) localStorage.setItem(SESSION_KEY, JSON.stringify(next));
  else localStorage.removeItem(SESSION_KEY);
}

async function readError(res: Response): Promise<ServerError> {
  let body: Record<string, unknown> = {};
  try { body = await res.json(); } catch { /* not JSON */ }
  const msg = String(body.message ?? body.msg ?? body.error_description ?? body.error ?? res.statusText ?? 'Request failed');
  return new ServerError(msg, res.status, (body.code ?? body.error_code) as string | undefined);
}

function fromAuth(body: Record<string, any>): Session {
  return {
    accessToken: body.access_token,
    refreshToken: body.refresh_token,
    expiresAt: body.expires_at ?? Math.floor(Date.now() / 1000) + (body.expires_in ?? 3600),
    userId: body.user?.id,
    email: body.user?.email ?? '',
  };
}

async function authRequest(grant: 'password' | 'refresh_token', payload: object): Promise<Session> {
  const res = await fetch(`${SUPABASE_URL}/auth/v1/token?grant_type=${grant}`, {
    method: 'POST',
    headers: { apikey: SUPABASE_KEY, 'Content-Type': 'application/json' },
    body: JSON.stringify(payload),
  });
  if (!res.ok) throw await readError(res);
  const s = fromAuth(await res.json());
  save(s);
  return s;
}

export const signIn = (email: string, password: string) => authRequest('password', { email, password });

export async function signOut() {
  const s = session;
  save(null);
  if (s) {
    await fetch(`${SUPABASE_URL}/auth/v1/logout`, {
      method: 'POST',
      headers: { apikey: SUPABASE_KEY, Authorization: `Bearer ${s.accessToken}` },
    }).catch(() => undefined);
  }
}

/** A valid access token, refreshed a minute before it runs out. */
async function token(): Promise<string> {
  if (!session) throw new ServerError('Not signed in', 401);
  if (session.expiresAt - 60 < Date.now() / 1000) {
    try {
      await authRequest('refresh_token', { refresh_token: session.refreshToken });
    } catch (e) {
      save(null);
      throw e;
    }
  }
  return session!.accessToken;
}

async function request(path: string, init: RequestInit = {}): Promise<unknown> {
  const res = await fetch(`${SUPABASE_URL}/rest/v1/${path}`, {
    ...init,
    headers: {
      apikey: SUPABASE_KEY,
      Authorization: `Bearer ${await token()}`,
      'Content-Type': 'application/json',
      ...(init.headers ?? {}),
    },
  });
  if (!res.ok) throw await readError(res);
  const text = await res.text();
  return text ? JSON.parse(text) : null;
}

/**
 * A link to one private file, valid for a minute. The storage policy "Admin reads all documents"
 * decides who gets one; the bucket itself is never public.
 */
export async function signedUrl(bucket: string, path: string): Promise<string> {
  const res = await fetch(`${SUPABASE_URL}/storage/v1/object/sign/${bucket}/${path.split('/').map(encodeURIComponent).join('/')}`, {
    method: 'POST',
    headers: { apikey: SUPABASE_KEY, Authorization: `Bearer ${await token()}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ expiresIn: 60 }),
  });
  if (!res.ok) throw await readError(res);
  return `${SUPABASE_URL}/storage/v1${(await res.json()).signedURL}`;
}

/** Adds one row. */
export const insert = (table: string, values: object) =>
  request(table, { method: 'POST', body: JSON.stringify(values), headers: { Prefer: 'return=minimal' } });

/** Rows of a table or view. `query` is PostgREST syntax, e.g. "select=*&order=created_at.desc". */
export const select = <T = Record<string, any>>(table: string, query = 'select=*') =>
  request(`${table}?${query}`) as Promise<T[]>;

/** Updates the matching rows and returns them. Zero rows back means the database refused or found none. */
export const update = <T = Record<string, any>>(table: string, filter: string, values: object) =>
  request(`${table}?${filter}`, { method: 'PATCH', body: JSON.stringify(values), headers: { Prefer: 'return=representation' } }) as Promise<T[]>;

export const rpc = <T = unknown>(fn: string, args: object = {}) =>
  request(`rpc/${fn}`, { method: 'POST', body: JSON.stringify(args) }) as Promise<T>;
