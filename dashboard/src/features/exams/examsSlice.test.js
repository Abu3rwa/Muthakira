import { beforeEach, describe, expect, it } from 'vitest';
import { makeStore } from '../../app/store.js';
import { fetchExam, updateQuestion } from './examsSlice.js';
import { errorResponse, jsonResponse, signIn, stubFetch, urlOf } from '../../test/helpers.jsx';

const exam = {
  id: 'e1',
  exam_key: '2026-04_sec_math',
  status: 'published',
  total_marks: 4,
  questions: [{ id: 'q1', path: '1', type: 'short_answer', text: 'Old text', marks: 4, content_version: 1 }],
  stimuli: [],
};

const updatedQuestion = { id: 'q1', path: '1', type: 'short_answer', text: 'New text', marks: 6, content_version: 2 };

describe('exams slice question editing', () => {
  beforeEach(() => {
    localStorage.clear();
    signIn();
  });

  it('patches the question and merges the response into the cached paper', async () => {
    const fetchMock = stubFetch((url, init = {}) => {
      if (init.method === 'PATCH') return jsonResponse({ question: updatedQuestion, total_marks: 6 });
      return jsonResponse(exam);
    });
    const store = makeStore();

    await store.dispatch(fetchExam('e1'));
    await store.dispatch(
      updateQuestion({ id: 'e1', questionId: 'q1', expectedVersion: 1, text: 'New text', marks: 6 }),
    );

    const call = fetchMock.mock.calls.find((entry) => (entry[1] ?? {}).method === 'PATCH');
    expect(urlOf(call)).toBe('/api/v1/admin/exams/e1/questions/q1');
    expect(JSON.parse(call[1].body)).toEqual({ expectedVersion: 1, text: 'New text', marks: 6 });

    const detail = store.getState().exams.detail;
    expect(detail.saving).toBe(false);
    expect(detail.byId.e1.questions[0]).toEqual(updatedQuestion);
    expect(detail.byId.e1.total_marks).toBe(6);
  });

  it('keeps the version conflict error for the editor to handle', async () => {
    stubFetch((url, init = {}) => {
      if (init.method === 'PATCH') return errorResponse(409, 'QUESTION_VERSION_CONFLICT');
      return jsonResponse(exam);
    });
    const store = makeStore();

    await store.dispatch(fetchExam('e1'));
    const action = await store.dispatch(updateQuestion({ id: 'e1', questionId: 'q1', expectedVersion: 1, text: 'X' }));

    expect(action.type).toBe('exams/updateQuestion/rejected');
    const detail = store.getState().exams.detail;
    expect(detail.saving).toBe(false);
    expect(detail.error.code).toBe('QUESTION_VERSION_CONFLICT');
    expect(detail.byId.e1.questions[0].text).toBe('Old text');
  });
});