/**
 * What a list last showed, for this visit only. Going back to a list finds it
 * as it was, filters, extra pages and all. Signing out empties it.
 */
const kept = new Map();
const FRESH_FOR = 5 * 60_000;

export const recall = (key) => {
  const entry = key ? kept.get(key) : null;
  return entry && Date.now() - entry.at < FRESH_FOR ? entry.data : undefined;
};
export const keep = (key, data) => { if (key) kept.set(key, { data, at: Date.now() }); };
export const forget = (prefix = '') => { for (const key of [...kept.keys()]) if (key.startsWith(prefix)) kept.delete(key); };
