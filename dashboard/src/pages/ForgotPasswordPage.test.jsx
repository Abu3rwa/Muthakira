import { beforeEach, describe, expect, it } from 'vitest';
import { screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { Route, Routes } from 'react-router-dom';
import ForgotPasswordPage from './ForgotPasswordPage.jsx';
import {
  english,
  errorResponse,
  initOf,
  jsonResponse,
  renderWithProviders,
  stubFetch,
  urlOf,
} from '../test/helpers.jsx';

function renderPage() {
  return renderWithProviders(
    <Routes>
      <Route path="/forgot-password" element={<ForgotPasswordPage />} />
      <Route path="/login" element={<p>login landing</p>} />
    </Routes>,
    { route: '/forgot-password' },
  );
}

const emailField = () => screen.getByPlaceholderText('name@example.com');
const sendButton = () => screen.getByRole('button', { name: 'Email me a code' });

beforeEach(async () => {
  await english();
});

describe('ForgotPasswordPage', () => {
  it('requires a valid email before calling the API', async () => {
    const fetchMock = stubFetch(() => jsonResponse({}));
    renderPage();

    await userEvent.click(sendButton());
    expect(screen.getByText('Enter your email address')).toBeInTheDocument();

    await userEvent.type(emailField(), 'not-an-email');
    await userEvent.click(sendButton());
    expect(screen.getByText('Enter a valid email address')).toBeInTheDocument();
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it('requests a code, then resets the password and sends the user to sign in', async () => {
    const fetchMock = stubFetch((url) => {
      if (urlOf([url]) === '/api/v1/auth/password/forgot') {
        return jsonResponse({ sent: true, expires_in: 900 });
      }
      return jsonResponse({ reset: true });
    });
    renderPage();

    await userEvent.type(emailField(), 'Owner@Example.com');
    await userEvent.click(sendButton());

    expect(await screen.findByLabelText(/reset code/i)).toBeInTheDocument();
    expect(screen.getByText(/expires in about 15 minutes/i)).toBeInTheDocument();
    expect(urlOf(fetchMock.mock.calls[0])).toBe('/api/v1/auth/password/forgot');
    expect(JSON.parse(initOf(fetchMock.mock.calls[0]).body)).toEqual({
      email: 'owner@example.com',
    });

    await userEvent.type(screen.getByLabelText(/reset code/i), '123456');
    await userEvent.type(screen.getByLabelText(/^new password/i), 'new-password-1');
    await userEvent.type(screen.getByLabelText(/^confirm new password/i), 'new-password-1');
    await userEvent.click(screen.getByRole('button', { name: 'Set new password' }));

    expect(await screen.findByText('Password updated')).toBeInTheDocument();
    expect(urlOf(fetchMock.mock.calls[1])).toBe('/api/v1/auth/password/reset');
    expect(JSON.parse(initOf(fetchMock.mock.calls[1]).body)).toEqual({
      email: 'owner@example.com',
      code: '123456',
      newPassword: 'new-password-1',
    });
    expect(screen.getByRole('link', { name: 'Go to sign in' })).toHaveAttribute('href', '/login');
  });

  it('rejects mismatched passwords without sending them', async () => {
    const fetchMock = stubFetch((url) =>
      urlOf([url]) === '/api/v1/auth/password/forgot'
        ? jsonResponse({ sent: true, expires_in: 900 })
        : jsonResponse({ reset: true }),
    );
    renderPage();

    await userEvent.type(emailField(), 'owner@example.com');
    await userEvent.click(sendButton());
    await screen.findByLabelText(/reset code/i);

    await userEvent.type(screen.getByLabelText(/reset code/i), '123456');
    await userEvent.type(screen.getByLabelText(/^new password/i), 'new-password-1');
    await userEvent.type(screen.getByLabelText(/^confirm new password/i), 'different-1');
    await userEvent.click(screen.getByRole('button', { name: 'Set new password' }));

    expect(screen.getByText('The passwords do not match')).toBeInTheDocument();
    expect(fetchMock).toHaveBeenCalledTimes(1);
  });

  it('explains when mail delivery is not configured', async () => {
    stubFetch(() => errorResponse(503, 'MAIL_NOT_CONFIGURED'));
    renderPage();

    await userEvent.type(emailField(), 'owner@example.com');
    await userEvent.click(sendButton());

    expect(
      await screen.findByText(/Email delivery is not configured\./i),
    ).toBeInTheDocument();
    expect(screen.queryByLabelText(/reset code/i)).not.toBeInTheDocument();
  });
});
