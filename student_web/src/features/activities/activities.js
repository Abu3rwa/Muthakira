import { api } from '../../core/api.js';
import { storage } from '../../core/storage.js';
import { mergeTasks } from './bridge.js';

export const PAGE_SIZE = 24;

const publicPath = '/public/activities';
export const listSubjects = (options) => api.get(`${publicPath}/subjects`, options);
export const listActivities = ({ subject, skip = 0, signal }) => api.get(publicPath, {
  signal, query: { limit: PAGE_SIZE, skip, ...(subject === 'general' ? { general: true } : { subject_id: subject }) },
});
export const getActivity = async (id, options) => (await api.get(`${publicPath}/${id}`, options)).activity;

/** The whole page of a free activity. A paid one answers "sign in" here. */
export const getFreeContent = (id, options) => api.get(`${publicPath}/${id}/content`, { timeout: 90_000, ...options });

export const isPaid = (activity) => activity.access_mode === 'paid';

/* Progress lives per student, so a shared computer never mixes two of them. */
const MAX_SAVED = 512 * 1024;
const key = (userId, id) => `activity.${userId ?? 'guest'}.${id}`;

export const loadProgress = (userId, id) => {
  const saved = storage.getJson(key(userId, id), {});
  return { storage: saved.storage ?? {}, tasks: Array.isArray(saved.tasks) ? saved.tasks : [] };
};
export function saveProgress(userId, id, progress) {
  if (JSON.stringify(progress).length <= MAX_SAVED) storage.setJson(key(userId, id), progress);
}
export const clearProgress = (userId, id) => storage.remove(key(userId, id));

/**
 * Sends answers to the student's account. The phone and the web share one open
 * attempt, so earlier answers are merged and never replaced by a shorter list.
 */
export function createAttemptSync(id, { delay = 1500, options = {} } = {}) {
  let attempt = null;
  let tasks = [];
  let timer = null;
  let chain = Promise.resolve();
  let stopped = false;

  const push = () => {
    chain = chain.then(async () => {
      if (!tasks.length || stopped) return;
      try {
        if (!attempt) {
          attempt = await api.post(`/simulations/${id}/attempts`, {}, options);
          tasks = mergeTasks(attempt.tasks ?? [], tasks);
        }
        await api.patch(`/simulations/attempts/${attempt.id}`, { tasks }, options);
      } catch (failure) {
        // The answers stay in this browser; a closed attempt starts a new one.
        if (failure.code === 'SIMULATION_ATTEMPT_CLOSED') attempt = null;
      }
    });
    return chain;
  };
  return {
    add(incoming) {
      tasks = mergeTasks(tasks, incoming);
      clearTimeout(timer);
      timer = setTimeout(push, delay);
    },
    async complete(incoming) {
      if (incoming) tasks = mergeTasks(tasks, incoming);
      clearTimeout(timer);
      await push();
      if (!attempt) return;
      try { await api.post(`/simulations/attempts/${attempt.id}/complete`, { tasks }, options); } catch { /* history only */ }
      stopped = true;
    },
    flush() {
      clearTimeout(timer);
      return push();
    },
  };
}
