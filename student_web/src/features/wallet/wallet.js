import { api } from '../../core/api.js';
import { toFailure } from '../../core/errors.js';
import { storage } from '../../core/storage.js';
import { createStore, useStore } from '../../core/store.js';

/** The one shared balance. Unlocks and approvals refresh it everywhere. */
const empty = { state: 'loading', snapshot: null, failure: null, updatedAt: null, refreshing: false, userId: null };
const cacheKey = (userId) => `cache.${userId}.wallet`;

export const wallet = createStore(empty);
export const useWallet = () => useStore(wallet);

export const listLedger = ({ limit = 50, cursor, signal } = {}) => api.get('/wallet/ledger', { query: { limit, cursor }, signal });

export async function loadWallet(userId) {
  const saved = storage.getJson(cacheKey(userId), null);
  wallet.set({ userId, ...(saved ? { state: 'data', snapshot: saved.snapshot, updatedAt: saved.updatedAt } : {}) });
  await refreshWallet();
}

export async function refreshWallet() {
  const { userId, refreshing } = wallet.get();
  if (!userId || refreshing) return;
  wallet.set({ refreshing: true });
  try {
    const snapshot = await api.get('/wallet');
    if (wallet.get().userId !== userId) return;
    const updatedAt = new Date().toISOString();
    storage.setJson(cacheKey(userId), { snapshot, updatedAt });
    wallet.set({ state: 'data', snapshot, updatedAt, failure: null });
  } catch (error) {
    if (wallet.get().userId !== userId) return;
    const failure = toFailure(error);
    wallet.set(wallet.get().state === 'data' ? { failure } : { state: 'error', failure });
  } finally {
    if (wallet.get().userId === userId) wallet.set({ refreshing: false });
  }
}

export function resetWallet(userId) {
  // Everything saved for this student goes, on a shared computer above all.
  if (userId) storage.removePrefix(`cache.${userId}.`);
  wallet.set({ ...empty });
}
