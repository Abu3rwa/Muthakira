import { beforeEach, describe, expect, it } from 'vitest';
import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import SimulationsPage from './SimulationsPage.jsx';
import { ConfirmHost, ToastHost } from '../components/Toasts.jsx';
import {
  authenticatedState,
  english,
  initOf,
  jsonResponse,
  renderWithProviders,
  stubFetch,
  urlOf,
} from '../test/helpers.jsx';

const CONTENT_EDITOR = {
  id: '000000000000000000000002',
  name: 'Editor',
  email: 'editor@example.com',
  phone: null,
  kind: 'admin',
  role: 'content_editor',
  status: 'active',
};

const renderPage = (preloadedState = authenticatedState()) =>
  renderWithProviders(
    <>
      <SimulationsPage />
      <ConfirmHost />
      <ToastHost />
    </>,
    { preloadedState },
  );

const callsTo = (fetchMock, method, path) =>
  fetchMock.mock.calls.filter(
    (call) => initOf(call).method === method && urlOf(call) === `/api/v1${path}`,
  );

const activity = (overrides = {}) => ({
  id: 'a1',
  title: 'The map of Sudan',
  language: 'ar',
  instructions: 'Explore the map.',
  kind: 'map',
  objectives: [],
  minutes: 10,
  difficulty: 'easy',
  tags: [],
  subject: null,
  unit_id: null,
  lesson_id: null,
  status: 'draft',
  html_bytes: 120,
  html_version: 1,
  tracking: 'standalone',
  has_html: true,
  published_at: null,
  created_at: '2026-12-01T00:00:00.000Z',
  updated_at: '2026-12-01T00:00:00.000Z',
  ...overrides,
});

const subjects = { items: [{ id: 's1', name: 'أحياء', class_level: '1', academic_year: '2025/2026' }] };

const baseFetch = (handler, { web = { enabled: true, items: [] }, bulk } = {}) =>
  stubFetch((url, init) => {
    if (url.startsWith('/api/v1/admin/library/subjects')) return jsonResponse(subjects);
    if (url === '/api/v1/admin/web-activities') return jsonResponse(web);
    if (url === '/api/v1/admin/web-activities/bulk' && init?.method === 'PUT') {
      return jsonResponse(bulk ?? { enabled: JSON.parse(init.body).enabled, updated: 0, skipped: 0 });
    }
    return handler(url, init);
  });

const formOf = (call) => initOf(call).body;
const listCalls = (fetchMock) =>
  fetchMock.mock.calls.filter((call) => urlOf(call) === '/api/v1/admin/simulations');

beforeEach(async () => {
  await english();
});

