import { act, cleanup, render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { createMemoryRouter } from 'react-router-dom';
import { beforeEach, expect, test, vi } from 'vitest';
import { App, routes } from '../src/app/App.jsx';
import { setTransport, tokens } from '../src/core/api.js';
import { db } from '../src/core/idb.js';
import { reloadPrefs, setPref } from '../src/core/prefs.js';
import { createFakeServer } from '../src/dev/fakeServer.js';
import { session } from '../src/features/auth/session.js';
import { reviewItems } from '../src/features/exercises/exercises.js';

let server;
let user;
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
  Element.prototype.scrollIntoView = vi.fn();
  window.scrollTo = vi.fn();
});
const HOME = '/subjects/lib-ar/lessons/ar-poem';
const open = (path = `${HOME}/exercises`) => { const router = createMemoryRouter(routes, { initialEntries: [path] }); render(<App router={router} />); return router; };
const press = async (name) => user.click(await screen.findByRole('button', { name }));
const next = () => press('Next question');

/** Answers all five: the first right, the second wrong, the blank filled, two open ones written. */
async function answerAll() {
  await user.click(await screen.findByRole('radio', { name: /المتنبي/ }));
  await press('Send');
  await screen.findByText('Correct');
  await next();
  await user.click(await screen.findByRole('radio', { name: 'False' }));
  await press('Send');
  await screen.findByText('Not correct');
  await next();
  await user.type(await screen.findByRole('textbox'), 'العزم');
  await press('Send');
  await screen.findByText('Correct');
  await next();
  await user.type(await screen.findByRole('textbox'), 'الأفعال الكريمة');
  await press('Send');
  await screen.findByText('Will be marked when you finish the exercises.');
  await next();
  await user.type(await screen.findByRole('textbox'), 'موقف من حياتي');
  await press('Send');
  await screen.findByText('Will be marked when you finish the exercises.');
}

test('a lesson leads to its exercises, only with a connection', async () => {
  open(HOME);
  const way = await screen.findByRole('link', { name: /Practise this lesson.*5 exercises/ });
  act(() => { vi.spyOn(navigator, 'onLine', 'get').mockReturnValue(false); window.dispatchEvent(new Event('offline')); });
  expect(screen.queryByRole('link', { name: /Practise this lesson/ })).toBeNull();
  expect(screen.getByText('You need a connection to open the exercises.')).toBeInTheDocument();
  act(() => { navigator.onLine; vi.restoreAllMocks(); window.dispatchEvent(new Event('online')); });
  Element.prototype.scrollIntoView = vi.fn();
  window.scrollTo = vi.fn();
  expect(way).toBeDefined();
  await user.click(screen.getByRole('link', { name: /Practise this lesson/ }));
  expect(await screen.findByText('Question 1 of 5')).toBeInTheDocument();
  expect(screen.getByRole('heading', { level: 1, name: /قصيدة العزم/ })).toBeInTheDocument();
});

test('a sent answer is marked, locked, and can be written again', async () => {
  open();
  await press('Send');
  expect(await screen.findByText('Write your answer first')).toBeInTheDocument();
  await user.click(await screen.findByRole('radio', { name: /البحتري/ }));
  await press('Send');
  const verdict = (await screen.findByText('Not correct')).closest('section');
  expect(within(verdict).getByText('أ. المتنبي')).toBeInTheDocument();
  expect(within(verdict).getByText(/سيف الدولة/)).toBeInTheDocument();
  expect(screen.getByText('ج. البحتري')).toBeInTheDocument();
  await press('Try again');
  await user.click(await screen.findByRole('radio', { name: /المتنبي/ }));
  await press('Send');
  expect(await screen.findByText('Correct')).toBeInTheDocument();
  // Coming back goes on from the first exercise without an answer.
  cleanup();
  open();
  expect(await screen.findByText('Question 2 of 5')).toBeInTheDocument();
});

test('what is typed but not sent is still there after leaving', async () => {
  open('/subjects/lib-ar/lessons/ar-poem/exercises');
  await screen.findByText('Question 1 of 5');
  for (let step = 0; step < 3; step += 1) await next();
  await user.type(await screen.findByRole('textbox'), 'نصف جواب');
  cleanup();
  open();
  await screen.findByText('Question 1 of 5');
  for (let step = 0; step < 3; step += 1) await next();
  expect(await screen.findByRole('textbox')).toHaveValue('نصف جواب');
});

test('without checking, the open answers wait and nothing is charged', async () => {
  open();
  await answerAll();
  await press('Finish session');
  expect(await screen.findByText('Provisional result')).toBeInTheDocument();
  expect(screen.getByText(/^3 of 10 .*30%$/, { selector: '.sr-only' })).toBeInTheDocument();
  expect(screen.getByRole('button', { name: 'Marking 2' })).toBeInTheDocument();
  expect(screen.queryByRole('button', { name: 'Retry marking' })).toBeNull();
  expect(screen.queryByText(/credits/)).toBeNull();
  expect(server.store.wallet.available).toBe(24);
});

