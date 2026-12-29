import { beforeEach, describe, expect, it } from 'vitest';
import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import ReviewPanel from './ReviewPanel.jsx';
import { ConfirmHost, ToastHost } from './Toasts.jsx';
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

const scope = {
  type: 'subject',
  id: 's1',
  name: 'الأحياء',
  class_level: '1',
  language: 'ar',
  published: false,
};

const assignment = (overrides = {}) => ({
  id: 'a1',
  teacher: { id: 't1', name: 'Sara Ahmed', email: 'sara@example.com', status: 'active' },
  scope,
  assigned_by: OWNER.id,
  active: true,
  assigned_at: '2026-11-13T09:00:00.000Z',
  revoked_at: null,
  counts: { total: 3, approved: 1, changes_requested: 1, stale: 1, pending: 1 },
  ...overrides,
});

const summary = (overrides = {}) => ({
  scope,
  target_type: 'lesson',
  assignments: [assignment()],
  item_counts: { total: 3, approved: 1, changes_requested: 1, stale: 1, pending: 1 },
  comments: [
    {
      target_type: 'lesson',
      target_id: 'l1',
      target_label: 'الميتوكوندريا',
      teacher: { id: 't1', name: 'Sara Ahmed', email: 'sara@example.com' },
      comment: 'The definition of ATP is wrong.',
      decided_at: '2026-11-13T12:00:00.000Z',
    },
  ],
  ...overrides,
});

const teacherRow = (overrides = {}) => ({
  id: 't2',
  name: 'Hana Omar',
  email: 'hana@example.com',
  language: 'ar',
  status: 'active',
  assignment_count: 0,
  created_at: '2026-11-10T09:00:00.000Z',
  last_login_at: null,
  ...overrides,
});

const bodyOf = (call) => JSON.parse(initOf(call).body);

const summaryCall = (url) => url.startsWith('/api/v1/admin/reviews/summary?');

function renderPanel(state = authenticatedState()) {
  return renderWithProviders(
    <>
      <ReviewPanel scopeType="subject" scopeId="s1" />
      <ConfirmHost />
      <ToastHost />
    </>,
    { preloadedState: state, route: '/library' },
  );
}

function stubPanel({ payload = summary(), teachers = [teacherRow()] } = {}) {
  return stubFetch((url, init) => {
    if (summaryCall(url)) return jsonResponse(payload);
    if (url === '/api/v1/admin/teachers') return jsonResponse({ items: teachers, pending_invitations: 0 });
    if (url === '/api/v1/admin/reviews/assignments' && init?.method === 'POST') {
      return jsonResponse({ created: 1, existing: 0, items: [assignment()] }, 201);
    }
    if (url.startsWith('/api/v1/admin/reviews/assignments/') && init?.method === 'DELETE') {
      return jsonResponse({ assignment: assignment({ active: false }), changed: true });
    }
    return jsonResponse({});
  });
}

beforeEach(async () => {
  await english();
});

describe('ReviewPanel', () => {
  it('shows review progress, stale content and outstanding comments', async () => {
    stubPanel();
    renderPanel();

    expect(await screen.findByText('Teacher review')).toBeInTheDocument();
    expect(screen.getByText('The content changed after this decision.')).toBeInTheDocument();
    expect(screen.getAllByText('Sara Ahmed').length).toBeGreaterThan(0);
    expect(screen.getByText('sara@example.com')).toBeInTheDocument();
    expect(screen.getByText('Outstanding comments')).toBeInTheDocument();
    expect(screen.getByText('The definition of ATP is wrong.')).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Open queue' })).toHaveAttribute(
      'href',
      '/reviews?assignment=a1',
    );
  });

  it('assigns a teacher that is not reviewing yet', async () => {
    const fetchMock = stubPanel();
    renderPanel();

    const select = await screen.findByLabelText('Teacher');
    expect(within(select).getByRole('option', { name: 'Hana Omar' })).toBeInTheDocument();
    expect(within(select).queryByRole('option', { name: 'Sara Ahmed' })).not.toBeInTheDocument();

    await userEvent.selectOptions(select, 't2');
    await userEvent.click(screen.getByRole('button', { name: 'Assign' }));

    expect(await screen.findByText('Review assignment added.')).toBeInTheDocument();

    const post = fetchMock.mock.calls.find((call) => initOf(call).method === 'POST');
    expect(urlOf(post)).toBe('/api/v1/admin/reviews/assignments');
    expect(bodyOf(post)).toEqual({ teacherId: 't2', scopes: [{ type: 'subject', id: 's1' }] });
  });

  it('lets the owner remove an assignment after confirmation', async () => {
    const fetchMock = stubPanel();
    renderPanel();

    await userEvent.click(await screen.findByRole('button', { name: 'Remove' }));
    const dialog = await screen.findByRole('dialog');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Remove' }));

    expect(await screen.findByText('Review assignment added.')).toBeInTheDocument();

    const remove = fetchMock.mock.calls.find((call) => initOf(call).method === 'DELETE');
    expect(urlOf(remove)).toBe('/api/v1/admin/reviews/assignments/a1');
  });

  it('is read-only for a content editor', async () => {
    stubPanel();
    renderPanel(authenticatedState({ ...OWNER, role: 'content_editor', name: 'Editor' }));

    expect(await screen.findByText('Teacher review')).toBeInTheDocument();
    expect(screen.getByText('Only the owner manages review assignments.')).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Assign' })).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Remove' })).not.toBeInTheDocument();
  });

  it('renders nothing for a teacher, who uses the review queue instead', async () => {
    const fetchMock = stubPanel();
    const { container } = renderPanel(authenticatedState({ ...OWNER, role: 'teacher', name: 'Sara' }));

    expect(container).toBeEmptyDOMElement();
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it('shows a failed summary with retry, not an empty panel', async () => {
    let offline = true;
    stubFetch((url) => {
      if (summaryCall(url)) {
        return offline ? errorResponse(500, 'INTERNAL_ERROR') : jsonResponse(summary());
      }
      return jsonResponse({ items: [teacherRow()] });
    });

    renderPanel();

    expect(await screen.findByText('Review status could not be loaded.')).toBeInTheDocument();
    expect(screen.queryByText('No teacher is assigned to this content yet.')).not.toBeInTheDocument();

    offline = false;
    await userEvent.click(screen.getByRole('button', { name: 'Try again' }));

    expect((await screen.findAllByText('Sara Ahmed')).length).toBeGreaterThan(0);
  });

  it('offers the first assignment when nobody reviews the content yet', async () => {
    stubPanel({
      payload: summary({ assignments: [], comments: [], item_counts: { total: 3, approved: 0, changes_requested: 0, stale: 0, pending: 3 } }),
    });
    renderPanel();

    expect(await screen.findByText('No teacher is assigned to this content yet.')).toBeInTheDocument();
    expect(screen.queryByText('Outstanding comments')).not.toBeInTheDocument();
    expect(screen.getByLabelText('Teacher')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Assign' })).toBeInTheDocument();
  });
});
