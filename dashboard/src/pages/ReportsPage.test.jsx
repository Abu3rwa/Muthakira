import { beforeEach, describe, expect, it } from 'vitest';
import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import ReportsPage from './ReportsPage.jsx';
import { ConfirmHost, ToastHost } from '../components/Toasts.jsx';
import {
  authenticatedState,
  english,
  errorResponse,
  jsonResponse,
  renderWithProviders,
  stubFetch,
  urlOf,
} from '../test/helpers.jsx';

const report = (id, overrides = {}) => ({
  id,
  reason: 'The answer key is wrong',
  question: { id: `q-${id}`, path: '1.1', type: 'mcq' },
  exam: { id: 'e1', exam_key: '2026-04_sec_arabic' },
  user: { name: 'Sara', email: 'sara@example.test', phone: null },
  created_at: '2026-11-12T08:00:00.000Z',
  status: 'open',
  resolved_at: null,
  resolved_by: null,
  ...overrides,
});

function renderReports() {
  return renderWithProviders(
    <>
      <ReportsPage />
      <ConfirmHost />
      <ToastHost />
    </>,
    { preloadedState: authenticatedState() },
  );
}

beforeEach(async () => {
  await english();
  localStorage.clear();
});

describe('ReportsPage', () => {
  it('keeps the modal open and retries only the failures after a partial bulk resolve', async () => {
    let r2Fails = true;
    const fetchMock = stubFetch((url) => {
      if (url.endsWith('/admin/reports/r1/resolve')) {
        return jsonResponse(report('r1', { status: 'resolved', resolved_at: '2026-11-12T09:00:00.000Z' }));
      }
      if (url.endsWith('/admin/reports/r2/resolve')) {
        return r2Fails
          ? errorResponse(409, 'REPORT_ALREADY_RESOLVED')
          : jsonResponse(report('r2', { status: 'resolved', resolved_at: '2026-11-12T09:00:00.000Z' }));
      }
      return jsonResponse({ items: [report('r1'), report('r2')], total: 2 });
    });
    renderReports();

    await screen.findAllByText('The answer key is wrong');
    await userEvent.click(screen.getByRole('checkbox', { name: 'Select all rows' }));
    await userEvent.click(screen.getByRole('button', { name: 'Resolve selected' }));

    const dialog = await screen.findByRole('dialog');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Resolve' }));

    expect(
      await within(dialog).findByText('1 of 2 could not be resolved and stay selected. Submit again to retry them.'),
    ).toBeInTheDocument();
    expect(screen.getByRole('dialog')).toBeInTheDocument();
    expect(fetchMock.mock.calls.filter((entry) => urlOf(entry).endsWith('/resolve'))).toHaveLength(2);

    r2Fails = false;
    await userEvent.click(within(screen.getByRole('dialog')).getByRole('button', { name: 'Resolve' }));

    await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument());
    const resolveCalls = fetchMock.mock.calls
      .filter((entry) => urlOf(entry).endsWith('/resolve'))
      .map((entry) => urlOf(entry));
    expect(resolveCalls).toEqual([
      '/api/v1/admin/reports/r1/resolve',
      '/api/v1/admin/reports/r2/resolve',
      '/api/v1/admin/reports/r2/resolve',
    ]);
  });
});