test('with checking on, the open answers are marked together for one price', async () => {
  const router = open();
  await screen.findByText('Question 1 of 5');
  await press('Checking settings: Off');
  const sheet = await screen.findByRole('dialog');
  expect(within(sheet).getByText(/when you finish the session, for 3 credits/)).toBeInTheDocument();
  await user.click(within(sheet).getByRole('switch'));
  await screen.findByRole('button', { name: 'Checking settings: On' });
  await answerAll();
  vi.useFakeTimers({ shouldAdvanceTime: true });
  await press('Finish session');
  await waitFor(() => expect(router.state.location.pathname).toBe(`${HOME}/exercises/result/x1`));
  expect(await screen.findByText('Marking open answers: 0 of 2')).toBeInTheDocument();
  expect(screen.getByText('3 objective questions were marked instantly.')).toBeInTheDocument();
  await act(() => vi.advanceTimersByTimeAsync(3100));
  vi.useRealTimers();
  expect(await screen.findByText('Final result')).toBeInTheDocument();
  expect(screen.getByText(/^7 of 10 .*70%$/, { selector: '.sr-only' })).toBeInTheDocument();
  expect(screen.getByText('Marked 2 open answers in one batch · 3 credits')).toBeInTheDocument();
  expect(server.store.wallet.available).toBe(21);
  // Only what was partly right.
  await press('Partial 2');
  const cards = screen.getAllByRole('article');
  expect(cards).toHaveLength(2);
  expect(within(cards[0]).getByText('مثال يوضّحه')).toBeInTheDocument();
  expect(within(cards[0]).getByText('Marked by AI')).toBeInTheDocument();
  await user.click(within(cards[0]).getByRole('button', { name: 'Report a wrong grade' }));
  const dialog = await screen.findByRole('dialog');
  expect(within(dialog).getByRole('button', { name: 'Confirm' })).toBeDisabled();
  await user.type(within(dialog).getByRole('textbox'), 'My answer says the same');
  await user.click(within(dialog).getByRole('button', { name: 'Confirm' }));
  expect(await screen.findByText(/Report sent/)).toBeInTheDocument();
  expect(server.store.gradeReports).toEqual([{ id: 'x1_ax4', reason: 'My answer says the same' }]);
  await press('New session');
  expect(await screen.findByText('Question 1 of 5')).toBeInTheDocument();
});

test('marking that broke off can be tried again without paying more', async () => {
  Object.assign(server.store, { checkFails: true, exerciseSteps: 0 });
  open();
  await screen.findByText('Question 1 of 5');
  await press('Checking settings: Off');
  await user.click(await screen.findByRole('switch'));
  await screen.findByRole('button', { name: 'Checking settings: On' });
  await answerAll();
  await press('Finish session');
  expect(await screen.findByText(/Nothing charged yet/)).toBeInTheDocument();
  expect(screen.getAllByText('Couldn\'t mark')).toHaveLength(2);
  server.store.checkFails = false;
  await user.click(screen.getAllByRole('button', { name: 'Retry marking' })[0]);
  expect(await screen.findByText('Final result')).toBeInTheDocument();
  expect(server.store.wallet.available).toBe(21);
});

test('a session that checks one answer at a time does so when it is sent', async () => {
  server.store.exerciseMode = 'per_answer';
  open();
  await screen.findByText('Question 1 of 5');
  await press('Checking settings: Off');
  await user.click(await screen.findByRole('switch'));
  await screen.findByRole('button', { name: 'Checking settings: On' });
  for (let step = 0; step < 3; step += 1) await next();
  await user.type(await screen.findByRole('textbox'), 'الأفعال الكريمة');
  await press('Send and check');
  expect(await screen.findByText('Partly correct — 1 of 2')).toBeInTheDocument();
  expect(await screen.findByText('إجابة واضحة. أضف مثالًا يوضّح المعنى.')).toBeInTheDocument();
  expect(server.store.wallet.available).toBe(21);
});

test('a lesson without exercises says so', async () => {
  open('/subjects/lib-ar/lessons/lib-ar-u0l2/exercises');
  expect(await screen.findByText('No exercises have been published for this lesson.')).toBeInTheDocument();
});

test('the review reads a choice in either alphabet', () => {
  const exercise = { id: '1', type: 'mcq', text: 'س', marks: 1, options: ['أحمر', 'أزرق'] };
  const view = { exercises: [exercise, { ...exercise, id: '2' }], answers: [{ id: 'a', exercise_id: '1', marking_status: 'marked', awarded_marks: 0, answer: 'ب', key: 'A' }] };
  const [first, second] = reviewItems(view, String);
  expect(first.choices).toEqual([{ text: 'أحمر', chosen: false, correct: true }, { text: 'أزرق', chosen: true, correct: false }]);
  expect(first.status).toBe('wrong');
  expect(second.status).toBe('blank');
});
