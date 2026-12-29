import { beforeEach, describe, expect, it } from 'vitest';
import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import LibraryPage from './LibraryPage.jsx';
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

const CATALOG = {
  subject_families: [{ id: 'general', en: 'General', ar: 'عام' }],
};

const subjectRow = {
  id: 's1',
  class_level: '1',
  academic_year: '2025/2026',
  stream: null,
  name: 'Biology',
  language: 'en',
  subject_family: 'general',
  published: true,
  lesson_count: 1,
  published_lesson_count: 1,
  card_count: 0,
};

const lesson = {
  id: 'l1',
  name: 'The Cell',
  position: 0,
  published: true,
  revision: 4,
  content_version: 1,
  content: 'Cell text',
  parts: [
    {
      id: 'part-1',
      role: 'explanation',
      heading: 'Inside the cell',
      kinds: [],
      blocks: [{ id: 'part-text-1', type: 'text', data: { text: 'Cell text' } }],
    },
  ],
  card_count: 0,
  exercise_count: 2,
  updated_at: '2026-01-02T00:00:00.000Z',
};

const detailFixture = () => ({
  ...subjectRow,
  units: [{ id: 'u1', name: 'Cell Biology', position: 0, lessons: [lesson] }],
  cards: [],
});

const exerciseRow = (overrides = {}) => ({
  id: 'e1',
  subject_id: 's1',
  lesson_id: 'l1',
  part_id: null,
  external_id: 'bio-1-1-ex-1',
  position: 0,
  type: 'mcq',
  text: 'Which part of the cell controls what enters and leaves it?',
  stimulus_text: null,
  options: ['The nucleus', 'The cell membrane', 'The cytoplasm', 'The cell wall'],
  key: 'B',
  accepted_alternatives: [],
  marks: 1,
  marking_method: 'auto_exact',
  criteria: [],
  model_answer: null,
  explanation: null,
  key_status: 'draft',
  content_revision: 1,
  updated_at: '2026-01-03T00:00:00.000Z',
  ...overrides,
});

const bodyOf = (call) => JSON.parse(initOf(call).body);
// The full suite runs many jsdom files in parallel; give async queries room.
const SLOW = { timeout: 5000 };

function serve(overrides = {}) {
  return stubFetch((url, init = {}) => {
    const method = init.method ?? 'GET';
    const key = `${method} ${url}`;
    if (overrides[key]) return overrides[key](init);
    if (url === '/api/v1/admin/library/catalog') return jsonResponse(CATALOG);
    if (url.startsWith('/api/v1/admin/library/subjects?')) return jsonResponse({ items: [subjectRow] });
    if (url === '/api/v1/admin/library/subjects/s1') return jsonResponse(detailFixture());
    if (url === '/api/v1/admin/library/lessons/l1/exercises') {
      return jsonResponse({
        lesson: { id: 'l1', name: 'The Cell', revision: 4, published: true, exercise_count: 1 },
        exercises: [exerciseRow()],
      });
    }
    if (url.startsWith('/api/v1/admin/reviews/summary?')) {
      return jsonResponse({ assignments: [], comments: [], item_counts: null });
    }
    return jsonResponse({});
  });
}

async function openExercises() {
  await userEvent.click(await screen.findByRole('button', { name: 'Lessons' }, SLOW));
  await userEvent.click(await screen.findByRole('button', { name: 'Exercises' }, SLOW));
  return screen.findByRole('dialog', {}, SLOW);
}

beforeEach(async () => {
  await english();
});

