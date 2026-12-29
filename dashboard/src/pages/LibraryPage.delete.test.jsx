import { beforeEach, describe, expect, it } from 'vitest';
import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import LibraryPage from './LibraryPage.jsx';
import { ConfirmHost, ToastHost } from '../components/Toasts.jsx';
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

const subject = (overrides = {}) => ({
  id: 's1',
  class_level: '1',
  academic_year: '2025/2026',
  stream: null,
  name: 'الأحياء',
  language: 'ar',
  published: false,
  lesson_count: 2,
  published_lesson_count: 0,
  card_count: 0,
  ...overrides,
});

const renderPage = (user = OWNER) =>
  renderWithProviders(
    <>
      <LibraryPage />
      <ConfirmHost />
      <ToastHost />
    </>,
    { preloadedState: authenticatedState(user) },
  );

beforeEach(async () => {
  await english();
});

describe('LibraryPage permanent subject delete', () => {
  it('deletes a draft only after the subject name is typed', async () => {
    const fetchMock = stubFetch((url, init) => {
      if (url.startsWith('/api/v1/admin/library/subjects?')) {
        return jsonResponse({ items: [subject()], total: 1 });
      }
      if (url === '/api/v1/admin/library/subjects/s1' && initOf([url, init]).method === 'DELETE') {
        return jsonResponse({ id: 's1', name: 'الأحياء', deleted: true, removed: { lessons: 2 } });
      }
      return jsonResponse({});
    });

    renderPage();
    await screen.findByText('الأحياء');

    await userEvent.click(screen.getByRole('button', { name: 'Delete permanently' }));

    const dialog = await screen.findByRole('dialog');
    expect(within(dialog).getByText('Delete الأحياء permanently?')).toBeInTheDocument();
    const confirm = within(dialog).getByRole('button', { name: 'Delete permanently' });
    expect(confirm).toBeDisabled();

    const input = within(dialog).getByLabelText('Type الأحياء to confirm');
    await userEvent.type(input, 'الأحي');
    expect(confirm).toBeDisabled();
    await userEvent.type(input, 'اء');
    expect(confirm).toBeEnabled();

    await userEvent.click(confirm);

    expect(await screen.findByText('الأحياء was deleted.')).toBeInTheDocument();
    await waitFor(() =>
      expect(screen.queryByRole('button', { name: 'Delete permanently' })).not.toBeInTheDocument(),
    );
    const deleteCall = fetchMock.mock.calls.find(
      (call) => urlOf(call) === '/api/v1/admin/library/subjects/s1' && initOf(call).method === 'DELETE',
    );
    expect(deleteCall).toBeTruthy();
  });

  it('does not offer delete to a content editor, who can still publish', async () => {
    stubFetch((url) => {
      if (url.startsWith('/api/v1/admin/library/subjects?')) {
        return jsonResponse({ items: [subject()], total: 1 });
      }
      return jsonResponse({});
    });

    renderPage({ ...OWNER, role: 'content_editor' });

    expect(await screen.findByText('الأحياء')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Publish' })).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Delete permanently' })).not.toBeInTheDocument();
  });

  it('hides delete for a published subject until it is unpublished', async () => {
    stubFetch((url) => {
      if (url.startsWith('/api/v1/admin/library/subjects?')) {
        return jsonResponse({ items: [subject({ published: true, published_lesson_count: 2 })], total: 1 });
      }
      return jsonResponse({});
    });

    renderPage();

    expect(await screen.findByRole('button', { name: 'Unpublish' })).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Delete permanently' })).not.toBeInTheDocument();
  });

  it('keeps the subject and explains when the server refuses the delete', async () => {
    stubFetch((url, init) => {
      if (url.startsWith('/api/v1/admin/library/subjects?')) {
        return jsonResponse({ items: [subject()], total: 1 });
      }
      if (url === '/api/v1/admin/library/subjects/s1' && initOf([url, init]).method === 'DELETE') {
        return errorResponse(409, 'LIBRARY_SUBJECT_HAS_HISTORY', { attempts: 4 });
      }
      return jsonResponse({});
    });

    renderPage();
    await screen.findByText('الأحياء');

    await userEvent.click(screen.getByRole('button', { name: 'Delete permanently' }));
    const dialog = await screen.findByRole('dialog');
    await userEvent.type(within(dialog).getByLabelText('Type الأحياء to confirm'), 'الأحياء');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Delete permanently' }));

    expect(await screen.findByText('The subject could not be deleted.')).toBeInTheDocument();
    expect(
      screen.getByText(
        'Students have answered exercises in this subject, so it is kept. Unpublish it instead.',
      ),
    ).toBeInTheDocument();
    expect(screen.getByText('الأحياء')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Delete permanently' })).toBeInTheDocument();
  });
});
