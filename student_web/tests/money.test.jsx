import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { createMemoryRouter } from 'react-router-dom';
import { beforeEach, describe, expect, test, vi } from 'vitest';
import { App, routes } from '../src/app/App.jsx';
import { setTransport, tokens } from '../src/core/api.js';
import { reloadPrefs, setPref } from '../src/core/prefs.js';
import { createFakeServer } from '../src/dev/fakeServer.js';
import { session, signOut } from '../src/features/auth/session.js';
import { TARGET_RECEIPT_BYTES, localName, prepareReceipt } from '../src/features/payments/payments.js';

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
  URL.createObjectURL = () => 'blob:x';
  URL.revokeObjectURL = () => {};
  user = userEvent.setup();
});
const open = (path) => {
  const router = createMemoryRouter(routes, { initialEntries: [path] });
  render(<App router={router} />);
  return router;
};
const at = (router, path) => waitFor(() => expect(router.state.location.pathname).toBe(path));
const asked = (method, pattern) => server.store.requests.filter((item) => item.method === method && pattern.test(item.path));

test('home shows the balance, the shelf and new papers; the menu reaches payments', async () => {
  open('/home');
  expect((await screen.findAllByText('24')).length).toBeGreaterThan(0);
  expect(await screen.findByRole('link', { name: /English Language.*10 credits/s })).toHaveAttribute('href', '/exams/e3');
  expect(screen.getByRole('link', { name: 'My payments' })).toHaveAttribute('href', '/payments');
  expect(asked('GET', /^\/exams$/)[0]).toBeTruthy();
});

test('the wallet names every movement and pages the full history', async () => {
  open('/wallet/ledger');
  expect((await screen.findAllByText('Free credits')).length).toBeGreaterThan(5);
  expect(screen.queryByText('free_grant')).toBeNull();
  await user.click(screen.getByRole('button', { name: 'Load older entries' }));
  await waitFor(() => expect(screen.queryByRole('button', { name: 'Load older entries' })).toBeNull());
  expect(document.querySelectorAll('.ledger-row')).toHaveLength(57);
});

test('buying credits: nothing is created before the student confirms', async () => {
  const router = open('/packages');
  const next = await screen.findByRole('button', { name: 'Continue to payment' });
  expect(next).toBeDisabled();
  await user.click(screen.getByRole('radio', { name: /Study/ }));
  await user.click(next);
  expect(asked('POST', /requests$/)).toHaveLength(0);
  await user.click(screen.getByRole('button', { name: 'Create payment request' }));
  await at(router, '/payments/n4');
  expect(await screen.findByText('BKR-N4', { exact: false })).toBeInTheDocument();
  expect(asked('POST', /requests$/)[0].body).toEqual({ packageId: 'p2' });

  await user.click(screen.getByRole('button', { name: 'Cancel request' }));
  await user.click(screen.getAllByRole('button', { name: 'Cancel request' }).at(-1));
  await waitFor(() => expect(server.store.payments[0].status).toBe('cancelled'));
});

test('a receipt is uploaded once, read by the server, and what the student typed wins', async () => {
  server.store.payments[0].status = 'pending_payment';
  server.store.payments[0].receipt = null;
  open('/payments/q1/submit');
  const send = await screen.findByRole('button', { name: 'Submit receipt' });
  await user.click(send);
  expect(await screen.findAllByRole('alert')).toHaveLength(2);
  await user.type(screen.getByLabelText(/Sender name/), 'Typed Name');
  await user.upload(screen.getByTestId('receipt-input'), new File(['picture'], 'pay.png', { type: 'image/png' }));
  await waitFor(() => expect(screen.getByLabelText('Transaction reference')).toHaveValue('20261229001'), { timeout: 3000 });
  expect(screen.getByLabelText(/Sender name/)).toHaveValue('Typed Name');
  await user.click(send);
  await waitFor(() => expect(server.store.payments[0].status).toBe('submitted'));
  expect(asked('POST', /receipts$/)).toHaveLength(1);
  expect(asked('POST', /q1\/receipt$/)[0].body).toEqual({ reference: '20261229001', senderName: 'Typed Name', receiptId: 'r1' });
});

test('approval seen on the page refreshes the balance', async () => {
  server.store.payments[0].status = 'under_review';
  open('/payments/q1');
  expect((await screen.findAllByText('Under review')).length).toBeGreaterThan(0);
  const before = asked('GET', /^\/wallet$/).length;
  server.store.payments[0].status = 'approved';
  await user.click(screen.getAllByRole('button', { name: 'Refresh status' })[0]);
  await waitFor(() => expect(asked('GET', /^\/wallet$/).length).toBeGreaterThan(before));
});

test('offline, saved payments still show; signing out clears them', async () => {
  const router = open('/payments');
  await screen.findByText('Open requests');
  setTransport(async () => { throw new TypeError('Failed to fetch'); });
  await router.navigate('/packages');
  await screen.findByRole('alert');
  await router.navigate('/payments');
  expect(await screen.findByText('Open requests')).toBeInTheDocument();
  signOut();
  expect(Object.keys(localStorage).filter((key) => key.startsWith('cache.'))).toEqual([]);
});

describe('preparing a receipt', () => {
  const big = (type) => new File([new Uint8Array(TARGET_RECEIPT_BYTES + 1)], 'photo.png', { type });
  test('a large photo is made smaller, step by step', async () => {
    const sizes = [900_000, 850_000, 400_000];
    const compress = vi.fn(async () => new Blob([new Uint8Array(sizes[compress.mock.calls.length - 1])], { type: 'image/jpeg' }));
    const ready = await prepareReceipt(big('image/png'), { compress });
    expect(ready).toMatchObject({ name: 'photo.jpg', type: 'image/jpeg', size: 400_000, compressed: true });
    expect(compress.mock.calls.map(([, bound, quality]) => [bound, quality])).toEqual([[1600, 85], [1280, 75], [1024, 65]]);
  });
  test('small pictures and PDFs go as they are', async () => {
    const compress = vi.fn();
    expect(await prepareReceipt(new File(['x'], 'a.webp', { type: 'image/webp' }), { compress })).toMatchObject({ compressed: false, type: 'image/webp' });
    expect(await prepareReceipt(big('application/pdf'), { compress })).toMatchObject({ compressed: false });
    expect(compress).not.toHaveBeenCalled();
  });
  test('wrong, empty and oversized files are refused in our own words', async () => {
    await expect(prepareReceipt(new File(['hello there!'], 'a.txt', { type: 'text/plain' }))).rejects.toMatchObject({ textKey: 'receiptTypeInvalidLocal' });
    await expect(prepareReceipt(new File([], 'a.png', { type: 'image/png' }))).rejects.toMatchObject({ textKey: 'errorReceiptFileMissing' });
    await expect(prepareReceipt(new File([new Uint8Array(9 * 1024 * 1024)], 'a.pdf', { type: 'application/pdf' }))).rejects.toMatchObject({ textKey: 'receiptTooLargeLocal' });
  });
});

test('names fall back to the other language', () => {
  expect(localName({ ar: ' ', en: 'Study' }, 'ar')).toBe('Study');
});
