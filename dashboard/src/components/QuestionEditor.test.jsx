import { beforeEach, describe, expect, it, vi } from 'vitest';
import { screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import QuestionEditor from './QuestionEditor.jsx';
import { ToastHost } from './Toasts.jsx';
import {
  authenticatedState,
  english,
  errorResponse,
  jsonResponse,
  renderWithProviders,
  stubFetch,
  urlOf,
} from '../test/helpers.jsx';

const exam = { id: 'e1', status: 'published', language: 'en', total_marks: 4 };

const pointsQuestion = {
  id: 'q1',
  path: '1.1',
  type: 'short_answer',
  marking_method: 'ai_rubric',
  is_container: false,
  text: 'Explain how plants make food.',
  marks: 4,
  content_version: 2,
  rubric_version: 1,
  rubric_kind: 'points',
  model_answer: 'Plants use sunlight, water and carbon dioxide to make glucose.',
  explanation: 'Photosynthesis basics.',
  criteria: [
    {
      id: 'inputs',
      text: 'Names the inputs',
      marks: 2,
      required_points: ['sunlight', 'water and carbon dioxide'],
      acceptable_equivalents: ['CO2'],
    },
    { id: 'output', text: 'Names the product', marks: 2, required_points: ['glucose'] },
  ],
};

const writingQuestion = {
  id: 'q2',
  path: '2',
  type: 'essay',
  marking_method: 'ai_rubric',
  is_container: false,
  text: 'Write a paragraph about reading habits.',
  marks: 2,
  content_version: 1,
  rubric_version: 1,
  rubric_kind: 'writing',
  model_answer: 'A model paragraph.',
  explanation: null,
  criteria: [
    {
      id: 'ideas',
      text: 'Clear ideas',
      marks: 2,
      full_credit: 'A clear main idea.',
      partial_credit: 'An idea with weak support.',
      zero_credit: '',
    },
  ],
};

function renderEditor(question, { onClose = vi.fn(), handler } = {}) {
  const fetchMock = stubFetch(
    handler ??
      ((url, init = {}) => {
        if (init.method === 'PATCH') {
          return jsonResponse({
            question: { ...question, ...JSON.parse(init.body), content_version: (question.content_version ?? 1) + 1 },
            total_marks: exam.total_marks,
          });
        }
        return jsonResponse({ ...exam, questions: [question], stimuli: [] });
      }),
  );
  const utils = renderWithProviders(
    <>
      <QuestionEditor exam={exam} question={question} onClose={onClose} />
      <ToastHost />
    </>,
    { preloadedState: authenticatedState() },
  );
  return { fetchMock, onClose, ...utils };
}

const saveButton = () => screen.getByRole('button', { name: 'Save' });
const criterionBlock = (n) => screen.getByText(`Criterion ${n}`).closest('.criterion');

beforeEach(async () => {
  await english();
});

describe('QuestionEditor', () => {
  it('saves the edited content with the expected revision and the full rubric', async () => {
    const { fetchMock, onClose } = renderEditor(pointsQuestion);

    const text = screen.getByLabelText(/Question text/);
    await userEvent.clear(text);
    await userEvent.type(text, 'Explain photosynthesis.');
    await userEvent.click(saveButton());

    expect(await screen.findByText('Question saved. New practice sessions use the new content.')).toBeInTheDocument();
    const call = fetchMock.mock.calls.find((entry) => (entry[1] ?? {}).method === 'PATCH');
    expect(urlOf(call)).toBe('/api/v1/admin/exams/e1/questions/q1');
    const body = JSON.parse(call[1].body);
    expect(body.expectedVersion).toBe(2);
    expect(body.text).toBe('Explain photosynthesis.');
    expect(body.marks).toBe(4);
    expect(body.modelAnswer).toBe('Plants use sunlight, water and carbon dioxide to make glucose.');
    expect(body.rubric).toEqual({
      version: 1,
      kind: 'points',
      criteria: [
        {
          id: 'inputs',
          text: 'Names the inputs',
          marks: 2,
          required_points: ['sunlight', 'water and carbon dioxide'],
          acceptable_equivalents: ['CO2'],
        },
        { id: 'output', text: 'Names the product', marks: 2, required_points: ['glucose'] },
      ],
    });
    expect(onClose).toHaveBeenCalled();
  });

  it('blocks saving when the criterion marks no longer add up, and says why', async () => {
    const { fetchMock } = renderEditor(pointsQuestion);

    const marks = within(criterionBlock(1)).getByLabelText(/Marks/);
    await userEvent.clear(marks);
    await userEvent.type(marks, '1');

    expect(
      await screen.findByText('Criterion marks add up to 3 but the question is worth 4.'),
    ).toBeInTheDocument();
    expect(saveButton()).toBeDisabled();
    expect(fetchMock.mock.calls.some((entry) => (entry[1] ?? {}).method === 'PATCH')).toBe(false);
  });

  it('requires at least one required point on a points criterion', async () => {
    renderEditor(pointsQuestion);

    const points = within(criterionBlock(2)).getByLabelText(/Required points/);
    await userEvent.clear(points);

    expect(await screen.findByText('Criterion 2: add at least one required point.')).toBeInTheDocument();
    expect(saveButton()).toBeDisabled();
  });

  it('requires all three writing bands before an essay criterion can be saved', async () => {
    const { fetchMock } = renderEditor(writingQuestion);

    expect(
      await screen.findByText('Criterion 1: full, partial and zero credit guidance are all required.'),
    ).toBeInTheDocument();
    expect(saveButton()).toBeDisabled();

    const zero = within(criterionBlock(1)).getByLabelText(/Zero credit/);
    await userEvent.type(zero, 'No readable idea.');
    expect(saveButton()).toBeEnabled();

    await userEvent.click(saveButton());
    const call = fetchMock.mock.calls.find((entry) => (entry[1] ?? {}).method === 'PATCH');
    const body = JSON.parse(call[1].body);
    expect(body.rubric.kind).toBe('writing');
    expect(body.rubric.criteria[0].zero_credit).toBe('No readable idea.');
    expect(body.rubric.criteria[0].required_points).toBeUndefined();
  });

  it('reloads the paper and explains when another editor changed the question first', async () => {
    const onClose = vi.fn();
    const { fetchMock } = renderEditor(pointsQuestion, {
      onClose,
      handler: (url, init = {}) => {
        if (init.method === 'PATCH') return errorResponse(409, 'QUESTION_VERSION_CONFLICT');
        return jsonResponse({ ...exam, questions: [pointsQuestion], stimuli: [] });
      },
    });

    await userEvent.click(saveButton());

    expect(
      await screen.findByText(
        'This question was changed elsewhere. The latest version was loaded — open it again to edit.',
      ),
    ).toBeInTheDocument();
    expect(fetchMock.mock.calls.some((entry) => urlOf(entry).endsWith('/admin/exams/e1'))).toBe(true);
    expect(onClose).toHaveBeenCalled();
  });

  it('shows the server problems when the rubric is rejected', async () => {
    renderEditor(pointsQuestion, {
      handler: (url, init = {}) => {
        if (init.method === 'PATCH') {
          return errorResponse(422, 'RUBRIC_INVALID', {
            problems: ['Criterion 1: required_points is required'],
          });
        }
        return jsonResponse({ ...exam, questions: [pointsQuestion], stimuli: [] });
      },
    });

    await userEvent.click(saveButton());

    expect(await screen.findByText('The rubric is not valid.')).toBeInTheDocument();
    expect(screen.getByText('Criterion 1: required_points is required')).toBeInTheDocument();
    expect(screen.getByRole('dialog')).toBeInTheDocument();
  });

  it('adds, reorders and removes criteria', async () => {
    renderEditor(pointsQuestion);

    await userEvent.click(screen.getByRole('button', { name: 'Add criterion' }));
    expect(screen.getByText('Criterion 3')).toBeInTheDocument();
    expect(saveButton()).toBeDisabled();

    await userEvent.click(within(criterionBlock(3)).getByRole('button', { name: 'Remove criterion' }));
    expect(screen.queryByText('Criterion 3')).not.toBeInTheDocument();

    await userEvent.click(within(criterionBlock(2)).getByRole('button', { name: 'Move up' }));
    const first = criterionBlock(1);
    expect(within(first).getByDisplayValue('Names the product')).toBeInTheDocument();
    expect(saveButton()).toBeEnabled();
  });
});