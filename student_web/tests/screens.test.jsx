import { cleanup, render, screen, waitFor } from '@testing-library/react';
import { createMemoryRouter } from 'react-router-dom';
import { beforeEach, expect, test } from 'vitest';
import { App, routes } from '../src/app/App.jsx';
import { setTransport, tokens } from '../src/core/api.js';
import { markSeen, reloadPrefs, setPref } from '../src/core/prefs.js';
import { createFakeServer } from '../src/dev/fakeServer.js';
import { session } from '../src/features/auth/session.js';

const STUDENT = [
  'home', 'subjects', 'subjects/lib-ar', 'subjects/lib-his', 'subjects/lib-ar/lessons/ar-poem', 'subjects/lib-ar/lessons/ar-poem/exercises', 'subjects/lib-ar/lessons/ar-poem/cards', 'subjects/lib-ar/cards', 'subjects/lib-ar/study', 'subjects/lib-his/cards', 'subjects/study', 'subjects/lib-math/lessons/math-scale', 'subjects/lib-his/lessons/his-nile', 'subjects/lib-bio/lessons/bio-seed', 'subjects/lib-en/lessons/en-market', 'subjects/lib-ar/lessons/lib-ar-u0l1', 'subjects/lib-ar/lessons/lib-ar-u0l2',
  'exams', 'exams/e1', 'exams/e2', 'exams/e1/paper', 'exams/e1/keys', 'practice', 'practice/adaptive', 'practice/session/p1/start', 'practice/session/p1',
  'practice/materials', 'practice/materials/add', 'activities', 'activities/a1', 'wallet', 'wallet/ledger', 'packages', 'payments', 'payments/q1', 'profile', 'settings', 'language', 'support', 'about', 'diagnostics', 'terms', 'privacy',
];
const VISITOR = ['welcome', 'login', 'signup', 'forgot', 'activities', 'activities/a5', 'settings'];

let server;
beforeEach(async () => {
  server = createFakeServer();
  setTransport(server.fetch);
  session.set({ status: 'unknown', user: null, profile: null, recoveryCode: null });
  reloadPrefs();
  await server.fetch('/api/v1/practice/attempts', { method: 'POST', body: JSON.stringify({ examId: 'e1' }), headers: { Authorization: 'Bearer fake-access-0' } });
});

/** Opens and settles: a heading, nothing still loading, no failure, no text key left as it is. */
async function settles(path) {
  const router = createMemoryRouter(routes, { initialEntries: [`/${path}`] });
  render(<App router={router} />);
  expect((await screen.findAllByRole('heading')).length).toBeGreaterThan(0);
  await waitFor(() => expect(document.querySelector('.skeleton, .spinner')).toBeNull());
  expect(router.state.location.pathname).toBe(`/${path}`);
  expect(document.body.textContent).not.toMatch(/undefined|NaN|\[object|\{\w+\}/);
  expect(screen.queryByRole('alert')).toBeNull();
  cleanup();
}

test.each(['ar', 'en'].flatMap((locale) => STUDENT.map((path) => [locale, path])))('%s: a student opens /%s', async (locale, path) => {
  setPref('locale', locale);
  tokens.save({ access_token: 'fake-access-0', refresh_token: 'fake-refresh-0' });
  await settles(path);
});

test.each(['ar', 'en'].flatMap((locale) => VISITOR.map((path) => [locale, path])))('%s: a visitor opens /%s', async (locale, path) => {
  markSeen('onboarding');
  setPref('locale', locale);
  await settles(path);
});
