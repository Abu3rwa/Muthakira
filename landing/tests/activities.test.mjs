import test, { afterEach } from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { randomUUID, webcrypto } from 'node:crypto';
import vm from 'node:vm';
import { ActivityError, activityRequest, activityErrorText } from '../src/activities/api.js';
import { VISITOR_KEY, USED_KEY, readVisitor, ensureVisitor, browserTrialUsed, markBrowserTrialUsed, activityPath } from '../src/activities/trial.js';
import { FRAME_SANDBOX, FRAME_CSP, MAX_ACTIVITY_BYTES, isPlayerMessage, preparePlayerHtml } from '../src/activities/frame.js';
import { GENERAL, artFor, filterActivities, relatedActivities, shelves, subjectLabel } from '../src/activities/catalogue.js';

const require = createRequire(new URL('../../dashboard/package.json', import.meta.url));
const { JSDOM } = require('jsdom');
const dom = new JSDOM('');
const originalFetch = globalThis.fetch;
afterEach(() => { globalThis.fetch = originalFetch; });
const storage = () => {
  const values = new Map();
  return { getItem: (key) => values.get(key) ?? null, setItem: (key, value) => values.set(key, value) };
};
const locks = () => {
  let queue = Promise.resolve();
  return { request: (_name, callback) => { const result = queue.then(callback); queue = result.catch(() => {}); return result; } };
};
const storageError = (error) => error.code === 'WEB_ACTIVITY_STORAGE';

test('routes accept catalogue and object IDs, not extra segments or encoded injection', () => {
  assert.deepEqual(activityPath('/activities/'), { kind: 'list' });
  const id = 'abcdef123456789012345678';
  assert.deepEqual(activityPath(`/activities/${id}`), { kind: 'detail', id });
  for (const path of ['/activities/nope', '/activities/a/b', '/exams', '/activities/%2e%2e']) assert.equal(activityPath(path).kind, 'not-found');
});

test('visitor identity is cryptographically random, reused, and shared across simultaneous first tabs', async () => {
  const store = storage();
  const options = { storage: store, locks: locks(), random: webcrypto };
  const tokens = await Promise.all(Array.from({ length: 12 }, () => ensureVisitor(options)));
  assert.match(tokens[0], /^[a-f0-9]{64}$/);
  assert.equal(new Set(tokens).size, 1);
  assert.equal(readVisitor(store), tokens[0]);
  assert.notEqual(await ensureVisitor({ ...options, storage: storage() }), tokens[0]);
  assert.equal(browserTrialUsed(store), false);
  markBrowserTrialUsed(store);
  assert.equal(store.getItem(USED_KEY), '1');
  assert.equal(browserTrialUsed(store), true);
});

test('corrupt identity or unavailable storage never silently creates a fresh quota', async () => {
  const store = storage();
  store.setItem(VISITOR_KEY, 'corrupt');
  assert.throws(() => readVisitor(store), storageError);
  await assert.rejects(ensureVisitor({ storage: store, locks: locks(), random: webcrypto }), storageError);
  assert.equal(store.getItem(VISITOR_KEY), 'corrupt');
  const blocked = { getItem() { throw new Error('blocked'); }, setItem() { throw new Error('blocked'); } };
  assert.throws(() => browserTrialUsed(blocked), storageError);
  assert.throws(() => markBrowserTrialUsed(blocked), storageError);
  await assert.rejects(ensureVisitor({ storage: blocked, locks: locks(), random: webcrypto }), storageError);
  await assert.rejects(ensureVisitor({ storage: storage(), locks: null, random: webcrypto }), storageError);
  await assert.rejects(ensureVisitor({ storage: { getItem: () => null, setItem() {} }, locks: locks(), random: webcrypto }), storageError);
});

test('transport sends bearer only in headers and never includes browser cookies or caches', async () => {
  const token = 'a'.repeat(64);
  const body = { play_id: randomUUID() };
  globalThis.fetch = async (url, options) => {
    assert.ok(!url.includes(token));
    assert.equal(options.headers.Authorization, `Bearer ${token}`);
    assert.equal(options.credentials, 'omit');
    assert.equal(options.cache, 'no-store');
    assert.equal(options.method, 'POST');
    assert.equal(options.body, JSON.stringify(body));
    return new Response(JSON.stringify({ trial: body }), { status: 201 });
  };
  assert.deepEqual(await activityRequest('/trial/ready', { token, body }), { trial: body });
});

test('transport preserves server error codes, rejects bad JSON, and reports network failures', async () => {
  globalThis.fetch = async () => new Response(JSON.stringify({ error: { code: 'WEB_ACTIVITY_TRIAL_USED' } }), { status: 409 });
  await assert.rejects(activityRequest('/trial'), (error) => error.code === 'WEB_ACTIVITY_TRIAL_USED' && error.status === 409);
  globalThis.fetch = async () => new Response('<html>proxy error</html>', { status: 502 });
  await assert.rejects(activityRequest('/trial'), (error) => error.code === 'WEB_ACTIVITY_RESPONSE_INVALID');
  globalThis.fetch = async () => { throw new TypeError('offline'); };
  await assert.rejects(activityRequest('/trial'), (error) => error.code === 'WEB_ACTIVITY_NETWORK');
  assert.match(activityErrorText(new ActivityError('WEB_ACTIVITY_TRIAL_USED')), /حمّل التطبيق/);
});

