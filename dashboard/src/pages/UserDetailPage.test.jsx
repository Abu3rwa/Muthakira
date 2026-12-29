import { beforeEach, describe, expect, it } from 'vitest';
import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { Route, Routes } from 'react-router-dom';
import UserDetailPage from './UserDetailPage.jsx';
import { ConfirmHost, ToastHost } from '../components/Toasts.jsx';
import {
  OWNER,
  authenticatedState,
  english,
  jsonResponse,
  renderWithProviders,
  stubFetch,
  urlOf,
} from '../test/helpers.jsx';

const user = {
  id: 'u1',
  name: 'Sara Ahmed',
  email: 'sara@example.test',
  phone: null,
  kind: 'student',
  role: 'student',
  status: 'active',
  created_at: '2026-10-01T08:00:00.000Z',
  last_login_at: '2026-11-10T08:00:00.000Z',
};

const record = (overrides = {}) => ({
  user,
  profile: { class_level: 2, stream: 'science', language: 'ar' },
  wallet: { balance: 120, reserved: 20, available: 100, next_expiry_at: null },
  ledger: [],
  payments: [],
  unlocks_count: 3,
  ...overrides,
});

function stubUser(payload = record()) {
  return stubFetch((url, init) => {
    if (url.endsWith('/admin/simulations/devices/u1') && (init?.method ?? 'GET') === 'GET') {
      return jsonResponse({
        binding: {
          active_device_id: 'd1',
          device: {
            id: 'd1',
            label: 'Sara phone',
            platform: 'android',
            last_seen_at: '2026-12-03T09:00:00.000Z',
            key_generation: 1,
          },
          generation: 1,
          activated_at: '2026-12-01T08:00:00.000Z',
          next_transfer_at: '2027-01-01T08:00:00.000Z',
          can_transfer: false,
        },
        devices: [
          { id: 'd1', label: 'Sara phone', platform: 'android' },
          { id: 'd2', label: 'Old phone', platform: 'android' },
        ],
        history: [
          { _id: 'h1', kind: 'activation', created_at: '2026-12-01T08:00:00.000Z', reason: null },
          { _id: 'h2', kind: 'new_phone', created_at: '2026-12-03T09:00:00.000Z', reason: null },
          { _id: 'h3', kind: 'owner_override', created_at: '2026-12-04T10:00:00.000Z', reason: 'Student replaced phone' },
        ],
      });
    }
    if (url.endsWith('/admin/simulations/devices/u1/override') && init?.method === 'POST') {
      return jsonResponse({ binding: {} });
    }
    if (url.endsWith('/admin/credits/users/u1/grant')) {
      return jsonResponse({ lot_id: 'lot1', credits: 50, wallet: { balance: 170, reserved: 20, available: 150, next_expiry_at: null } }, 201);
    }
    if (url.endsWith('/admin/credits/users/u1/adjust')) {
      return jsonResponse({ adjustment: { id: 'a1', amount: -10 }, wallet: { balance: 110, reserved: 20, available: 90, next_expiry_at: null } });
    }
    if (url.endsWith('/admin/users/u1')) return jsonResponse(payload);
    return jsonResponse({ items: [], total: 0 });
  });
}

function renderPage(state = authenticatedState()) {
  return renderWithProviders(
    <Routes>
      <Route path="/users/:id" element={<UserDetailPage />} />
    </Routes>,
    { preloadedState: state, route: '/users/u1' },
  );
}

function hosts(children) {
  return (
    <>
      {children}
      <ConfirmHost />
      <ToastHost />
    </>
  );
}

beforeEach(async () => {
  await english();
  localStorage.clear();
});