describe('SimulationsPage', () => {
  it('lists activities with their subject, tracking and status', async () => {
    baseFetch((url) => {
      if (url === '/api/v1/admin/simulations') {
        return jsonResponse({
          items: [
            activity(),
            activity({
              id: 'a2',
              title: 'Plant cells',
              subject: { id: 's1', name: 'أحياء' },
              status: 'published',
              tracking: 'connected',
            }),
          ],
          total: 2,
        });
      }
      return jsonResponse({});
    });

    renderWithProviders(<SimulationsPage />, { preloadedState: authenticatedState() });

    expect(await screen.findByText('The map of Sudan')).toBeInTheDocument();
    expect(screen.getByText('Plant cells')).toBeInTheDocument();
    expect(screen.getByText('Standalone')).toBeInTheDocument();
    expect(screen.getByText('Connected')).toBeInTheDocument();
    expect(screen.getByText('أحياء')).toBeInTheDocument();
    expect(screen.getByText('Activities: 2')).toBeInTheDocument();
  });

  it('creates a draft from the metadata form and pasted HTML', async () => {
    const fetchMock = baseFetch((url, init) => {
      if (url === '/api/v1/admin/simulations' && init?.method === 'POST') {
        return jsonResponse(activity({ title: 'The map of Sudan' }), 201);
      }
      return jsonResponse({ items: [], total: 0 });
    });

    renderWithProviders(<SimulationsPage />, { preloadedState: authenticatedState() });

    await userEvent.click(await screen.findByRole('button', { name: 'New activity' }));
    await userEvent.type(screen.getByLabelText(/^Title/), 'The map of Sudan');
    await userEvent.type(screen.getByLabelText(/^Instructions/), 'Explore the map.');
    await userEvent.type(
      screen.getByPlaceholderText('<!doctype html> …'),
      '<!doctype html><html><body>hello</body></html>',
    );
    await userEvent.click(screen.getByRole('button', { name: 'Save activity' }));

    await waitFor(() => expect(listCalls(fetchMock).some((call) => initOf(call).method === 'POST')).toBe(true));
    const call = listCalls(fetchMock).find((entry) => initOf(entry).method === 'POST');
    const body = formOf(call);
    expect(body.get('meta')).toContain('"title":"The map of Sudan"');
    expect(body.get('meta')).toContain('"subject_id":null');
    expect(body.get('html')).toContain('hello');

    expect(await screen.findByText('The map of Sudan')).toBeInTheDocument();
  }, 20000);

  it('checks a CSV, then imports the drafts and reloads the list', async () => {
    let imported = false;
    const fetchMock = baseFetch((url, init) => {
      if (url === '/api/v1/admin/simulations/import') {
        const body = formOf([url, init]);
        if (body.get('dry_run') === 'true') {
          return jsonResponse({
            dry_run: true,
            total: 1,
            rows: [{ line: 2, title: 'Sudan geography quiz', subject: null, bytes: 900, tracking: 'connected' }],
          });
        }
        imported = true;
        return jsonResponse(
          { dry_run: false, created: 1, rows: [{ line: 2, id: 'a9', title: 'Sudan geography quiz' }] },
          201,
        );
      }
      if (url.startsWith('/api/v1/admin/simulations')) {
        return jsonResponse(
          imported
            ? { items: [activity({ id: 'a9', title: 'Sudan geography quiz' })], total: 1 }
            : { items: [], total: 0 },
        );
      }
      return jsonResponse({});
    });

    renderWithProviders(<SimulationsPage />, { preloadedState: authenticatedState() });

    await userEvent.click(await screen.findByRole('button', { name: 'Import CSV' }));
    await userEvent.type(screen.getByLabelText('Or paste the CSV here'), 'title,language,instructions,html\nx,ar,y,z\n');
    await userEvent.click(screen.getByRole('button', { name: 'Check file' }));

    expect(await screen.findByText('Ready to import: 1 drafts')).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'Import drafts (1)' }));

    await waitFor(() => expect(imported).toBe(true));
    expect(await screen.findByText('Sudan geography quiz')).toBeInTheDocument();
    const apply = fetchMock.mock.calls.find(
      (call) => urlOf(call) === '/api/v1/admin/simulations/import' && formOf(call).get('dry_run') === 'false',
    );
    expect(apply).toBeTruthy();
  }, 20000);

  it('previews an activity document in an isolated frame', async () => {
    baseFetch((url) => {
      if (url === '/api/v1/admin/simulations') return jsonResponse({ items: [activity()], total: 1 });
      if (url === '/api/v1/admin/simulations/a1/html') {
        return new Response('<!doctype html><html><body>Hello map</body></html>', { status: 200 });
      }
      return jsonResponse({});
    });

    renderWithProviders(<SimulationsPage />, { preloadedState: authenticatedState() });

    await userEvent.click(await screen.findByRole('button', { name: 'Preview' }));

    const frame = await screen.findByTitle('The map of Sudan');
    expect(frame.getAttribute('srcdoc')).toContain('Hello map');
    expect(frame).toHaveAttribute('sandbox', 'allow-scripts');
  });

  it('publishes a draft from the table', async () => {
    baseFetch((url) => {
      if (url === '/api/v1/admin/simulations/a1/publish') {
        return jsonResponse(activity({ status: 'published' }));
      }
      if (url === '/api/v1/admin/simulations') return jsonResponse({ items: [activity()], total: 1 });
      return jsonResponse({});
    });

    renderWithProviders(<SimulationsPage />, { preloadedState: authenticatedState() });

    await userEvent.click(await screen.findByRole('button', { name: 'Publish' }));

    await waitFor(() =>
      expect(screen.getByRole('button', { name: 'Unpublish' })).toBeInTheDocument(),
    );
  });
});

