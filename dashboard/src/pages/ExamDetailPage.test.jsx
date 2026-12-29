import { beforeEach, describe, expect, it } from 'vitest';
import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { Route, Routes } from 'react-router-dom';
import ExamDetailPage from './ExamDetailPage.jsx';
import { ConfirmHost, ToastHost } from '../components/Toasts.jsx';
import {
  authenticatedState,
  english,
  jsonResponse,
  renderWithProviders,
  stubFetch,
  urlOf,
} from '../test/helpers.jsx';

const baseExam = {
  id: 'e1',
  exam_key: '2026-04_sec_admin',
  status: 'published',
  is_free: false,
  unlock_cost: null,
  practice_enabled: true,
  subject: 'Maths',
  exam_year: 2026,
  session: 'April 2026',
  class_level: 'Secondary Certificate',
  language: 'en',
  duration_minutes: 60,
  total_marks: 10,
  question_count: 1,
  leaf_question_count: 1,
  source: 'Owner authored',
  rights_status: 'owner_authored',
  rights_note: 'Owner authored for tests',
  created_at: '2026-10-01T08:00:00.000Z',
  updated_at: '2026-10-02T08:00:00.000Z',
  questions: [],
  stimuli: [],
};

function stubExam(status = 'published', examPatch = {}) {
  return stubFetch((url, init) => {
    if (url.endsWith('/admin/exams/e1') && (init?.method ?? 'GET') === 'GET') {
      return jsonResponse({ ...baseExam, status, ...examPatch });
    }
    if (url.endsWith('/admin/exams/e1/archive')) {
      return jsonResponse({ ...baseExam, status: 'archived' });
    }
    if (url.endsWith('/admin/exams/e1/unarchive')) {
      return jsonResponse({ ...baseExam, status: 'published' });
    }
    if (url.endsWith('/admin/exams/e1') && init?.method === 'DELETE') {
      return jsonResponse({ id: 'e1', exam_key: baseExam.exam_key, deleted: true, removed: { questions: 1, stimuli: 0 } });
    }
    if (url.includes('/admin/reviews/summary')) {
      return jsonResponse({
        assignments: [],
        comments: [],
        item_counts: { approved: 0, changes_requested: 0, pending: 0, stale: 0 },
      });
    }
    if (url.includes('/admin/settings')) return jsonResponse({ items: [] });
    return jsonResponse({ items: [], total: 0 });
  });
}

function renderPage(preloadedState = authenticatedState()) {
  return renderWithProviders(
    <>
      <Routes>
        <Route path="/exams/:id" element={<ExamDetailPage />} />
        <Route path="/exams" element={<div>Papers list</div>} />
      </Routes>
      <ConfirmHost />
      <ToastHost />
    </>,
    { preloadedState, route: '/exams/e1' },
  );
}

beforeEach(async () => {
  await english();
  localStorage.clear();
});

