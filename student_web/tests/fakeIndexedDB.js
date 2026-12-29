/** Just enough of IndexedDB to run the app's real storage code: jsdom has none. */
export function fakeIndexedDB() {
  const bases = new Map();
  const later = (request, work) => { queueMicrotask(() => { try { request.result = work(); request.onsuccess?.(); } catch (error) { request.error = error; request.onerror?.(); } }); return request; };
  const inside = (key, range) => (range?.lower === undefined ? key === range : key >= range.lower && key <= range.upper);
  const base = (tables) => ({
    objectStoreNames: { contains: (name) => tables.has(name) }, close() {},
    createObjectStore: (name) => { tables.set(name, new Map()); },
    transaction(name) {
      const work = {};
      const rows = () => [...tables.get(name)].sort(([a], [b]) => (a < b ? -1 : 1));
      setTimeout(() => work.oncomplete?.());
      return Object.assign(work, { objectStore: () => ({
        get: (key) => later({}, () => tables.get(name).get(key)),
        getAll: (range) => later({}, () => rows().filter(([key]) => inside(key, range)).map(([, value]) => value)),
        getAllKeys: (range) => later({}, () => rows().map(([key]) => key).filter((key) => inside(key, range))),
        put: (value, key) => later({}, () => { tables.get(name).set(key, structuredClone(value)); }),
        delete: (range) => later({}, () => { for (const key of [...tables.get(name).keys()]) if (inside(key, range)) tables.get(name).delete(key); }),
      }) });
    },
  });
  return {
    bases,
    open(name) {
      const request = {};
      queueMicrotask(() => {
        const fresh = !bases.has(name);
        if (fresh) bases.set(name, new Map());
        request.result = base(bases.get(name));
        if (fresh) request.onupgradeneeded?.();
        request.onsuccess?.();
      });
      return request;
    },
  };
}
export const fakeKeyRange = { bound: (lower, upper) => ({ lower, upper }) };
