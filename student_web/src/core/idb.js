/**
 * Room for whole books and a student's progress: IndexedDB, which holds far
 * more than localStorage. Where the browser has none (some private windows) a
 * copy in memory lasts for the visit.
 */
const NAME = 'bakir';
const TABLES = ['books', 'files', 'study'];
const memory = new Map(TABLES.map((table) => [table, new Map()]));
let opening = null;

const answer = (request) => new Promise((resolve, reject) => {
  request.onsuccess = () => resolve(request.result);
  request.onerror = () => reject(request.error);
});

function open() {
  opening ??= new Promise((resolve) => {
    if (typeof indexedDB === 'undefined') { resolve(null); return; }
    try {
      const request = indexedDB.open(NAME, 1);
      request.onupgradeneeded = () => { for (const table of TABLES) if (!request.result.objectStoreNames.contains(table)) request.result.createObjectStore(table); };
      request.onsuccess = () => {
        const db = request.result;
        // A newer tab may need to change the shape: let go, and open again when asked.
        db.onversionchange = () => { db.close(); opening = null; };
        db.onclose = () => { opening = null; };
        resolve(db);
      };
      request.onerror = () => resolve(null);
      request.onblocked = () => resolve(null);
    } catch { resolve(null); }
  });
  return opening;
}

const under = (prefix) => IDBKeyRange.bound(prefix, `${prefix}\uffff`);

export const db = {
  async get(table, key) {
    const base = await open();
    if (!base) return memory.get(table).get(key);
    return answer(base.transaction(table).objectStore(table).get(key));
  },

  /** Everything whose key starts with `prefix`, as [key, value] pairs. */
  async list(table, prefix) {
    const base = await open();
    if (!base) return [...memory.get(table)].filter(([key]) => key.startsWith(prefix));
    const store = base.transaction(table).objectStore(table);
    const [keys, values] = await Promise.all([answer(store.getAllKeys(under(prefix))), answer(store.getAll(under(prefix)))]);
    return keys.map((key, at) => [key, values[at]]);
  },

  /** Writes and removes together: all of it happens, or none. */
  async write(table, { put = [], drop = [] }) {
    const base = await open();
    if (!base) {
      for (const key of drop) memory.get(table).delete(key);
      for (const [key, value] of put) memory.get(table).set(key, value);
      return;
    }
    const work = base.transaction(table, 'readwrite');
    const done = new Promise((resolve, reject) => {
      work.oncomplete = resolve;
      work.onerror = () => reject(work.error);
      work.onabort = () => reject(work.error);
    });
    const store = work.objectStore(table);
    for (const key of drop) store.delete(key);
    for (const [key, value] of put) store.put(value, key);
    await done;
  },

  async clear(table, prefix) {
    const base = await open();
    if (!base) { for (const key of [...memory.get(table).keys()]) if (key.startsWith(prefix)) memory.get(table).delete(key); return; }
    await answer(base.transaction(table, 'readwrite').objectStore(table).delete(under(prefix)));
  },
};
