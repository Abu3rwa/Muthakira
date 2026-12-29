/** localStorage that never throws: private windows and full disks fall back to memory. */
const memory = new Map();

export const storage = {
  get(key) {
    try {
      const value = window.localStorage.getItem(key);
      if (value !== null) return value;
    } catch { /* use memory */ }
    return memory.get(key) ?? null;
  },
  set(key, value) {
    memory.set(key, value);
    try { window.localStorage.setItem(key, value); } catch { /* kept in memory */ }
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
