import { sampleExercises } from './fakeLessons.js';

const now = () => new Date().toISOString();
const plain = (value) => JSON.stringify(value, (_, item) => (item && typeof item === 'object' ? item : String(item ?? '').trim()));

/** `exerciseSteps` is how many times a student asks before the open answers are marked. */
export const fakeExercises = () => ({ sessions: new Map(), exerciseAnswers: new Map(), gradeReports: [], checkPrice: 3, checking: true, exerciseSteps: 1, checkFails: false });

/** A lesson's exercises, in the shape of /lesson-exercises. */
export function exerciseRoutes(store, FakeError) {
  const fail = (status, code) => { throw new FakeError(status, code); };
  const find = (id) => store.sessions.get(id) ?? fail(404, 'LESSON_EXERCISES_NOT_FOUND');
  const answerBy = (id) => store.exerciseAnswers.get(id) ?? fail(404, 'EXERCISE_NOT_FOUND');
  const asked = (session, id) => sampleExercises[session.lesson_id].find((item) => item.id === id) ?? fail(404, 'EXERCISE_NOT_FOUND');
  const answers = (session) => [...store.exerciseAnswers.values()].filter((answer) => answer.attempt_id === session.id);
  const open = (session) => answers(session).filter((answer) => answer.marking_status !== 'marked');
  const present = ({ steps, ...session }) => ({
    ...session, answers_count: answers(session).length, correct_count: answers(session).filter((answer) => answer.correct).length,
    awarded_marks: answers(session).reduce((sum, answer) => sum + (answer.awarded_marks ?? 0), 0), total_marks: sampleExercises[session.lesson_id].reduce((sum, item) => sum + item.marks, 0),
  });
  const offer = () => ({ enabled: store.checking, credits: store.checkPrice, reason: store.checking ? null : 'AI_DISABLED' });
  const take = (price) => {
    if (store.wallet.available < price) fail(402, 'INSUFFICIENT_CREDITS');
    store.wallet = { ...store.wallet, balance: store.wallet.balance - price, available: store.wallet.available - price };
  };
  const check = (session, answer) => {
    const { marks, model_answer: model } = asked(session, answer.exercise_id);
    Object.assign(answer, {
      marking_status: 'marked', marking_method: 'ai_rubric', awarded_marks: marks - 1, correct: false, ai_feedback: 'إجابة واضحة. أضف مثالًا يوضّح المعنى.', ai_missing_points: ['مثال من النص'], model_answer: model, ai_batch: { status: 'graded' },
      ai_criterion_scores: [{ criterion_id: 'c1', text: 'المعنى الصحيح', awarded_marks: marks - 1, maximum_marks: marks - 1 }, { criterion_id: 'c2', text: 'مثال يوضّحه', awarded_marks: 0, maximum_marks: 1 }],
    });
  };
  const view = (session) => {
    if (session.ai_batch.status === 'grading' && (session.steps -= 1) < 0) {
      const waiting = open(session);
      if (store.checkFails) {
        for (const answer of waiting) answer.ai_batch = { status: 'failed', error_code: 'AI_UPSTREAM_ERROR' };
        session.ai_batch = { ...session.ai_batch, status: 'failed', failed_count: waiting.length };
      } else {
        for (const answer of waiting) check(session, answer);
        take(store.checkPrice);
        session.ai_batch = { ...session.ai_batch, status: 'graded', charged: true, graded_count: session.ai_batch.total_open, failed_count: 0 };
      }
    }
    const exercises = sampleExercises[session.lesson_id].map(({ key, explanation, model_answer: model, ...shown }, position) => ({ ...shown, lesson_id: session.lesson_id, position }));
    return { attempt: present(session), exercises, answers: answers(session), ai_grading: offer(), ai_grading_batch: offer() };
  };
  return [
    ['POST', /^\/lesson-exercises\/lessons\/([^/]+)\/attempts$/, ({ params: [lessonId], body }) => {
      if (!sampleExercises[lessonId]) fail(409, 'LESSON_HAS_NO_EXERCISES');
      let session = [...store.sessions.values()].find((item) => item.lesson_id === lessonId && item.status === 'open');
      session ??= { id: `x${store.sessions.size + 1}`, lesson_id: lessonId, subject_id: null, status: 'open', started_at: now(), ai_marking_consent: Boolean(body.aiMarking), ai_grading_mode: store.exerciseMode ?? body.aiGradingMode, ai_batch: { status: 'idle' } };
      store.sessions.set(session.id, session);
      return [201, view(session)];
    }],
    ['GET', /^\/lesson-exercises\/attempts\/([^/]+)$/, ({ params: [id] }) => [200, view(find(id))]],
    ['PATCH', /^\/lesson-exercises\/attempts\/([^/]+)\/ai-marking$/, ({ params: [id], body }) => [200, { attempt: present(Object.assign(find(id), { ai_marking_consent: body.aiMarking })) }]],
    ['POST', /^\/lesson-exercises\/attempts\/([^/]+)\/close$/, ({ params: [id] }) => [200, { attempt: present(Object.assign(find(id), { status: 'closed', closed_at: now() })) }]],
    ['POST', /^\/lesson-exercises\/attempts\/([^/]+)\/grade$/, ({ params: [id] }) => {
      const session = find(id);
      if (!session.ai_marking_consent) fail(409, 'AI_MARKING_CONSENT_REQUIRED');
      if (store.wallet.available < store.checkPrice) fail(402, 'INSUFFICIENT_CREDITS');
      Object.assign(session, { steps: store.exerciseSteps, ai_batch: { status: 'grading', price_credits: store.checkPrice, charged: false, total_open: open(session).length, graded_count: 0, failed_count: 0 } });
      for (const answer of open(session)) answer.ai_batch = { status: 'queued' };
      return [202, { attempt: present(session), ai_batch: session.ai_batch, started: true }];
    }],
    ['POST', /^\/lesson-exercises\/attempts\/([^/]+)\/answers$/, ({ params: [id], body }) => {
      const session = find(id);
      if (session.status !== 'open') fail(409, 'ATTEMPT_CLOSED');
      const item = asked(session, body.exerciseId);
      const key = `${id}_${item.id}`;
      const before = store.exerciseAnswers.get(key);
      if (before && !before.retry_open) fail(409, 'EXERCISE_ANSWER_MARKED');
      const byHand = item.marking_method === 'ai_rubric';
      const right = item.type === 'fill_blank' ? item.key.every((words, at) => words.includes(String(body.answer[at] ?? '').trim())) : plain(body.answer) === plain(item.key);
      const answer = {
        id: key, attempt_id: id, exercise_id: item.id, answer: body.answer, attempts_count: (before?.attempts_count ?? 0) + 1, answered_at: now(), marking_method: item.marking_method, retry_open: false, ai_inflight: false,
        ...(byHand ? { marking_status: 'pending_ai', correct: null, awarded_marks: null } : { marking_status: 'marked', correct: right, awarded_marks: right ? item.marks : 0, key: item.key, explanation: item.explanation ?? null }),
      };
      store.exerciseAnswers.set(key, answer);
      return [200, { answer, feedback: { marking_status: answer.marking_status, pending: byHand, correct: answer.correct, awarded_marks: answer.awarded_marks }, attempt: present(session) }];
    }],
    ['POST', /^\/lesson-exercises\/answers\/([^/]+)\/reveal$/, ({ params: [id] }) => {
      const answer = answerBy(id);
      if (answer.marking_status !== 'marked') fail(409, 'EXERCISE_NOT_MARKED');
      const { model_answer: model } = asked(find(answer.attempt_id), answer.exercise_id);
      if (!model) fail(404, 'MODEL_ANSWER_UNAVAILABLE');
      return [200, { model_answer: model }];
    }],
    ['POST', /^\/lesson-exercises\/answers\/([^/]+)\/retry$/, ({ params: [id] }) => [200, { answer: Object.assign(answerBy(id), { retry_open: true }), retried: true }]],
    ['POST', /^\/lesson-exercises\/answers\/([^/]+)\/report$/, ({ params: [id], body }) => { store.gradeReports.push({ id, ...body }); return [201, { status: 'open' }]; }],
    ['POST', /^\/lesson-exercises\/answers\/([^/]+)\/ai-grade$/, ({ params: [id] }) => {
      const answer = answerBy(id);
      const session = find(answer.attempt_id);
      if (!session.ai_marking_consent) fail(409, 'AI_MARKING_CONSENT_REQUIRED');
      if (answer.marking_status === 'marked') fail(409, 'EXERCISE_ALREADY_MARKED');
      take(store.checkPrice);
      check(session, answer);
      return [200, { answer, attempt: present(session), credits_charged: store.checkPrice, awarded_marks: answer.awarded_marks, correct: answer.correct, feedback: answer.ai_feedback }];
    }],
  ];
}