describe('Library exercises', () => {
  it('lists a lesson exercises and creates a multiple-choice exercise from the editor', async () => {
    const created = exerciseRow({
      id: 'e2',
      external_id: null,
      position: 1,
      text: 'What is the control centre of the cell?',
      options: ['The nucleus', 'The membrane', 'Cytoplasm', 'The cell wall'],
      key: 'A',
    });
    let exercises = [exerciseRow()];
    const fetchMock = serve({
      'GET /api/v1/admin/library/lessons/l1/exercises': () =>
        jsonResponse({
          lesson: { id: 'l1', name: 'The Cell', revision: 4, published: true, exercise_count: exercises.length },
          exercises,
        }),
      'POST /api/v1/admin/library/lessons/l1/exercises': () => {
        exercises = [...exercises, created];
        return jsonResponse({ exercise: created }, 201);
      },
    });

    renderWithProviders(
      <>
        <LibraryPage />
        <ToastHost />
      </>,
      { preloadedState: authenticatedState() },
    );

    const panel = await openExercises();
    expect(within(panel).getByText('1 exercises')).toBeInTheDocument();
    expect(within(panel).getByText('Which part of the cell controls what enters and leaves it?')).toBeInTheDocument();
    expect(within(panel).getByText('Draft')).toBeInTheDocument();
    expect(within(panel).getByRole('link', { name: 'Exercises sample' })).toHaveAttribute(
      'href',
      '/samples/library_exercises.csv',
    );

    await userEvent.click(within(panel).getByRole('button', { name: 'New exercise' }));
    const editor = (await screen.findAllByRole('dialog', {}, SLOW)).find((dialog) =>
      within(dialog).queryByRole('button', { name: 'Save exercise' }),
    );
    expect(editor).toBeTruthy();

    await userEvent.type(within(editor).getByLabelText(/^Question/), 'What is the control centre of the cell?');
    const options = ['The nucleus', 'The membrane', 'Cytoplasm', 'The cell wall'];
    for (const [index, letter] of ['A', 'B', 'C', 'D'].entries()) {
      await userEvent.type(within(editor).getByLabelText(new RegExp(`^Option ${letter}`)), options[index]);
    }
    await userEvent.click(within(editor).getByRole('radio', { name: 'A' }));
    await userEvent.type(within(editor).getByLabelText(/^External id/), 'bio-1-1-ex-6');

    await userEvent.click(within(editor).getByRole('button', { name: 'Save exercise' }));

    expect(await screen.findByText('Exercise saved.', {}, SLOW)).toBeInTheDocument();

    const call = fetchMock.mock.calls.find(
      (entry) => urlOf(entry) === '/api/v1/admin/library/lessons/l1/exercises' && initOf(entry).method === 'POST',
    );
    expect(bodyOf(call)).toMatchObject({
      type: 'mcq',
      text: 'What is the control centre of the cell?',
      options,
      key: 'A',
      marks: 1,
      key_status: 'draft',
      criteria: [],
      model_answer: null,
      accepted_alternatives: [],
      external_id: 'bio-1-1-ex-6',
    });

    await waitFor(() => expect(screen.getByText('2 exercises')).toBeInTheDocument());
  }, 20000);

  it('validates the draft on the server and shows its errors', async () => {
    const fetchMock = serve({
      'POST /api/v1/admin/library/lessons/l1/exercises/validate': () =>
        jsonResponse({
          valid: false,
          errors: [{ field: 'options[2]', message: 'An option cannot be empty' }],
          exercise: null,
        }),
    });

    renderWithProviders(<LibraryPage />, { preloadedState: authenticatedState() });
    const panel = await openExercises();
    await userEvent.click(within(panel).getByRole('button', { name: 'New exercise' }));
    const editor = (await screen.findAllByRole('dialog')).find((dialog) =>
      within(dialog).queryByRole('button', { name: 'Validate' }),
    );

    await userEvent.click(within(editor).getByRole('button', { name: 'Validate' }));

    expect(await within(editor).findByText('options[2] — An option cannot be empty')).toBeInTheDocument();
    expect(
      fetchMock.mock.calls.some(
        (entry) => urlOf(entry) === '/api/v1/admin/library/lessons/l1/exercises/validate',
      ),
    ).toBe(true);
  });

  it('closes the nested editor with Escape and leaves the exercises panel open', async () => {
    serve();
    renderWithProviders(<LibraryPage />, { preloadedState: authenticatedState() });
    const panel = await openExercises();

    await userEvent.click(within(panel).getByRole('button', { name: 'New exercise' }));
    expect(await screen.findByRole('heading', { name: 'New exercise' }, SLOW)).toBeInTheDocument();

    await userEvent.keyboard('{Escape}');

    await waitFor(() => expect(screen.queryByRole('heading', { name: 'New exercise' })).not.toBeInTheDocument());
    expect(screen.getByRole('heading', { name: 'Exercises — The Cell' })).toBeInTheDocument();
  });

  it('deletes an exercise after confirmation', async () => {
    let exercises = [exerciseRow()];
    serve({
      'GET /api/v1/admin/library/lessons/l1/exercises': () =>
        jsonResponse({
          lesson: { id: 'l1', name: 'The Cell', revision: 4, published: true, exercise_count: exercises.length },
          exercises,
        }),
      'DELETE /api/v1/admin/library/exercises/e1': () => {
        exercises = [];
        return jsonResponse({ deleted: true, id: 'e1' });
      },
    });

    renderWithProviders(
      <>
        <LibraryPage />
        <ToastHost />
        <ConfirmHost />
      </>,
      { preloadedState: authenticatedState() },
    );
    const panel = await openExercises();
    await userEvent.click(within(panel).getByRole('button', { name: 'Delete exercise' }));

    const confirm = (await screen.findByText('Delete this exercise?', {}, SLOW)).closest('[role="dialog"]');
    await userEvent.click(within(confirm).getByRole('button', { name: 'Delete exercise' }));

    expect(await screen.findByText('Exercise deleted.', {}, SLOW)).toBeInTheDocument();
    await waitFor(() =>
      expect(screen.queryByText('Which part of the cell controls what enters and leaves it?')).not.toBeInTheDocument(),
    );
  });
});
