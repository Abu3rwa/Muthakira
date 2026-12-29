import { beforeEach, describe, expect, it, vi } from 'vitest';
import { fireEvent, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import LibraryPage from './LibraryPage.jsx';
import { ConfirmHost, ToastHost } from '../components/Toasts.jsx';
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

const CATALOG = {
  subject_families: [
    { id: 'biology', en: 'Biology', ar: 'الأحياء' },
    { id: 'general', en: 'General', ar: 'عام' },
  ],
  lesson_roles: [
    { id: 'explanation', en: 'Explanation', ar: 'الشرح' },
    { id: 'source_material', en: 'Original source material', ar: 'المادة الأصلية' },
  ],
  knowledge_kinds: [
    { id: 'function', en: 'Function', ar: 'وظيفة' },
    { id: 'process', en: 'Process', ar: 'عملية' },
  ],
  block_types: [
    { id: 'text', en: 'Text', ar: 'نص' },
    { id: 'list', en: 'List', ar: 'قائمة' },
    { id: 'table', en: 'Table', ar: 'جدول' },
  ],
  face_roles: {
    front: [{ id: 'prompt', en: 'Question / prompt', ar: 'سؤال' }],
    hint: [{ id: 'hint', en: 'Hint', ar: 'تلميح' }],
    back: [{ id: 'answer', en: 'Answer', ar: 'إجابة' }],
  },
  study_formats: [
    { id: 'recall', en: 'Recall', ar: 'استرجاع' },
    { id: 'sequence', en: 'Sequence', ar: 'ترتيب' },
  ],
  assessment_actions: [{ id: 'sequence', en: 'Sequence', ar: 'رتّب' }],
  source_relations: [{ id: 'quotation', en: 'Quotation', ar: 'اقتباس' }],
};

const subjectRow = {
  id: 's1',
  class_level: '1',
  academic_year: '2025/2026',
  stream: null,
  name: 'الأحياء',
  language: 'ar',
  subject_family: 'biology',
  published: true,
  lesson_count: 2,
  published_lesson_count: 2,
  card_count: 2,
};

function detailFixture() {
  return {
    ...subjectRow,
    units: [
      {
        id: 'u1',
        name: 'الخلية',
        position: 0,
        lessons: [
          {
            id: 'l1',
            name: 'الخلية',
            position: 0,
            published: true,
            revision: 3,
            content_version: 0,
            parts: [],
            content: 'نص الدرس',
            card_count: 1,
            updated_at: '2026-01-02T00:00:00.000Z',
          },
          {
            id: 'l2',
            name: 'الانقسام',
            position: 1,
            published: true,
            revision: 4,
            content_version: 1,
            parts: [
              {
                id: 'part-1',
                role: 'explanation',
                heading: 'مقدمة',
                kinds: [],
                blocks: [{ id: 'part-text-1', type: 'text', data: { text: 'نص منظّم' } }],
              },
            ],
            content: 'مقدمة\n\nنص منظّم',
            card_count: 1,
            updated_at: '2026-01-03T00:00:00.000Z',
          },
        ],
      },
    ],
    cards: [
      {
        id: 'c1',
        lesson_id: 'l1',
        content_version: 1,
        content_revision: 2,
        front: '',
        back: '',
        hint: null,
        front_blocks: [{ id: 'c1-front', type: 'text', role: 'prompt', data: { text: 'ما وظيفة الميتوكوندريا؟' } }],
        hint_blocks: [{ id: 'c1-hint', type: 'text', role: 'hint', data: { text: 'عدّد عضيات الخلية' } }],
        back_blocks: [{ id: 'c1-back', type: 'text', role: 'answer', data: { text: 'إنتاج الطاقة' } }],
        source_refs: [],
        study_format: 'recall',
        knowledge_kinds: ['function'],
        assessment_action: null,
        tags: ['الخلية'],
        updated_at: '2026-01-04T00:00:00.000Z',
      },
      {
        id: 'c2',
        lesson_id: 'l2',
        content_version: 1,
        content_revision: 1,
        front: '',
        back: '',
        hint: null,
        front_blocks: [{ id: 'c2-front', type: 'text', role: 'prompt', data: { text: 'ما هو الانقسام المتساوي؟' } }],
        hint_blocks: [],
        back_blocks: [
          { id: 'c2-back', type: 'list', role: 'answer', data: { ordered: true, items: ['الطور البيني', 'الطور التمهيدي'] } },
        ],
        source_refs: [],
        study_format: 'sequence',
        knowledge_kinds: [],
        assessment_action: 'sequence',
        tags: [],
        updated_at: '2026-01-05T00:00:00.000Z',
      },
    ],
  };
}

const bodyOf = (call) => JSON.parse(initOf(call).body);

function serve(overrides = {}) {
  return stubFetch((url, init = {}) => {
    const method = init.method ?? 'GET';
    const key = `${method} ${url}`;
    if (overrides[key]) return overrides[key](init);
    if (url === '/api/v1/admin/library/catalog') return jsonResponse(CATALOG);
    if (url.startsWith('/api/v1/admin/library/subjects?')) return jsonResponse({ items: [subjectRow] });
    if (url === '/api/v1/admin/library/subjects/s1') return jsonResponse(detailFixture());
    if (url.startsWith('/api/v1/admin/reviews/summary?')) {
      return jsonResponse({ assignments: [], comments: [], item_counts: null });
    }
    if (url === '/api/v1/admin/teachers') return jsonResponse({ items: [] });
    return jsonResponse({});
  });
}

async function openDetail() {
  await userEvent.click(await screen.findByRole('button', { name: 'Lessons' }));
  await screen.findByRole('button', { name: 'New card' });
}

beforeEach(async () => {
  await english();
});

describe('Library authoring', () => {
  it('shows readable card summaries and filters them without a request per keystroke', async () => {
    serve();
    renderWithProviders(<LibraryPage />, { preloadedState: authenticatedState() });
    await openDetail();

    expect(screen.getByText('ما وظيفة الميتوكوندريا؟')).toBeInTheDocument();
    expect(screen.getByText('ما هو الانقسام المتساوي؟')).toBeInTheDocument();
    expect(screen.getByText('Sequence')).toBeInTheDocument();

    await userEvent.type(screen.getByLabelText('Search cards'), 'الانقسام');
    await waitFor(
      () => expect(screen.queryByText('ما وظيفة الميتوكوندريا؟')).not.toBeInTheDocument(),
      { timeout: 2000 },
    );
    expect(screen.getByText('ما هو الانقسام المتساوي؟')).toBeInTheDocument();
  });

  it('previews a card like a student: hint and answer stay hidden until revealed', async () => {
    serve();
    renderWithProviders(<LibraryPage />, { preloadedState: authenticatedState() });
    await openDetail();

    await userEvent.click(screen.getAllByRole('button', { name: 'Edit' })[0]);
    const dialog = await screen.findByRole('dialog');
    const preview = within(within(dialog).getByTestId('student-card-preview'));

    expect(preview.getByText('ما وظيفة الميتوكوندريا؟')).toBeInTheDocument();
    expect(preview.queryByText('إنتاج الطاقة')).not.toBeInTheDocument();
    expect(preview.queryByText('عدّد عضيات الخلية')).not.toBeInTheDocument();

    await userEvent.click(preview.getByRole('button', { name: 'Show hint' }));
    expect(preview.getByText('عدّد عضيات الخلية')).toBeInTheDocument();
    expect(preview.queryByText('إنتاج الطاقة')).not.toBeInTheDocument();

    await userEvent.click(preview.getByRole('button', { name: 'Show answer' }));
    expect(preview.getByText('إنتاج الطاقة')).toBeInTheDocument();
  });

  it('creates a rich card from the editor and sends structured blocks', async () => {
    const fetchMock = serve({
      'POST /api/v1/admin/library/subjects/s1/cards': () => jsonResponse({ card: { id: 'c9' } }, 201),
    });
    renderWithProviders(
      <>
        <LibraryPage />
        <ToastHost />
      </>,
      { preloadedState: authenticatedState() },
    );
    await openDetail();

    await userEvent.click(screen.getByRole('button', { name: 'New card' }));
    const dialog = await screen.findByRole('dialog');
    const save = within(dialog).getByRole('button', { name: 'Save card' });
    expect(save).toBeDisabled();

    await userEvent.type(within(dialog).getByLabelText(/^Text/), 'ما هو الانقسام؟');
    await userEvent.click(within(dialog).getByRole('tab', { name: /^Answer/ }));
    await userEvent.type(within(dialog).getByLabelText(/^Text/), 'انقسام الخلية');

    expect(save).toBeEnabled();
    await userEvent.click(save);

    expect(await screen.findByText('Card saved.', { selector: '.toast__body strong' })).toBeInTheDocument();
    const call = fetchMock.mock.calls.find(
      (entry) => urlOf(entry) === '/api/v1/admin/library/subjects/s1/cards' && initOf(entry).method === 'POST',
    );
    const body = bodyOf(call);
    expect(body.front_blocks[0]).toMatchObject({ type: 'text', role: 'prompt', data: { text: 'ما هو الانقسام؟' } });
    expect(body.back_blocks[0]).toMatchObject({ type: 'text', role: 'answer', data: { text: 'انقسام الخلية' } });
    expect(body.lesson_id).toBeNull();
    expect(body.source_refs).toEqual([]);
  });

  it('turns a plain lesson into structured parts with the revision it opened at', async () => {
    const fetchMock = serve({
      'PUT /api/v1/admin/library/lessons/l1/parts': () =>
        jsonResponse({ lesson: { id: 'l1', revision: 4, content_version: 1 } }),
    });
    renderWithProviders(
      <>
        <LibraryPage />
        <ToastHost />
      </>,
      { preloadedState: authenticatedState() },
    );
    await openDetail();

    await userEvent.click(screen.getAllByRole('button', { name: 'Edit structure' })[0]);
    const dialog = await screen.findByRole('dialog');
    expect(within(dialog).getByText('This lesson is stored as plain text.')).toBeInTheDocument();

    await userEvent.click(within(dialog).getByRole('button', { name: 'Start structured parts' }));
    await userEvent.click(within(dialog).getByRole('button', { name: 'Save structure' }));

    expect(await screen.findByText('Lesson structure saved.', { selector: '.toast__body strong' })).toBeInTheDocument();
    const call = fetchMock.mock.calls.find(
      (entry) => urlOf(entry) === '/api/v1/admin/library/lessons/l1/parts' && initOf(entry).method === 'PUT',
    );
    const body = bodyOf(call);
    expect(body.expected_revision).toBe(3);
    expect(body.parts).toHaveLength(1);
    expect(body.parts[0].role).toBe('source_material');
    expect(body.parts[0].blocks[0]).toMatchObject({ type: 'text', data: { text: 'نص الدرس' } });
  });

  it('authors a canonical v2 block and sends its structured data', async () => {
    const fetchMock = serve({
      'PUT /api/v1/admin/library/lessons/l2/parts': () =>
        jsonResponse({ lesson: { id: 'l2', revision: 5, content_version: 2 } }),
    });
    renderWithProviders(
      <>
        <LibraryPage />
        <ToastHost />
      </>,
      { preloadedState: authenticatedState() },
    );
    await openDetail();

    await userEvent.click(screen.getAllByRole('button', { name: 'Edit structure' })[1]);
    const dialog = await screen.findByRole('dialog');

    const pickers = within(dialog).getAllByLabelText('Block type');
    await userEvent.selectOptions(pickers[pickers.length - 1], 'timeline');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Add block' }));

    const entries = within(dialog).getByLabelText(/^Entries/);
    fireEvent.change(entries, { target: { value: '{' } });
    expect(within(dialog).getAllByText('This field is not valid JSON.').length).toBeGreaterThan(0);

    fireEvent.change(entries, {
      target: {
        value: JSON.stringify([
          { id: 'event-1', source_date_label: '1945', title: 'نهاية الحرب' },
        ]),
      },
    });
    const save = within(dialog).getByRole('button', { name: 'Save structure' });
    expect(save).toBeEnabled();
    await userEvent.click(save);

    expect(await screen.findByText('Lesson structure saved.', { selector: '.toast__body strong' })).toBeInTheDocument();
    const call = fetchMock.mock.calls.find(
      (entry) => urlOf(entry) === '/api/v1/admin/library/lessons/l2/parts' && initOf(entry).method === 'PUT',
    );
    const body = bodyOf(call);
    const timeline = body.parts.flatMap((part) => part.blocks).find((block) => block.type === 'timeline');
    expect(timeline).toMatchObject({
      type: 'timeline',
      data: { entries: [{ id: 'event-1', source_date_label: '1945', title: 'نهاية الحرب' }] },
    });
  });

  it('reports a lesson revision conflict instead of claiming success', async () => {
    serve({
      'PUT /api/v1/admin/library/lessons/l2/parts': () =>
        errorResponse(409, 'LIBRARY_LESSON_REVISION_CONFLICT', { current_revision: 5 }),
    });
    renderWithProviders(
      <>
        <LibraryPage />
        <ToastHost />
      </>,
      { preloadedState: authenticatedState() },
    );
    await openDetail();

    await userEvent.click(screen.getAllByRole('button', { name: 'Edit structure' })[1]);
    const dialog = await screen.findByRole('dialog');
    await userEvent.click(within(dialog).getByRole('button', { name: 'Save structure' }));

    expect(
      await within(dialog).findByText('The lesson changed since you opened it. Reload it and try again.'),
    ).toBeInTheDocument();
    expect(within(dialog).getByRole('button', { name: 'Reload' })).toBeInTheDocument();
    expect(screen.queryByText('Lesson structure saved.')).not.toBeInTheDocument();
  });

  it('autosaves a structured edit after the pause without claiming a manual save', async () => {
    const fetchMock = serve({
      'PUT /api/v1/admin/library/lessons/l2/parts': () =>
        jsonResponse({ lesson: { id: 'l2', revision: 5, content_version: 1 } }),
    });
    renderWithProviders(
      <>
        <LibraryPage />
        <ToastHost />
      </>,
      { preloadedState: authenticatedState() },
    );
    await openDetail();

    await userEvent.click(screen.getAllByRole('button', { name: 'Edit structure' })[1]);
    const dialog = await screen.findByRole('dialog');
    fireEvent.change(within(dialog).getByLabelText(/^Heading/), { target: { value: 'مقدمة جديدة' } });

    await waitFor(
      () =>
        expect(
          fetchMock.mock.calls.filter(
            (entry) => urlOf(entry) === '/api/v1/admin/library/lessons/l2/parts' && initOf(entry).method === 'PUT',
          ),
        ).toHaveLength(1),
      { timeout: 4000 },
    );
    const body = bodyOf(
      fetchMock.mock.calls.find(
        (entry) => urlOf(entry) === '/api/v1/admin/library/lessons/l2/parts' && initOf(entry).method === 'PUT',
      ),
    );
    expect(body.expected_revision).toBe(4);
    expect(body.parts[0].heading).toBe('مقدمة جديدة');
    expect(screen.queryByText('Lesson structure saved.')).not.toBeInTheDocument();
    expect(await within(dialog).findByText('Saved', { exact: false })).toBeInTheDocument();
  });

  it('undoes and redoes an editor-session change', async () => {
    serve({
      'PUT /api/v1/admin/library/lessons/l2/parts': () =>
        jsonResponse({ lesson: { id: 'l2', revision: 5, content_version: 1 } }),
    });
    renderWithProviders(<LibraryPage />, { preloadedState: authenticatedState() });
    await openDetail();

    await userEvent.click(screen.getAllByRole('button', { name: 'Edit structure' })[1]);
    const dialog = await screen.findByRole('dialog');
    const heading = within(dialog).getByLabelText(/^Heading/);
    fireEvent.change(heading, { target: { value: 'أ' } });
    fireEvent.change(heading, { target: { value: 'أب' } });
    expect(within(dialog).getByLabelText(/^Heading/)).toHaveValue('أب');

    await userEvent.click(within(dialog).getByRole('button', { name: 'Undo' }));
    expect(within(dialog).getByLabelText(/^Heading/)).toHaveValue('أ');

    await userEvent.click(within(dialog).getByRole('button', { name: 'Redo' }));
    expect(within(dialog).getByLabelText(/^Heading/)).toHaveValue('أب');
  });

  it('keeps a device copy when autosave is rejected and offers to restore it later', async () => {
    serve({
      'PUT /api/v1/admin/library/lessons/l2/parts': () =>
        errorResponse(409, 'LIBRARY_LESSON_REVISION_CONFLICT', { current_revision: 5 }),
    });
    renderWithProviders(
      <>
        <LibraryPage />
        <ConfirmHost />
        <ToastHost />
      </>,
      { preloadedState: authenticatedState() },
    );
    await openDetail();

    await userEvent.click(screen.getAllByRole('button', { name: 'Edit structure' })[1]);
    let dialog = await screen.findByRole('dialog');
    fireEvent.change(within(dialog).getByLabelText(/^Heading/), { target: { value: 'مسودة محلية' } });

    await waitFor(() => expect(localStorage.getItem('library.draft.l2')).toBeTruthy(), { timeout: 4000 });
    const stored = JSON.parse(localStorage.getItem('library.draft.l2'));
    expect(stored.parts[0].heading).toBe('مسودة محلية');
    expect(stored.base_revision).toBe(4);

    await userEvent.click(within(dialog).getByRole('button', { name: 'Cancel' }));
    await userEvent.click(await screen.findByRole('button', { name: 'Discard' }));
    await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument());

    await userEvent.click(screen.getAllByRole('button', { name: 'Edit structure' })[1]);
    dialog = await screen.findByRole('dialog');
    expect(within(dialog).getByText('Unsaved draft found on this device')).toBeInTheDocument();

    await userEvent.click(within(dialog).getByRole('button', { name: 'Restore draft' }));
    expect(within(dialog).getByLabelText(/^Heading/)).toHaveValue('مسودة محلية');
    expect(within(dialog).getByText(/Unsaved changes/)).toBeInTheDocument();
    expect(localStorage.getItem('library.draft.l2')).toBeTruthy();
  });

  it('records a source edition and its verification decision', async () => {
    const source = {
      id: 'src1',
      subject_id: 's1',
      kind: 'textbook',
      title: 'كتاب الأحياء',
      edition: '٢٠٢٥',
      publisher: 'وزارة التربية',
      isbn: null,
      language: 'ar',
      page_count: 320,
      rights_status: 'licensed',
      rights_holder: 'وزارة التربية',
      rights_note: null,
      verification_status: 'unverified',
      verified_at: null,
      notes: null,
      created_at: '2026-01-01T00:00:00.000Z',
      updated_at: '2026-01-01T00:00:00.000Z',
    };
    const fetchMock = serve({
      'GET /api/v1/admin/library/subjects/s1/sources': () =>
        jsonResponse({ subject: { id: 's1', name: 'الأحياء' }, items: [source] }),
      'POST /api/v1/admin/library/sources/src1/verification': () =>
        jsonResponse({
          source: { ...source, verification_status: 'verified', verified_at: '2026-02-01T00:00:00.000Z' },
        }),
    });
    renderWithProviders(
      <>
        <LibraryPage />
        <ToastHost />
      </>,
      { preloadedState: authenticatedState() },
    );
    await openDetail();

    expect(await screen.findByText('كتاب الأحياء')).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'Verify' }));

    expect(await screen.findByText('Source verification updated.', { selector: '.toast__body strong' })).toBeInTheDocument();
    expect(screen.getByText('Verified')).toBeInTheDocument();
    const call = fetchMock.mock.calls.find(
      (entry) => urlOf(entry) === '/api/v1/admin/library/sources/src1/verification',
    );
    expect(bodyOf(call)).toEqual({ status: 'verified' });
  });

  it('adds a source edition from the dashboard form', async () => {
    const fetchMock = serve({
      'GET /api/v1/admin/library/subjects/s1/sources': () => jsonResponse({ items: [] }),
      'POST /api/v1/admin/library/subjects/s1/sources': () =>
        jsonResponse(
          {
            source: {
              id: 'src2',
              subject_id: 's1',
              kind: 'textbook',
              title: 'كتاب الأحياء',
              rights_status: 'unverified',
              verification_status: 'unverified',
            },
          },
          201,
        ),
    });
    renderWithProviders(
      <>
        <LibraryPage />
        <ToastHost />
      </>,
      { preloadedState: authenticatedState() },
    );
    await openDetail();

    expect(await screen.findByText('No source edition recorded for this subject yet.')).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'Add source' }));
    const dialog = await screen.findByRole('dialog');
    const save = within(dialog).getByRole('button', { name: 'Save source' });
    expect(save).toBeDisabled();

    await userEvent.type(within(dialog).getByLabelText(/^Title/), 'كتاب الأحياء');
    await userEvent.click(save);

    expect(await screen.findByText('Source edition saved.', { selector: '.toast__body strong' })).toBeInTheDocument();
    const call = fetchMock.mock.calls.find(
      (entry) => urlOf(entry) === '/api/v1/admin/library/subjects/s1/sources' && initOf(entry).method === 'POST',
    );
    expect(bodyOf(call)).toMatchObject({
      title: 'كتاب الأحياء',
      kind: 'textbook',
      rights_status: 'unverified',
      edition: null,
      language: null,
      page_count: null,
    });
  });

  it('downloads the subject CSV so the same file can be edited and imported back', async () => {
    const fetchMock = serve({
      'GET /api/v1/admin/library/subjects/s1/export': () =>
        new Response('\uFEFFclass_level,lesson\r\n1,الانقسام', {
          status: 200,
          headers: { 'Content-Type': 'text/csv; charset=utf-8' },
        }),
    });
    const createObjectURL = vi.fn(() => 'blob:subject-export');
    const revokeObjectURL = vi.fn();
    Object.assign(URL, { createObjectURL, revokeObjectURL });
    const click = vi.spyOn(HTMLAnchorElement.prototype, 'click').mockImplementation(() => {});

    renderWithProviders(
      <>
        <LibraryPage />
        <ToastHost />
      </>,
      { preloadedState: authenticatedState() },
    );
    await openDetail();

    await userEvent.click(screen.getByRole('button', { name: 'Export CSV' }));

    expect(await screen.findByText('The subject file was downloaded.', { selector: '.toast__body strong' })).toBeInTheDocument();
    const call = fetchMock.mock.calls.find(
      (entry) => urlOf(entry) === '/api/v1/admin/library/subjects/s1/export' && initOf(entry).method === 'GET',
    );
    expect(call).toBeTruthy();
    expect(createObjectURL).toHaveBeenCalledTimes(1);
    expect(click).toHaveBeenCalledTimes(1);
    expect(revokeObjectURL).toHaveBeenCalledWith('blob:subject-export');
    click.mockRestore();
  });

  it('keeps every authoring control away from a read-only role', async () => {
    serve();
    renderWithProviders(<LibraryPage />, {
      preloadedState: authenticatedState({ is_admin: true, role: 'payment_reviewer', name: 'Reviewer' }),
    });
    await userEvent.click(await screen.findByRole('button', { name: 'Lessons' }));
    expect((await screen.findAllByText('الانقسام')).length).toBeGreaterThan(0);

    expect(screen.queryByRole('button', { name: 'New card' })).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Edit structure' })).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Edit' })).not.toBeInTheDocument();
    expect(screen.queryByRole('combobox', { name: 'Subject family' })).not.toBeInTheDocument();
  });
});
