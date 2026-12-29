/**
 * localStorage that never throws. Memory holds only what could not be saved, so
 * signing out in one tab is seen by the others.
 */
const memory = new Map();

export const storage = {
  get(key) {
    if (memory.has(key)) return memory.get(key);
    try { return window.localStorage.getItem(key); } catch { return null; }
  },
  set(key, value) {
    try {
      window.localStorage.setItem(key, value);
      memory.delete(key);
    } catch { memory.set(key, value); }
  },
  remove(key) {
    memory.delete(key);
    try { window.localStorage.removeItem(key); } catch { /* nothing stored */ }
  },
  removePrefix(prefix) {
    for (const key of [...memory.keys()]) if (key.startsWith(prefix)) memory.delete(key);
    try {
      for (const key of Object.keys(window.localStorage)) if (key.startsWith(prefix)) window.localStorage.removeItem(key);
    } catch { /* nothing stored */ }
  },
  getJson(key, fallback) {
    const raw = storage.get(key);
    if (!raw) return fallback;
    try { return JSON.parse(raw) ?? fallback; } catch { return fallback; }
  },
  setJson(key, value) { storage.set(key, JSON.stringify(value)); },
};
