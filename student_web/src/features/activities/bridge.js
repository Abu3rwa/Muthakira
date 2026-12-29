/**
 * Runs a school activity page inside a locked frame.
 *
 * The page is a whole HTML document written elsewhere, so it never shares the
 * student's session: the frame has no origin of its own and cannot read this
 * app's storage. The small script below gives it what it expects instead: a
 * working localStorage and the `BakirActivity` object the phone app provides.
 */
export const FRAME_PERMISSIONS = 'allow-scripts allow-modals allow-forms allow-pointer-lock';
const CHANNEL = 'bakir-activity';

function frameSide(channel, seed) {
  const post = (type, value) => window.parent.postMessage({ channel, type, value }, '*');
  const makeStorage = (initial, onChange) => {
    const data = new Map(Object.entries(initial));
    const changed = () => onChange && onChange(Object.fromEntries(data));
    const methods = {
      getItem: (key) => (data.has(String(key)) ? data.get(String(key)) : null),
      setItem: (key, value) => { data.set(String(key), String(value)); changed(); },
      removeItem: (key) => { if (data.delete(String(key))) changed(); },
      clear: () => { data.clear(); changed(); },
      key: (index) => [...data.keys()][index] ?? null,
    };
    return new Proxy({}, {
      get: (_, name) => (name === 'length' ? data.size : methods[name] ?? (typeof name === 'string' ? data.get(name) : undefined)),
      set: (_, name, value) => { methods.setItem(name, value); return true; },
      deleteProperty: (_, name) => { methods.removeItem(name); return true; },
      has: (_, name) => name in methods || data.has(name),
      ownKeys: () => [...data.keys()],
      getOwnPropertyDescriptor: (_, name) => (data.has(name) ? { value: data.get(name), enumerable: true, configurable: true, writable: true } : undefined),
    });
  };
  Object.defineProperty(window, 'localStorage', { configurable: true, value: makeStorage(seed, (all) => post('storage', all)) });
  Object.defineProperty(window, 'sessionStorage', { configurable: true, value: makeStorage({}) });
  const plain = (value) => { try { return JSON.parse(JSON.stringify(value)); } catch { return null; } };
  window.BakirActivity = Object.freeze({
    report: (task) => post('task', plain(task)),
    complete: (tasks) => post('complete', plain(tasks)),
    log: () => {},
    postMessage: (message) => {
      let value = message;
      if (typeof message === 'string') { try { value = JSON.parse(message); } catch { return; } }
      if (value && value.type === 'complete') post('complete', plain(value.tasks));
      else if (value && value.id && value.status) post('task', plain(value));
    },
  });
  window.addEventListener('error', () => post('error'));
}

/** Text that can never close the script tag it sits in. */
const inScript = (value) => JSON.stringify(value).replace(/</g, '\\u003c').replace(/\u2028/g, '\\u2028').replace(/\u2029/g, '\\u2029');

export function prepareDocument(html, storage = {}) {
  const script = `<script>(${frameSide.toString()})(${inScript(CHANNEL)},${inScript(storage)});</script>`;
  for (const pattern of [/<head\b[^>]*>/i, /<html\b[^>]*>/i, /<!doctype[^>]*>/i]) {
    const match = pattern.exec(html);
    if (match) {
      const at = match.index + match[0].length;
      return html.slice(0, at) + script + html.slice(at);
    }
  }
  return script + html;
}

const STATUSES = ['correct', 'partial', 'incorrect'];
const count = (value, fallback) => (Number.isFinite(Number(value)) ? Math.min(50, Math.max(0, Math.round(Number(value)))) : fallback);

/** Keeps only what the server accepts; an activity page is never trusted. */
export function cleanTask(value) {
  const id = String(value?.id ?? '').trim().slice(0, 80);
  if (!id || !STATUSES.includes(value.status)) return null;
  const task = { id, status: value.status, attempts: count(value.attempts, 1) };
  if (value.hints !== undefined) task.hints = count(value.hints, 0);
  if (value.reveals !== undefined) task.reveals = count(value.reveals, 0);
  return task;
}

export function mergeTasks(current, incoming) {
  const byId = new Map(current.map((task) => [task.id, task]));
  for (const raw of Array.isArray(incoming) ? incoming : [incoming]) {
    const task = cleanTask(raw);
    if (task && (byId.has(task.id) || byId.size < 200)) byId.set(task.id, task);
  }
  return [...byId.values()];
}

/** Listens to one frame only; a message from anywhere else is ignored. */
export function listenToFrame(getFrame, handlers) {
  const receive = (event) => {
    const frame = getFrame();
    if (!frame || event.source !== frame.contentWindow || event.data?.channel !== CHANNEL) return;
    const { type, value } = event.data;
    if (type === 'task') handlers.onTask?.(value);
    if (type === 'complete') handlers.onComplete?.(value);
    if (type === 'storage' && value && typeof value === 'object') handlers.onStorage?.(value);
  };
  window.addEventListener('message', receive);
  return () => window.removeEventListener('message', receive);
}
