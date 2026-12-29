import { env } from './env.js';
import { AppFailure, failureFromResponse } from './errors.js';
import { storage } from './storage.js';

const REQUEST_TIMEOUT = 30_000;
const UPLOAD_TIMEOUT = 120_000;
const ACCESS = 'auth.access_token';
const REFRESH = 'auth.refresh_token';

/** These calls carry no session and never trigger a refresh. */
const SIGNED_OUT_PATHS = ['/auth/login', '/auth/student/signup', '/auth/refresh', '/auth/recovery/reset', '/auth/password/', '/public/'];
const needsNoSession = (path) => SIGNED_OUT_PATHS.some((prefix) => path.startsWith(prefix));

export const tokens = {
  access: () => storage.get(ACCESS),
  refresh: () => storage.get(REFRESH),
  save({ access_token: access, refresh_token: refresh }) {
    storage.set(ACCESS, access);
    storage.set(REFRESH, refresh);
  },
  clear() {
    storage.remove(ACCESS);
    storage.remove(REFRESH);
  },
};

let transport = (url, options) => fetch(url, options);
let onSessionExpired = () => {};
let refreshing = null;

export const setTransport = (next) => { transport = next; };
export const setSessionExpiredHandler = (handler) => { onSessionExpired = handler; };

async function send(method, path, { body, query, headers = {}, timeout, signal, as = 'json' } = {}) {
  const form = typeof FormData !== 'undefined' && body instanceof FormData;
  const search = new URLSearchParams();
  for (const [key, value] of Object.entries(query ?? {})) {
    if (value !== undefined && value !== null && value !== '') search.set(key, String(value));
  }
  const url = `${env.apiBase}${path}${search.size ? `?${search}` : ''}`;
  const controller = new AbortController();
  let timedOut = false;
  const timer = setTimeout(() => { timedOut = true; controller.abort(); }, timeout ?? (form ? UPLOAD_TIMEOUT : REQUEST_TIMEOUT));
  const cancel = () => controller.abort();
  signal?.addEventListener('abort', cancel, { once: true });
  if (signal?.aborted) controller.abort();
  try {
    const response = await transport(url, {
      method,
      signal: controller.signal,
      headers: { Accept: 'application/json', ...(body !== undefined && !form ? { 'Content-Type': 'application/json' } : {}), ...headers },
      body: body === undefined ? undefined : form ? body : JSON.stringify(body),
    });
    if (!response.ok) throw failureFromResponse(response.status, await response.json().catch(() => null));
    if (as === 'blob') return await response.blob();
    if (as === 'text') return await response.text();
    return await response.json().catch(() => ({}));
  } catch (error) {
    if (error instanceof AppFailure) throw error;
    if (timedOut) throw new AppFailure({ kind: 'timeout', code: 'NETWORK_ERROR' });
    if (signal?.aborted) throw new AppFailure({ kind: 'cancelled' });
    throw new AppFailure({ kind: 'network', code: 'NETWORK_ERROR' });
  } finally {
    clearTimeout(timer);
    signal?.removeEventListener('abort', cancel);
  }
}

/**
 * Refresh tokens work once, so two tabs must never spend the same one. The
 * browser lock makes tabs queue; whoever waited finds the new token saved.
 */
async function renew(staleAccess) {
  const work = async () => {
    const current = tokens.access();
    if (current && current !== staleAccess) return true;
    const refreshToken = tokens.refresh();
    const expire = (code) => {
      tokens.clear();
      onSessionExpired(code);
      return false;
    };
    if (!refreshToken) return expire('INVALID_REFRESH_TOKEN');
    try {
      const body = await send('POST', '/auth/refresh', { body: { refreshToken } });
      if (!body.tokens?.access_token || !body.tokens?.refresh_token) return expire('INVALID_REFRESH_TOKEN');
      tokens.save(body.tokens);
      return true;
    } catch (failure) {
      // A dropped connection says nothing about the session, so keep it.
      if (failure.isOffline || failure.kind === 'server') throw failure;
      return expire(failure.status === 403 ? 'ACCOUNT_BLOCKED' : failure.code);
    }
  };
  return navigator.locks?.request ? navigator.locks.request('bakir-session', work) : work();
}

function renewOnce(staleAccess) {
  refreshing ??= renew(staleAccess).finally(() => { refreshing = null; });
  return refreshing;
}

async function request(method, path, options = {}) {
  if (needsNoSession(path)) return send(method, path, options);
  try {
    return await withSession(method, path, options);
  } catch (failure) {
    if (failure.isBlocked) {
      tokens.clear();
      onSessionExpired(failure.code);
    }
    throw failure;
  }
}

async function withSession(method, path, options) {
  const attempt = async () => {
    const access = tokens.access();
    // Phone-signed calls need a fresh signature for each try.
    const extra = typeof options.sign === 'function' ? await options.sign(method, path, options) : {};
    return send(method, path, {
      ...options,
      headers: { ...options.headers, ...extra, ...(access ? { Authorization: `Bearer ${access}` } : {}) },
    });
  };
  const access = tokens.access();
  try {
    return await attempt();
  } catch (failure) {
    const session = ['UNAUTHORIZED', 'INVALID_TOKEN'].includes(failure.code);
    if (failure.status !== 401 || !session || !(await renewOnce(access))) throw failure;
    return attempt();
  }
}

export const api = {
  get: (path, options) => request('GET', path, options),
  post: (path, body, options) => request('POST', path, { ...options, body: body ?? {} }),
  patch: (path, body, options) => request('PATCH', path, { ...options, body: body ?? {} }),
  put: (path, body, options) => request('PUT', path, { ...options, body: body ?? {} }),
  delete: (path, options) => request('DELETE', path, options),
};
