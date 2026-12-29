import { figures, questions, stimuli } from './fakePaper.js';

const today = () => new Date().toISOString();
const plain = (value) => JSON.stringify(value, (_, item) => (item && typeof item === 'object' ? item : item === null ? '' : String(item).trim()));

/** Marks the simple way: full marks for the key, half for part of it. */
function mark({ type, key, marks, marking_method: method }, answer) {
  if (method === 'self_mark') return { marking_status: 'pending_self', correct: null, awarded_marks: null };
  if (method === 'ai_rubric') return { marking_status: 'pending_ai', correct: null, awarded_marks: null };
  const cells = { fill_blank: 1, language_analysis: 1, table_fill: 1 }[type] ? Object.entries(key).map(([cell, accepted]) => accepted.includes(answer[cell])) : [plain(answer) === plain(key)];
  const right = cells.filter(Boolean).length;
  return { marking_status: 'marked', correct: right === cells.length, awarded_marks: Math.round((marks * right * 100) / cells.length) / 100 };
}

export const fakePractice = () => ({ practice: new Map(), marks: new Map(), reports: [], materials: [], jobs: [], operations: new Map(), aiPrice: 2, generationPrice: 5, generationSteps: 1 });

export function practiceRoutes(store, FakeError) {
  const find = (id) => store.practice.get(id) ?? (() => { throw new FakeError(404, 'ATTEMPT_NOT_FOUND'); })();
  const question = (id) => questions.find((item) => item.id === id);
  const records = (attempt) => [...store.marks.values()].filter((record) => record.attempt_id === attempt.id);
  const recordById = (id) => store.marks.get(id) ?? (() => { throw new FakeError(404, 'ANSWER_NOT_FOUND'); })();
  const take = (price) => {
    if (store.wallet.available < price) throw new FakeError(402, 'INSUFFICIENT_CREDITS');
    store.wallet = { ...store.wallet, balance: store.wallet.balance - price, available: store.wallet.available - price };
  };
  const offer = (credits) => ({ enabled: credits > 0, credits, reason: null });
  const present = (attempt) => ({ ...attempt, answers_count: records(attempt).length, awarded_marks: records(attempt).reduce((sum, item) => sum + (item.awarded_marks ?? 0), 0) });
  const paper = questions.map(({ key, explanation, model_answer: model, criteria, ...rest }) => rest);
  const showOperation = (operation) => {
    if (operation.status === 'running' && (operation.steps -= 1) < 0) {
      operation.status = 'succeeded';
      operation.credits_charged = store.generationPrice;
      operation.result = { exam_id: 'e1', subject: operation.material.subject, class_level: operation.material.class_level, question_count: operation.count };
      take(store.generationPrice);
      store.jobs.push({ id: `job_${store.jobs.length + 1}`, material_id: operation.material.id, class_level: operation.material.class_level, subject: operation.material.subject, count: operation.count, status: 'ready', credits_charged: store.generationPrice, exam_id: 'e1', error_code: null, created_at: today() });
    }
    const { steps, material, count, ...rest } = operation;
    return rest;
  };
  const addMaterial = (fields) => {
    const material = { id: `m${store.materials.length + 1}`, language: 'ar', created_at: today(), ...fields };
    store.materials.unshift(material);
    return [201, material];
  };
  return [
    ['POST', /^\/practice\/attempts$/, ({ body }) => {
      const open = [...store.practice.values()].find((item) => item.exam_id === body.examId && item.status === 'open');
      const attempt = open ?? { id: `p${store.practice.size + 1}`, exam_id: body.examId, status: 'open', ai_grading_mode: 'per_answer', started_at: today() };
      store.practice.set(attempt.id, attempt);
      return [open ? 200 : 201, { attempt: present(attempt), created: !open }];
    }],
    ['GET', /^\/practice\/attempts\/([^/]+)$/, ({ params: [id] }) => {
      const attempt = find(id);
      const answers = records(attempt).map((record) => {
        const { model_answer: model = null, key = null } = question(record.question_id);
        return record.marking_status === 'pending_self' ? { ...record, model_answer: model, key } : record;
      });
      return [200, { attempt: present(attempt), answers, questions: paper, stimuli, figures, ai_grading: offer(store.aiPrice) }];
    }],
    ['PATCH', /^\/practice\/attempts\/([^/]+)\/ai-marking$/, ({ params: [id], body }) => [200, { attempt: present(Object.assign(find(id), { ai_marking_consent: body.aiMarking })), queued: 0 }]],
    ['PATCH', /^\/practice\/attempts\/([^/]+)\/model-answer$/, ({ params: [id], body }) => [200, { attempt: present(Object.assign(find(id), { show_model_answer: body.show })) }]],
    ['GET', /^\/practice\/exams\/([^/]+)\/attempts$/, ({ params: [id] }) => [200, { items: [...store.practice.values()].filter((item) => item.exam_id === id).map(present).reverse() }]],
    ['POST', /^\/practice\/attempts\/([^/]+)\/answers$/, ({ params: [id], body }) => {
      const attempt = find(id);
      if (attempt.status !== 'open') throw new FakeError(409, 'ATTEMPT_CLOSED');
      const asked = question(body.questionId);
      const result = mark(asked, body.answer);
      const record = { id: `a_${id}_${asked.id}`, attempt_id: id, question_id: asked.id, answer: body.answer, marking_method: asked.marking_method, answered_at: today(), ai_inflight: false, ...result };
      store.marks.set(record.id, record);
      const reveal = result.marking_status === 'pending_ai' ? {} : { key: asked.key ?? null, explanation: asked.explanation ?? null, model_answer: asked.model_answer ?? null };
      return [200, { answer: record, feedback: { pending: result.marking_status !== 'marked', ...result, ...reveal }, attempt: present(attempt) }];
    }],
    ['GET', /^\/practice\/attempts\/([^/]+)\/next-question$/, ({ params: [id] }) => {
      const done = new Set(records(find(id)).map((record) => record.question_id));
      const left = paper.filter((item) => !item.is_container && !done.has(item.id));
      return [200, left.length ? { question: { ...left[0], stimulus: null }, figures: [], reason_code: 'level_match', remaining_count: left.length } : { question: null, reason_code: 'exhausted', remaining_count: 0 }];
    }],
    ['POST', /^\/practice\/attempts\/([^/]+)\/close$/, ({ params: [id] }) => [200, { attempt: Object.assign(find(id), { status: 'closed', closed_at: today() }), closed: true }]],
    ['POST', /^\/practice\/answers\/([^/]+)\/self-mark$/, ({ params: [id], body }) => {
      const record = Object.assign(recordById(id), { marking_status: 'marked', awarded_marks: body.awarded_marks });
      record.correct = body.awarded_marks === question(record.question_id).marks;
      return [200, { answer: record, feedback: { correct: record.correct, awarded_marks: record.awarded_marks } }];
    }],
    ['POST', /^\/practice\/answers\/([^/]+)\/ai-grade$/, ({ params: [id] }) => {
      const record = recordById(id);
      if (record.marking_status === 'marked') throw new FakeError(409, 'ANSWER_ALREADY_MARKED');
      take(store.aiPrice);
      const { marks } = question(record.question_id);
      Object.assign(record, { marking_status: 'marked', awarded_marks: marks - 1, correct: false, ai_feedback: 'إجابة واضحة. اربطها بقلة الأمطار.', ai_missing_points: ['الربط بقلة الأمطار'] });
      return [200, { status: 'marked', awarded_marks: record.awarded_marks, correct: false, feedback: record.ai_feedback, missing_points: record.ai_missing_points, credits_charged: store.aiPrice }];
    }],
    ['POST', /^\/questions\/([^/]+)\/report$/, ({ params: [id], body }) => { store.reports.push({ id, ...body }); return [201, { id: 'r1', status: 'open', ...body }]; }],
    ['GET', /^\/ai\/study-capabilities$/, () => [200, { enabled: true, features: {}, tools: { grading: offer(store.aiPrice), generation: offer(store.generationPrice) } }]],
    ['GET', /^\/ai\/materials$/, () => [200, { items: store.materials }]],
    ['POST', /^\/ai\/materials\/text$/, ({ body }) => addMaterial({ class_level: body.classLevel, subject: body.subject, language: body.language, kind: 'text', original_name: 'pasted-text', bytes: body.text.length })],
    ['POST', /^\/ai\/materials$/, ({ body }) => {
      const file = body.get('file');
      return addMaterial({ class_level: body.get('classLevel'), subject: body.get('subject'), language: body.get('language'), kind: file.type.startsWith('image/') ? 'image' : 'text', original_name: file.name, bytes: file.size });
    }],
    ['POST', /^\/ai\/generations$/, ({ body }) => {
      if (store.wallet.available < store.generationPrice) throw new FakeError(402, 'INSUFFICIENT_CREDITS');
      const material = store.materials.find((item) => item.id === body.materialId);
      const operation = { operation_id: `op${store.operations.size + 1}`, operation_key: body.operationKey, status: 'running', credits_charged: 0, error_code: null, created_at: today(), result: null, steps: store.generationSteps, material, count: body.count };
      store.operations.set(operation.operation_id, operation);
      return [202, showOperation({ ...operation, steps: 99 })];
    }],
    ['GET', /^\/ai\/generations$/, () => [200, { items: [...store.jobs].reverse() }]],
    ['GET', /^\/ai\/generations\/([^/]+)$/, ({ params: [id] }) => [200, store.jobs.find((job) => job.id === id) ?? (() => { throw new FakeError(404, 'JOB_NOT_FOUND'); })()]],
    ['GET', /^\/ai\/operations\/by-key\/([^/]+)$/, ({ params: [key] }) => {
      const operation = [...store.operations.values()].find((item) => item.operation_key === key);
      if (!operation) throw new FakeError(404, 'AI_OPERATION_NOT_FOUND');
      return [200, showOperation(operation)];
    }],
    ['GET', /^\/ai\/operations\/([^/]+)$/, ({ params: [id] }) => {
      if (!store.operations.has(id)) throw new FakeError(404, 'AI_OPERATION_NOT_FOUND');
      return [200, showOperation(store.operations.get(id))];
    }],
  ];
}