test('external cancellation aborts the actual request', async () => {
  const controller = new AbortController();
  globalThis.fetch = async (_url, options) => new Promise((_resolve, reject) => {
    options.signal.addEventListener('abort', () => reject(new Error('aborted')));
  });
  const response = activityRequest('/trial', { signal: controller.signal });
  controller.abort();
  await assert.rejects(response, (error) => error.code === 'WEB_ACTIVITY_TIMEOUT');
});

test('frame messages require exact source, nonce and tiny allowlisted shape', () => {
  const source = {};
  const nonce = randomUUID();
  const event = { source, data: { channel: 'bakir-web-activity', nonce, type: 'ready' } };
  assert.equal(isPlayerMessage(event, source, nonce), true);
  assert.equal(isPlayerMessage({ ...event, source: {} }, source, nonce), false);
  assert.equal(isPlayerMessage(event, source, randomUUID()), false);
  assert.equal(isPlayerMessage({ ...event, data: { ...event.data, token: 'secret' } }, source, nonce), false);
  assert.equal(isPlayerMessage({ ...event, data: { ...event.data, type: 'answer' } }, source, nonce), false);
  assert.equal(isPlayerMessage({ source, data: null }, source, nonce), false);
});

test('HTML preparation isolates scripts and removes authored external-resource and frame elements', () => {
  const nonce = randomUUID();
  const html = preparePlayerHtml('<!doctype html><html><head><base href="https://invalid.test"><meta http-equiv="refresh" content="0"><link rel="stylesheet" href="x"><script src="x"></script></head><body><iframe src="x"></iframe><object></object><embed><h1>Exercise</h1><script>window.BakirActivity={};</script></body></html>', nonce, 'en', dom.window.document);
  const output = new JSDOM(html).window.document;
  assert.equal(FRAME_SANDBOX, 'allow-scripts');
  assert.ok(FRAME_CSP.includes("connect-src 'none'"));
  assert.equal(output.querySelectorAll('base,iframe,object,embed,link,script[src]').length, 0);
  assert.equal(output.querySelectorAll('meta[http-equiv]').length, 1);
  assert.equal(output.documentElement.dir, 'ltr');
  assert.ok(html.indexOf('Content-Security-Policy') < html.indexOf('BakirNative'));
  assert.ok(html.indexOf('BakirNative') < html.indexOf('window.BakirActivity'));
  assert.equal(output.querySelector('h1').textContent, 'Exercise');
});

test('bridge recovers early readiness, ignores irrelevant messages, and locks after completion', () => {
  const nonce = randomUUID();
  const html = preparePlayerHtml('<html><body>Exercise</body></html>', nonce, 'ar', dom.window.document);
  const script = new JSDOM(html).window.document.querySelector('script').textContent;
  const events = [];
  const handlers = new Map();
  const timers = [];
  const parent = { postMessage: (event) => events.push(event) };
  const window = { addEventListener: (type, callback) => handlers.set(type, callback) };
  const document = { readyState: 'loading', documentElement: { inert: false } };
  vm.runInNewContext(script, { window, parent, document, setTimeout: (callback, delay) => timers.push({ callback, delay }) });
  window.BakirNative.postMessage('invalid');
  window.BakirNative.postMessage(JSON.stringify({ type: 'answer' }));
  assert.equal(events.length, 0);
  window.BakirNative.postMessage(JSON.stringify({ type: 'ready' }));
  handlers.get('message')({ source: parent, data: { channel: 'bakir-web-host-ready', nonce } });
  assert.deepEqual(events.map((event) => event.type), ['ready', 'ready']);
  window.BakirNative.postMessage(JSON.stringify({ type: 'complete', score: 100 }));
  assert.equal(document.documentElement.inert, true);
  window.BakirNative.postMessage(JSON.stringify({ type: 'ready' }));
  assert.equal(events.length, 3);
  assert.deepEqual(Object.keys(events[2]).sort(), ['channel', 'nonce', 'type']);
  assert.equal(Object.getOwnPropertyDescriptor(window, 'BakirNative').writable, false);
});

test('bridge announces readiness for activities that never message back', () => {
  const nonce = randomUUID();
  const html = preparePlayerHtml('<html><body>Silent activity</body></html>', nonce, 'ar', dom.window.document);
  const script = new JSDOM(html).window.document.querySelector('script').textContent;
  const run = (readyState) => {
    const events = [];
    const handlers = new Map();
    const timers = [];
    vm.runInNewContext(script, {
      window: { addEventListener: (type, callback) => handlers.set(type, callback) },
      parent: { postMessage: (event) => events.push(event) },
      document: { readyState, documentElement: { inert: false } },
      setTimeout: (callback, delay) => timers.push({ callback, delay }),
    });
    return { events, handlers, timers };
  };

  const loading = run('loading');
  assert.deepEqual(loading.timers.map((timer) => timer.delay), [4000]);
  loading.handlers.get('load')();
  assert.deepEqual(loading.timers.map((timer) => timer.delay), [4000, 200]);
  loading.timers[1].callback();
  assert.deepEqual(loading.events.map((event) => event.type), ['ready']);
  loading.timers[0].callback();
  assert.equal(loading.events.length, 1, 'fallback never duplicates readiness');

  const complete = run('complete');
  assert.deepEqual(complete.timers.map((timer) => timer.delay), [200, 4000]);
  complete.timers[0].callback();
  complete.timers[1].callback();
  assert.equal(complete.events.length, 1);
});

