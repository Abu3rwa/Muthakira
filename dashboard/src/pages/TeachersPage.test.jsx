import { beforeEach, describe, expect, it } from 'vitest';
import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { Route, Routes } from 'react-router-dom';
import TeachersPage from './TeachersPage.jsx';
import { ConfirmHost, ToastHost } from '../components/Toasts.jsx';
import { RequireCapability } from '../components/guards.jsx';
import {
  OWNER,
  authenticatedState,
  english,
  initOf,
  jsonResponse,
  renderWithProviders,
  stubFetch,
  urlOf,
} from '../test/helpers.jsx';

const invitation = (overrides = {}) => ({
  id: 'inv1',
  name: 'Sara Ahmed',
  email: 'sara@example.com',
  language: 'ar',
  status: 'pending',
  expires_at: '2026-11-21T09:00:00.000Z',
  send_error: null,
  created_at: '2026-11-14T09:00:00.000Z',
  ...overrides,
});

const teacher = (overrides = {}) => ({
  id: 't1',
  name: 'Mona Ali',
  email: 'mona@example.com',
  language: 'ar',
  status: 'active',
  created_at: '2026-11-10T09:00:00.000Z',
  last_login_at: null,
  assignment_count: 2,
  ...overrides,
});

const bodyOf = (call) => JSON.parse(initOf(call).body);

function renderPage(state = authenticatedState()) {
  return renderWithProviders(
    <>
      <TeachersPage />
      <ConfirmHost />
      <ToastHost />
    </>,
    { preloadedState: state },
  );
}

function directory({ teachers = [], invitations = [] } = {}) {
  return (url) => {
    if (url === '/api/v1/admin/teachers') {
      return jsonResponse({ items: teachers, pending_invitations: invitations.filter((i) => i.status === 'pending').length });
    }
    if (url.startsWith('/api/v1/admin/teachers/invitations?')) {
      return jsonResponse({ total: invitations.length, limit: 100, skip: 0, items: invitations });
    }
    return jsonResponse({ items: [] });
  };
}

beforeEach(async () => {
  await english();
});

