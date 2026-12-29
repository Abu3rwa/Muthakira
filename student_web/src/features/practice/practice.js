import { api } from '../../core/api.js';
import { contentDirection } from '../../core/bidi.js';
import { storage } from '../../core/storage.js';
import { createStore, useStore } from '../../core/store.js';
import { cacheKey, flattenQuestions, getExam, listExams, readThrough } from '../exams/exams.js';
import { hasAnswer } from './answers.js';

const AI_GRADE_TIMEOUT = 150_000;

/* ----------------------------------------------------------------- attempts */

export const startAttempt = async (examId) => (await api.post('/practice/attempts', { examId })).attempt;
export const closeAttempt = async (id) => (await api.post(`/practice/attempts/${id}/close`)).attempt;
export const setAiMarking = (id, on) => api.patch(`/practice/attempts/${id}/ai-marking`, { aiMarking: on });
export const setModelAnswer = (id, show) => api.patch(`/practice/attempts/${id}/model-answer`, { show });
export const nextQuestion = (id, options) => api.get(`/practice/attempts/${id}/next-question`, options);
export const getAttempt = (id, options) => readThrough(`practice.view.${id}`, () => api.get(`/practice/attempts/${id}`, options));

export const recordsOf = (view) => new Map(view.answers.map((record) => [record.question_id, record]));

/**
 * An attempt with its paper. The server keeps the questions an attempt began
 * with, so those win over the paper as it stands today.
 */
export async function loadAttempt(id, { signal } = {}) {
  const view = await getAttempt(id, { signal });
  const captured = view.questions?.length > 0;
  const exam = await getExam(view.attempt.exam_id, { signal }).catch((failure) => {
    if (captured && !signal?.aborted) return null;
    throw failure;
  });
  const paper = captured ? { ...exam, questions: view.questions, stimuli: view.stimuli, figures: view.figures } : exam;
  const entries = flattenQuestions(paper);
  const language = exam?.language ?? (contentDirection(entries[0]?.question.text) === 'rtl' ? 'ar' : 'en');
  return { view, paper, entries, language };
}

/** The papers this student opened, newest first. */
export async function loadOpenPapers({ signal } = {}) {
  const [unlocks, catalogue] = await Promise.all([
    readThrough('exams.unlocks', () => api.get('/exams/unlocks', { signal })),
    listExams({ limit: 100, signal }).catch(() => ({ items: [] })),
  ]);
  const known = new Map(catalogue.items.map((exam) => [exam.id, exam]));
  const papers = await Promise.all(unlocks.items.map(({ exam_id: id }) => known.get(id) ?? getExam(id, { signal }).catch(() => null)));
  return { papers: papers.filter(Boolean), failed: papers.filter((paper) => !paper).length };
}

/** Practices begun on this device and not finished yet, newest first. */
export async function loadOpenAttempts({ signal } = {}) {
  const ids = [...new Set(Object.values(storage.getJson('practice.last_attempts', {})))].reverse().slice(0, 5);
  const found = await Promise.all(ids.map(async (id) => {
    try {
      const { attempt } = await getAttempt(id, { signal });
      return attempt.status === 'open' ? { id, subject: (await getExam(attempt.exam_id, { signal })).subject } : null;
    } catch { return null; }
  }));
  return found.filter(Boolean);
}

/* ------------------------------------------- answers kept on this device */

const draftsKey = (attemptId) => cacheKey(`practice.drafts.${attemptId}`);
export const loadDrafts = (attemptId) => (draftsKey(attemptId) ? storage.getJson(draftsKey(attemptId), {}) : {});

/* What was worked on and on which days. The server lists neither, so home reads them from this device. */
const workKey = () => cacheKey('practice.work');
export const readWork = () => ({ attempts: {}, days: [], ...(workKey() ? storage.getJson(workKey(), {}) : {}) });
export const dayNumber = (time = new Date()) => Math.floor(Date.UTC(time.getFullYear(), time.getMonth(), time.getDate()) / 86_400_000);

function noteWork(attemptId, answered = false) {
  if (!workKey()) return;
  const { attempts, days } = readWork();
  const recent = Object.entries({ ...attempts, ...(attemptId ? { [attemptId]: Date.now() } : {}) }).sort((a, b) => b[1] - a[1]).slice(0, 20);
  storage.setJson(workKey(), { attempts: Object.fromEntries(recent), days: answered ? [...new Set([...days, dayNumber()])].slice(-400) : days });
}

