import { beforeEach, describe, expect, it } from 'vitest';
import { screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import SettingsPage from './SettingsPage.jsx';
import { ConfirmHost, ToastHost } from '../components/Toasts.jsx';
import {
  authenticatedState,
  english,
  jsonResponse,
  renderWithProviders,
  stubFetch,
  urlOf,
} from '../test/helpers.jsx';

const setting = (overrides = {}) => ({
  key: 'ai.enabled',
  value: true,
  default_value: true,
  overridden: false,
  updated_at: null,
  type: 'boolean',
  ...overrides,
});

const ITEMS = [
  setting(),
  setting({
    key: 'ai.monthly_budget_usd',
    value: 50,
    default_value: 50,
    type: 'number',
    min: 0,
    max: 100000,
  }),
  setting({
    key: 'credits.signup_bonus',
    value: 100,
    default_value: 100,
    type: 'integer',
    min: 0,
    max: 100000,
  }),
  setting({
    key: 'ai.credit_grading_batch_exercise',
    value: 2,
    default_value: 2,
    type: 'integer',
    min: 0,
    max: 100000,
  }),
  setting({
    key: 'ai.credit_grading_batch_exam',
    value: 5,
    default_value: 5,
    type: 'integer',
    min: 0,
    max: 100000,
  }),
];

function stubSettings() {
  return stubFetch((url, init = {}) => {
    if (url.endsWith('/admin/settings/mail-status')) {
      return jsonResponse({ configured: true, ok: true, host: 'smtp.example.test', port: 587, user: 'u', from: 'f@example.test' });
    }
    if (url.endsWith('/admin/settings') && init.method === 'PUT') {
      const body = JSON.parse(init.body);
      return jsonResponse({ key: body.key, value: body.value, previous: null, updated_at: '2026-11-11T12:00:00.000Z' });
    }
    return jsonResponse({ items: ITEMS });
  });
}

function renderPage(preloadedState = authenticatedState()) {
  return renderWithProviders(
    <>
      <SettingsPage />
      <ConfirmHost />
      <ToastHost />
    </>,
    { preloadedState },
  );
}

const rowOf = (control) => control.closest('.field');

const confirmSave = async () => {
  const dialog = await screen.findByRole('dialog');
  await userEvent.click(within(dialog).getByRole('button', { name: 'Save' }));
  return dialog;
};

beforeEach(async () => {
  await english();
});

describe('SettingsPage AI rows', () => {
  it('renders the AI group with a toggle reflecting the stored boolean', async () => {
    stubSettings();
    renderPage();

    expect(await screen.findByText('AI features')).toBeInTheDocument();
    const toggle = screen.getByLabelText('AI master switch');
    expect(toggle).toBeChecked();
    expect(within(rowOf(toggle)).getByRole('button', { name: 'Save' })).toBeDisabled();
  });

  it('saves a real boolean when the toggle is flipped', async () => {
    const fetchMock = stubSettings();
    renderPage();

    const toggle = await screen.findByLabelText('AI master switch');
    await userEvent.click(toggle);
    expect(toggle).not.toBeChecked();
    await userEvent.click(within(rowOf(toggle)).getByRole('button', { name: 'Save' }));
    await confirmSave();

    expect(await screen.findByText('Setting saved.')).toBeInTheDocument();
    const call = fetchMock.mock.calls.find((entry) => (entry[1] ?? {}).method === 'PUT');
    expect(urlOf(call)).toBe('/api/v1/admin/settings');
    expect(JSON.parse(call[1].body)).toEqual({ key: 'ai.enabled', value: false });
  });

  it('saves a fractional budget as a number, not a string', async () => {
    const fetchMock = stubSettings();
    renderPage();

    const input = await screen.findByLabelText('Monthly budget (USD)');
    await userEvent.clear(input);
    await userEvent.type(input, '12.5');
    await userEvent.click(within(rowOf(input)).getByRole('button', { name: 'Save' }));
    await confirmSave();

    expect(await screen.findByText('Setting saved.')).toBeInTheDocument();
    const call = fetchMock.mock.calls.find((entry) => (entry[1] ?? {}).method === 'PUT');
    expect(JSON.parse(call[1].body)).toEqual({ key: 'ai.monthly_budget_usd', value: 12.5 });
  });

  it('blocks an out-of-range number with a visible error', async () => {
    const fetchMock = stubSettings();
    renderPage();

    const input = await screen.findByLabelText('Monthly budget (USD)');
    await userEvent.clear(input);
    await userEvent.type(input, '100001');

    expect(await screen.findByText('Allowed range: 0–100000')).toBeInTheDocument();
    expect(within(rowOf(input)).getByRole('button', { name: 'Save' })).toBeDisabled();
    expect(fetchMock.mock.calls.some((entry) => (entry[1] ?? {}).method === 'PUT')).toBe(false);
  });

  it('still rejects a fractional value on an integer setting', async () => {
    stubSettings();
    renderPage();

    const input = await screen.findByLabelText('Signup bonus (credits)');
    await userEvent.clear(input);
    await userEvent.type(input, '1.5');

    expect(await screen.findByText('Enter a valid number')).toBeInTheDocument();
    expect(within(rowOf(input)).getByRole('button', { name: 'Save' })).toBeDisabled();
  });

  it('saves the flat batch price per attempt as an integer', async () => {
    const fetchMock = stubSettings();
    renderPage();

    const input = await screen.findByLabelText('Credits per lesson-exercise AI marking (whole session)');
    expect(input).toHaveValue(2);
    await userEvent.clear(input);
    await userEvent.type(input, '3');
    await userEvent.click(within(rowOf(input)).getByRole('button', { name: 'Save' }));
    await confirmSave();

    expect(await screen.findByText('Setting saved.')).toBeInTheDocument();
    const call = fetchMock.mock.calls.find((entry) => (entry[1] ?? {}).method === 'PUT');
    expect(JSON.parse(call[1].body)).toEqual({ key: 'ai.credit_grading_batch_exercise', value: 3 });
  });

  it('waits for the confirmation before writing the setting', async () => {
    const fetchMock = stubSettings();
    renderPage();

    const toggle = await screen.findByLabelText('AI master switch');
    await userEvent.click(toggle);
    await userEvent.click(within(rowOf(toggle)).getByRole('button', { name: 'Save' }));

    const dialog = await screen.findByRole('dialog');
    expect(within(dialog).getByText(/AI master switch/)).toBeInTheDocument();
    expect(fetchMock.mock.calls.some((entry) => (entry[1] ?? {}).method === 'PUT')).toBe(false);

    await userEvent.click(within(dialog).getByRole('button', { name: 'Cancel' }));
    expect(fetchMock.mock.calls.some((entry) => (entry[1] ?? {}).method === 'PUT')).toBe(false);
  });

  it('is read-only for a role without settings.write', async () => {
    stubSettings();
    renderPage(
      authenticatedState({
        ...authenticatedState().auth.user,
        role: 'content_editor',
      }),
    );

    expect(
      await screen.findByText('Only the owner can change settings. You can review the current values.'),
    ).toBeInTheDocument();
    const toggle = screen.getByLabelText('AI master switch');
    expect(toggle).toBeDisabled();
    expect(within(rowOf(toggle)).getByRole('button', { name: 'Save' })).toBeDisabled();
  });
});