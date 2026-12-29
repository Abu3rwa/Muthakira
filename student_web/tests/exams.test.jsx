import { render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { createMemoryRouter } from 'react-router-dom';
import { beforeEach, expect, test } from 'vitest';
import { App, routes } from '../src/app/App.jsx';
import { setTransport, tokens } from '../src/core/api.js';
import { reloadPrefs, setPref } from '../src/core/prefs.js';
import { createFakeServer } from '../src/dev/fakeServer.js';
import { session } from '../src/features/auth/session.js';
import { comparePaths, flattenQuestions, keyLines, resumeIndex } from '../src/features/exams/exams.js';
import { figures, questions, stimuli } from '../src/dev/fakePaper.js';

let server;
let user;
beforeEach(() => {
  server = createFakeServer();
  setTransport(server.fetch);
  session.set({ status: 'unknown', user: null, profile: null, recoveryCode: null });
  reloadPrefs();
  setPref('locale', 'en');
  setPref('digits', 'western');
  tokens.save({ access_token: 'fake-access-0', refresh_token: 'fake-refresh-0' });
  Element.prototype.scrollIntoView = function scroll() { Element.last = this.id; };
  user = userEvent.setup();
});
const open = (path) => {
  const router = createMemoryRouter(routes, { initialEntries: [path] });
  render(<App router={router} />);
  return router;
};
const asked = (method, pattern) => server.store.requests.filter((item) => item.method === method && pattern.test(item.path));

test('the catalogue pages, filters, searches, and is as it was after coming back', async () => {
  const router = open('/exams');
  await user.click(await screen.findByRole('button', { name: 'Show more' }));
  await waitFor(() => expect(screen.getAllByRole('listitem')).toHaveLength(26));
  const calls = asked('GET', /^\/exams$/).length;
  await router.navigate('/exams/e1');
  await screen.findByRole('button', { name: 'Start practice' });
  await router.navigate(-1);
  await waitFor(() => expect(screen.getAllByRole('listitem')).toHaveLength(26));
  expect(asked('GET', /^\/exams$/)).toHaveLength(calls);

  const subjects = within(screen.getByRole('group', { name: 'Subject' }));
  await user.click(subjects.getByRole('button', { name: 'التاريخ' }));
  await waitFor(() => expect(screen.getAllByRole('listitem')).toHaveLength(1));
  await user.click(subjects.getAllByRole('button')[0]);
  await user.click(screen.getByRole('button', { name: 'Filters' }));
  const years = within(within(screen.getByRole('dialog')).getByRole('group', { name: 'Year' }));
  await user.click(years.getAllByRole('button')[0]);
  await user.click(screen.getByRole('button', { name: 'Apply' }));
  await waitFor(() => expect(asked('GET', /^\/exams$/).length).toBeGreaterThan(calls + 1));
  await user.click(await screen.findByRole('button', { name: /Remove filter/ }));
  await user.type(screen.getByRole('searchbox'), '٢٠٢٣');
  await waitFor(() => expect(screen.queryAllByRole('listitem').length).toBeLessThan(26));
});

test('unlocking charges once, after the student confirms, and opens the answers', async () => {
  open('/exams/e2');
  await user.click(await screen.findByRole('button', { name: 'Unlock for 10' }));
  expect(asked('POST', /unlock/)).toHaveLength(0);
  expect(screen.queryByRole('link', { name: /answer/i })).toBeNull();
  await user.click(within(screen.getByRole('dialog')).getByRole('button', { name: 'Unlock exam' }));
  expect(await screen.findByRole('button', { name: 'Start practice' })).toBeEnabled();
  expect(asked('POST', /unlock/)).toHaveLength(1);
  expect(server.store.wallet.available).toBe(14);
});

test('with too few credits the student is sent to top up, never charged', async () => {
  open('/exams/e4');
  await user.click(await screen.findByRole('button', { name: 'Unlock for 30' }));
  const dialog = within(screen.getByRole('dialog'));
  expect(await dialog.findByRole('link', { name: 'Top up' })).toHaveAttribute('href', '/packages');
  expect(dialog.queryByRole('button', { name: 'Unlock exam' })).toBeNull();
});

test('the paper shows each passage and heading once, and its drawings', async () => {
  open('/exams/e2/paper');
  expect(await screen.findAllByText(/يجري نهر النيل من الجنوب/)).toHaveLength(1);
  expect(screen.getAllByText('السؤال الأول: اقرأ النص ثم أجب')).toHaveLength(1);
  expect(screen.getByRole('img', { name: 'رسم مبسّط لالتقاء النيلين' })).toBeInTheDocument();
  expect(document.body.textContent).not.toContain('[[fig');
  // Answers stay out of a locked paper.
  expect(screen.queryByText('(x-3)(x+3)')).toBeNull();
  await user.click(screen.getByRole('button', { name: 'Paper contents' }));
  await user.click(screen.getByRole('button', { name: /3\.1/ }));
  await waitFor(() => expect(Element.last).toMatch(/^question-/));
});

test('a drawing can never run code', async () => {
  figures[0].content = '<svg viewBox="0 0 1 1" onload="window.hacked=1"><script>window.hacked=1</script><a href="javascript:1"><path d="M0 0"/></a></svg>';
  open('/exams/e2/paper');
  const image = await screen.findByRole('img', { name: 'رسم مبسّط لالتقاء النيلين' });
  const { innerHTML } = image.firstChild.shadowRoot;
  expect(innerHTML).toContain('<path');
  expect(innerHTML).not.toMatch(/onload|script/);
});

test('answer keys read as answers, whatever the question type', async () => {
  open('/exams/e1/keys');
  expect(await screen.findByText('ب. الخرطوم')).toBeInTheDocument();
  expect(screen.getByText('2. النيل / نهر النيل')).toBeInTheDocument();
  expect(screen.getByText('يذكر مصدر المياه الدائم')).toBeInTheDocument();
  expect(document.body.textContent).not.toContain('[object');
});

test('question order, borrowed choices and resume point', () => {
  expect(['1.10', '1.2', '1', '1.2.b', '1.2.a'].sort(comparePaths)).toEqual(['1', '1.2', '1.2.a', '1.2.b', '1.10']);
  const entries = flattenQuestions({ questions, stimuli });
  const item = entries.find(({ question }) => question.path === '2.2.b');
  expect(item.question.options).toEqual(['الجزيرة', 'البحر الأحمر']);
  expect(item.stimulus.id).toBe('s2');
  expect(resumeIndex(entries, new Set(['q1.1']))).toBe(1);
  expect(resumeIndex(entries, new Set(), 99)).toBe(entries.length - 1);
  expect(resumeIndex(entries, new Set(entries.map(({ question }) => question.id)))).toBe(0);
  expect(keyLines(['ب', 'أ'], { type: 'ordering', options: ['x', 'y'] })).toEqual(['1. y', '2. x']);
  expect(keyLines([[1, 0], [0, 1]], { type: 'matrix_input' })).toEqual(['1   0', '0   1']);
});
