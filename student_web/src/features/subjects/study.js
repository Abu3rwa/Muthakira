import { useEffect } from 'react';
import { db } from '../../core/idb.js';
import { createStore, useStore } from '../../core/store.js';
import { session, useSession } from '../auth/session.js';
import { FRESH, isDue, isNew, rated } from '../cards/srs.js';

/**
 * What the student has done with the books: lessons read, the place in each,
 * bookmarks, when each card comes back, and the round of cards in hand. It is kept on this browser for each account, as the phone app
 * keeps it on the phone, and stays after signing out.
 */
const empty = { userId: null, ready: false, lesson: {}, card: {}, round: {} };
const study = createStore(empty);
const KINDS = ['lesson', 'card', 'round'];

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

export const cardState = (state, id) => state.card[id] ?? FRESH;

/** How far the student is in one book, and the cards waiting in it. */
export function bookStats(state, ids, now = Date.now()) {
  const lessons = ids?.lessons ?? [];
  const cards = ids?.cards ?? [];
  const done = lessons.filter((id) => isDone(state, id)).length;
  return {
    lessons: lessons.length, done, progress: lessons.length ? done / lessons.length : 0, cards: cards.length,
    due: cards.filter((id) => isDue(cardState(state, id), now)).length, fresh: cards.filter((id) => isNew(cardState(state, id))).length,
  };
}

/** The cards to go through now: those due, longest waiting first, then new ones in the book's order. */
export function queueOf(state, ids, now = Date.now()) {
  const soonest = (list) => list.map((id) => [id, cardState(state, id).due]).sort((a, b) => a[1] - b[1]).map(([id]) => id);
  const due = soonest(ids.filter((id) => isDue(cardState(state, id), now)));
  const fresh = ids.filter((id) => isNew(cardState(state, id)));
  const later = soonest(ids.filter((id) => !isNew(cardState(state, id)) && !isDue(cardState(state, id), now)));
  return { now: [...due, ...fresh], all: [...due, ...fresh, ...later] };
}

/**
 * A round is one walk through a list of cards. There is one in hand for each
 * place it can be started from (all books, one book, one lesson), so leaving
 * and coming back goes on from the same card. A practice round changes no dates.
 */
export const startRound = (scope, queue, practice = false) =>
  save([['round', scope, { id: Date.now(), practice, queue, at: 0, ratings: [], done: queue.length === 0 }]]);

/** Where the round stands, passing over cards the school has taken away since. */
export const roundAt = (round, has) => (round.done ? -1 : round.queue.findIndex((id, at) => at >= round.at && has(id)));

export class CardChanged extends Error {}
/** Rates the card in hand. It is refused if the card was rated elsewhere since it was shown. */
export function rateCard(scope, at, grade, rev, now = Date.now()) {
  const state = study.get();
  const round = state.round[scope];
  const card = round?.queue[at];
  if (!card || round.done || round.at > at || cardState(state, card).rev !== rev) return Promise.reject(new CardChanged());
  const next = { ...round, at: at + 1, ratings: [...round.ratings, { card, grade }], done: at + 1 >= round.queue.length };
  return save([['round', scope, next], ...(round.practice ? [] : [['card', card, rated(cardState(state, card), grade, now)]])]);
}