test('catalogue shelves order subjects by activity count with the general shelf last', () => {
  const items = [
    { id: '1', subject: { name: 'مادة ب' } },
    { id: '2', subject: { name: 'مادة أ' } },
    { id: '3', subject: { name: 'مادة ب' } },
    { id: '4', subject: null },
    { id: '5', subject: { name: 'مادة ج' } },
    { id: '6', subject: { name: 'مادة ب' } },
  ];
  assert.deepEqual(shelves(items).map((shelf) => [shelf.key, shelf.count]), [
    ['مادة ب', 3],
    ['مادة أ', 1],
    ['مادة ج', 1],
    ['general', 1],
  ]);
  assert.equal(shelves(items)[3].label, 'أنشطة عامة');
  assert.equal(subjectLabel(GENERAL), 'أنشطة عامة');
  assert.equal(subjectLabel('الكيمياء'), 'الكيمياء');
  assert.deepEqual(shelves([]), []);
});

test('catalogue search and filters combine, normalize Arabic, and default missing difficulty to medium', () => {
  const items = [
    { id: 'a', title: 'خريطة السودان', subject: { name: 'الجغرافيا' }, kind: 'map', difficulty: 'easy' },
    { id: 'b', title: 'الفعل المضارع', subject: { name: 'اللغة العربية' }, kind: 'matching', difficulty: 'hard' },
    { id: 'c', title: 'تجربة التفاعل', subject: { name: 'الكيمياء' }, kind: 'experiment' },
  ];
  assert.deepEqual(filterActivities(items, {}).map((item) => item.id), ['a', 'b', 'c']);
  assert.deepEqual(filterActivities(items, { query: '  مضارع ' }).map((item) => item.id), ['b']);
  assert.deepEqual(filterActivities(items, { query: 'الجغرافيا' }).map((item) => item.id), ['a']);
  assert.deepEqual(filterActivities(items, { query: 'الْمُضَارِعُ' }).map((item) => item.id), ['b']);
  assert.deepEqual(filterActivities(items, { subject: 'الكيمياء' }).map((item) => item.id), ['c']);
  assert.deepEqual(filterActivities(items, { subject: GENERAL }).map((item) => item.id), []);
  assert.deepEqual(filterActivities(items, { kind: 'other' }).map((item) => item.id), []);
  assert.deepEqual(filterActivities(items, { difficulty: 'medium' }).map((item) => item.id), ['c']);
});

test('related activities keep the same subject first, exclude the current card, and honor the limit', () => {
  const current = { id: 'x', subject: { name: 'الكيمياء' }, kind: 'experiment', difficulty: 'hard' };
  const items = [
    current,
    { id: 'other-subject-same-kind', subject: { name: 'الأحياء' }, kind: 'experiment', difficulty: 'hard' },
    { id: 'same-subject-a', subject: { name: 'الكيمياء' }, kind: 'map', difficulty: 'easy' },
    { id: 'same-subject-b', subject: { name: 'الكيمياء' }, kind: 'experiment', difficulty: 'hard' },
  ];
  assert.deepEqual(relatedActivities(items, current).map((item) => item.id), [
    'same-subject-b',
    'same-subject-a',
    'other-subject-same-kind',
  ]);
  assert.deepEqual(relatedActivities(items, current, 1).map((item) => item.id), ['same-subject-b']);
  assert.deepEqual(relatedActivities([current], current), []);
});

test('every subject gets stable built-in artwork, including unknown subjects', () => {
  const colors = (name) => artFor(name);
  assert.deepEqual(colors('الجغرافيا'), { icon: 'globe', from: '#4E5A2B', to: '#2E3617' });
  assert.deepEqual(colors(null), colors(GENERAL));
  const unknown = colors('مادة جديدة');
  assert.equal(unknown.icon, 'star');
  assert.match(unknown.from, /^hsl\(\d+ 34% 33%\)$/);
  assert.deepEqual(colors('مادة جديدة'), unknown);
});

test('empty, oversized UTF-8 and invalid nonce documents fail closed', () => {
  const nonce = randomUUID();
  for (const html of ['', ' ', null, 'ع'.repeat(MAX_ACTIVITY_BYTES / 2 + 1)]) assert.throws(() => preparePlayerHtml(html, nonce, 'ar', dom.window.document));
  assert.throws(() => preparePlayerHtml('<html></html>', '</script>', 'ar', dom.window.document));
});
