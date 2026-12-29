/** The published library, in the shape of GET /library: subjects, units and lessons. */
const units = (count, lessons) => Array.from({ length: count }, (_, unit) => ({
  id: `u${unit}`, name: `الوحدة ${unit + 1}`, position: unit,
  lessons: Array.from({ length: lessons }, (__, lesson) => ({ id: `u${unit}l${lesson}`, name: `الدرس ${lesson + 1}`, position: lesson, content: '', parts: [], exercises: [], topic_keys: [], revision: 1, content_version: 0 })),
}));
const subject = (id, name, subject_family, lessons, extra = {}) => ({
  id, name, subject_family, class_level: '3', academic_year: '2026-2027', stream: null, language: 'ar', cards: [], figures: [],
  units: units(3, lessons).map((unit) => ({ ...unit, id: `${id}-${unit.id}`, lessons: unit.lessons.map((lesson) => ({ ...lesson, id: `${id}-${lesson.id}` })) })), ...extra,
});

export const fakeLibrary = () => [
  subject('lib-ar', 'اللغة العربية', 'arabic', 4),
  subject('lib-math', 'الرياضيات', 'mathematics', 5),
  subject('lib-en', 'English', 'english', 3, { language: 'en' }),
  subject('lib-his', 'التاريخ', 'history', 2),
  subject('lib-bio', 'الأحياء', 'biology', 4, { class_level: '2' }),
];
