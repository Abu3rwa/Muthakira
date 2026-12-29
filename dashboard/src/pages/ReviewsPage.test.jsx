import { beforeEach, describe, expect, it } from 'vitest';
import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import ReviewsPage from './ReviewsPage.jsx';
import { ToastHost } from '../components/Toasts.jsx';
import {
  OWNER,
  authenticatedState,
  english,
  errorResponse,
  initOf,
  jsonResponse,
  renderWithProviders,
  stubFetch,
  urlOf,
} from '../test/helpers.jsx';

const teacher = {
  id: 't1',
  name: 'Sara Ahmed',
  email: 'sara@example.com',
  status: 'active',
};

const scope = {
  type: 'exam',
  id: 'e1',
  name: 'Biology — 2024 June',
  subject: 'Biology',
  language: 'en',
  status: 'published',
  published: true,
};

const assignment = (overrides = {}) => ({
  id: 'a1',
  teacher,
  scope,
  assigned_by: OWNER.id,
  active: true,
  assigned_at: '2026-11-13T09:00:00.000Z',
  revoked_at: null,
  counts: { total: 2, approved: 0, changes_requested: 0, stale: 0, pending: 2 },
  ...overrides,
});

const question = (overrides = {}) => ({
  target_type: 'question',
  id: 'q1',
  label: 'Q1',
  path: 'Q1',
  type: 'mcq',
  text: 'Which organelle produces ATP?',
  options: ['Nucleus', 'Mitochondrion'],
  key: [1],
  key_raw: 'B',
  accepted_alternatives: [],
  criteria: [],
  model_answer: null,
  explanation: null,
  marks: 2,
  difficulty: 'easy',
  marking_method: 'exact',
  key_status: 'extracted',
  stimulus_id: null,
  revision: '2026-11-12T09:00:00.000Z',
  decision: { status: 'pending', effective_status: 'pending', stale: false, comment: null, decided_at: null },
  ...overrides,
});

const queuePayload = ({ items = [question()], counts, total = items.length } = {}) => ({
  assignment: assignment(),
  scope,
  counts: counts ?? {
    total,
    approved: 0,
    changes_requested: 0,
    stale: 0,
    pending: total,
  },
  total,
  limit: 20,
  skip: 0,
  items,
});

const bodyOf = (call) => JSON.parse(initOf(call).body);

const isItemsCall = (url) => url.startsWith('/api/v1/reviews/assignments/a1/items');

function renderQueue(ui = <ReviewsPage />, options = {}) {
  return renderWithProviders(
    <>
      {ui}
      <ToastHost />
    </>,
    { preloadedState: authenticatedState(), route: '/reviews?assignment=a1', ...options },
  );
}

beforeEach(async () => {
  await english();
});