describe('UserDetailPage', () => {
  it('grants credits through the modal with a reason and confirmation', async () => {
    const fetchMock = stubUser();
    renderWithProviders(
      hosts(
        <Routes>
          <Route path="/users/:id" element={<UserDetailPage />} />
        </Routes>,
      ),
      { preloadedState: authenticatedState(), route: '/users/u1' },
    );

    await userEvent.click(await screen.findByRole('button', { name: 'Credits' }));

    const dialog = await screen.findByRole('dialog');
    await userEvent.type(within(dialog).getByLabelText(/^Credits/, { selector: 'input' }), '50');
    await userEvent.type(within(dialog).getByLabelText(/^Reason/), 'Compensation for failed grading');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Grant credits' }));

    const confirm = await screen.findByRole('dialog', { name: 'Grant credits' });
    expect(within(confirm).getByText(/Grant 50 credits to Sara Ahmed/)).toBeInTheDocument();
    await userEvent.click(within(confirm).getByRole('button', { name: 'Grant credits' }));

    await waitFor(() =>
      expect(fetchMock.mock.calls.some((entry) => urlOf(entry).endsWith('/admin/credits/users/u1/grant'))).toBe(true),
    );
    const call = fetchMock.mock.calls.find((entry) => urlOf(entry).endsWith('/admin/credits/users/u1/grant'));
    expect(JSON.parse(call[1].body)).toEqual({
      credits: 50,
      reason: 'Compensation for failed grading',
      expiresInDays: 30,
      notifyStudent: true,
    });
    expect(await screen.findByText('Credit balance updated.')).toBeInTheDocument();
  });

  it('requires a whole expiry between 1 and 3650 days', async () => {
    const fetchMock = stubUser();
    renderWithProviders(
      hosts(
        <Routes>
          <Route path="/users/:id" element={<UserDetailPage />} />
        </Routes>,
      ),
      { preloadedState: authenticatedState(), route: '/users/u1' },
    );

    await userEvent.click(await screen.findByRole('button', { name: 'Credits' }));
    const dialog = await screen.findByRole('dialog');
    expect(within(dialog).getByLabelText(/^Expires after/)).toHaveValue(30);
    await userEvent.clear(within(dialog).getByLabelText(/^Expires after/));
    await userEvent.type(within(dialog).getByLabelText(/^Credits/, { selector: 'input' }), '50');
    await userEvent.type(within(dialog).getByLabelText(/^Reason/), 'Support grant');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Grant credits' }));

    expect(await within(dialog).findByText('Enter a whole number of days between 1 and 3650')).toBeInTheDocument();
    expect(fetchMock.mock.calls.some((entry) => urlOf(entry).endsWith('/grant'))).toBe(false);
  });

  it('rejects a manual gift above 1000 credits', async () => {
    const fetchMock = stubUser();
    renderWithProviders(
      hosts(
        <Routes>
          <Route path="/users/:id" element={<UserDetailPage />} />
        </Routes>,
      ),
      { preloadedState: authenticatedState(), route: '/users/u1' },
    );

    await userEvent.click(await screen.findByRole('button', { name: 'Credits' }));
    const dialog = await screen.findByRole('dialog');
    await userEvent.type(within(dialog).getByLabelText(/^Credits/, { selector: 'input' }), '1001');
    await userEvent.type(within(dialog).getByLabelText(/^Reason/), 'Support grant');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Grant credits' }));

    expect(await within(dialog).findByText('A manual gift is limited to 1000 credits')).toBeInTheDocument();
    expect(fetchMock.mock.calls.some((entry) => urlOf(entry).endsWith('/grant'))).toBe(false);
  });

  it('keeps the modal open and lets the owner resend a failed email', async () => {
    stubFetch((url, init) => {
      if (url.endsWith('/admin/simulations/devices/u1') && (init?.method ?? 'GET') === 'GET') {
        return jsonResponse({ binding: null, devices: [], history: [] });
      }
      if (url.endsWith('/admin/credits/users/u1/grant')) {
        return jsonResponse(
          {
            lot_id: 'lot1',
            credits: 50,
            wallet: { balance: 170, reserved: 0, available: 170, next_expiry_at: null },
            email: { status: 'failed', code: 'MAIL_SEND_FAILED', message: 'Could not reach smtp.example.test:587.' },
          },
          201,
        );
      }
      if (url.endsWith('/admin/credits/users/u1/gifts/lot1/email')) {
        return jsonResponse({ email: { status: 'sent', code: null, message: null } });
      }
      if (url.endsWith('/admin/users/u1')) return jsonResponse(record());
      return jsonResponse({ items: [], total: 0 });
    });

    renderWithProviders(
      hosts(
        <Routes>
          <Route path="/users/:id" element={<UserDetailPage />} />
        </Routes>,
      ),
      { preloadedState: authenticatedState(), route: '/users/u1' },
    );

    await userEvent.click(await screen.findByRole('button', { name: 'Credits' }));
    const dialog = await screen.findByRole('dialog');
    await userEvent.type(within(dialog).getByLabelText(/^Credits/, { selector: 'input' }), '50');
    await userEvent.type(within(dialog).getByLabelText(/^Reason/), 'Support grant');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Grant credits' }));

    const confirm = await screen.findByRole('dialog', { name: 'Grant credits' });
    await userEvent.click(within(confirm).getByRole('button', { name: 'Grant credits' }));

    expect(await within(dialog).findByText(/Could not reach smtp\.example\.test:587\./)).toBeInTheDocument();
    await userEvent.click(within(dialog).getByRole('button', { name: 'Resend email' }));

    expect(await screen.findByText('The email was sent to the student.')).toBeInTheDocument();
    await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument());
  });

  it('disables the email option when the account has no address', async () => {
    stubUser(record({ user: { ...user, email: null } }));
    renderWithProviders(
      hosts(
        <Routes>
          <Route path="/users/:id" element={<UserDetailPage />} />
        </Routes>,
      ),
      { preloadedState: authenticatedState(), route: '/users/u1' },
    );

    await userEvent.click(await screen.findByRole('button', { name: 'Credits' }));
    const dialog = await screen.findByRole('dialog');
    expect(within(dialog).getByRole('checkbox', { name: /Email the student about this gift/ })).toBeDisabled();
    expect(
      within(dialog).getByText('This account has no email address, so no message can be sent.'),
    ).toBeInTheDocument();
  });

  it('adjusts the balance by a signed amount', async () => {
    const fetchMock = stubUser();
    renderWithProviders(
      hosts(
        <Routes>
          <Route path="/users/:id" element={<UserDetailPage />} />
        </Routes>,
      ),
      { preloadedState: authenticatedState(), route: '/users/u1' },
    );

    await userEvent.click(await screen.findByRole('button', { name: 'Credits' }));
    const dialog = await screen.findByRole('dialog');
    await userEvent.click(within(dialog).getByRole('tab', { name: 'Adjust credits' }));
    await userEvent.type(within(dialog).getByLabelText(/^Credits/, { selector: 'input' }), '-10');
    await userEvent.type(within(dialog).getByLabelText(/^Reason/), 'Correct a duplicated grant');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Adjust credits' }));

    const confirm = await screen.findByRole('dialog', { name: 'Adjust credits' });
    await userEvent.click(within(confirm).getByRole('button', { name: 'Adjust credits' }));

    await waitFor(() =>
      expect(fetchMock.mock.calls.some((entry) => urlOf(entry).endsWith('/admin/credits/users/u1/adjust'))).toBe(true),
    );
    const call = fetchMock.mock.calls.find((entry) => urlOf(entry).endsWith('/admin/credits/users/u1/adjust'));
    expect(JSON.parse(call[1].body)).toEqual({ amount: -10, reason: 'Correct a duplicated grant' });
  });

  it('shows the approved phone and lets an owner move it with a reason', async () => {
    const fetchMock = stubUser();
    renderWithProviders(
      hosts(
        <Routes>
          <Route path="/users/:id" element={<UserDetailPage />} />
        </Routes>,
      ),
      { preloadedState: authenticatedState(), route: '/users/u1' },
    );

    expect(await screen.findByText('Approved phone')).toBeInTheDocument();
    expect(screen.getByText('Sara phone')).toBeInTheDocument();
    expect(screen.getByText(/Jan 2027/)).toBeInTheDocument();
    expect(screen.getByText('Phone history')).toBeInTheDocument();
    expect(screen.getByText('Sign-in from a new phone')).toBeInTheDocument();
    expect(screen.getByText(/Student replaced phone/)).toBeInTheDocument();

    await userEvent.click(screen.getByRole('button', { name: 'Move phone' }));
    const dialog = await screen.findByRole('dialog', { name: 'Move the approved phone?' });
    await userEvent.selectOptions(within(dialog).getByLabelText(/^Target phone/), 'd2');
    await userEvent.type(within(dialog).getByLabelText(/^Reason/), 'Old phone broke');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Move phone' }));

    await waitFor(() =>
      expect(
        fetchMock.mock.calls.some((entry) => urlOf(entry).endsWith('/devices/u1/override')),
      ).toBe(true),
    );
    const call = fetchMock.mock.calls.find((entry) => urlOf(entry).endsWith('/devices/u1/override'));
    expect(JSON.parse(call[1].body)).toEqual({ device_id: 'd2', reason: 'Old phone broke' });
    expect(await screen.findByText('Approved phone moved')).toBeInTheDocument();
  });

  it('hides the credits and block controls for a role without those capabilities', async () => {
    stubUser();
    renderPage(authenticatedState({ ...OWNER, role: 'content_editor' }));

    expect(await screen.findByText('Sara Ahmed')).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Credits' })).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Block' })).not.toBeInTheDocument();
    expect(screen.getByText('Your role can view this account but not change it.')).toBeInTheDocument();
  });
});
