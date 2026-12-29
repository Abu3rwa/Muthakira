import { beforeEach, describe, expect, it } from 'vitest';
import { screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import LibraryPage from './LibraryPage.jsx';
import {
  OWNER,
  authenticatedState,
  english,
  jsonResponse,
  renderWithProviders,
  stubFetch,
} from '../test/helpers.jsx';

const report = (overrides = {}) => ({
  ok: true,
  checked_at: '2026-11-26T10:00:00.000Z',
  summary: { pass: 6, fail: 0, warn: 2, skipped: 2 },
  checks: [
    { id: 'owner_actor', label: 'Owner authorization', status: 'pass', cause: null, details: null },
    { id: 'content_contract', label: 'Canonical content contract', status: 'pass', cause: null, details: null },
    { id: 'text_projection', label: 'Text projection', status: 'pass', cause: null, details: null },
    { id: 'privacy_projection', label: 'Student privacy projection', status: 'pass', cause: null, details: null },
    { id: 'card_safe_subset', label: 'Card-safe block subset', status: 'pass', cause: null, details: null },
    { id: 'storage', label: 'MongoDB and GridFS storage', status: 'pass', cause: null, details: null },
    { id: 'asset_variants', label: 'Asset variant readiness', status: 'skipped', cause: 'This service stores originals only', details: null },
    { id: 'published_asset', label: 'Published asset download', status: 'skipped', cause: 'No ready, non-restricted textbook asset exists to verify', details: null },
    { id: 'migration_readiness', label: 'Canonical v2 migration', status: 'warn', cause: '3 lesson(s) are still below content_version 2', details: null },
    { id: 'client_renderers', label: 'On-device rendering', status: 'warn', cause: 'The server cannot verify on-device rendering', details: null },
  ],
  ...overrides,
});

const stubLibrary = (diagnosticsHandler) =>
  stubFetch((url) => {
    if (url.startsWith('/api/v1/admin/library/subjects?')) return jsonResponse({ items: [] });
    if (url === '/api/v1/admin/library/catalog') return jsonResponse({});
    if (url === '/api/v1/admin/library/diagnostics/delivery') return diagnosticsHandler();
    return jsonResponse({});
  });

beforeEach(async () => {
  await english();
});

describe('LibraryPage delivery diagnostics', () => {
  it('runs the rehearsal and shows each check for the owner', async () => {
    let calls = 0;
    const fetchMock = stubLibrary(() => {
      calls += 1;
      return jsonResponse(report());
    });

    renderWithProviders(<LibraryPage />, { preloadedState: authenticatedState() });

    const run = await screen.findByRole('button', { name: 'Run test' });
    expect(screen.queryByText('All checks passed')).not.toBeInTheDocument();

    await userEvent.click(run);

    expect(await screen.findByText('All checks passed')).toBeInTheDocument();
    expect(screen.getByText('6 passed · 2 warning(s) · 0 failed · 2 skipped')).toBeInTheDocument();
    expect(screen.getByText('Owner access')).toBeInTheDocument();
    expect(screen.getByText('Content contract')).toBeInTheDocument();
    expect(screen.getByText('Student privacy projection')).toBeInTheDocument();
    expect(screen.getByText('Asset variant readiness')).toBeInTheDocument();
    expect(screen.getByText('Published asset download')).toBeInTheDocument();
    expect(
      screen.getByText('No ready, non-restricted textbook asset exists to verify'),
    ).toBeInTheDocument();
    expect(screen.getByText('3 lesson(s) are still below content_version 2')).toBeInTheDocument();
    expect(screen.getByText('On-device rendering')).toBeInTheDocument();
    expect(screen.getAllByText('Pass')).toHaveLength(6);
    expect(screen.getAllByText('Warning')).toHaveLength(2);
    expect(screen.getAllByText('Skipped')).toHaveLength(2);
    expect(calls).toBe(1);

    expect(fetchMock.mock.calls.some((call) => call[0] === '/api/v1/admin/library/diagnostics/delivery')).toBe(true);
  });

  it('reports a failed rehearsal without pretending it passed', async () => {
    stubLibrary(() =>
      jsonResponse(
        report({
          ok: false,
          summary: { pass: 1, fail: 1, warn: 0, skipped: 0 },
          checks: [
            { id: 'owner_actor', label: 'Owner authorization', status: 'pass', cause: null, details: null },
            {
              id: 'active_release',
              label: 'Active release integrity',
              status: 'fail',
              cause: 'An active release points at lessons that do not exist',
              details: null,
            },
          ],
        }),
      ),
    );

    renderWithProviders(<LibraryPage />, { preloadedState: authenticatedState() });

    await userEvent.click(await screen.findByRole('button', { name: 'Run test' }));

    expect(await screen.findByText('1 check(s) failed')).toBeInTheDocument();
    expect(screen.getByText('Active release integrity')).toBeInTheDocument();
    expect(
      screen.getByText('An active release points at lessons that do not exist'),
    ).toBeInTheDocument();
    expect(screen.queryByText('All checks passed')).not.toBeInTheDocument();
  });

  it('does not offer the rehearsal to a non-owner admin', async () => {
    stubLibrary(() => jsonResponse(report()));
    const editor = { ...OWNER, id: '000000000000000000000002', role: 'admin' };

    renderWithProviders(<LibraryPage />, { preloadedState: authenticatedState(editor) });

    await waitFor(() => expect(screen.getByText('Subjects')).toBeInTheDocument());
    expect(screen.queryByRole('button', { name: 'Run test' })).not.toBeInTheDocument();
    expect(screen.queryByText('Test textbook delivery')).not.toBeInTheDocument();
  });
});
