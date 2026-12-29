import { useCallback, useEffect } from 'react';
import { api } from '../../core/api.js';
import { toFailure } from '../../core/errors.js';
import { storage } from '../../core/storage.js';
import { createStore, useStore } from '../../core/store.js';
import { session, useSession } from '../auth/session.js';
import { cacheKey } from '../exams/exams.js';

const empty = { userId: null, books: null, checking: false, failure: null, checkedAt: 0 };
const library = createStore(empty);
const FRESH_FOR = 10 * 60_000;

/** The server sends whole books. A shelf needs only their covers and how many lessons each has. */
const cover = ({ id, name, subject_family, class_level, stream, language, units }) => ({
  id, name, family: subject_family, classLevel: String(class_level ?? ''), stream: stream ?? null, language,
  lessons: (units ?? []).reduce((sum, unit) => sum + (unit.lessons?.length ?? 0), 0),
});

async function check(userId) {
  if (library.get().checking && library.get().userId === userId) return;
  library.set({ userId, checking: true });
  const mine = () => library.get().userId === userId && session.get().user?.id === userId;
  try {
    const { subjects } = await api.get('/library', { timeout: 60_000 });
    if (!mine()) return;
    const books = (subjects ?? []).map(cover);
    storage.setJson(cacheKey('library.covers'), books);
    library.set({ books, checking: false, failure: null, checkedAt: Date.now() });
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
    const known = library.get();
    if (known.userId !== userId) library.set({ ...empty, userId, books: storage.getJson(cacheKey('library.covers'), null) });
    if (Date.now() - library.get().checkedAt > FRESH_FOR) void check(userId);
  }, [userId]);
  const refresh = useCallback(() => check(userId), [userId]);
  const mine = state.userId === userId ? state : empty;
  return { ...mine, refresh };
}

// Signing out empties the shelf too.
session.subscribe(() => {
  const { userId } = library.get();
  if (userId && session.get().user?.id !== userId) library.set(empty);
});
