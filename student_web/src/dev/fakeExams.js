const make = (id, subject, exam_year, extra = {}) => ({
  id, exam_key: `${id}-${exam_year}`, exam_year, session: 'أبريل', class_level: 'secondary_3', stream: null, subject, language: 'ar',
  duration_minutes: 180, total_marks: 100, question_count: 6, leaf_question_count: 42, is_free: false, unlock_cost: 10, practice_enabled: true,
  status: 'published', published_at: '2026-11-10T09:00:00.000Z', ...extra,
});

export const fakeExams = () => [
  make('e1', 'الجغرافيا والدراسات البيئية', 2026, { is_free: true, unlock_cost: 0 }),
  make('e2', 'التاريخ', 2026),
  make('e3', 'English Language', 2026, { language: 'en', session: 'April' }),
  make('e4', 'الرياضيات المتخصصة', 2026, { stream: 'science', unlock_cost: 15, total_marks: 72.5 }),
];
