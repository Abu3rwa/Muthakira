import { act, fireEvent, render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { createMemoryRouter } from 'react-router-dom';
import { afterEach, beforeEach, expect, test, vi } from 'vitest';
import { App, routes } from '../src/app/App.jsx';
import { setTransport, tokens } from '../src/core/api.js';
import { db } from '../src/core/idb.js';
import { reloadPrefs, setPref } from '../src/core/prefs.js';
import { createFakeServer } from '../src/dev/fakeServer.js';
import { session } from '../src/features/auth/session.js';
import { scheduleLabel } from '../src/features/cards/cards.js';
import { DAY, FRESH, isDue, rated, waitAfter } from '../src/features/cards/srs.js';
import { bookStats, queueOf, roundAt } from '../src/features/subjects/study.js';

const ME = 'stu_fake_001|';
let user;
let server;
beforeEach(async () => {
  for (const table of ['books', 'files', 'study']) await db.clear(table, '');
  localStorage.clear();
  server = createFakeServer();
  setTransport(server.fetch);
  session.set({ status: 'unknown', user: null, profile: null, recoveryCode: null });
  reloadPrefs();
  setPref('locale', 'en');
  setPref('digits', 'western');
  user = userEvent.setup();
  tokens.save({ access_token: 'fake-access-0', refresh_token: 'fake-refresh-0' });
  window.scrollTo = vi.fn();
  // A phone: a finger, no mouse.
  const media = window.matchMedia;
  vi.spyOn(window, 'matchMedia').mockImplementation((query) => (query.includes('hover') ? { ...media(query), matches: false } : media(query)));
});
afterEach(() => vi.restoreAllMocks());
const open = (path) => { const router = createMemoryRouter(routes, { initialEntries: [path] }); render(<App router={router} />); return router; };
const press = async (name) => user.click(await screen.findByRole('button', { name }));
const kept = async (kind) => Object.fromEntries((await db.list('study', `${ME}${kind}|`)).map(([key, value]) => [key.split('|')[2], value]));
const seed = (kind, rows) => db.write('study', { put: Object.entries(rows).map(([id, value]) => [`${ME}${kind}|${id}`, value]) });
const reviewed = (days, ago) => ({ ...FRESH, phase: 'review', reps: 2, interval: days, last: Date.now() - ago * DAY, due: Date.now() + (days - ago) * DAY, rev: 2 });
const LESSON = '/subjects/lib-ar/lessons/ar-poem/cards';

test('cards come back at the same times as in the phone app', () => {
  const minutes = (state, grade) => waitAfter(state, grade) / 60_000;
  expect(minutes(FRESH, 'again')).toBe(10);
  expect(['hard', 'good', 'easy'].map((grade) => waitAfter(FRESH, grade) / DAY)).toEqual([1, 1, 4]);
  let card = rated(FRESH, 'good', 1000);
  expect(card).toMatchObject({ phase: 'review', reps: 1, interval: 1, ease: 2.5, due: 1000 + DAY, last: 1000, rev: 1 });
  card = rated(card, 'good', 0); expect(card.interval).toBe(6);
  card = rated(card, 'good', 0); expect(card.interval).toBe(15);
  expect(rated(card, 'hard', 0)).toMatchObject({ interval: 18, ease: 2.35 });
  expect(rated(card, 'easy', 0)).toMatchObject({ interval: 52, ease: 2.65 });
  expect(rated(card, 'again', 0)).toMatchObject({ phase: 'learning', reps: 0, interval: 0, lapses: 1, ease: 2.3 });
  expect(rated(FRESH, 'again', 0).lapses).toBe(0);
  expect(rated({ ...card, ease: 1.3 }, 'again', 0).ease).toBe(1.3);
  expect(rated({ ...card, interval: 3000, ease: 3 }, 'easy', 0)).toMatchObject({ interval: 3650, ease: 3 });
  expect(FRESH.rev).toBe(0);
});

test('due cards come first, the longest waiting first, then new ones in the book’s order', () => {
  const now = 100 * DAY;
  const at = (due) => ({ ...FRESH, phase: 'review', due });
  const state = { lesson: { l1: { done: 1 } }, card: { b: at(now), d: at(now - DAY), e: at(now + 3 * DAY), f: at(now + 1) } };
  const ids = ['a', 'b', 'c', 'd', 'e', 'f'];
  expect(queueOf(state, ids, now)).toEqual({ now: ['d', 'b', 'a', 'c'], all: ['d', 'b', 'a', 'c', 'f', 'e'] });
  expect(bookStats(state, { lessons: ['l1', 'l2'], cards: ids }, now)).toEqual({ lessons: 2, done: 1, progress: 0.5, cards: 6, due: 2, fresh: 2 });
  expect(isDue(at(now + 1), now)).toBe(false);
  expect(scheduleLabel((key, values) => `${key}${values?.count ?? ''}`, state.card.e, now)).toBe('cardNextIn3');
  expect(roundAt({ done: false, at: 1, queue: ['a', 'gone', 'c'] }, (id) => id !== 'gone')).toBe(2);
  expect(roundAt({ done: false, at: 1, queue: ['a', 'gone'] }, (id) => id !== 'gone')).toBe(-1);
});

test('the shelf, the subject and the lesson all lead to the cards that wait', async () => {
  await seed('card', { ac1: reviewed(1, 2), ac2: reviewed(6, 1) });
  const router = open('/subjects');
  expect(await screen.findByText('One card to review today')).toBeInTheDocument();
  expect(screen.getByText('from 2 subjects')).toBeInTheDocument();
  expect(screen.getByRole('link', { name: 'Review' })).toHaveAttribute('href', '/subjects/study');
  expect(screen.getByRole('link', { name: /اللغة العربية.*One to review/ })).toBeInTheDocument();
  await act(() => router.navigate('/subjects/lib-ar'));
  expect(await screen.findByRole('link', { name: 'Cards · 1' })).toHaveAttribute('href', '/subjects/lib-ar/cards');
  await act(() => router.navigate('/subjects/lib-ar/lessons/ar-poem'));
  expect(await screen.findByRole('link', { name: /Practise 4 cards.*1 due now/ })).toHaveAttribute('href', LESSON);
  await act(() => router.navigate('/home'));
  expect(await screen.findByText('1 to review')).toBeInTheDocument();
});

test('a lesson’s cards are turned, rated, and the missed ones practised again', async () => {
  const router = open(LESSON);
  expect(await screen.findByText('Card 1 of 4')).toBeInTheDocument();
  expect(screen.queryByText('جمع عزيمة، وهي الإرادة القوية.')).toBeNull();
  await user.click(screen.getByText('ما معنى «العزائم»؟'));
  expect(await screen.findByText('جمع عزيمة، وهي الإرادة القوية.')).toBeInTheDocument();
  expect(screen.queryByRole('button', { name: /^Good/ })).toBeNull();
  await press('Use buttons');
  expect(screen.getByRole('button', { name: /Again.*10 min/ })).toBeInTheDocument();
  await press(/Easy.*4 days/);
  expect(await screen.findByText('Card 2 of 4')).toBeInTheDocument();
  expect((await kept('card')).ac1).toMatchObject({ interval: 4, rev: 1 });
  for (const grade of [/^Again/, /^Good/, /^Hard/]) { await press('Show answer'); await press('Use buttons'); await press(grade); }
  expect(await screen.findByText('Lesson cards complete')).toBeInTheDocument();
  expect(screen.getByText('2 cards rated Good or Easy')).toBeInTheDocument();
  expect(screen.getByText('2 cards rated Again or Hard')).toBeInTheDocument();
  expect(screen.getByText('Next review for this lesson: 10 min')).toBeInTheDocument();
  expect(screen.getByRole('link', { name: 'الأبيات' })).toHaveAttribute('href', '/subjects/lib-ar/lessons/ar-poem?part=poem');
  const before = await kept('card');
  await press('Repeat the missed ones');
  expect(await screen.findByText('Card 1 of 2')).toBeInTheDocument();
  await press('Show answer');
  expect(screen.getByText('Practice pass: ratings here do not change the review dates.')).toBeInTheDocument();
  await press('Use buttons'); await press(/^Good/);
  await waitFor(() => expect(screen.getByText('Card 2 of 2')).toBeInTheDocument());
  expect(await kept('card')).toEqual(before);
  // Leaving in the middle and coming back goes on from the same card.
  await act(() => router.navigate('/subjects'));
  await act(() => router.navigate(LESSON));
  expect(await screen.findByText('Card 2 of 2')).toBeInTheDocument();
});

test('with a mouse the rating buttons are there from the start', async () => {
  vi.restoreAllMocks();
  open(LESSON);
  await press('Show answer');
  await press(/^Good/);
  expect(await screen.findByText('Card 2 of 4')).toBeInTheDocument();
});

test('a swipe rates the turned card, and a short one does not', async () => {
  open(LESSON);
  await screen.findByText('Card 1 of 4');
  const deck = document.querySelector('.deck-card');
  const swipe = (x, y) => { for (const [type, clientX, clientY] of [['pointerDown', 200, 200], ['pointerMove', 200 + x / 2, 200 + y / 2], ['pointerMove', 200 + x, 200 + y], ['pointerUp', 200 + x, 200 + y]]) fireEvent(document.querySelector('.deck-card'), Object.assign(new MouseEvent(type.toLowerCase(), { bubbles: true, clientX, clientY, button: 0 }), { pointerId: 1, isPrimary: true })); };
  expect(deck).not.toBeNull();
  swipe(150, 0);
  expect(screen.getByText('Card 1 of 4')).toBeInTheDocument();
  await press('Show answer');
  swipe(60, 0);
  expect(screen.getByText('Card 1 of 4')).toBeInTheDocument();
  for (const [x, y] of [[-150, 10], [150, 10], [0, -150], [5, 150]]) { swipe(x, y); if (screen.queryByRole('button', { name: 'Show answer' })) await press('Show answer'); }
  expect(await screen.findByText('Lesson cards complete')).toBeInTheDocument();
  expect((await kept('round'))['lesson:ar-poem'].ratings.map((item) => item.grade)).toEqual(['again', 'good', 'easy', 'hard']);
});

test('studying a subject shows the hint, the answer, its sources, and sums up', async () => {
  await seed('card', { ac2: reviewed(6, 1), ac3: reviewed(6, 1), ac4: reviewed(6, 1) });
  const router = open('/subjects/lib-ar/study');
  expect(await screen.findByText('Card 1 of 1')).toBeInTheDocument();
  await press('Show hint');
  expect(screen.getByText('فكّر في كلمة «عزم».')).toBeInTheDocument();
  await press('Show answer');
  expect(screen.getByText('جمع عزيمة، وهي الإرادة القوية.')).toBeInTheDocument();
  expect(screen.getByText('Platform library')).toBeInTheDocument();
  expect(screen.getByRole('link', { name: 'Open lesson' })).toHaveAttribute('href', '/subjects/lib-ar/lessons/ar-poem?part=words');
  await press(/^Again/);
  expect(await screen.findByText('Session complete')).toBeInTheDocument();
  expect(screen.getByText('One card comes back in ten minutes')).toBeInTheDocument();
  await act(() => router.navigate('/subjects/lib-ar'));
  await act(() => router.navigate('/subjects/lib-ar/study'));
  expect(await screen.findByText('Nothing to study right now')).toBeInTheDocument();
  expect(screen.getByRole('link', { name: 'Manage cards' })).toHaveAttribute('href', '/subjects/lib-ar/cards');
});

test('studying all subjects goes from one book to the next, without a connection too', async () => {
  await seed('card', Object.fromEntries(['ac1', 'ac2', 'ac3'].map((id) => [id, reviewed(6, 1)])));
  const router = open('/subjects');
  await screen.findByText('3 new cards');
  setTransport(async () => { throw new TypeError('offline'); });
  await act(() => router.navigate('/subjects/study'));
  expect(await screen.findByText('Card 1 of 3')).toBeInTheDocument();
  expect(screen.getByText('ما الصورة البلاغية في البيت الثاني؟')).toBeInTheDocument();
  await press('Show answer'); await press(/^Good/);
  expect(await screen.findByText('ما قانون مقياس الرسم؟')).toBeInTheDocument();
  await press('Show answer'); await press(/^Good/);
  await press('Show answer'); await press(/^Good/);
  expect(await screen.findByText('3 cards reviewed')).toBeInTheDocument();
});

test('all the cards of a subject can be searched, filtered and opened', async () => {
  await seed('card', { ac1: reviewed(1, 2), ac2: reviewed(6, 1) });
  open('/subjects/lib-ar/cards');
  expect(await screen.findByText('4 cards')).toBeInTheDocument();
  expect(screen.getByText('Review in 5 days')).toBeInTheDocument();
  await press('Due');
  expect(screen.getByText('One card')).toBeInTheDocument();
  await press('New');
  expect(screen.getByText('2 cards')).toBeInTheDocument();
  await press('All');
  await user.type(screen.getByRole('searchbox'), 'سيف الدوله');
  expect(screen.getByText('One card')).toBeInTheDocument();
  await user.clear(screen.getByRole('searchbox'));
  await user.type(screen.getByRole('searchbox'), 'zzz');
  expect(screen.getByText('No matching cards')).toBeInTheDocument();
  await user.clear(screen.getByRole('searchbox'));
  await user.selectOptions(screen.getByLabelText('Knowledge kind'), 'vocabulary');
  await user.click(screen.getByRole('button', { name: /ما معنى «العزائم»/ }));
  const sheet = within(await screen.findByRole('dialog', { name: 'Card preview' }));
  expect(sheet.getByText('فكّر في كلمة «عزم».')).toBeInTheDocument();
  expect(sheet.getByText('جمع عزيمة، وهي الإرادة القوية.')).toBeInTheDocument();
});

test('a subject or lesson without cards says so', async () => {
  const router = open('/subjects/lib-his/cards');
  expect(await screen.findByText('Your school has not published cards for this subject yet.')).toBeInTheDocument();
  await act(() => router.navigate('/subjects/lib-his/lessons/his-nile/cards'));
  expect(await screen.findByText('This lesson has no cards yet')).toBeInTheDocument();
});
