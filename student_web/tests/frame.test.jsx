import { act, render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { createMemoryRouter } from 'react-router-dom';
import { afterEach, beforeEach, expect, test } from 'vitest';
import { App, routes } from '../src/app/App.jsx';
import { setTransport, tokens } from '../src/core/api.js';
import { prefs, reloadPrefs, setPref, watchPrefs } from '../src/core/prefs.js';
import { createFakeServer } from '../src/dev/fakeServer.js';
import { session } from '../src/features/auth/session.js';
import { streakOf } from '../src/features/home/progress.js';

let server;
let user;
const realMedia = window.matchMedia;
beforeEach(() => {
  server = createFakeServer();
  setTransport(server.fetch);
  session.set({ status: 'unknown', user: null, profile: null, recoveryCode: null });
  reloadPrefs();
  setPref('locale', 'en');
  setPref('digits', 'western');
  tokens.save({ access_token: 'fake-access-0', refresh_token: 'fake-refresh-0' });
  user = userEvent.setup();
});
afterEach(() => { window.matchMedia = realMedia; });
const open = (path) => {
  const router = createMemoryRouter(routes, { initialEntries: [path] });
  render(<App router={router} />);
  return router;
};
const onPhone = () => { window.matchMedia = (media) => ({ matches: false, media, addEventListener() {}, removeEventListener() {} }); };
const at = (router, path) => waitFor(() => expect(router.state.location.pathname).toBe(path));

test('on a phone the five tabs show and the menu slides in, travels and closes', async () => {
  onPhone();
  const router = open('/home');
  const menu = await screen.findByRole('button', { name: 'Menu' });
  const tabs = within(screen.getByRole('navigation'));
  expect(tabs.getAllByRole('link').map((link) => link.getAttribute('href'))).toEqual(['/home', '/subjects', '/exams', '/practice', '/wallet']);
  await user.click(menu);
  await user.click(within(screen.getByRole('dialog')).getByRole('link', { name: 'My payments' }));
  await at(router, '/payments');
  await waitFor(() => expect(screen.queryByRole('dialog')).toBeNull());
  // A page over the tabs hides them, as in the phone app.
  expect(screen.queryByRole('navigation')).toBeNull();
});

test('leaving asks first', async () => {
  const router = open('/home');
  await user.click(await screen.findByRole('button', { name: 'Sign out' }));
  expect(router.state.location.pathname).toBe('/home');
  await user.click(within(screen.getByRole('dialog')).getByRole('button', { name: 'Sign out' }));
  await waitFor(() => expect(session.get().status).toBe('signedOut'));
});

test('subjects stand on a shelf for each class, and a book opens', async () => {
  const router = open('/subjects');
  const book = await screen.findByRole('link', { name: /الرياضيات/ });
  expect(screen.getAllByRole('list').filter((list) => list.className.includes('shelf-grid'))).toHaveLength(2);
  await user.click(book);
  expect(await screen.findByRole('heading', { level: 2, name: 'الرياضيات' })).toBeInTheDocument();
  expect(router.state.location.pathname).toBe('/subjects/lib-math');
});

test('the shelf still shows when the server cannot be reached', async () => {
  const router = open('/subjects');
  await screen.findByRole('link', { name: /الرياضيات/ });
  setTransport(() => Promise.reject(new TypeError('offline')));
  await act(() => router.navigate('/exams'));
  await act(() => router.navigate('/subjects'));
  expect(await screen.findByRole('link', { name: /الرياضيات/ })).toBeInTheDocument();
});

test('the language page changes the whole app at once', async () => {
  const stop = watchPrefs();
  open('/language');
  await user.click(await screen.findByRole('radio', { name: 'العربية' }));
  expect(document.documentElement.dir).toBe('rtl');
  await user.click(screen.getByRole('radio', { name: /English|الإنجليزية/ }));
  expect(document.documentElement.dir).toBe('ltr');
  stop();
});

test('answer sounds can be turned off', async () => {
  open('/settings');
  const sound = await screen.findByRole('switch', { name: /Answer sounds/ });
  expect(sound).toBeChecked();
  await user.click(sound);
  expect(prefs.get().sound).toBe(false);
  reloadPrefs();
  expect(prefs.get().sound).toBe(false);
});

test('days in a row end today or yesterday', () => {
  expect(streakOf([10, 9, 8, 5], 10)).toBe(3);
  expect(streakOf([9, 8], 10)).toBe(2);
  expect(streakOf([8], 10)).toBe(0);
  expect(streakOf([], 10)).toBe(0);
});
