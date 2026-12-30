import { useCallback, useEffect, useState } from 'react';
import { api } from '../../core/api.js';
import { toFailure } from '../../core/errors.js';
import { db } from '../../core/idb.js';
import { storage } from '../../core/storage.js';
import { createStore, useStore } from '../../core/store.js';
import { session, useSession } from '../auth/session.js';
import { cacheKey } from '../exams/exams.js';

const empty = { userId: null, books: null, index: null, checking: false, failure: null, checkedAt: 0 };
const library = createStore(empty);
const FRESH_FOR = 10 * 60_000;
/** The last book opened, so moving between its pages never waits. */
let last = null;

const inOrder = (items) => [...(items ?? [])].sort((a, b) => (a.position ?? 0) - (b.position ?? 0));
const pagesOf = (parts) => {
  const from = parts.map((part) => part.page_start).filter(Number.isFinite);
  const to = parts.map((part) => part.page_end ?? part.page_start).filter(Number.isFinite);
  return from.length ? { from: Math.min(...from), to: Math.max(...to) } : null;
};

/** One subject as the screens read it, from the shape the server sends. */
export function shapeBook(subject) {
  const units = inOrder(subject.units).map((unit) => ({
    id: unit.id, name: unit.name ?? '',
    lessons: inOrder(unit.lessons).map((lesson) => {
      const parts = (lesson.parts ?? []).filter((part) => part?.id);
      return { id: lesson.id, unitId: unit.id, title: lesson.name ?? '', content: lesson.content ?? '', revision: lesson.revision ?? 0, parts, pages: pagesOf(parts), exercises: lesson.exercises?.length ?? 0 };
    }),
  }));
  const published = new Set(units.flatMap((unit) => unit.lessons.map((lesson) => lesson.id)));
  return {
    id: subject.id, name: subject.name, family: subject.subject_family, classLevel: String(subject.class_level ?? ''), stream: subject.stream ?? null,
    language: subject.language, year: subject.academic_year ?? '', units, figures: subject.figures ?? [],
    // A card stays hidden until the lesson it belongs to is published.
    cards: inOrder(subject.cards).filter((card) => !card.lesson_id || published.has(card.lesson_id)),
  };
}

export const lessonsOf = (book) => book.units.flatMap((unit) => unit.lessons);
const cover = (book) => ({ id: book.id, name: book.name, family: book.family, classLevel: book.classLevel, stream: book.stream, language: book.language, lessons: lessonsOf(book).length });
/** Just the ids, which is all that counting what is read and due takes. */
const entry = (book) => [book.id, { lessons: lessonsOf(book).map((lesson) => lesson.id), cards: book.cards.map((card) => card.id) }];

const room = (userId) => `${userId}|book|`;
const indexKey = (userId) => `${userId}|index`;

async function check(userId) {
  if (library.get().checking && library.get().userId === userId) return;
  library.set({ userId, checking: true });
  const mine = () => library.get().userId === userId && session.get().user?.id === userId;
  try {
    const { subjects } = await api.get('/library', { timeout: 90_000 });
    if (!mine()) return;
    const shaped = (subjects ?? []).map(shapeBook);
    const books = shaped.map(cover);
    const index = Object.fromEntries(shaped.map(entry));
    const kept = new Set(shaped.map((book) => room(userId) + book.id));
    const gone = (await db.list('books', room(userId))).map(([key]) => key).filter((key) => !kept.has(key));
    await db.write('books', { put: [...shaped.map((book) => [room(userId) + book.id, book]), [indexKey(userId), index]], drop: gone });
    if (!mine()) { await forgetBooks(userId); return; }
    storage.setJson(cacheKey('library.covers'), books);
    last = null;
    library.set({ books, index, checking: false, failure: null, checkedAt: Date.now() });
  } catch (error) {
    if (mine()) library.set({ checking: false, failure: toFailure(error) });
  }
}

/** The school's books: the saved shelf at once, then a check for changes. */
export function useLibrary() {
  const state = useStore(library);
  const userId = useSession().user?.id ?? null;
  useEffect(() => {
    if (!userId) return;
    if (library.get().userId !== userId) {
      library.set({ ...empty, userId, books: storage.getJson(cacheKey('library.covers'), null) });
      db.get('books', indexKey(userId)).then((index) => { if (index && library.get().userId === userId && !library.get().index) library.set({ index }); }, () => {});
    }
    if (Date.now() - library.get().checkedAt > FRESH_FOR) void check(userId);
  }, [userId]);
  const refresh = useCallback(() => check(userId), [userId]);
  const mine = state.userId === userId ? state : empty;
  return { ...mine, refresh };
}

/** One whole book from this browser. It is only called missing once the school has been asked. */
export function useBook(id) {
  const { userId, checking, checkedAt, failure, refresh } = useLibrary();
  const key = userId && `${room(userId)}${id}`;
  const [found, setFound] = useState(() => (last?.key === key ? last : null));
  useEffect(() => {
    if (!key) return undefined;
    let here = true;
    db.get('books', key).then((book) => book ?? null, () => null).then((book) => {
      if (!here) return;
      last = { key, book, checkedAt };
      setFound(last);
    });
    return () => { here = false; };
  }, [key, checkedAt]);
  const current = found?.key === key ? found : null;
  if (current?.book) return { status: 'ready', book: current.book, refresh };
  if (!current || checking || (!failure && !checkedAt) || current.checkedAt !== checkedAt) return { status: 'loading', book: null, refresh };
  return { status: failure ? 'failed' : 'missing', book: null, failure, refresh };
}

/** Several whole books by id, for cards that come from more than one. Null until all are read. */
export function useBooks(ids) {
  const { userId, checkedAt } = useLibrary();
  const wanted = ids.join('|');
  const [found, setFound] = useState(null);
  useEffect(() => {
    if (!userId) return undefined;
    let here = true;
    Promise.all((wanted ? wanted.split('|') : []).map((id) => db.get('books', room(userId) + id).catch(() => null)))
      .then((books) => { if (here) setFound({ wanted, books: books.filter(Boolean) }); });
    return () => { here = false; };
  }, [userId, wanted, checkedAt]);
  return found?.wanted === wanted ? found.books : null;
}

const forgetBooks = (userId) => db.clear('books', `${userId}|`).catch(() => {});

// Signing out empties the shelf too. What the student did with the books stays.
session.subscribe(() => {
  const { userId } = library.get();
  if (!userId || session.get().user?.id === userId) return;
  library.set(empty);
  last = null;
  void forgetBooks(userId);
});
