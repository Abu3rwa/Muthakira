import { act, cleanup, render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { createMemoryRouter } from 'react-router-dom';
import { beforeEach, expect, test, vi } from 'vitest';
import { App, routes } from '../src/app/App.jsx';
import { setTransport, tokens } from '../src/core/api.js';
import { db } from '../src/core/idb.js';
import { reloadPrefs, setPref } from '../src/core/prefs.js';
import { createFakeServer } from '../src/dev/fakeServer.js';
import { session, signOut } from '../src/features/auth/session.js';

let server;
let user;
const signIn = () => tokens.save({ access_token: 'fake-access-0', refresh_token: 'fake-refresh-0' });
beforeEach(async () => {
  for (const table of ['books', 'files', 'study']) await db.clear(table, '');
  server = createFakeServer();
  setTransport(server.fetch);
  session.set({ status: 'unknown', user: null, profile: null, recoveryCode: null });
  reloadPrefs();
  setPref('locale', 'en');
  setPref('digits', 'western');
  user = userEvent.setup();
  signIn();
  URL.createObjectURL = vi.fn(() => 'blob:here');
  URL.revokeObjectURL = vi.fn();
  Element.prototype.scrollIntoView = vi.fn();
});
const open = (path) => { const router = createMemoryRouter(routes, { initialEntries: [path] }); render(<App router={router} />); return router; };

test('a subject opens on the first lesson not read, and reading one moves it on', async () => {
  const router = open('/subjects/lib-ar');
  expect(await screen.findByRole('link', { name: 'Continue: قصيدة العزم: أبو الطيب المتنبي' })).toHaveAttribute('href', '/subjects/lib-ar/lessons/ar-poem');
  expect(screen.getByText('0 / 12')).toBeInTheDocument();
  expect(screen.getByRole('button', { name: /الوحدة 1/ })).toHaveAttribute('aria-expanded', 'true');
  expect(screen.getByRole('button', { name: /الوحدة 2/ })).toHaveAttribute('aria-expanded', 'false');
  await user.click(screen.getByRole('link', { name: /^قصيدة العزم.*Page 14, Current lesson/ }));
  await user.click(await screen.findByRole('button', { name: 'Mark complete' }));
  expect(await screen.findByText('Lesson marked complete.')).toBeInTheDocument();
  await act(() => router.navigate('/subjects/lib-ar'));
  expect(await screen.findByText('1 / 12')).toBeInTheDocument();
  expect(screen.getByRole('link', { name: 'Continue: الدرس 2' })).toBeInTheDocument();
  await act(() => router.navigate('/subjects'));
  expect(await screen.findByRole('link', { name: 'اللغة العربية, 12 lessons, 8% complete' })).toBeInTheDocument();
});

test('progress stays after signing out and in; the books are fetched again', async () => {
  open('/subjects/lib-ar/lessons/ar-poem');
  await user.click(await screen.findByRole('button', { name: 'Mark complete' }));
  await screen.findByText('Lesson marked complete.');
  expect(await db.list('books', 'stu_fake_001|')).toHaveLength(6);
  act(() => signOut());
  await waitFor(async () => expect(await db.list('books', 'stu_fake_001|')).toHaveLength(0));
  cleanup();
  signIn();
  session.set({ status: 'unknown', user: null, profile: null, recoveryCode: null });
  open('/subjects/lib-ar');
  expect(await screen.findByText('1 / 12')).toBeInTheDocument();
});

test('a saved book reads without a connection', async () => {
  const router = open('/subjects');
  await screen.findByRole('link', { name: /التاريخ/ });
  setTransport(() => Promise.reject(new TypeError('offline')));
  await act(() => router.navigate('/subjects/lib-his/lessons/his-nile'));
  expect(await screen.findByRole('heading', { name: 'حضارات على النيل' })).toBeInTheDocument();
  expect((await screen.findAllByText('Image not available')).length).toBeGreaterThan(0);
});

test('a lesson with every kind of content says what each part is', async () => {
  open('/subjects/lib-ar/lessons/ar-poem');
  const article = (await screen.findByRole('heading', { name: 'الأبيات' })).closest('article');
  expect(within(article).getByText('Original source material')).toBeInTheDocument();
  expect(within(article).getByText('أبو الطيب المتنبي · Meter: الطويل · Rhyme: الميم المضمومة')).toBeInTheDocument();
  expect(within(article).getByText('العزائمُ', { selector: 'mark' }).nextSibling).toHaveTextContent('1');
  expect(within(article).getByText('الإخلاص 1')).toBeInTheDocument();
  cleanup();
  open('/subjects/lib-math/lessons/math-scale');
  expect(await screen.findByText('صيغة تُقرأ بالكلمات')).toBeInTheDocument();
  expect(document.querySelectorAll('math').length).toBeGreaterThan(6);
  expect(screen.getByRole('columnheader', { name: 'الخريطة الأولى (سم)' })).toBeInTheDocument();
  cleanup();
  open('/subjects/lib-bio/lessons/bio-seed');
  // The safety note is told once, inside the experiment it protects.
  expect((await screen.findAllByText('اغسل يديك بعد لمس التربة.'))).toHaveLength(1);
  expect(screen.getByText('اغسل يديك بعد لمس التربة.').closest('.composite')).not.toBeNull();
  cleanup();
  open('/subjects/lib-en/lessons/en-market');
  expect(await screen.findByText(/cannot display hologram content/)).toBeInTheDocument();
});

test('bookmarks and the search take the reader to a part', async () => {
  open('/subjects/lib-ar/lessons/ar-poem');
  await user.click((await screen.findAllByRole('button', { name: 'Bookmark this section' }))[1]);
  expect(await screen.findByText('Section bookmarked.')).toBeInTheDocument();
  await user.click(screen.getByRole('button', { name: 'Bookmarks' }));
  await user.click(within(screen.getByRole('dialog')).getByRole('button', { name: 'الأبيات' }));
  await waitFor(() => expect(Element.prototype.scrollIntoView.mock.contexts.at(-1).id).toBe('part-poem'));
  await user.click(screen.getByRole('button', { name: 'Search this lesson' }));
  await user.type(within(screen.getByRole('dialog')).getByRole('searchbox'), 'الضمه');
  await user.click(await screen.findByRole('button', { name: /الشرح.*الضمة الظاهرة/ }));
  await waitFor(() => expect(Element.prototype.scrollIntoView.mock.contexts.at(-1).id).toBe('part-explain'));
});

test('the place in a lesson is offered on coming back', async () => {
  await db.write('study', { put: [['stu_fake_001|lesson|ar-poem', { place: { part: 'explain', ratio: 0.6, revision: 1, label: 'الشرح' } }]] });
  open('/subjects/lib-ar/lessons/ar-poem');
  const line = (await screen.findByText('Continue where you left off')).closest('.resume-line');
  expect(line).toHaveTextContent('الشرح');
  await user.click(within(line).getByRole('button', { name: 'Continue' }));
  expect(Element.prototype.scrollIntoView.mock.contexts.at(-1).id).toBe('part-explain');
  expect(screen.queryByText('Continue where you left off')).toBeNull();
});

test('a book’s files are saved, checked and removed', async () => {
  open('/subjects/lib-his');
  await user.click(await screen.findByRole('button', { name: 'Offline downloads' }));
  await user.click(await screen.findByRole('button', { name: 'Download for offline' }));
  expect(await screen.findByText('Downloads complete.')).toBeInTheDocument();
  expect(await db.list('files', 'stu_fake_001|')).toHaveLength(4);
  await user.click(await screen.findByRole('button', { name: 'Remove downloads' }));
  await user.click(within(screen.getByRole('dialog')).getByRole('button', { name: 'Remove downloads' }));
  await waitFor(async () => expect(await db.list('files', 'stu_fake_001|')).toHaveLength(0));
});

test('a lesson or subject that is gone says so', async () => {
  open('/subjects/nowhere');
  expect(await screen.findByRole('link', { name: 'Back to subjects' })).toBeInTheDocument();
  cleanup();
  open('/subjects/lib-ar/lessons/nowhere');
  expect(await screen.findByRole('link', { name: 'Back to subjects' })).toBeInTheDocument();
});