describe('SimulationsPage archiving', () => {
  it('confirms before archiving, sends one request, and shows the toast', async () => {
    const fetchMock = baseFetch((url, init) => {
      if (url === '/api/v1/admin/simulations/a1' && init?.method === 'DELETE') {
        return jsonResponse({ id: 'a1' });
      }
      if (url === '/api/v1/admin/simulations') return jsonResponse({ items: [activity()], total: 1 });
      return jsonResponse({});
    });

    renderPage();

    await userEvent.click(await screen.findByRole('button', { name: 'Delete' }));
    expect(
      await screen.findByText('Delete this activity from the catalog?'),
    ).toBeInTheDocument();

    await userEvent.click(screen.getByRole('button', { name: 'Cancel' }));
    await waitFor(() =>
      expect(screen.queryByText('Delete this activity from the catalog?')).not.toBeInTheDocument(),
    );
    expect(callsTo(fetchMock, 'DELETE', '/admin/simulations/a1')).toHaveLength(0);
    expect(screen.getByText('The map of Sudan')).toBeInTheDocument();

    await userEvent.click(screen.getByRole('button', { name: 'Delete' }));
    await userEvent.click(await screen.findByRole('button', { name: 'Archive activity' }));

    await waitFor(() =>
      expect(callsTo(fetchMock, 'DELETE', '/admin/simulations/a1')).toHaveLength(1),
    );
    await waitFor(() => expect(screen.queryByText('The map of Sudan')).not.toBeInTheDocument());
    expect(await screen.findByText('Activity archived')).toBeInTheDocument();
  }, 20000);

  it('keeps the row and reports when archiving fails', async () => {
    baseFetch((url, init) => {
      if (url === '/api/v1/admin/simulations/a1' && init?.method === 'DELETE') {
        return jsonResponse({ error: { code: 'INTERNAL_ERROR', message: 'boom' } }, 500);
      }
      if (url === '/api/v1/admin/simulations') return jsonResponse({ items: [activity()], total: 1 });
      return jsonResponse({});
    });

    renderPage();

    await userEvent.click(await screen.findByRole('button', { name: 'Delete' }));
    await userEvent.click(await screen.findByRole('button', { name: 'Archive activity' }));

    expect(await screen.findByRole('alert')).toBeInTheDocument();
    expect(screen.getByText('The map of Sudan')).toBeInTheDocument();
  }, 20000);

  it('filters to archived activities and restores one to draft', async () => {
    const archived = activity({
      status: 'draft',
      archived_at: '2026-12-04T00:00:00.000Z',
      selling: { mode: 'free', price_credits: 0, duration_days: null, pricing_version: 1 },
    });
    const fetchMock = baseFetch((url, init) => {
      if (url === '/api/v1/admin/simulations/a1/restore' && init?.method === 'POST') {
        return jsonResponse({ ...archived, archived_at: null });
      }
      if (url.startsWith('/api/v1/admin/simulations')) {
        return String(url).includes('archived=true')
          ? jsonResponse({ items: [archived], total: 1 })
          : jsonResponse({ items: [], total: 0 });
      }
      return jsonResponse({});
    });

    renderPage();

    await waitFor(() => expect(screen.queryByText('The map of Sudan')).not.toBeInTheDocument());
    await userEvent.selectOptions(screen.getByLabelText('Catalog'), 'true');

    expect(await screen.findByText('The map of Sudan')).toBeInTheDocument();
    expect(screen.getByText('Archived', { selector: '.badge' })).toBeInTheDocument();
    const archivedList = fetchMock.mock.calls.find(
      (call) => urlOf(call).includes('/admin/simulations?') && urlOf(call).includes('archived=true'),
    );
    expect(archivedList).toBeTruthy();

    await userEvent.click(screen.getByRole('button', { name: 'Restore' }));

    await waitFor(() => expect(callsTo(fetchMock, 'POST', '/admin/simulations/a1/restore')).toHaveLength(1));
    expect(await screen.findByText('Activity restored to draft')).toBeInTheDocument();
  }, 20000);

  it('shows free or paid access with price and days in the list', async () => {
    baseFetch((url) => {
      if (url === '/api/v1/admin/simulations') {
        return jsonResponse({
          items: [
            activity(),
            activity({
              id: 'a2',
              title: 'Paid map',
              status: 'published',
              selling: { mode: 'paid', price_credits: 5, duration_days: 30, pricing_version: 2 },
            }),
          ],
          total: 2,
        });
      }
      return jsonResponse({});
    });

    renderPage();

    expect(await screen.findByText('Free')).toBeInTheDocument();
    expect(screen.getByText('Paid')).toBeInTheDocument();
    expect(screen.getByText('5 credits · 30 days')).toBeInTheDocument();
  });
});

