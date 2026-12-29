import { useEffect, useState } from 'react';
import { api } from '../../core/api.js';
import { db } from '../../core/idb.js';
import { session } from '../auth/session.js';

/** Pictures, sounds and documents of the books: saved ones first, the rest from the server. */
export const fileKey = (id) => `${session.get().user?.id}|${id}`;
const open = new Map();
const MOST_OPEN = 60;

async function fetchFile(id) {
  const saved = await db.get('files', fileKey(id)).catch(() => null);
  return saved?.blob ?? api.get(`/library/assets/${encodeURIComponent(id)}`, { as: 'blob', timeout: 120_000 });
}

/** An address for one file, shared by every place that shows it. */
export function openFile(id) {
  const key = fileKey(id);
  if (!open.has(key)) {
    const url = fetchFile(id).then((blob) => URL.createObjectURL(blob));
    open.set(key, url);
    url.catch(() => { if (open.get(key) === url) open.delete(key); });
    if (open.size > MOST_OPEN) {
      const [oldest, address] = open.entries().next().value;
      open.delete(oldest);
      // Long gone from the screen by now; a picture already drawn stays drawn.
      address.then((value) => URL.revokeObjectURL(value), () => {});
    }
  }
  return open.get(key);
}
export const fileText = async (id) => (await fetchFile(id)).text();

export function useFile(id) {
  const [state, setState] = useState({ id: null, url: null, failed: false });
  useEffect(() => {
    if (!id) return undefined;
    let here = true;
    openFile(id).then((url) => { if (here) setState({ id, url, failed: false }); }, () => { if (here) setState({ id, url: null, failed: true }); });
    return () => { here = false; };
  }, [id]);
  return state.id === id ? state : { url: null, failed: !id };
}

session.subscribe(() => {
  if (session.get().user) return;
  for (const url of open.values()) url.then((address) => URL.revokeObjectURL(address), () => {});
  open.clear();
});