describe('ExamDetailPage archive actions', () => {
  it('archives a published paper after confirmation and shows the archived state', async () => {
    const fetchMock = stubExam('published');
    renderPage();

    await userEvent.click(await screen.findByRole('button', { name: 'Archive' }));
    const dialog = await screen.findByRole('dialog', { name: 'Archive this paper?' });
    await userEvent.click(within(dialog).getByRole('button', { name: 'Archive' }));

    await waitFor(() =>
      expect(fetchMock.mock.calls.some((call) => urlOf(call).endsWith('/admin/exams/e1/archive'))).toBe(true),
    );
    expect(await screen.findByText('Students no longer see this paper, but its questions, attempts and unlocks are kept.')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Restore from archive' })).toBeInTheDocument();
  });

  it('restores an archived paper to its previous status', async () => {
    const fetchMock = stubExam('archived');
    renderPage();

    const restore = await screen.findByRole('button', { name: 'Restore from archive' });
    expect(screen.queryByRole('button', { name: 'Archive' })).not.toBeInTheDocument();
    await userEvent.click(restore);

    const dialog = await screen.findByRole('dialog', { name: 'Restore this paper?' });
    await userEvent.click(within(dialog).getByRole('button', { name: 'Restore from archive' }));

    await waitFor(() =>
      expect(fetchMock.mock.calls.some((call) => urlOf(call).endsWith('/admin/exams/e1/unarchive'))).toBe(true),
    );
  });
});

describe('ExamDetailPage delete action', () => {
  it('deletes an unused paper after confirmation and returns to the list', async () => {
    const fetchMock = stubExam('draft', { usage: { unlocks: 0, practice_sessions: 0, reports: 0 } });
    renderPage();

    await userEvent.click(await screen.findByRole('button', { name: 'Delete paper' }));
    const dialog = await screen.findByRole('dialog', { name: 'Delete this paper permanently?' });
    await userEvent.click(within(dialog).getByRole('button', { name: 'Delete paper' }));

    await waitFor(() =>
      expect(
        fetchMock.mock.calls.some(
          (call) => urlOf(call).endsWith('/admin/exams/e1') && call[1]?.method === 'DELETE',
        ),
      ).toBe(true),
    );
    expect(await screen.findByText('Papers list')).toBeInTheDocument();
  });

  it('keeps delete off and explains why once students have used the paper', async () => {
    stubExam('published', { usage: { unlocks: 2, practice_sessions: 1, reports: 0 } });
    renderPage();

    const button = await screen.findByRole('button', { name: 'Delete paper' });
    expect(button).toBeDisabled();
    expect(button).toHaveAttribute(
      'title',
      '2 unlocks, 1 practice sessions and 0 reports point at this paper, so delete is off. Archive it instead.',
    );
  });

  it('hides delete from content editors', async () => {
    stubExam('draft', { usage: { unlocks: 0, practice_sessions: 0, reports: 0 } });
    renderPage(authenticatedState({ ...authenticatedState().auth.user, role: 'content_editor' }));

    expect(await screen.findByRole('button', { name: 'Archive' })).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Delete paper' })).not.toBeInTheDocument();
  });
});

const openQuestions = [
  {
    id: 'q1',
    parent_id: null,
    path: '1',
    type: 'container',
    is_container: true,
    text: 'Section one',
    marks: 4,
    sort_order: 1,
    access: 'paid',
    key_status: 'official',
    criteria: [],
  },
  {
    id: 'q2',
    parent_id: 'q1',
    path: '1.1',
    type: 'short_answer',
    is_container: false,
    marking_method: 'ai_rubric',
    text: 'Explain how plants make food.',
    marks: 4,
    sort_order: 1,
    access: 'paid',
    key_status: 'verified',
    content_version: 1,
    rubric_version: null,
    rubric_kind: null,
    criteria: [],
    model_answer: null,
    rubric_problems: ['A rubric with at least one criterion is required', 'A model answer is required'],
  },
];

describe('ExamDetailPage question editing', () => {
  it('offers the editor on leaf questions, flags incomplete rubrics and never edits containers', async () => {
    stubExam('published', { questions: openQuestions, question_count: 2, leaf_question_count: 1 });
    renderPage();

    expect(await screen.findByText('Rubric incomplete')).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Edit question · 1' })).not.toBeInTheDocument();

    await userEvent.click(screen.getByRole('button', { name: 'Edit question · 1.1' }));
    const dialog = await screen.findByRole('dialog', { name: 'Edit question · 1.1' });
    expect(within(dialog).getByText('Add at least one criterion.')).toBeInTheDocument();
    expect(
      within(dialog).getByText('A model answer is required while this paper is published.'),
    ).toBeInTheDocument();
    expect(within(dialog).getByRole('button', { name: 'Save' })).toBeDisabled();
  });

  it('lets a content editor open the editor too', async () => {
    stubExam('published', { questions: openQuestions, question_count: 2, leaf_question_count: 1 });
    renderPage(authenticatedState({ ...authenticatedState().auth.user, role: 'content_editor' }));

    await userEvent.click(await screen.findByRole('button', { name: 'Edit question · 1.1' }));
    expect(await screen.findByRole('dialog', { name: 'Edit question · 1.1' })).toBeInTheDocument();
  });

  it('does not offer editing on private generated papers', async () => {
    stubExam('published', {
      visibility: 'private',
      exam_key: 'gen-abcdefabcdefabcdefabcdef',
      questions: openQuestions,
      question_count: 2,
      leaf_question_count: 1,
    });
    renderPage();

    expect(await screen.findByText('Explain how plants make food.')).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Edit question · 1.1' })).not.toBeInTheDocument();
  });
});
