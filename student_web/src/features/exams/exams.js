import { api } from '../../core/api.js';
import { storage } from '../../core/storage.js';
import { session } from '../auth/session.js';

/** Reads through a copy kept for this student, used only when offline. */
export async function readThrough(name, load) {
  const id = session.get().user?.id;
  const key = id ? `cache.${id}.${name}` : null;
  try {
    const fresh = await load();
    if (key) storage.setJson(key, fresh);
    return fresh;
  } catch (failure) {
    const saved = key && failure.isOffline ? storage.getJson(key, null) : null;
    if (saved) return saved;
    throw failure;
  }
}

export const listExams = ({ limit = 20, skip = 0, signal, ...filter } = {}) => {
  const query = { ...filter, limit, skip };
  return readThrough(`exams.list.${new URLSearchParams(Object.entries(query).filter(([, value]) => value !== undefined && value !== null && value !== ''))}`,
    () => api.get('/exams', { query, signal }));
};
