import { api } from '../../core/api.js';
import { contentDirection, optionLetterAt } from '../../core/bidi.js';
import { AppFailure } from '../../core/errors.js';
import { storage } from '../../core/storage.js';
import { cacheKey } from '../exams/exams.js';
import { hasAnswer } from '../practice/answers.js';

const AI_TIMEOUT = 150_000;
/** The server refuses longer answers to a lesson's exercises. */
export const MAX_ANSWER = 500;

/** Goes on with the lesson's open session, or begins one. Open answers are marked together at its end. */
export const startSession = (lessonId, options) => api.post(`/lesson-exercises/lessons/${encodeURIComponent(lessonId)}/attempts`, { aiMarking: false, aiGradingMode: 'batch' }, options);
export const getSession = (id, options) => api.get(`/lesson-exercises/attempts/${id}`, options);
export const setChecking = async (id, on) => (await api.patch(`/lesson-exercises/attempts/${id}/ai-marking`, { aiMarking: on })).attempt;
export const closeSession = async (id) => (await api.post(`/lesson-exercises/attempts/${id}/close`)).attempt;
export const markTogether = (id) => api.post(`/lesson-exercises/attempts/${id}/grade`);
export const sendAnswer = (id, exerciseId, answer) => api.post(`/lesson-exercises/attempts/${id}/answers`, { exerciseId, answer });
export const revealModel = (answerId) => api.post(`/lesson-exercises/answers/${answerId}/reveal`);
export const reopenAnswer = (answerId) => api.post(`/lesson-exercises/answers/${answerId}/retry`);
export const reportGrade = (answerId, reason) => api.post(`/lesson-exercises/answers/${answerId}/report`, { reason });

const RENEW = ['AI_MARKING_CONSENT_RENEWAL_REQUIRED', 'CONSENT_RENEWAL_REQUIRED'];
const MAYBE_DONE = ['EXERCISE_ALREADY_MARKED', 'AI_IN_FLIGHT'];
const askCheck = async (attemptId, answerId) => {
  try {
    return await api.post(`/lesson-exercises/answers/${answerId}/ai-grade`, {}, { timeout: AI_TIMEOUT });
  } catch (failure) {
    if (!failure.isTimeout && !MAYBE_DONE.includes(failure.code)) throw failure;
    // The mark may have arrived though its reply was lost, so it is read back rather than paid for twice.
    const view = await getSession(attemptId).catch(() => null);
    const answer = view?.answers.find((item) => item.id === answerId);
    if (answer?.marking_status === 'marked' && answer.ai_feedback) return { answer, attempt: view.attempt, credits_charged: 0, replayed: true };
    throw failure.isTimeout ? new AppFailure({ kind: 'api', code: 'AI_IN_FLIGHT', status: 409 }) : failure;
  }
};

/** Has one answer checked. A changed price is agreed to again, once. */
export async function checkAnswer(attempt, answerId) {
  if (!attempt.ai_marking_consent) await setChecking(attempt.id, true);
  try {
    return await askCheck(attempt.id, answerId);
  } catch (failure) {
    if (!RENEW.includes(failure.code)) throw failure;
    await setChecking(attempt.id, true);
    return askCheck(attempt.id, answerId);
  }
}

/* ------------------------------------------------------------- the session */

export const OBJECTIVE = ['mcq', 'true_false', 'fill_blank'];
export const isObjective = ({ type }) => OBJECTIVE.includes(type);
export const isMarked = (answer) => answer?.marking_status === 'marked';
export const answersOf = (view) => new Map(view.answers.map((answer) => [answer.exercise_id, answer]));
export const withAnswer = (view, answer, attempt = view.attempt) => ({ ...view, attempt, answers: [...view.answers.filter((item) => item.id !== answer.id), answer] });
/** Letters of the choices follow the words of the exercise. */
export const languageOf = (exercise) => (contentDirection(exercise.text) === 'rtl' ? 'ar' : 'en');
export const isBlank = (answer) => !answer || answer.ai_batch?.status === 'blank' || !hasAnswer(answer.answer);
/** Open answers that marking could still pick up. */
export const openAnswers = (view) => {
  const answers = answersOf(view);
  return view.exercises.filter((exercise) => !isObjective(exercise) && answers.has(exercise.id)).map((exercise) => answers.get(exercise.id));
};

const draftsKey = (attemptId) => cacheKey(`exercises.drafts.${attemptId}`);
export const loadTyped = (attemptId) => (draftsKey(attemptId) ? storage.getJson(draftsKey(attemptId), {}) : {});
export function saveTyped(attemptId, typed) {
  const key = draftsKey(attemptId);
  const kept = Object.entries(typed).filter(([, answer]) => hasAnswer(answer));
  if (key && kept.length) storage.setJson(key, Object.fromEntries(kept));
  else if (key) storage.remove(key);
}

/* -------------------------------------------------------------- the result */

/** A letter in either alphabet stands for the choice at its place. */
const choiceAt = (exercise, letter) => exercise.options.findIndex((_, index) => ['ar', 'en'].some((language) => optionLetterAt(language, index) === String(letter ?? '').trim().toUpperCase()));
const flag = (value) => ({ true: true, false: false })[String(value ?? '').toLowerCase()];

function statusOf(exercise, answer) {
  if (isBlank(answer)) return 'blank';
  if (answer.ai_batch?.status === 'failed') return 'failed';
  if (!isMarked(answer)) return 'pending';
  const awarded = answer.awarded_marks ?? 0;
  if (exercise.marks <= 0 || awarded >= exercise.marks - 1e-9) return 'correct';
  return awarded > 0 ? 'partial' : 'wrong';
}

function choicesOf(exercise, answer, t) {
  if (exercise.type === 'true_false') return [true, false].map((value) => ({ text: t(value ? 'trueLabel' : 'falseLabel'), chosen: flag(answer?.answer) === value, correct: flag(answer?.key) === value }));
  if (exercise.type !== 'mcq' || !exercise.options?.length) return [];
  const places = (value) => (Array.isArray(value) ? value : [value]).map((letter) => choiceAt(exercise, letter));
  const chosen = places(answer?.answer);
  const right = places(answer?.key);
  return exercise.options.map((text, index) => ({ text, chosen: chosen.includes(index), correct: right.includes(index) }));
}

/** One line of the review for each exercise. */
export function reviewItems(view, t) {
  const answers = answersOf(view);
  return view.exercises.map((exercise, index) => {
    const answer = answers.get(exercise.id);
    const byAi = isMarked(answer) && answer.marking_method === 'ai_rubric';
    const value = answer?.answer;
    return {
      id: exercise.id, answerId: answer?.id, number: index + 1, text: exercise.text, stimulus: exercise.stimulus_text?.trim() || null, most: exercise.marks, awarded: answer?.awarded_marks ?? 0,
      status: statusOf(exercise, answer), choices: choicesOf(exercise, answer, t), byAi,
      answerText: isBlank(answer) ? null : Array.isArray(value) ? value.filter(hasAnswer).join(' · ') : String(value),
      criteria: (answer?.ai_criterion_scores ?? []).map((score) => ({ text: score.text?.trim() || score.criterion_id, awarded: score.awarded_marks ?? 0, most: score.maximum_marks ?? 0 })),
      feedback: answer?.ai_feedback?.trim() || null, model: answer?.model_answer?.trim() || null, explanation: answer?.explanation?.trim() || null,
    };
  });
}
export const settled = (item) => item.status !== 'pending' && item.status !== 'failed';
