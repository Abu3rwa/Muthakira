import { figures } from './fakePaper.js';
import { plainLesson, sampleCards, sampleFiles, sampleLessons } from './fakeLessons.js';

/** The published library, in the shape of GET /library: subjects, units and lessons. */
const units = (count, lessons) => Array.from({ length: count }, (_, unit) => ({
  id: `u${unit}`, name: `الوحدة ${unit + 1}`, position: unit,
  lessons: Array.from({ length: lessons }, (__, lesson) => ({ id: `u${unit}l${lesson}`, name: `الدرس ${lesson + 1}`, position: lesson, content: '', parts: [], exercises: [], topic_keys: [], revision: 1, content_version: 0 })),
}));
const subject = (id, name, subject_family, lessons, extra = {}) => {
  const built = units(3, lessons).map((unit) => ({ ...unit, id: `${id}-${unit.id}`, lessons: unit.lessons.map((lesson) => ({ ...lesson, id: `${id}-${lesson.id}` })) }));
  // The first lesson is a full one, the second plain words, the others are still without text.
  built[0].lessons[0] = sampleLessons[id];
  Object.assign(built[0].lessons[1], plainLesson);
  return { id, name, subject_family, class_level: '3', academic_year: '2026-2027', stream: null, language: 'ar', cards: sampleCards[id] ?? [], figures: [figures[0]], units: built, ...extra };
};

export const fakeLibrary = () => structuredClone([
  subject('lib-ar', 'اللغة العربية', 'arabic', 4),
  subject('lib-math', 'الرياضيات', 'mathematics', 5),
  subject('lib-en', 'English', 'english', 3, { language: 'en' }),
  subject('lib-his', 'التاريخ', 'history', 2),
  subject('lib-bio', 'الأحياء', 'biology', 4, { class_level: '2' }),
]);

const body = (name) => sampleFiles[name][1]();
const bytes = (name) => { const file = body(name); return typeof file === 'string' ? new TextEncoder().encode(file) : new Uint8Array(file); };
async function manifest(id) {
  const names = id === 'lib-his' ? Object.keys(sampleFiles) : [];
  const assets = await Promise.all(names.map(async (name) => {
    const file = bytes(name);
    const hash = new Uint8Array(await crypto.subtle.digest('SHA-256', file));
    return { id: name, kind: sampleFiles[name][0].split('/')[0], mime: sampleFiles[name][0], bytes: file.length, sha256: [...hash].map((byte) => byte.toString(16).padStart(2, '0')).join(''), filename: name };
  }));
  return { subject_id: id, release_id: `${id}-r1`, release_number: 1, lesson_count: 0, assets, total_bytes: assets.reduce((sum, asset) => sum + asset.bytes, 0) };
}

export const libraryRoutes = (store, FakeError) => [
  ['GET', /^\/library$/, () => [200, { subjects: store.library }]],
  ['GET', /^\/library\/subjects\/([^/]+)\/downloads$/, async ({ params: [id] }) => {
    if (!store.library.some((item) => item.id === id)) throw new FakeError(404, 'LIBRARY_SUBJECT_NOT_FOUND');
    return [200, await manifest(id)];
  }],
  ['GET', /^\/library\/assets\/([^/]+)$/, ({ params: [id] }) => {
    if (!sampleFiles[id]) throw new FakeError(404, 'LIBRARY_ASSET_NOT_FOUND');
    return [200, new Response(bytes(id), { status: 200, headers: { 'Content-Type': sampleFiles[id][0] } })];
  }],
];