describe('TeachersPage', () => {
  it('invites a teacher and reports that the email went out', async () => {
    const fetchMock = stubFetch((url, init) => {
      if (url === '/api/v1/admin/teachers/invitations' && init?.method === 'POST') {
        return jsonResponse({ invitation: invitation(), email_sent: true, email_error: null }, 201);
      }
      return directory({ invitations: [invitation()] })(url);
    });

    renderPage();

    await screen.findByText('sara@example.com');

    await userEvent.type(screen.getByLabelText(/Full name/), 'Sara Ahmed');
    await userEvent.type(screen.getByLabelText(/Email address/), 'sara@example.com');
    await userEvent.click(screen.getByRole('button', { name: 'Send invitation' }));

    expect((await screen.findAllByText('Invitation sent to sara@example.com.')).length).toBeGreaterThan(0);

    const post = fetchMock.mock.calls.find((call) => initOf(call).method === 'POST');
    expect(urlOf(post)).toBe('/api/v1/admin/teachers/invitations');
    expect(bodyOf(post)).toEqual({ name: 'Sara Ahmed', email: 'sara@example.com', language: 'ar' });
    expect(screen.getByLabelText(/Full name/)).toHaveValue('');
  });

  it('keeps the invitation and explains when the email fails', async () => {
    stubFetch((url, init) => {
      if (url === '/api/v1/admin/teachers/invitations' && init?.method === 'POST') {
        return jsonResponse(
          {
            invitation: invitation({ send_error: 'SMTP_AUTH_FAILED' }),
            email_sent: false,
            email_error: 'SMTP_AUTH_FAILED',
          },
          201,
        );
      }
      return directory({ invitations: [invitation({ send_error: 'SMTP_AUTH_FAILED' })] })(url);
    });

    renderPage();

    await userEvent.type(await screen.findByLabelText(/Full name/), 'Sara Ahmed');
    await userEvent.type(screen.getByLabelText(/Email address/), 'sara@example.com');
    await userEvent.click(screen.getByRole('button', { name: 'Send invitation' }));

    expect(
      (
        await screen.findAllByText(
          'The invitation was saved but the email did not go out: SMTP_AUTH_FAILED. Fix mail settings, then use Resend.',
        )
      ).length,
    ).toBeGreaterThan(0);
  });

  it('rejects an invalid email without calling the API', async () => {
    const fetchMock = stubFetch(directory({ invitations: [invitation()] }));

    renderPage();
    await screen.findByText('sara@example.com');

    await userEvent.type(screen.getByLabelText(/Full name/), 'Sara Ahmed');
    await userEvent.type(screen.getByLabelText(/Email address/), 'not-an-email');
    await userEvent.click(screen.getByRole('button', { name: 'Send invitation' }));

    expect(await screen.findByText('Enter a valid email address.')).toBeInTheDocument();
    expect(fetchMock.mock.calls.some((call) => initOf(call).method === 'POST')).toBe(false);
  });

  it('resends and revokes a pending invitation', async () => {
    const fetchMock = stubFetch((url, init) => {
      if (url === '/api/v1/admin/teachers/invitations/inv1/resend') {
        return jsonResponse({ invitation: invitation(), email_sent: true, email_error: null });
      }
      if (url === '/api/v1/admin/teachers/invitations/inv1/revoke') {
        return jsonResponse({ invitation: invitation({ status: 'revoked' }) });
      }
      return directory({ invitations: [invitation()] })(url);
    });

    renderPage();

    await userEvent.click(await screen.findByRole('button', { name: 'Resend' }));

    expect(await screen.findByText('Invitation sent to sara@example.com.')).toBeInTheDocument();
    expect(fetchMock.mock.calls.map(urlOf)).toContain('/api/v1/admin/teachers/invitations/inv1/resend');

    await userEvent.click(screen.getByRole('button', { name: 'Revoke' }));
    const dialog = await screen.findByRole('dialog');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Revoke' }));

    expect(await screen.findByText('Teacher updated.')).toBeInTheDocument();
    expect(fetchMock.mock.calls.map(urlOf)).toContain('/api/v1/admin/teachers/invitations/inv1/revoke');
  });

  it('renames a teacher from the modal', async () => {
    let renamed = false;
    const fetchMock = stubFetch((url, init) => {
      if (url === '/api/v1/admin/teachers/t1' && init?.method === 'PATCH') {
        renamed = true;
        return jsonResponse({ teacher: teacher({ name: 'Mona Hassan' }) });
      }
      return directory({ teachers: [teacher({ name: renamed ? 'Mona Hassan' : 'Mona Ali' })] })(url);
    });

    renderPage();
    await screen.findByText('Mona Ali');

    await userEvent.click(screen.getByRole('button', { name: 'Rename' }));
    const dialog = await screen.findByRole('dialog');
    const input = within(dialog).getByLabelText(/Full name/);
    await userEvent.clear(input);
    await userEvent.type(input, 'Mona Hassan');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Save name' }));

    expect(await screen.findByText('Teacher updated.')).toBeInTheDocument();
    await waitFor(() => expect(screen.getByText('Mona Hassan')).toBeInTheDocument());

    const patch = fetchMock.mock.calls.find((call) => initOf(call).method === 'PATCH');
    expect(urlOf(patch)).toBe('/api/v1/admin/teachers/t1');
    expect(bodyOf(patch)).toEqual({ name: 'Mona Hassan' });
  });

  it('deactivates a teacher after confirmation and shows the block', async () => {
    let blocked = false;
    const fetchMock = stubFetch((url, init) => {
      if (url === '/api/v1/admin/teachers/t1' && init?.method === 'PATCH') {
        blocked = true;
        return jsonResponse({ teacher: teacher({ status: 'blocked' }) });
      }
      return directory({ teachers: [teacher({ status: blocked ? 'blocked' : 'active' })] })(url);
    });

    renderPage();
    await screen.findByText('Mona Ali');

    await userEvent.click(screen.getByRole('button', { name: 'Deactivate' }));
    const dialog = await screen.findByRole('dialog');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Deactivate' }));

    expect(await screen.findByText('Teacher updated.')).toBeInTheDocument();
    expect(await screen.findByText('Deactivated')).toBeInTheDocument();
    expect(await screen.findByRole('button', { name: 'Reactivate' })).toBeInTheDocument();

    const patch = fetchMock.mock.calls.find((call) => initOf(call).method === 'PATCH');
    expect(bodyOf(patch)).toEqual({ active: false });
  });

  it('shows empty states instead of errors when nobody is invited yet', async () => {
    stubFetch(directory());
    renderPage();

    expect(await screen.findByText('No invitation is waiting.')).toBeInTheDocument();
    expect(screen.getByText('No teacher accounts yet.')).toBeInTheDocument();
    expect(screen.queryByRole('alert')).not.toBeInTheDocument();
  });

  it('shows a failed directory load as an error with retry', async () => {
    let offline = true;
    stubFetch((url) => {
      if (url === '/api/v1/admin/teachers' && offline) {
        return Promise.reject(new TypeError('Failed to fetch'));
      }
      return directory({ teachers: [teacher()] })(url);
    });

    renderPage();

    const alert = await screen.findByRole('alert');
    expect(alert).toHaveTextContent('Could not load this data');
    expect(screen.queryByText('No teacher accounts yet.')).not.toBeInTheDocument();

    offline = false;
    await userEvent.click(screen.getByRole('button', { name: 'Try again' }));

    expect(await screen.findByText('Mona Ali')).toBeInTheDocument();
  });

  it('is closed to a teacher by the route guard', async () => {
    stubFetch(directory());

    renderWithProviders(
      <Routes>
        <Route element={<RequireCapability capability="reviews.manage" />}>
          <Route path="/teachers" element={<TeachersPage />} />
        </Route>
      </Routes>,
      {
        preloadedState: authenticatedState({ ...OWNER, role: 'teacher', name: 'Sara' }),
        route: '/teachers',
      },
    );

    expect(await screen.findByText('Not available for your role')).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Send invitation' })).not.toBeInTheDocument();
  });
});
