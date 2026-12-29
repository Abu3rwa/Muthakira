/**
 * In-memory stand-in for the server, the web twin of the Flutter fake API.
 * It answers at the network edge, so every screen runs its real code. It is
 * only bundled when VITE_FAKE_API=1, never in a production build.
 */
import { fakeActivities } from './fakeActivities.js';
import { fakeExams } from './fakeExams.js';
import { fakeMoney, moneyRoutes } from './fakeMoney.js';

class FakeError extends Error {
  constructor(status, code, details) { super(code); Object.assign(this, { status, code, details }); }
}
const reply = (status, body) => new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } });

export function createFakeServer({ latency = 0 } = {}) {
  let issued = 0;
  const store = {
    user: { id: 'stu_fake_001', name: 'طالب تجريبي', email: 'demo@example.com', phone: null, kind: 'student', role: 'student', status: 'active', language: 'ar', created_at: '2026-11-01T09:00:00.000Z' },
    profile: { class_level: 'secondary_3', stream: 'science', language: 'ar' },
    wallet: { balance: 24, reserved: 0, available: 24, next_expiry_at: new Date(Date.now() + 30 * 86_400_000).toISOString() },
    activities: fakeActivities(),
    attempts: new Map(),
    exams: fakeExams(),
    ...fakeMoney(),
    validAccess: new Set(),
    validRefresh: new Set(),
    requests: [],
  };
  const issue = () => {
    issued += 1;
    const pair = { access_token: `fake-access-${issued}`, refresh_token: `fake-refresh-${issued}`, expires_in: 900 };
    store.validAccess.add(pair.access_token);
    store.validRefresh.add(pair.refresh_token);
    return pair;
  };
  // A page reload starts a new fake server; tokens it saved before still work.
  const known = (token, prefix, set) => set.has(token) || (issued === 0 && token?.startsWith(prefix));
  const session = () => ({ user: store.user, profile: store.profile });
  const summary = ({ html, instructions, objectives, ...rest }) => rest;
  const published = (id) => {
    const found = store.activities.find((item) => item.id === id);
    if (!found) throw new FakeError(404, 'WEB_ACTIVITY_NOT_AVAILABLE');
    return found;
  };

  const open = [
    ['POST', /^\/auth\/student\/signup$/, ({ body }) => {
      if (body.email === 'taken@example.com') throw new FakeError(409, 'EMAIL_TAKEN');
      Object.assign(store.user, { name: body.name, email: body.email, language: body.language });
      store.profile = { class_level: body.classLevel, stream: body.stream, language: body.language };
      return [201, { ...session(), tokens: issue(), recovery_code: 'BAKR4F7K9Q2C' }];
    }],
    ['POST', /^\/auth\/login$/, ({ body }) => {
      if (body.password.length < 8) throw new FakeError(401, 'INVALID_CREDENTIALS');
      if (body.email === 'blocked@example.com') throw new FakeError(403, 'ACCOUNT_BLOCKED');
      store.user.email = body.email;
      return [200, { ...session(), tokens: issue() }];
    }],
    ['POST', /^\/auth\/refresh$/, ({ body }) => {
      if (!known(body.refreshToken, 'fake-refresh-', store.validRefresh)) throw new FakeError(401, 'INVALID_REFRESH_TOKEN');
      store.validRefresh.delete(body.refreshToken);
      return [200, { user: store.user, tokens: issue() }];
    }],
    ['GET', /^\/packages$/, () => [200, { items: store.packages }]],
    ['POST', /^\/auth\/password\/forgot$/, () => [200, { expires_in: 900 }]],
    ['POST', /^\/auth\/password\/reset$/, ({ body }) => {
      if (body.code === '000000') throw new FakeError(422, 'INVALID_RESET_CODE');
      return [200, { ok: true }];
    }],
    ['POST', /^\/auth\/recovery\/reset$/, () => [200, { recovery_code: 'BAKR7K2P4XQ9' }]],
    ['GET', /^\/public\/activities\/subjects$/, () => {
      const groups = new Map();
      for (const { subject } of store.activities) {
        const key = subject?.id ?? null;
        groups.set(key, { id: key, name: subject?.name ?? null, count: (groups.get(key)?.count ?? 0) + 1 });
      }
      return [200, { items: [...groups.values()].sort((a, b) => (a.id === null) - (b.id === null)) }];
    }],
    ['GET', /^\/public\/activities$/, ({ query }) => {
      const limit = Number(query.get('limit') ?? 24);
      const skip = Number(query.get('skip') ?? 0);
      const rows = store.activities.filter(({ subject }) => (query.get('general') ? !subject : !query.get('subject_id') || subject?.id === query.get('subject_id')));
      return [200, { items: rows.slice(skip, skip + limit).map(summary), total: rows.length, limit, skip }];
    }],
    ['GET', /^\/public\/activities\/([^/]+)$/, ({ params: [id] }) => {
      const { html, ...activity } = published(id);
      return [200, { activity }];
    }],
    ['GET', /^\/public\/activities\/([^/]+)\/content$/, ({ params: [id] }) => {
      const activity = published(id);
      if (activity.access_mode === 'paid') throw new FakeError(401, 'ACTIVITY_LOGIN_REQUIRED');
      return [200, { activity_id: id, version: 1, html: activity.html }];
    }],
  ];
  const student = [
    ['GET', /^\/auth\/me$/, () => [200, { ...session(), wallet: store.wallet }]],
    ['GET', /^\/wallet$/, () => [200, store.wallet]],
    ...moneyRoutes(store, FakeError),
    ['GET', /^\/exams$/, ({ query }) => {
      const limit = Number(query.get('limit') ?? 20);
      const skip = Number(query.get('skip') ?? 0);
      const rows = store.exams.filter((exam) => ['subject', 'class_level', 'stream', 'language'].every((key) => !query.get(key) || exam[key] === query.get(key))
        && (!query.get('exam_year') || exam.exam_year === Number(query.get('exam_year'))));
      return [200, { items: rows.slice(skip, skip + limit), total: rows.length, limit, skip }];
    }],
    ['POST', /^\/simulations\/([^/]+)\/attempts$/, ({ params: [id] }) => {
      const current = [...store.attempts.values()].find((item) => item.simulation_id === id && item.status === 'open');
      const attempt = current ?? { id: `att_${store.attempts.size + 1}`, simulation_id: id, status: 'open', tasks: [], state: null };
      store.attempts.set(attempt.id, attempt);
      return [201, attempt];
    }],
    ['PATCH', /^\/simulations\/attempts\/([^/]+)$/, ({ params: [id], body }) => {
      const attempt = store.attempts.get(id);
      if (attempt.status !== 'open') throw new FakeError(409, 'SIMULATION_ATTEMPT_CLOSED');
      return [200, Object.assign(attempt, body)];
    }],
    ['POST', /^\/simulations\/attempts\/([^/]+)\/complete$/, ({ params: [id], body }) => [200, Object.assign(store.attempts.get(id), body, { status: 'closed' })]],
  ];

  function handle({ method, path, query, body, headers }) {
    for (const [routes, guarded] of [[open, false], [student, true]]) {
      for (const [verb, pattern, action] of routes) {
        const match = verb === method ? pattern.exec(path) : null;
        if (!match) continue;
        if (guarded) {
          const token = headers.Authorization?.slice(7);
          if (!known(token, 'fake-access-', store.validAccess)) throw new FakeError(401, 'UNAUTHORIZED');
        }
        return action({ params: match.slice(1), query, body, headers });
      }
    }
    throw new FakeError(404, 'NOT_FOUND');
  }

  return {
    store,
    routes: { open, student },
    FakeError,
    expireAccess: () => store.validAccess.clear(),
    async fetch(url, { method = 'GET', body, headers = {}, signal } = {}) {
      if (latency) await new Promise((done) => { setTimeout(done, latency); });
      if (signal?.aborted) throw new DOMException('Aborted', 'AbortError');
      const { pathname, searchParams } = new URL(url, 'http://localhost');
      const path = pathname.replace(/^\/api\/v1/, '');
      const data = typeof body === 'string' ? JSON.parse(body) : body;
      store.requests.push({ method, path, body: data });
      try {
        const [status, result] = await handle({ method, path, query: searchParams, body: data, headers });
        return result instanceof Response ? result : reply(status, result);
      } catch (error) {
        if (!(error instanceof FakeError)) throw error;
        return reply(error.status, { error: { code: error.code, message: error.code, details: error.details, request_id: 'fake' } });
      }
    },
  };
}