describe('SimulationsPage pricing', () => {
  const priced = () =>
    activity({
      status: 'published',
      selling: { mode: 'free', price_credits: 0, duration_days: null, pricing_version: 2 },
    });

  const pricingFetch = (fetchMockHandler) =>
    stubFetch((url, init) => {
      if (url.startsWith('/api/v1/admin/library/subjects')) return jsonResponse(subjects);
      if (url === '/api/v1/admin/simulations/a1/html') {
        return new Response('<!doctype html><html><body>Map</body></html>', { status: 200 });
      }
      if (url === '/api/v1/admin/simulations/a1/access' && init?.method === 'PUT') {
        const body = JSON.parse(init.body);
        return jsonResponse({
          ...priced(),
          selling: {
            mode: body.access_mode,
            price_credits: body.unlock_cost_credits,
            duration_days: body.access_duration_days,
            pricing_version: body.pricing_version,
          },
        });
      }
      if (url === '/api/v1/admin/simulations/a1' && init?.method === 'PUT') {
        return jsonResponse(priced());
      }
      if (url === '/api/v1/admin/simulations') return jsonResponse({ items: [priced()], total: 1 });
      return fetchMockHandler(url, init);
    });

  it('saves owner pricing through the access endpoint with the pricing version', async () => {
    const fetchMock = pricingFetch(() => jsonResponse({}));

    renderPage();

    await userEvent.click(await screen.findByRole('button', { name: 'Edit' }));
    await screen.findByDisplayValue('The map of Sudan');

    await userEvent.selectOptions(screen.getByRole('combobox', { name: /Access/ }), 'paid');
    await userEvent.type(screen.getByLabelText(/Credit price/), '5');
    await userEvent.type(screen.getByLabelText(/Access duration/), '30');
    await userEvent.click(screen.getByRole('button', { name: 'Save activity' }));

    await waitFor(() =>
      expect(callsTo(fetchMock, 'PUT', '/admin/simulations/a1/access')).toHaveLength(1),
    );
    const body = JSON.parse(initOf(callsTo(fetchMock, 'PUT', '/admin/simulations/a1/access')[0]).body);
    expect(body).toEqual({
      access_mode: 'paid',
      unlock_cost_credits: 5,
      access_duration_days: 30,
      pricing_version: 2,
    });
    expect(callsTo(fetchMock, 'PUT', '/admin/simulations/a1')).toHaveLength(1);
    expect(await screen.findByText('Access settings saved')).toBeInTheDocument();
  }, 20000);

  it('refuses a paid mode without a valid credit price or duration', async () => {
    const fetchMock = pricingFetch(() => jsonResponse({}));

    renderPage();

    await userEvent.click(await screen.findByRole('button', { name: 'Edit' }));
    await screen.findByDisplayValue('The map of Sudan');
    await userEvent.selectOptions(screen.getByRole('combobox', { name: /Access/ }), 'paid');
    await userEvent.clear(screen.getByLabelText(/Credit price/));
    await userEvent.type(screen.getByLabelText(/Credit price/), '0');
    await userEvent.type(screen.getByLabelText(/Access duration/), '0');
    await userEvent.click(screen.getByRole('button', { name: 'Save activity' }));

    expect(await screen.findByText('Enter a whole number of credits, at least 1.')).toBeInTheDocument();
    expect(screen.getByText('Enter a whole number of days, at least 1.')).toBeInTheDocument();
    expect(callsTo(fetchMock, 'PUT', '/admin/simulations/a1/access')).toHaveLength(0);
    expect(callsTo(fetchMock, 'PUT', '/admin/simulations/a1')).toHaveLength(0);
  }, 20000);

  it('gives content editors a read-only access summary', async () => {
    baseFetch((url) => {
      if (url === '/api/v1/admin/simulations/a1/html') {
        return new Response('<!doctype html><html><body>Map</body></html>', { status: 200 });
      }
      if (url === '/api/v1/admin/simulations') return jsonResponse({ items: [priced()], total: 1 });
      return jsonResponse({});
    });

    renderPage(authenticatedState(CONTENT_EDITOR));

    await userEvent.click(await screen.findByRole('button', { name: 'Edit' }));
    await screen.findByDisplayValue('The map of Sudan');

    expect(screen.getByText('This activity is free for all students.')).toBeInTheDocument();
    expect(screen.getByText('Only an owner can change the price or duration.')).toBeInTheDocument();
    expect(screen.queryByRole('combobox', { name: /Access/ })).not.toBeInTheDocument();
  }, 20000);
});

