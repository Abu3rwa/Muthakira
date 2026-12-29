import { ActivityError } from './api.js';

export const VISITOR_KEY = 'bakir.web-activities.visitor.v1';
export const USED_KEY = 'bakir.web-activities.used.v1';
const TOKEN = /^[a-f0-9]{64}$/;

export function readVisitor(storage) {
  try {
    const token = (storage ?? localStorage).getItem(VISITOR_KEY);
    if (token !== null && !TOKEN.test(token)) throw new Error('Invalid visitor');
    return token;
  } catch {
    throw new ActivityError('WEB_ACTIVITY_STORAGE');
  }
}

export function browserTrialUsed(storage) {
  try {
    return (storage ?? localStorage).getItem(USED_KEY) === '1';
  } catch {
    throw new ActivityError('WEB_ACTIVITY_STORAGE');
  }
}

export function markBrowserTrialUsed(storage) {
  try {
    (storage ?? localStorage).setItem(USED_KEY, '1');
  } catch {
    throw new ActivityError('WEB_ACTIVITY_STORAGE');
  }
}

export async function ensureVisitor(options = {}) {
  let storage;
  let locks;
  let random;
  try {
    storage = options.storage ?? localStorage;
    locks = Object.hasOwn(options, 'locks') ? options.locks : navigator.locks;
    random = options.random ?? crypto;
  } catch {
    throw new ActivityError('WEB_ACTIVITY_STORAGE');
  }
  if (!locks?.request || !random?.getRandomValues) throw new ActivityError('WEB_ACTIVITY_STORAGE');
  return locks.request('bakir-web-activity-identity', () => {
    const existing = readVisitor(storage);
    if (existing) return existing;
    const token = [...random.getRandomValues(new Uint8Array(32))].map((value) => value.toString(16).padStart(2, '0')).join('');
    try {
      storage.setItem(VISITOR_KEY, token);
      if (storage.getItem(VISITOR_KEY) !== token) throw new Error('Storage unavailable');
      return token;
    } catch {
      throw new ActivityError('WEB_ACTIVITY_STORAGE');
    }
  });
}

export function activityPath(pathname) {
  const path = pathname.replace(/\/+$/, '');
  if (path === '/activities') return { kind: 'list' };
  const match = /^\/activities\/([a-f0-9]{24})$/i.exec(path);
  return match ? { kind: 'detail', id: match[1] } : { kind: 'not-found' };
}
