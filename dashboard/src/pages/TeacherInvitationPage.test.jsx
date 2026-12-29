import { beforeEach, describe, expect, it } from 'vitest';
import { screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { Route, Routes } from 'react-router-dom';
import TeacherInvitationPage from './TeacherInvitationPage.jsx';
import {
  english,
  initOf,
  jsonResponse,
  renderWithProviders,
  stubFetch,
  urlOf,
} from '../test/helpers.jsx';

const TOKEN = 'a'.repeat(64);

const invitation = {
  name: 'Amina Hassan',
  email: 'amina@example.com',
  language: 'ar',
  status: 'pending',
  valid: true,
  expires_at: '2026-12-11T00:00:00.000Z',
};

function renderPage() {
  return renderWithProviders(
    <Routes>
      <Route path="/teacher-invitation" element={<TeacherInvitationPage />} />
      <Route path="/login" element={<p>login landing</p>} />
    </Routes>,
    { route: `/teacher-invitation?token=${TOKEN}` },
  );
}

beforeEach(async () => {
  await english();
});

describe('TeacherInvitationPage', () => {
  it('shows who was invited and creates the account with a chosen password', async () => {
    const fetchMock = stubFetch((url, init) =>
      init?.method === 'POST'
        ? jsonResponse({ user: { id: 'u1' } }, 201)
        : jsonResponse(invitation),
    );
    renderPage();

    expect(await screen.findByText(/Amina Hassan \(amina@example.com\)/)).toBeInTheDocument();
    expect(urlOf(fetchMock.mock.calls[0])).toBe(`/api/v1/teacher-invitations/${TOKEN}`);

    await userEvent.type(screen.getByLabelText(/^password/i), 'teacher-pass-1');
    await userEvent.type(screen.getByLabelText(/^confirm password/i), 'teacher-pass-1');
    await userEvent.click(screen.getByRole('button', { name: 'Create my account' }));

    expect(await screen.findByText('Your account is ready')).toBeInTheDocument();
    const acceptCall = fetchMock.mock.calls.find((call) => initOf(call).method === 'POST');
    expect(urlOf(acceptCall)).toBe(`/api/v1/teacher-invitations/${TOKEN}/accept`);
    expect(JSON.parse(initOf(acceptCall).body)).toEqual({ password: 'teacher-pass-1' });
    expect(screen.getByRole('link', { name: 'Go to sign in' })).toHaveAttribute('href', '/login');
  });

  it('refuses a password shorter than the server minimum', async () => {
    const fetchMock = stubFetch(() => jsonResponse(invitation));
    renderPage();

    await screen.findByText(/Amina Hassan/);
    await userEvent.type(screen.getByLabelText(/^password/i), 'short');
    await userEvent.type(screen.getByLabelText(/^confirm password/i), 'short');
    await userEvent.click(screen.getByRole('button', { name: 'Create my account' }));

    expect(screen.getByText('Use at least 8 characters')).toBeInTheDocument();
    expect(fetchMock.mock.calls.some((call) => initOf(call).method === 'POST')).toBe(false);
  });

  it('explains an expired invitation instead of showing the form', async () => {
    stubFetch(() => jsonResponse({ ...invitation, status: 'expired', valid: false }));
    renderPage();

    expect(await screen.findByText(/This invitation has expired/)).toBeInTheDocument();
    expect(screen.queryByLabelText(/^password/i)).not.toBeInTheDocument();
  });

  it('asks for a valid link when the token is missing', async () => {
    const fetchMock = stubFetch(() => jsonResponse(invitation));
    renderWithProviders(
      <Routes>
        <Route path="/teacher-invitation" element={<TeacherInvitationPage />} />
      </Routes>,
      { route: '/teacher-invitation' },
    );

    expect(await screen.findByText('This invitation link is not valid.')).toBeInTheDocument();
    expect(fetchMock).not.toHaveBeenCalled();
  });
});
