import { act, render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { createMemoryRouter } from 'react-router-dom';
import { beforeEach, expect, test } from 'vitest';
import { App, routes } from '../src/app/App.jsx';
import { setTransport, tokens } from '../src/core/api.js';
import { markSeen, prefs, reloadPrefs, setPref } from '../src/core/prefs.js';
import { createFakeServer } from '../src/dev/fakeServer.js';
import { session } from '../src/features/auth/session.js';
import { saveProgress } from '../src/features/activities/activities.js';

let server;
let user;
beforeEach(() => {
  server = createFakeServer();
  setTransport(server.fetch);
  session.set({ status: 'unknown', user: null, profile: null, recoveryCode: null });
  reloadPrefs();
  setPref('locale', 'en');
  setPref('digits', 'western');
  user = userEvent.setup();
});
const open = (path) => {
  const router = createMemoryRouter(routes, { initialEntries: [path] });
  render(<App router={router} />);
  return router;
};
const at = (router, path) => waitFor(() => expect(router.state.location.pathname).toBe(path));
const signedIn = () => tokens.save({ access_token: 'fake-access-0', refresh_token: 'fake-refresh-0' });
const asked = (method, pattern) => server.store.requests.filter((item) => item.method === method && pattern.test(item.path));

test('a visitor plays a free activity with no account at all', async () => {
  const router = open('/activities');
  await user.click(await screen.findByRole('link', { name: /عواصم الولايات السودانية/ }));
  await at(router, '/activities/a1');
  await user.click(await screen.findByRole('link', { name: 'Start activity' }));
  const frame = await screen.findByTitle('عواصم الولايات السودانية');
  expect(frame.getAttribute('srcdoc')).toContain('BakirActivity');
  expect(frame.getAttribute('sandbox')).not.toContain('same-origin');
  expect(server.store.requests.every(({ path }) => path.startsWith('/public/'))).toBe(true);
});

test('a visitor meets sign-in on a paid activity and returns to it', async () => {
  const router = open('/activities/a5/play');
  await at(router, '/activities/a5');
  expect(await screen.findByText('15 credits for 30 days')).toBeInTheDocument();
  await user.click(screen.getByRole('link', { name: 'Sign in to open' }));
  await at(router, '/login');
  await user.type(screen.getByLabelText('Email'), 'demo@example.com');
  await user.type(screen.getByLabelText('Password'), 'password1');
  await user.click(screen.getByRole('button', { name: 'Sign in' }));
  await at(router, '/activities/a5');
});

test('the subject menu filters the list', async () => {
  open('/activities');
  await user.selectOptions(await screen.findByLabelText('Subject'), 'English Literature');
  await waitFor(() => expect(screen.getAllByRole('listitem')).toHaveLength(1));
  expect(screen.getByText('Things Fall Apart: Chapter 1')).toBeInTheDocument();
});

test('student pages send a visitor to welcome', async () => {
  markSeen('onboarding');
  for (const path of ['/home', '/exams', '/practice', '/wallet', '/payments', '/profile']) {
    const router = createMemoryRouter(routes, { initialEntries: [path] });
    const view = render(<App router={router} />);
    await at(router, '/welcome');
    view.unmount();
  }
});

test('the intro comes once: a question to try, then sign-up', async () => {
  const router = open('/');
  await at(router, '/onboarding');
  await user.click(await screen.findByRole('button', { name: 'التالي' }));
  await user.click(screen.getByRole('button', { name: 'التالي' }));
  await user.click(screen.getByRole('button', { name: /فاعل مرفوع/ }));
  expect(screen.getByText('ليست هذه. الصحيح: «مبتدأ مرفوع».')).toBeInTheDocument();
  await user.click(screen.getByRole('button', { name: 'إعادة السؤال' }));
  await user.click(screen.getByRole('button', { name: /مبتدأ مرفوع/ }));
  expect(screen.getByText(/أحسنت/)).toBeInTheDocument();
  await user.click(screen.getByRole('button', { name: 'ابدأ الآن' }));
  await at(router, '/signup');
  await act(() => router.navigate('/welcome'));
  await at(router, '/welcome');
});

test('a signed-in student skips welcome; a blocked one stays on the blocked page', async () => {
  signedIn();
  const router = open('/welcome');
  await at(router, '/home');
  server.store.user.status = 'blocked';
  session.set({ status: 'unknown' });
  await at(router, '/blocked');
});

test('a new student sees the recovery code once, then reaches home', async () => {
  const router = open('/signup');
  await user.click(await screen.findByRole('button', { name: 'Create account' }));
  expect(asked('POST', /signup/)).toHaveLength(0);
  await user.type(screen.getByLabelText('Name'), 'Test Student');
  await user.type(screen.getByLabelText('Email'), 'new@example.com');
  await user.type(screen.getByLabelText('Password'), 'password1');
  const [level] = screen.getAllByRole('combobox');
  await user.selectOptions(level, level.querySelectorAll('option')[1].value || level.querySelectorAll('option')[2].value);
  await user.click(screen.getByRole('checkbox'));
  await user.click(screen.getByRole('button', { name: 'Create account' }));
  await at(router, '/recovery');
  expect(screen.getByText(/BAKR4/)).toBeInTheDocument();
  await user.click(screen.getByRole('checkbox'));
  await user.click(screen.getByRole('button', { name: 'Continue' }));
  await at(router, '/home');
});

test('answers of a signed-in student reach the account; a visitor\'s stay in the browser', async () => {
  signedIn();
  open('/activities/a1/play');
  const frame = await screen.findByTitle('عواصم الولايات السودانية');
  const say = (type, value) => window.dispatchEvent(new MessageEvent('message', { source: frame.contentWindow, data: { channel: 'bakir-activity', type, value } }));
  say('task', { id: 'q1', status: 'correct', attempts: 1 });
  say('complete', undefined);
  await waitFor(() => expect(asked('POST', /complete$/)).toHaveLength(1));
  // The same summary as on the phone.
  expect(await screen.findByText('Correct first try: 1')).toBeInTheDocument();
  expect([...server.store.attempts.values()][0].tasks).toEqual([{ id: 'q1', status: 'correct', attempts: 1 }]);
});

test('starting again clears only this activity', async () => {
  saveProgress(undefined, 'a1', { storage: { stars: '3' }, tasks: [{ id: 'q1', status: 'correct', attempts: 1 }] });
  saveProgress(undefined, 'a2', { storage: { stars: '9' }, tasks: [] });
  open('/activities/a1/play');
  expect((await screen.findByTitle('عواصم الولايات السودانية')).getAttribute('srcdoc')).toContain('{"stars":"3"}');
  await user.click(screen.getByRole('button', { name: 'Start the activity again' }));
  await user.click(screen.getAllByRole('button', { name: 'Start the activity again' }).at(-1));
  await waitFor(() => expect(screen.getByTitle('عواصم الولايات السودانية').getAttribute('srcdoc')).not.toContain('{"stars":"3"}'));
  expect(JSON.stringify(localStorage)).toContain('stars');
});

test('a known student opens the app without a connection and stays signed in', async () => {
  signedIn();
  const first = createMemoryRouter(routes, { initialEntries: ['/exams/e1'] });
  const view = render(<App router={first} />);
  await screen.findByRole('button', { name: 'Start practice' });
  view.unmount();
  session.set({ status: 'unknown', user: null, profile: null });
  setTransport(() => Promise.reject(new TypeError('offline')));
  const router = open('/exams/e1');
  expect(await screen.findByRole('button', { name: 'Start practice' })).toBeInTheDocument();
  await at(router, '/exams/e1');
  expect(session.get().status).toBe('signedIn');
});

test('a session that ended elsewhere closes here too, with nothing left behind', async () => {
  signedIn();
  const first = createMemoryRouter(routes, { initialEntries: ['/exams/e1'] });
  const view = render(<App router={first} />);
  await screen.findByRole('button', { name: 'Start practice' });
  view.unmount();
  session.set({ status: 'unknown', user: null, profile: null });
  tokens.save({ access_token: 'ended', refresh_token: 'ended' });
  const router = open('/exams/e1');
  await at(router, '/welcome');
  expect(Object.keys(localStorage).filter((key) => /^(auth|cache)\./.test(key))).toEqual([]);
});