describe('SimulationsPage website play', () => {
  const webItem = (overrides = {}) => ({
    activity_id: 'a1',
    title: 'The map of Sudan',
    version: 2,
    approved: true,
    approved_version: 2,
    stale: false,
    disabled: false,
    eligible: true,
    reason: null,
    ...overrides,
  });

  it('shows live, paused and unavailable states in the owner column', async () => {
    baseFetch(
      (url) => {
        if (url === '/api/v1/admin/simulations') {
          return jsonResponse({
            items: [
              activity(),
              activity({ id: 'a2', title: 'Plant cells', status: 'published' }),
              activity({ id: 'a3', title: 'Draft map' }),
            ],
            total: 3,
          });
        }
        return jsonResponse({});
      },
      {
        web: {
          enabled: true,
          items: [
            webItem(),
            webItem({ activity_id: 'a2', disabled: true }),
            webItem({ activity_id: 'a3', eligible: false, reason: 'not_published' }),
          ],
        },
      },
    );

    renderPage();

    expect(await screen.findByText('The map of Sudan')).toBeInTheDocument();
    expect(screen.getByText('Website')).toBeInTheDocument();
    expect(await screen.findByText('Live')).toBeInTheDocument();
    expect(screen.getByText('Paused')).toBeInTheDocument();
    expect(screen.getByText('Not available')).toBeInTheDocument();
    expect(screen.getByText('Not published yet')).toBeInTheDocument();
  }, 20000);

  it('never shows website controls to content editors and never fetches status for them', async () => {
    const fetchMock = baseFetch((url) => {
      if (url === '/api/v1/admin/simulations') return jsonResponse({ items: [activity()], total: 1 });
      return jsonResponse({});
    });

    renderPage(authenticatedState(CONTENT_EDITOR));

    expect(await screen.findByText('The map of Sudan')).toBeInTheDocument();
    expect(screen.queryByText('Website')).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Enable all' })).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Pause all' })).not.toBeInTheDocument();
    expect(fetchMock.mock.calls.some((call) => urlOf(call).includes('/admin/web-activities'))).toBe(false);
  }, 20000);

  it('confirms bulk enable once and reports what was enabled and skipped', async () => {
    const fetchMock = baseFetch(
      (url) => {
        if (url === '/api/v1/admin/simulations') return jsonResponse({ items: [activity()], total: 1 });
        return jsonResponse({});
      },
      { bulk: { enabled: true, updated: 3, skipped: 1 } },
    );

    renderPage();

    await userEvent.click(await screen.findByRole('button', { name: 'Enable all' }));
    const dialog = await screen.findByRole('dialog');
    expect(within(dialog).getByText('Enable website play for all?')).toBeInTheDocument();
    await userEvent.click(within(dialog).getByRole('button', { name: 'Enable all' }));

    await waitFor(() => expect(callsTo(fetchMock, 'PUT', '/admin/web-activities/bulk')).toHaveLength(1));
    expect(JSON.parse(initOf(callsTo(fetchMock, 'PUT', '/admin/web-activities/bulk')[0]).body))
      .toEqual({ enabled: true });
    expect(
      await screen.findByText('Enabled 3 activities on the website; skipped 1 that are not eligible.'),
    ).toBeInTheDocument();
    await waitFor(() =>
      expect(fetchMock.mock.calls.filter((call) => urlOf(call) === '/api/v1/admin/web-activities')).toHaveLength(2),
    );
  }, 20000);

  it('pauses every activity after a destructive confirmation', async () => {
    const fetchMock = baseFetch(
      (url) => {
        if (url === '/api/v1/admin/simulations') return jsonResponse({ items: [activity()], total: 1 });
        return jsonResponse({});
      },
      { bulk: { enabled: false, updated: 2 } },
    );

    renderPage();

    await userEvent.click(await screen.findByRole('button', { name: 'Pause all' }));
    const dialog = await screen.findByRole('dialog');
    expect(within(dialog).getByText('Pause website play for all?')).toBeInTheDocument();
    await userEvent.click(within(dialog).getByRole('button', { name: 'Pause all' }));

    await waitFor(() => expect(callsTo(fetchMock, 'PUT', '/admin/web-activities/bulk')).toHaveLength(1));
    expect(JSON.parse(initOf(callsTo(fetchMock, 'PUT', '/admin/web-activities/bulk')[0]).body))
      .toEqual({ enabled: false });
    expect(await screen.findByText('Paused website play for 2 activities.')).toBeInTheDocument();
  }, 20000);

  it('notices when the server setting currently blocks website play', async () => {
    baseFetch(
      (url) => {
        if (url === '/api/v1/admin/simulations') return jsonResponse({ items: [activity()], total: 1 });
        return jsonResponse({});
      },
      { web: { enabled: false, items: [] } },
    );

    renderPage();

    expect(
      await screen.findByText(/Website play is off in the server settings/),
    ).toBeInTheDocument();
  }, 20000);

  it('reports a failed website status load and retries it', async () => {
    let attempts = 0;
    stubFetch((url) => {
      if (url.startsWith('/api/v1/admin/library/subjects')) return jsonResponse(subjects);
      if (url === '/api/v1/admin/web-activities') {
        attempts += 1;
        return attempts === 1
          ? jsonResponse({ error: { code: 'INTERNAL_ERROR', message: 'boom' } }, 500)
          : jsonResponse({ enabled: true, items: [] });
      }
      if (url === '/api/v1/admin/simulations') return jsonResponse({ items: [activity()], total: 1 });
      return jsonResponse({});
    });

    renderPage();

    expect(await screen.findByText('Could not load website status.')).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'Try again' }));
    await waitFor(() => expect(attempts).toBe(2));
    await waitFor(() =>
      expect(screen.queryByText('Could not load website status.')).not.toBeInTheDocument(),
    );
  }, 20000);
});
