import { beforeEach, describe, expect, it, vi } from 'vitest';
import { screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import LibraryPage from './LibraryPage.jsx';
import { ToastHost } from '../components/Toasts.jsx';
import {
  authenticatedState,
  english,
  errorResponse,
  initOf,
  jsonResponse,
  renderWithProviders,
  stubFetch,
  urlOf,
} from '../test/helpers.jsx';

const CSV =
  'class_level,academic_year,subject,language,unit,lesson,content\n' +
  '1,2025/2026,الأحياء,ar,الخلية,الميتوكوندريا,نص الدرس\n';

const csvFile = () => new File([CSV], 'subjects.csv', { type: 'text/csv' });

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

const preview = (overrides = {}) => ({
  dry_run: true,
  warnings: [],
  summary: { created: 2, updated: 0, unchanged: 0, total: 2 },
  lessons: [],
  ...overrides,
});

const bodyOf = (call) => JSON.parse(initOf(call).body);

beforeEach(async () => {
  await english();
});

describe('LibraryPage', () => {
  it('previews a CSV, applies it, and reloads the subject list', async () => {
    let imported = false;
    const fetchMock = stubFetch((url, init) => {
      if (url.startsWith('/api/v1/admin/library/subjects?')) {
        return jsonResponse({ items: imported ? [subject()] : [] });
      }
      if (url === '/api/v1/admin/library/import' && bodyOf([url, init]).dryRun) {
        return jsonResponse(preview());
      }
      if (url === '/api/v1/admin/library/import') {
        imported = true;
        return jsonResponse({ dry_run: false, warnings: [], summary: { created: 2, updated: 0, unchanged: 0, total: 2 } }, 201);
      }
      return jsonResponse({});
    });

    renderWithProviders(<LibraryPage />, { preloadedState: authenticatedState() });

    expect(await screen.findByText('No subjects yet. Import the curriculum CSV to create them.')).toBeInTheDocument();

    await userEvent.upload(screen.getByLabelText('Choose CSV'), csvFile());

    expect(await screen.findByText('Created: 2')).toBeInTheDocument();
    expect(screen.getByText('Unchanged: 0')).toBeInTheDocument();

    await userEvent.click(screen.getByRole('button', { name: 'Apply import' }));

    await waitFor(() => expect(screen.getByText('الأحياء')).toBeInTheDocument());
    expect(screen.getByText('Draft')).toBeInTheDocument();
    expect(screen.getByText('0 of 2')).toBeInTheDocument();

    const importCalls = fetchMock.mock.calls.filter((call) => urlOf(call) === '/api/v1/admin/library/import');
    expect(bodyOf(importCalls[0]).dryRun).toBe(true);
    expect(bodyOf(importCalls[1]).dryRun).toBe(false);
  });

  it('offers the sample CSV and copies the AI prompt', async () => {
    stubFetch(() => jsonResponse({ items: [] }));
    const writeText = vi.fn().mockResolvedValue(undefined);
    Object.defineProperty(navigator, 'clipboard', { configurable: true, value: { writeText } });

    renderWithProviders(
      <>
        <LibraryPage />
        <ToastHost />
      </>,
      { preloadedState: authenticatedState() },
    );

    expect(await screen.findByRole('link', { name: 'Sample CSV' })).toHaveAttribute(
      'href',
      '/samples/subjects.csv',
    );

    await userEvent.click(screen.getByRole('button', { name: 'Copy AI prompt' }));

    expect(writeText).toHaveBeenCalledTimes(1);
    const prompt = writeText.mock.calls[0][0];
    for (const needle of [
      'subjects.csv',
      'Required: class_level, academic_year, subject, language, unit, lesson',
      'parts_json',
      'class_level: exactly 1, 2 or 3',
      'external_id',
      'generation: allow or deny',
    ]) {
      expect(prompt).toContain(needle);
    }
    expect(
      await screen.findByText('Prompt copied to the clipboard.', { selector: '.toast__body strong' }),
    ).toBeInTheDocument();
  });

  it('says it is checking the file while the preview request is in flight', async () => {
    let release;
    const pending = new Promise((resolve) => {
      release = () => resolve(jsonResponse(preview()));
    });
    stubFetch((url) => {
      if (url.startsWith('/api/v1/admin/library/subjects?')) return jsonResponse({ items: [] });
      if (url === '/api/v1/admin/library/import') return pending;
      return jsonResponse({});
    });

    renderWithProviders(<LibraryPage />, { preloadedState: authenticatedState() });
    await userEvent.upload(screen.getByLabelText('Choose CSV'), csvFile());

    expect(await screen.findByText('Checking the file…')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Choose CSV' })).toBeDisabled();

    release();

    expect(await screen.findByText('Created: 2')).toBeInTheDocument();
    expect(screen.queryByText('Checking the file…')).not.toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Choose CSV' })).toBeEnabled();
  });

  it('shows row errors from a rejected import and keeps the apply button hidden', async () => {
    stubFetch((url) => {
      if (url === '/api/v1/admin/library/import') {
        return errorResponse(422, 'LIBRARY_IMPORT_INVALID', {
          errors: [{ line: 4, message: 'language must be ar or en' }],
          warnings: [],
        });
      }
      return jsonResponse({ items: [] });
    });

    renderWithProviders(<LibraryPage />, { preloadedState: authenticatedState() });
    await userEvent.upload(screen.getByLabelText('Choose CSV'), csvFile());

    expect(await screen.findByText('Line 4 — language must be ar or en')).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Apply import' })).not.toBeInTheDocument();
  });

  it('publishes a subject for students', async () => {
    const fetchMock = stubFetch((url) => {
      if (url.startsWith('/api/v1/admin/library/subjects?')) return jsonResponse({ items: [subject()] });
      if (url === '/api/v1/admin/library/subjects/s1/publish') {
        return jsonResponse({ subject: subject({ published: true, published_lesson_count: 2 }) });
      }
      return jsonResponse({});
    });

    renderWithProviders(<LibraryPage />, { preloadedState: authenticatedState() });
    await screen.findByText('الأحياء');

    await userEvent.click(screen.getByRole('button', { name: 'Publish' }));

    expect(await screen.findByText('Published')).toBeInTheDocument();
    expect(urlOf(fetchMock.mock.calls.at(-1))).toBe('/api/v1/admin/library/subjects/s1/publish');
  });

  it('imports flashcards for one subject after previewing the file', async () => {
    let cardCount = 0;
    const fetchMock = stubFetch((url, init) => {
      if (url.startsWith('/api/v1/admin/library/subjects?')) {
        return jsonResponse({ items: [subject({ card_count: cardCount })] });
      }
      if (url === '/api/v1/admin/library/subjects/s1/cards/import') {
        if (bodyOf([url, init]).dryRun) {
          return jsonResponse({
            dry_run: true,
            warnings: [],
            summary: { created: 1, updated: 0, unchanged: 0, total: 1 },
            cards: [],
          });
        }
        cardCount = 1;
        return jsonResponse(
          { dry_run: false, warnings: [], summary: { created: 1, updated: 0, unchanged: 0, total: 1 } },
          201,
        );
      }
      return jsonResponse({});
    });

    const cardFile = () => new File(['front,back\nما هو التنفس؟,في الميتوكوندريا\n'], 'cards.csv', { type: 'text/csv' });

    renderWithProviders(
      <>
        <LibraryPage />
        <ToastHost />
      </>,
      { preloadedState: authenticatedState() },
    );

    await screen.findByText('الأحياء');
    await userEvent.click(screen.getByRole('button', { name: 'Import flashcards' }));

    const input = screen.getByLabelText('Choose cards CSV');
    await userEvent.upload(input, cardFile());

    expect(await screen.findByText('Created: 1')).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'Apply import' }));

    expect(await screen.findByText('Flashcards imported: 1 new, 0 updated.')).toBeInTheDocument();
    const calls = fetchMock.mock.calls.filter(
      (call) => urlOf(call) === '/api/v1/admin/library/subjects/s1/cards/import',
    );
    expect(bodyOf(calls[0]).dryRun).toBe(true);
    expect(bodyOf(calls[1]).dryRun).toBe(false);
  });

  it('refuses to show the import form to a read-only role', async () => {
    stubFetch(() => jsonResponse({ items: [subject()] }));

    renderWithProviders(<LibraryPage />, {
      preloadedState: authenticatedState({
        is_admin: true,
        role: 'payment_reviewer',
        name: 'Reviewer',
      }),
    });

    expect(await screen.findByText('الأحياء')).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Choose CSV' })).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Publish' })).not.toBeInTheDocument();
  });
});
