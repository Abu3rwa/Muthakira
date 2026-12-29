import { figures, questions, stimuli } from './fakePaper.js';

const make = (id, subject, exam_year, extra = {}) => ({
  id, exam_key: `${id}-${exam_year}`, exam_year, session: 'أبريل', class_level: 'secondary_3', stream: null, subject, language: 'ar',
  duration_minutes: 180, total_marks: 100, question_count: 6, leaf_question_count: questions.filter((item) => !item.is_container).length, is_free: false, unlock_cost: 10, practice_enabled: true,
  status: 'published', published_at: '2026-11-10T09:00:00.000Z', ...extra,
});

export const fakeExams = () => [
  make('e1', 'الجغرافيا والدراسات البيئية', 2026, { is_free: true, unlock_cost: 0 }),
  make('e2', 'التاريخ', 2026),
  make('e3', 'English Language', 2026, { language: 'en', session: 'April' }),
  make('e4', 'الرياضيات المتخصصة', 2026, { stream: 'science', unlock_cost: 30, total_marks: 72.5 }),
  ...Array.from({ length: 22 }, (_, index) => make(`old${index}`, index % 2 ? 'الكيمياء' : 'الفيزياء', 2025 - (index % 4), { is_free: index % 3 === 0 })),
];

export function examRoutes(store, FakeError) {
  const paper = (id) => {
    const found = store.exams.find((exam) => exam.id === id);
    if (!found) throw new FakeError(404, 'EXAM_NOT_FOUND');
    return found;
  };
  const open = (exam) => exam.is_free || store.unlocked.has(exam.id);
  return [
    ['GET', /^\/exams$/, ({ query }) => {
      const limit = Number(query.get('limit') ?? 20);
      const skip = Number(query.get('skip') ?? 0);
      const rows = store.exams.filter((exam) => ['subject', 'class_level', 'stream', 'session', 'language', 'exam_year'].every((key) => !query.get(key) || String(exam[key]) === query.get(key)));
      return [200, { items: rows.slice(skip, skip + limit), total: rows.length, limit, skip }];
    }],
    ['GET', /^\/exams\/unlocks$/, () => [200, { items: [...store.unlocked].map((id) => ({ id: `u_${id}`, exam_id: id })) }]],
    ['GET', /^\/exams\/([^/]+)$/, ({ params: [id] }) => {
      const exam = paper(id);
      return [200, {
        ...exam, unlocked: open(exam), instructions: 'أجب عن جميع الأسئلة.\nاكتب بخط واضح، ولا تستخدم القلم الأحمر.\nالزمن ثلاث ساعات.\nلكل سؤال درجته الموضحة أمامه.\nراجع إجاباتك قبل التسليم.',
        stimuli, figures, questions: questions.map(({ key, explanation, model_answer, criteria, ...rest }) => (rest.access === 'free' ? { ...rest, key, explanation, model_answer, criteria } : rest)),
      }];
    }],
    ['POST', /^\/exams\/([^/]+)\/unlock$/, ({ params: [id] }) => {
      const exam = paper(id);
      const charged = !open(exam);
      if (charged && store.wallet.available < exam.unlock_cost) throw new FakeError(402, 'INSUFFICIENT_CREDITS');
      if (charged) {
        store.wallet = { ...store.wallet, balance: store.wallet.balance - exam.unlock_cost, available: store.wallet.available - exam.unlock_cost };
        store.unlocked.add(id);
      }
      return [200, { unlock: { id: `u_${id}`, exam_id: id, credits_spent: charged ? exam.unlock_cost : 0 }, charged, cost: charged ? exam.unlock_cost : 0 }];
    }],
    ['GET', /^\/exams\/([^/]+)\/keys$/, ({ params: [id] }) => {
      if (!open(paper(id))) throw new FakeError(403, 'EXAM_LOCKED');
      return [200, { exam_id: id, unlocked: true, figures, items: questions.filter((item) => !item.is_container).map(({ id: item, path, key = null, explanation = null, criteria = [], model_answer = null }) => ({ id: item, path, key, explanation, criteria, model_answer })) }];
    }],
  ];
}