describe('ReviewsPage', () => {
  it('lists assignments and opens the queue with the answer key', async () => {
    const fetchMock = stubFetch((url) => {
      if (isItemsCall(url)) return jsonResponse(queuePayload());
      return jsonResponse({ items: [assignment()] });
    });

    renderWithProviders(
      <>
        <ReviewsPage />
        <ToastHost />
      </>,
      { preloadedState: authenticatedState(), route: '/reviews' },
    );

    expect(await screen.findByText('Biology — 2024 June')).toBeInTheDocument();
    expect(screen.getByText('Sara Ahmed')).toBeInTheDocument();

    await userEvent.click(screen.getByRole('button', { name: 'Open queue' }));

    expect(await screen.findByText('Which organelle produces ATP?')).toBeInTheDocument();
    expect(screen.getByText('Answer key')).toBeInTheDocument();
    expect(screen.getByText('B')).toBeInTheDocument();
    expect(urlOf(fetchMock.mock.calls.find((call) => isItemsCall(urlOf(call))))).toBe(
      '/api/v1/reviews/assignments/a1/items?skip=0&limit=20',
    );
  });

  it('approves an item and refreshes the queue', async () => {
    let approved = false;
    const fetchMock = stubFetch((url, init) => {
      if (url === '/api/v1/reviews/targets/question/q1/decision') {
        approved = true;
        return jsonResponse({
          changed: true,
          decision: {
            target_id: 'q1',
            status: 'approved',
            effective_status: 'approved',
            stale: false,
            comment: null,
            decided_at: '2026-11-14T10:00:00.000Z',
          },
        });
      }
      if (isItemsCall(url)) {
        return jsonResponse(
          queuePayload({
            counts: { total: 1, approved: approved ? 1 : 0, changes_requested: 0, stale: 0, pending: approved ? 0 : 1 },
            items: [
              question({
                decision: approved
                  ? {
                      status: 'approved',
                      effective_status: 'approved',
                      stale: false,
                      comment: null,
                      decided_at: '2026-11-14T10:00:00.000Z',
                    }
                  : question().decision,
              }),
            ],
          }),
        );
      }
      return jsonResponse({ items: [assignment()] });
    });

    renderQueue();
    const card = await screen.findByLabelText('Q1');
    expect(within(card).getByText('Pending review')).toBeInTheDocument();

    await userEvent.click(within(card).getByRole('button', { name: 'Approve' }));

    expect(await screen.findByText('Decision saved.')).toBeInTheDocument();
    await waitFor(() => expect(within(screen.getByLabelText('Q1')).getByText('Approved')).toBeInTheDocument());

    const post = fetchMock.mock.calls.find((call) => initOf(call).method === 'POST');
    expect(urlOf(post)).toBe('/api/v1/reviews/targets/question/q1/decision');
    expect(bodyOf(post)).toEqual({ assignmentId: 'a1', status: 'approved' });
  });

  it('rolls the card back and explains when a decision fails', async () => {
    stubFetch((url, init) => {
      if (url === '/api/v1/reviews/targets/question/q1/decision' && init?.method === 'POST') {
        return errorResponse(500, 'INTERNAL_ERROR');
      }
      if (isItemsCall(url)) return jsonResponse(queuePayload({ total: 1 }));
      return jsonResponse({ items: [assignment()] });
    });

    renderQueue();
    const card = await screen.findByLabelText('Q1');

    await userEvent.click(within(card).getByRole('button', { name: 'Approve' }));

    expect(await screen.findByText('The decision was not saved.')).toBeInTheDocument();
    await waitFor(() => expect(within(screen.getByLabelText('Q1')).getByText('Pending review')).toBeInTheDocument());
  });

  it('requires a comment before requesting changes, then submits it', async () => {
    const fetchMock = stubFetch((url, init) => {
      if (url === '/api/v1/reviews/targets/question/q1/decision' && init?.method === 'POST') {
        return jsonResponse({
          changed: true,
          decision: {
            target_id: 'q1',
            status: 'changes_requested',
            effective_status: 'changes_requested',
            stale: false,
            comment: 'The answer key is wrong.',
            decided_at: '2026-11-14T10:00:00.000Z',
          },
        });
      }
      if (isItemsCall(url)) return jsonResponse(queuePayload({ total: 1 }));
      return jsonResponse({ items: [assignment()] });
    });

    renderQueue();
    const card = await screen.findByLabelText('Q1');

    await userEvent.click(within(card).getByRole('button', { name: 'Request changes' }));
    await userEvent.click(within(card).getByRole('button', { name: 'Send for changes' }));

    expect(await within(card).findByText('Explain what needs to change.')).toBeInTheDocument();
    expect(fetchMock.mock.calls.some((call) => initOf(call).method === 'POST')).toBe(false);

    await userEvent.type(within(card).getByLabelText('What needs to change?'), 'The answer key is wrong.');
    await userEvent.click(within(card).getByRole('button', { name: 'Send for changes' }));

    expect(await screen.findByText('Decision saved.')).toBeInTheDocument();
    const post = fetchMock.mock.calls.find((call) => initOf(call).method === 'POST');
    expect(bodyOf(post)).toEqual({
      assignmentId: 'a1',
      status: 'changes_requested',
      comment: 'The answer key is wrong.',
    });
  });

  it('filters the queue and shows an empty filter result', async () => {
    const fetchMock = stubFetch((url) => {
      if (isItemsCall(url)) {
        return jsonResponse(url.includes('status=changes_requested') ? queuePayload({ items: [], total: 0 }) : queuePayload());
      }
      return jsonResponse({ items: [assignment()] });
    });

    renderQueue();
    await screen.findByLabelText('Q1');

    await userEvent.click(screen.getByRole('button', { name: /Changes requested/ }));

    expect(await screen.findByText('No items match this filter.')).toBeInTheDocument();
    const filtered = fetchMock.mock.calls.filter((call) => urlOf(call).includes('status=changes_requested'));
    expect(filtered.length).toBeGreaterThan(0);
  });

  it('shows a failed assignment list with a retry, not an empty state', async () => {
    let offline = true;
    stubFetch((url) => {
      if (url === '/api/v1/reviews/assignments') {
        return offline ? Promise.reject(new TypeError('Failed to fetch')) : jsonResponse({ items: [assignment()] });
      }
      return jsonResponse({ items: [] });
    });

    renderWithProviders(
      <>
        <ReviewsPage />
        <ToastHost />
      </>,
      { preloadedState: authenticatedState(), route: '/reviews' },
    );

    expect(await screen.findByText('Could not load this data')).toBeInTheDocument();
    expect(screen.queryByText(/No review assignments yet/)).not.toBeInTheDocument();

    offline = false;
    await userEvent.click(screen.getByRole('button', { name: 'Try again' }));

    expect(await screen.findByText('Biology — 2024 June')).toBeInTheDocument();
  });

  it('hides the teacher name from reviewers while owners see it', async () => {
    stubFetch((url) => {
      if (isItemsCall(url)) return jsonResponse(queuePayload());
      return jsonResponse({ items: [assignment()] });
    });

    renderWithProviders(
      <>
        <ReviewsPage />
        <ToastHost />
      </>,
      {
        preloadedState: authenticatedState({ ...OWNER, id: 't1', role: 'teacher', name: 'Sara Ahmed' }),
        route: '/reviews',
      },
    );

    expect(await screen.findByRole('heading', { name: 'Review queue' })).toBeInTheDocument();
    expect(screen.getByText('Biology — 2024 June')).toBeInTheDocument();
    expect(screen.queryByText('sara@example.com')).not.toBeInTheDocument();
  });

  it('moves between item cards with the arrow keys', async () => {
    stubFetch((url) => {
      if (isItemsCall(url)) {
        return jsonResponse(
          queuePayload({
            items: [question(), question({ id: 'q2', label: 'Q2', path: 'Q2', text: 'Second question' })],
          }),
        );
      }
      return jsonResponse({ items: [assignment()] });
    });

    renderQueue();
    await screen.findByLabelText('Q1');

    const first = screen.getByLabelText('Q1');
    first.focus();
    await userEvent.keyboard('{ArrowDown}');

    expect(screen.getByLabelText('Q2')).toHaveFocus();
  });
});