export function saveDraft(attemptId, questionId, answer) {
  const key = draftsKey(attemptId);
  if (!key) return;
  if (hasAnswer(answer)) noteWork(attemptId);
  const { [questionId]: _, ...rest } = loadDrafts(attemptId);
  const next = hasAnswer(answer) ? { ...rest, [questionId]: answer } : rest;
  if (Object.keys(next).length) storage.setJson(key, next);
  else storage.remove(key);
}

const queueKey = () => cacheKey('practice.queue');
export const waitingAnswers = () => (queueKey() ? storage.getJson(queueKey(), []) : []);
const same = (a, b) => a.attemptId === b.attemptId && a.questionId === b.questionId;
const dequeue = (item) => queueKey() && storage.setJson(queueKey(), waitingAnswers().filter((other) => !same(other, item)));
const enqueue = (item) => queueKey() && storage.setJson(queueKey(), [...waitingAnswers().filter((other) => !same(other, item)), item]);

const send = async ({ attemptId, questionId, answer }) => {
  const { answer: record, feedback } = await api.post(`/practice/attempts/${attemptId}/answers`, { questionId, answer });
  saveDraft(attemptId, questionId, null);
  return { ...record, key: feedback.key, explanation: feedback.explanation, model_answer: feedback.model_answer };
};

/** Sends one answer for marking, or keeps it to send when the connection returns. */
export async function submitAnswer(attemptId, questionId, answer, { adaptive = false } = {}) {
  const item = { attemptId, questionId, answer };
  // Home offers to go on with a paper, not with an adaptive round.
  noteWork(adaptive ? null : attemptId, true);
  try {
    const record = await send(item);
    dequeue(item);
    return record;
  } catch (failure) {
    if (failure.isOffline) enqueue(item);
    throw failure;
  }
}

/** Goes up each time waiting answers reached the server. */
const sent = createStore({ round: 0 });
export const useSentRound = () => useStore(sent).round;
const HOPELESS = ['ATTEMPT_CLOSED', 'ATTEMPT_NOT_FOUND', 'QUESTION_NOT_FOUND', 'EMPTY_ANSWER'];
let flushing = null;

async function flush() {
  let done = 0;
  for (const item of waitingAnswers()) {
    try {
      await send(item);
      done += 1;
    } catch (failure) {
      if (failure.isOffline) break;
      if (!HOPELESS.includes(failure.code)) continue;
    }
    // A newer answer to the same question may have been queued meanwhile.
    const current = waitingAnswers().find((other) => same(other, item));
    if (current && JSON.stringify(current.answer) === JSON.stringify(item.answer)) dequeue(item);
  }
  if (done) sent.set({ round: sent.get().round + 1 });
  return done;
}
export function sendWaiting() {
  flushing ??= flush().finally(() => { flushing = null; });
  return flushing;
}

/** On a phone the marking appears below the fold, so it is brought into view. */
export const showMarking = () => setTimeout(() => document.querySelector('.marking')?.scrollIntoView({
  block: 'nearest', behavior: window.matchMedia?.('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth',
}), 50);

/* ------------------------------------------------------------------ marking */

export async function selfMark(record, marks) {
  const { answer, feedback } = await api.post(`/practice/answers/${record.id}/self-mark`, { awarded_marks: marks });
  return { ...record, ...answer, explanation: feedback.explanation ?? record.explanation, model_answer: feedback.model_answer ?? record.model_answer };
}

const MAYBE_DONE = ['ANSWER_ALREADY_MARKED', 'AI_IN_FLIGHT'];

/**
 * Asks for AI marking. After a lost reply the stored result is read back, so a
 * slow request never looks like a lost payment.
 */
export async function aiGrade(attemptId, record) {
  try {
    const result = await api.post(`/practice/answers/${record.id}/ai-grade`, {}, { timeout: AI_GRADE_TIMEOUT });
    return {
      charged: result.credits_charged ?? 0, recovered: Boolean(result.replayed),
      record: { ...record, marking_status: 'marked', marking_method: 'ai_rubric', correct: result.correct, awarded_marks: result.awarded_marks, ai_feedback: result.feedback, ai_missing_points: result.missing_points, ai_inflight: false },
    };
  } catch (failure) {
    if (!failure.isTimeout && !MAYBE_DONE.includes(failure.code)) throw failure;
    const view = await api.get(`/practice/attempts/${attemptId}`).catch(() => null);
    const stored = view && recordsOf(view).get(record.question_id);
    if (stored?.marking_status === 'marked') return { charged: 0, recovered: true, record: { ...record, ...stored } };
    if (stored?.ai_inflight) return { charged: 0, recovered: false, record: { ...record, ...stored } };
    throw failure;
  }
}

export const reportQuestion = (questionId, { code, reason }) => api.post(`/questions/${questionId}/report`, { code, reason });
