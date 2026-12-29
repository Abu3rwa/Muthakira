import { api } from '../../core/api.js';
import { AppFailure } from '../../core/errors.js';
import { db } from '../../core/idb.js';
import { createStore, useStore } from '../../core/store.js';
import { fileKey } from './assets.js';

/** Saving a book's pictures and sounds in this browser, so they open without a connection. */
const running = createStore({});
export const useDownload = (subjectId) => useStore(running)[subjectId] ?? null;
const report = (subjectId, value) => running.set((old) => { const next = { ...old }; if (value) next[subjectId] = value; else delete next[subjectId]; return next; });

export const planFor = (subjectId, options) => api.get(`/library/subjects/${encodeURIComponent(subjectId)}/downloads`, options);
export async function savedFiles(subjectId) {
  const files = (await db.list('files', fileKey(''))).map(([key, value]) => ({ key, ...value }));
  return { mine: files.filter((file) => file.subject === subjectId), all: files.reduce((sum, file) => sum + file.bytes, 0) };
}

async function matches(blob, asset) {
  if (blob.size !== asset.bytes) return false;
  if (!asset.sha256 || !globalThis.crypto?.subtle) return true;
  const hash = new Uint8Array(await crypto.subtle.digest('SHA-256', await blob.arrayBuffer()));
  return [...hash].map((byte) => byte.toString(16).padStart(2, '0')).join('') === asset.sha256.toLowerCase();
}

/** Fetches what is missing. Files that arrived stay, so trying again only asks for the rest. */
export async function downloadSubject(subjectId, plan) {
  if (running.get()[subjectId]) return;
  // Without this a browser short of space may drop the files by itself.
  void navigator.storage?.persist?.().catch(() => {});
  const assets = plan.assets ?? [];
  report(subjectId, { done: 0, total: assets.length });
  try {
    const { mine } = await savedFiles(subjectId);
    const have = new Map(mine.map((file) => [file.key, file.sha256]));
    let done = 0;
    let failure = null;
    for (const asset of assets) {
      const key = fileKey(asset.id);
      if (have.get(key) !== asset.sha256) {
        try {
          const blob = await api.get(`/library/assets/${encodeURIComponent(asset.id)}`, { as: 'blob', timeout: 300_000 });
          if (!(await matches(blob, asset))) throw new AppFailure({ kind: 'api', code: 'LIBRARY_ASSET_HASH_MISMATCH' });
          await db.write('files', { put: [[key, { subject: subjectId, release: plan.release_id, bytes: asset.bytes, sha256: asset.sha256, blob }]] });
        } catch (error) {
          failure ??= error;
          // Nothing more fits, so asking for the rest would only waste the student's data.
          if (error?.name === 'QuotaExceededError') break;
          continue;
        }
      }
      done += 1;
      report(subjectId, { done, total: assets.length });
    }
    if (failure) throw failure;
    const wanted = new Set(assets.map((asset) => fileKey(asset.id)));
    await db.write('files', { drop: mine.map((file) => file.key).filter((key) => !wanted.has(key)), put: (await savedFiles(subjectId)).mine.filter((file) => wanted.has(file.key) && file.release !== plan.release_id).map(({ key, ...file }) => [key, { ...file, release: plan.release_id }]) });
  } finally { report(subjectId, null); }
}

export const removeFiles = async (subjectId) => db.write('files', { drop: (await savedFiles(subjectId)).mine.map((file) => file.key) });
