import { useEffect } from 'react';
import { db } from '../../core/idb.js';
import { createStore, useStore } from '../../core/store.js';
import { session, useSession } from '../auth/session.js';

/**
 * What the student has done with the books: lessons read, the place in each,
 * bookmarks. It is kept on this browser for each account, as the phone app
 * keeps it on the phone, and stays after signing out.
 */
const empty = { userId: null, ready: false, lesson: {} };
const study = createStore(empty);
const KINDS = ['lesson'];

const channel = typeof BroadcastChannel === 'undefined' ? null : new BroadcastChannel('bakir-study');
const place = (state, key, value) => {
  const [userId, kind, ...rest] = key.split('|');
  if (userId !== state.userId || !KINDS.includes(kind)) return state;
  const group = { ...state[kind] };
  if (value === null) delete group[rest.join('|')]; else group[rest.join('|')] = value;
  return { ...state, [kind]: group };
};
// Another tab of this app changed something: show it here too.
channel?.unref?.();
channel?.addEventListener('message', ({ data }) => { if (Array.isArray(data)) study.set((state) => data.reduce((next, [key, value]) => place(next, key, value), state)); });

/** Shows a change at once and then saves it; tells the caller if saving failed. */
async function save(changes) {
  const { userId } = study.get();
  const entries = changes.map(([kind, id, value]) => [`${userId}|${kind}|${id}`, value]);
  study.set((state) => entries.reduce((next, [key, value]) => place(next, key, value), state));
  await db.write('study', { put: entries.filter(([, value]) => value !== null), drop: entries.filter(([, value]) => value === null).map(([key]) => key) });
  channel?.postMessage(entries);
}

async function load(userId) {
  study.set({ ...empty, userId });
  const rows = await db.list('study', `${userId}|`).catch(() => []);
  // Something may already have been done while this was read: that is newer.
  study.set((state) => (state.userId === userId ? { ...rows.filter(([key]) => { const [, kind, id] = key.split('|'); return !state[kind]?.[id]; }).reduce((next, [key, value]) => place(next, key, value), state), ready: true } : state));
}

export function useStudy() {
  const state = useStore(study);
  const userId = useSession().user?.id ?? null;
  useEffect(() => { if (userId && study.get().userId !== userId) void load(userId); }, [userId]);
  return state.userId === userId ? state : empty;
}
session.subscribe(() => { if (study.get().userId && session.get().user?.id !== study.get().userId) study.set(empty); });

const changeLesson = (id, patch) => save([['lesson', id, { ...study.get().lesson[id], ...patch }]]);
export const setLessonDone = (id, done) => changeLesson(id, { done: done ? Date.now() : null });
export const savePlace = (id, at) => changeLesson(id, { place: at });
const MOST_MARKS = 100;
export const setMark = (id, mark, on) => {
  const rest = (study.get().lesson[id]?.marks ?? []).filter((item) => item.part !== mark.part);
  return changeLesson(id, { marks: on ? [mark, ...rest].slice(0, MOST_MARKS) : rest });
};

export const isDone = (state, lessonId) => Boolean(state.lesson[lessonId]?.done);

/** How far the student is in one book. */
export function bookStats(state, ids) {
  const lessons = ids?.lessons ?? [];
  const done = lessons.filter((id) => isDone(state, id)).length;
  return { lessons: lessons.length, done, progress: lessons.length ? done / lessons.length : 0 };
}
