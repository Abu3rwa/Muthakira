import { act, fireEvent, render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { createMemoryRouter } from 'react-router-dom';
import { beforeEach, expect, test } from 'vitest';
import { App, routes } from '../src/app/App.jsx';
import { setTransport, tokens } from '../src/core/api.js';
import { reloadPrefs, setPref } from '../src/core/prefs.js';
import { storage } from '../src/core/storage.js';
import { createFakeServer } from '../src/dev/fakeServer.js';
import { session } from '../src/features/auth/session.js';
import { splitTable } from '../src/features/exams/exams.js';
import { creditOf, hasAnswer, matrixSize, splitBlanks, tidyAnswer, truthRow } from '../src/features/practice/answers.js';
import { questions } from '../src/dev/fakePaper.js';

let server;
let user;
let offline;
beforeEach(() => {
  server = createFakeServer();
  offline = false;
  setTransport((...call) => (offline ? Promise.reject(new TypeError('offline')) : server.fetch(...call)));
  session.set({ status: 'unknown', user: null, profile: null, recoveryCode: null });
  reloadPrefs();
  setPref('locale', 'en');
  setPref('digits', 'western');
  tokens.save({ access_token: 'fake-access-0', refresh_token: 'fake-refresh-0' });
  window.scrollTo = () => {};
  Element.prototype.scrollIntoView = () => {};
  user = userEvent.setup();
});
const open = (path) => {
  const router = createMemoryRouter(routes, { initialEntries: [path] });
  const view = render(<App router={router} />);
  return Object.assign(router, view);
};
const asked = (method, pattern) => server.store.requests.filter((item) => item.method === method && pattern.test(item.path));
const answerable = questions.filter((item) => !item.is_container);
const at = (path) => answerable.findIndex((item) => item.path === path);
/** Opens practice on one question of the sample paper. */
async function practise(path) {
  await server.fetch('/api/v1/practice/attempts', { method: 'POST', body: JSON.stringify({ examId: 'e1' }), headers: { Authorization: 'Bearer fake-access-0' } });
  const router = open(`/practice/session/p1?question=${at(path)}`);
  await screen.findByText(new RegExp(`^Question ${at(path) + 1} of`));
  return router;
}
const check = () => user.click(screen.getByRole('button', { name: 'Check answer' }));
const sentAnswer = () => asked('POST', /answers$/).at(-1).body.answer;

test('practice starts from the paper, checks an answer, explains it, and moves on', async () => {
  const router = open('/exams/e1');
  await user.click(await screen.findByRole('button', { name: 'Start practice' }));
  // The two choices come before the first question; AI marking is off until asked for.
  expect(await screen.findByText('Before you start')).toBeInTheDocument();
  expect(screen.getByRole('switch', { name: /automatic/i })).not.toBeChecked();
  await user.click(screen.getByRole('button', { name: 'Start practice' }));
  expect(await screen.findByText(`Question 1 of ${answerable.length}`)).toBeInTheDocument();
  expect(screen.getByRole('button', { name: 'Check answer' })).toBeDisabled();
  await user.click(screen.getByRole('radio', { name: /مدني/ }));
  await check();
  expect(await screen.findByText('Not correct')).toBeInTheDocument();
  expect(screen.getByText('يلتقيان في المقرن بالخرطوم.')).toBeInTheDocument();
  expect(screen.getByRole('radio', { name: /مدني/ })).toBeDisabled();
  await user.click(screen.getByRole('button', { name: 'Try again' }));
  await user.click(screen.getByRole('radio', { name: /الخرطوم/ }));
  await check();
  expect(await screen.findByText('Correct')).toBeInTheDocument();
  expect(screen.queryByRole('button', { name: 'Try again' })).toBeNull();
  await user.click(screen.getByRole('button', { name: 'Next question' }));
  expect(router.state.location.search).toBe('?question=1');
});

test.each([
  ['1.2', () => user.click(screen.getByRole('radio', { name: 'False' })), false],
  ['1.10', async () => { await user.click(screen.getByRole('checkbox', { name: /الأزرق/ })); await user.click(screen.getByRole('checkbox', { name: /عطبرة/ })); }, ['أ', 'ب']],
  ['2.1', async () => { await user.type(screen.getByLabelText('Your answer 1'), 'الخرطوم '); await user.type(screen.getByLabelText('Your answer 2'), 'النيل'); }, ['الخرطوم', 'النيل']],
  ['2.2.b', () => user.click(screen.getByRole('radio', { name: /البحر الأحمر/ })), 'ب'],
  ['2.3', () => user.click(screen.getAllByRole('button', { name: 'Move down' })[0]), ['ب', 'أ', 'ج']],
  ['3.1', () => user.type(screen.getByLabelText('Your answer'), '٣٠ cm'), '٣٠'],
  ['3.2', () => user.type(screen.getByLabelText('Your answer'), '(x-3)(x+3)'), '(x-3)(x+3)'],
  ['3.3', async () => { for (const [cell, value] of [['Row 1, column 1', '1'], ['Row 1, column 2', '0'], ['Row 2, column 1', '0'], ['Row 2, column 2', '1']]) await user.type(screen.getByLabelText(cell), value); }, [['1', '0'], ['0', '1']]],
  ['3.4', async () => { for (const [row, value] of [['0 0', 'True'], ['0 1', 'False'], ['1 0', 'False'], ['1 1', 'False']]) await user.click(screen.getByRole('button', { name: `${row}: ${value}` })); }, ['1', '0', '0', '0']],
  ['3.5', () => user.type(screen.getByLabelText('Row 2, column 1'), 'نهر النيل'), { 2.1: 'نهر النيل' }],
  ['4.1', () => user.type(screen.getByLabelText('Your answer'), 'مصدر مياه دائم'), 'مصدر مياه دائم'],
])('question %s sends the shape the server marks', async (path, write, expected) => {
  await practise(path);
  await write();
  await check();
  await waitFor(() => expect(asked('POST', /answers$/)).toHaveLength(1));
  expect(sentAnswer()).toEqual(expected);
});

test('an ordering question can be checked as it stands, and dragged', async () => {
  await practise('2.3');
  expect(screen.getByRole('button', { name: 'Check answer' })).toBeEnabled();
  const rows = () => screen.getAllByRole('listitem').filter((row) => row.className.includes('order-row'));
  rows().forEach((row, index) => { row.parentElement.children[index].getBoundingClientRect = () => ({ top: index * 60, height: 60 }); });
  Element.prototype.getBoundingClientRect = function box() { const index = [...(this.parentElement?.children ?? [])].indexOf(this); return { top: index * 60, height: 60 }; };
  fireEvent.pointerDown(rows()[0].querySelector('.drag-handle'));
  for (const clientY of [80, 100, 160]) fireEvent(window, Object.assign(new Event('pointermove'), { clientY }));
  fireEvent(window, new Event('pointerup'));
  await check();
  await waitFor(() => expect(sentAnswer()).toEqual(['ب', 'ج', 'أ']));
  expect(await screen.findByText('Correct')).toBeInTheDocument();
});

test('what the student typed is still there after a reload', async () => {
  const router = await practise('4.2');
  await user.type(screen.getByLabelText('Your answer'), 'مدينتي');
  expect(screen.getByText('Saved on this device')).toBeInTheDocument();
  router.unmount();
  open(`/practice/session/p1?question=${at('4.2')}`);
  expect(await screen.findByLabelText('Your answer')).toHaveValue('مدينتي');
});

test('an answer written offline is kept, sent once the connection is back, and marked', async () => {
  await practise('1.2');
  offline = true;
  await user.click(screen.getByRole('radio', { name: 'False' }));
  await check();
  expect(await screen.findByText('Waiting to send')).toBeInTheDocument();
  expect(server.store.marks.size).toBe(0);
  offline = false;
  act(() => { window.dispatchEvent(new Event('online')); });
  expect(await screen.findByText('Correct')).toBeInTheDocument();
  expect(asked('POST', /answers$/)).toHaveLength(1);
  expect(screen.queryByText('Waiting to send')).toBeNull();
});

test('the student marks a diacritics answer against the model', async () => {
  await practise('4.3');
  await user.type(screen.getByLabelText('Your answer'), 'كَتَبَ');
  await check();
  expect(await screen.findByText('كَتَبَ الطَّالِبُ الدَّرْسَ')).toBeInTheDocument();
  await user.click(screen.getByRole('button', { name: 'Partly right' }));
  expect(await screen.findByText(/Partly correct/)).toBeInTheDocument();
  expect(asked('POST', /self-mark/).at(-1).body).toEqual({ awarded_marks: 1 });
});

test('AI marking shows its price, charges once, and only after a yes', async () => {
  await practise('4.1');
  await user.type(screen.getByLabelText('Your answer'), 'مصدر مياه');
  await check();
  await user.click(await screen.findByRole('button', { name: 'AI marking' }));
  const dialog = within(screen.getByRole('dialog'));
  expect(dialog.getByText('This costs 2 credits.')).toBeInTheDocument();
  expect(asked('POST', /ai-grade/)).toHaveLength(0);
  await user.click(dialog.getByRole('button', { name: 'AI marking' }));
  expect(await screen.findByText('إجابة واضحة. اربطها بقلة الأمطار.')).toBeInTheDocument();
  expect(screen.getByText('Charged 2 credits for marking.')).toBeInTheDocument();
  expect(asked('POST', /ai-grade/)).toHaveLength(1);
  expect(server.store.wallet.available).toBe(22);
});

test('a lost reply from AI marking is read back, not paid for again', async () => {
  await practise('4.1');
  await user.type(screen.getByLabelText('Your answer'), 'مصدر مياه');
  await check();
  await user.click(await screen.findByRole('button', { name: 'AI marking' }));
  const record = [...server.store.marks.values()][0];
  Object.assign(record, { marking_status: 'marked', awarded_marks: 5, correct: true, ai_feedback: 'ممتاز' });
  await user.click(within(screen.getByRole('dialog')).getByRole('button', { name: 'AI marking' }));
  expect(await screen.findByText('ممتاز')).toBeInTheDocument();
  expect(screen.getByText('Correct')).toBeInTheDocument();
  expect(server.store.wallet.available).toBe(24);
});

test('with too few credits AI marking points to the packages, and when off it says so', async () => {
  server.store.wallet.available = 1;
  const router = await practise('4.1');
  await user.type(screen.getByLabelText('Your answer'), 'مصدر مياه');
  await check();
  await user.click(await screen.findByRole('button', { name: 'AI marking' }));
  await user.click(within(screen.getByRole('dialog')).getByRole('button', { name: 'AI marking' }));
  expect(await screen.findByRole('link', { name: 'Add credits' })).toHaveAttribute('href', '/packages');
  router.unmount();
  server.store.aiPrice = 0;
  open(`/practice/session/p1?question=${at('4.1')}`);
  expect(await screen.findByText('AI tools are not available right now.')).toBeInTheDocument();
  expect(screen.queryByRole('button', { name: 'AI marking' })).toBeNull();
});

test('automatic AI marking asks first, and model answers can be hidden', async () => {
  await practise('1.1');
  await user.click(screen.getByRole('button', { name: 'Session options' }));
  await user.click(await screen.findByRole('switch', { name: /Automatic AI marking/ }));
  expect(asked('PATCH', /ai-marking$/)).toHaveLength(0);
  await user.click(within(screen.getAllByRole('dialog').at(-1)).getByRole('button', { name: 'Automatic AI marking' }));
  await waitFor(() => expect(asked('PATCH', /ai-marking$/).map((item) => item.body)).toEqual([{ aiMarking: true }]));
  await waitFor(() => expect(screen.getByRole('switch', { name: /Automatic AI marking/ })).toBeChecked());
  const before = asked('PATCH', /model-answer$/).length;
  await user.click(screen.getByRole('switch', { name: /model answer/i }));
  await waitFor(() => expect(asked('PATCH', /model-answer$/)).toHaveLength(before + 1));
});

test('the map jumps, a report is sent, and finishing leads to the result', async () => {
  const router = await practise('1.1');
  await user.click(screen.getByRole('radio', { name: /الخرطوم/ }));
  await check();
  await screen.findByText('Correct');
  await user.click(screen.getByRole('button', { name: 'More' }));
  await user.click(screen.getByRole('menuitem', { name: 'Report a question' }));
  const report = within(screen.getByRole('dialog'));
  await user.click(report.getByRole('radio', { name: 'A typo in the text' }));
  await user.type(report.getByRole('textbox'), 'abc');
  await user.click(report.getByRole('button', { name: 'Report a question' }));
  expect(server.store.reports).toHaveLength(0);
  await user.clear(report.getByRole('textbox'));
  await user.click(report.getByRole('button', { name: 'Report a question' }));
  await waitFor(() => expect(server.store.reports).toEqual([{ id: 'q1.1', code: 'typo', reason: 'A typo in the text' }]));

  await user.click(screen.getByRole('button', { name: 'Question map' }));
  expect(within(screen.getByRole('dialog')).getByRole('button', { name: 'Question 1, Answered' })).toBeInTheDocument();
  await user.click(within(screen.getByRole('dialog')).getByRole('button', { name: 'Finish practice' }));
  await user.click(within(await screen.findByRole('dialog', { name: 'Finish this practice session?' })).getByRole('button', { name: 'Finish practice' }));
  await waitFor(() => expect(router.state.location.pathname).toBe('/practice/session/p1/result'));
  expect(await screen.findByText('Final result')).toBeInTheDocument();
  expect(screen.getByText('ب. الخرطوم')).toBeInTheDocument();
  expect(screen.getAllByText('No answer')).toHaveLength(answerable.length - 1);
  // A finished practice opens on its result, never as an open one.
  await act(() => router.navigate('/practice/session/p1'));
  await waitFor(() => expect(router.state.location.pathname).toBe('/practice/session/p1/result'));
});

test('adaptive practice asks one question at a time until none are left', async () => {
  const router = open('/practice');
  await user.click(await screen.findByRole('link', { name: /Adaptive practice/ }));
  await user.click((await screen.findAllByRole('button', { name: /الجغرافيا/ })).at(-1));
  await waitFor(() => expect(router.state.location.pathname).toBe('/practice/adaptive/p1'));
  await user.click(await screen.findByRole('radio', { name: /الخرطوم/ }));
  await check();
  expect(await screen.findByText('Correct')).toBeInTheDocument();
  await user.click(screen.getByRole('button', { name: 'Next question' }));
  expect(await screen.findByText('يجري النيل من الشمال إلى الجنوب.')).toBeInTheDocument();
  expect(screen.getByText('Answered 1')).toBeInTheDocument();
  router.unmount();
  for (const item of answerable) server.store.marks.set(item.id, { id: item.id, attempt_id: 'p1', question_id: item.id, marking_status: 'marked', awarded_marks: 0 });
  open('/practice/adaptive/p1');
  expect(await screen.findByText('You answered every available question in this paper.')).toBeInTheDocument();
});

test('the practice tab lists opened papers and says when one could not load', async () => {
  server.store.unlocked.add('e2').add('gone');
  open('/practice');
  expect(await screen.findByRole('link', { name: /التاريخ/ })).toHaveAttribute('href', '/exams/e2');
  expect(screen.getByText('One paper could not load')).toBeInTheDocument();
});

test('a full browser drops saved papers before it loses a student\'s answers', () => {
  const real = Storage.prototype.setItem;
  localStorage.setItem('cache.u1.exams.detail.e1', 'x');
  localStorage.setItem('cache.u1.practice.drafts.p1', 'mine');
  Storage.prototype.setItem = function set(key, value) {
    if (localStorage.getItem('cache.u1.exams.detail.e1')) throw new DOMException('full', 'QuotaExceededError');
    return real.call(this, key, value);
  };
  try { storage.set('cache.u1.practice.queue', '[1]'); } finally { Storage.prototype.setItem = real; }
  expect(localStorage.getItem('cache.u1.practice.queue')).toBe('[1]');
  expect(localStorage.getItem('cache.u1.practice.drafts.p1')).toBe('mine');
});

test('small rules: what counts as an answer, credit, blanks, grids', () => {
  expect([[' '], { a: '' }, [null, null], '', null].some(hasAnswer)).toBe(false);
  expect([false, 0, ['', 'x'], { a: '1' }, [null, '0']].every(hasAnswer)).toBe(true);
  expect(tidyAnswer([' a ', ''])).toEqual(['a', '']);
  expect(tidyAnswer({ 1.1: ' a ', 1.2: ' ' })).toEqual({ 1.1: 'a' });
  expect(['marked', 'marked', 'marked', 'pending_ai'].map((marking_status, index) => creditOf({ marking_status, awarded_marks: [2, 1, 0, null][index] }, 2))).toEqual(['full', 'partial', 'zero', 'pending']);
  expect(splitBlanks('أ ____ ب ..... ج … د')).toHaveLength(4);
  expect(matrixSize(['٢×٣'])).toEqual({ rows: 2, columns: 3 });
  expect(matrixSize(['A', 'B'])).toBeNull();
  expect([0, 1, 2, 3].map((row) => truthRow(2, row).join(''))).toEqual(['00', '01', '10', '11']);
  expect(splitTable('Fill:\na | b\n1 |')).toEqual({ words: 'Fill:', table: { headers: ['a', 'b'], rows: [['1', '']] } });
});
