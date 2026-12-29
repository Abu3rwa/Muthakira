import { readFileSync } from 'node:fs';
import { afterEach, beforeEach, describe, expect, test, vi } from 'vitest';
import { readCaptions } from '../src/features/subjects/content/Media.jsx';
import { readChart } from '../src/features/subjects/content/Figures.jsx';
import { readMath, wordsOfMath } from '../src/features/subjects/content/math.js';
import { blockText, findIn, foldText, scriptureSource, searchLesson } from '../src/features/subjects/content/text.js';
import { shapeBook } from '../src/features/subjects/library.js';
import { CARD_ACTIONS, CARD_FORMATS, CARD_KINDS, PART_ROLES } from '../src/features/subjects/taxonomy.js';
import { sampleLessons } from '../src/dev/fakeLessons.js';
import { fakeIndexedDB, fakeKeyRange } from './fakeIndexedDB.js';

const show = (item) => (typeof item === 'string' ? item : `${item.tag}(${item.children.map(show).join(' ')})`);

describe('formulas', () => {
  test.each([
    ['M = \\frac{I}{A}', 'mrow(mi(M) mo(=) mfrac(mi(I) mi(A)))'],
    ['x_1^2', 'msubsup(mi(x) mn(1) mn(2))'],
    ['\\sum_{i=1}^{n} i', 'mrow(munderover(mo(∑) mrow(mi(i) mo(=) mn(1)) mi(n)) mi(i))'],
    ['\\int_0^1 x', 'mrow(msubsup(mo(∫) mn(0) mn(1)) mi(x))'],
    ['\\sqrt[3]{27}', 'mroot(mn(27) mn(3))'],
    ['\\left( \\frac{1}{2} \\right)^2', 'msup(mrow(mo(() mfrac(mn(1) mn(2)) mo())) mn(2))'],
    ['\\begin{cases} 1 & x \\\\ 2 & y \\end{cases}', 'mrow(mo({) mtable(mtr(mtd(mn(1)) mtd(mi(x))) mtr(mtd(mn(2)) mtd(mi(y)))))'],
    ['\\begin{matrix} a \\\\ \\begin{matrix} b & c \\end{matrix} \\end{matrix}', 'mrow(mtable(mtr(mtd(mi(a))) mtr(mtd(mrow(mtable(mtr(mtd(mi(b)) mtd(mi(c)))))))))'],
    ['\\text{السرعة} = 3', 'mrow(mtext(السرعة) mo(=) mn(3))'],
  ])('%s', (tex, shape) => expect(show(readMath(tex))).toBe(shape));
  test.each(['\\nothing{x}', '{x', '\\left( x', '\\begin{matrix} a', '\\begin{what} a \\end{what}', ''])('%s is shown in words instead', (tex) => expect(readMath(tex)).toBeNull());
  test('words of a formula hold no commands', () => expect(wordsOfMath('\\frac{a}{b} \\times \\alpha')).toBe('frac ab × α'));
});

describe('reading and searching', () => {
  test('Arabic is found whatever its marks and letters', () => {
    expect(foldText('الإِعْرَابُ  مَدْرَسَةٌ')).toBe('الاعراب مدرسه');
    expect(findIn('جاء الطالبُ إلى المدرسةِ مبكرًا', foldText('المدرسه'))).toContain('المدرسةِ');
    expect(findIn('كتاب', foldText('قلم'))).toBeNull();
  });
  test('a hit names its part, and every kind of content is searched', () => {
    const lesson = shapeBook({ id: 's', units: [{ id: 'u', lessons: [sampleLessons['lib-his']] }] }).units[0].lessons[0];
    expect(searchLesson(lesson, 'الحديد', (part) => part.heading)).toEqual([{ part: 'where', title: 'أين؟', snippet: expect.stringContaining('صهر الحديد') }]);
    expect(searchLesson(lesson, 'الأهرامات', (part) => part.heading)[0].part).toBe('source');
    const silent = Object.values(sampleLessons).flatMap((item) => item.parts).flatMap((part) => part.blocks).filter((block) => !blockText(block)).map((block) => block.type);
    expect(silent).toEqual(['figure', 'hologram']);
  });
  test('sources are written as the phone app writes them', () => {
    expect(scriptureSource({ surah_name: 'الإخلاص', ayah_start: 1, ayah_end: 4 })).toBe('الإخلاص 1–4');
    expect(scriptureSource({ book: 'Psalms', chapter: 23, verse_start: 1, verse_end: 3 })).toBe('Psalms 23:1-3');
    expect(scriptureSource({ narrator: 'أبو هريرة', collection: 'البخاري', locator: '10' })).toBe('أبو هريرة · البخاري · 10');
  });
  test('captions keep their times and lose their tags', () => {
    expect(readCaptions('WEBVTT\r\n\r\n1\r\n00:01.500 --> 01:02:03.000\r\n<b>one</b>\r\ntwo')).toEqual([{ from: 1.5, to: 3723, text: 'one two' }]);
  });
});

test('a chart keeps gaps as gaps, and its bars start from zero', () => {
  const line = readChart({ kind: 'line', series: [{ points: [{ x: 1, y: 2 }, { x: 3, y: null }, { x: 10, y: '٨' }] }] });
  expect(line.names).toEqual(['1', '3', '10']);
  expect(line.spread[1]).toBeCloseTo(2 / 9);
  expect(line.ys).toEqual([2, 8]);
  const bar = readChart({ kind: 'bar', series: [{ points: [{ x: 'a', y: 5 }, { x: 'b', y: 10 }] }] });
  expect([bar.height(5), bar.base]).toEqual([0.5, 0]);
});

test('a book is put in order, and a card without its lesson is hidden', () => {
  const book = shapeBook({ id: 's', class_level: 3, cards: [{ id: 'c1', lesson_id: 'l1' }, { id: 'c2', lesson_id: 'gone' }, { id: 'c3', lesson_id: null }], units: [{ id: 'u2', position: 1, lessons: [] }, { id: 'u1', position: 0, lessons: [{ id: 'l2', position: 1 }, { id: 'l1', position: 0, parts: [{ id: 'p', page_start: 4 }, { id: 'q', page_start: 6, page_end: 9 }] }] }] });
  expect(book.units.map((unit) => unit.id)).toEqual(['u1', 'u2']);
  expect(book.units[0].lessons.map((lesson) => lesson.id)).toEqual(['l1', 'l2']);
  expect(book.units[0].lessons[0].pages).toEqual({ from: 4, to: 9 });
  expect(book.cards.map((card) => card.id)).toEqual(['c1', 'c3']);
});

test('names of parts and cards are the phone app’s', () => {
  const source = readFileSync('../student_app/lib/features/subjects/domain/study_taxonomy.dart', 'utf8');
  for (const [name, ours] of [['lessonRoles', PART_ROLES], ['studyFormats', CARD_FORMATS], ['knowledgeKinds', CARD_KINDS], ['assessmentActions', CARD_ACTIONS]]) {
    const body = source.split(`${name} = <TaxonomyEntry>[`)[1].split('\n];')[0];
    expect(Object.fromEntries([...body.matchAll(/id: '([^']*)',\s*en: '([^']*)',\s*ar: '([^']*)'/g)].map(([, id, en, ar]) => [id, [ar, en]]))).toEqual(ours);
  }
});

describe('the browser database', () => {
  beforeEach(() => { vi.resetModules(); vi.stubGlobal('indexedDB', fakeIndexedDB()); vi.stubGlobal('IDBKeyRange', fakeKeyRange); });
  afterEach(() => vi.unstubAllGlobals());
  test.each([['kept in the browser', false], ['only in memory', true]])('%s: each account sees its own', async (_, without) => {
    if (without) vi.stubGlobal('indexedDB', undefined);
    const { db } = await import('../src/core/idb.js');
    await db.write('study', { put: [['a|1', { x: 1 }], ['a|2', { x: 2 }], ['b|1', { x: 3 }]] });
    expect(await db.list('study', 'a|')).toEqual([['a|1', { x: 1 }], ['a|2', { x: 2 }]]);
    await db.write('study', { put: [['a|3', 3]], drop: ['a|1'] });
    expect((await db.list('study', 'a|')).map(([key]) => key)).toEqual(['a|2', 'a|3']);
    await db.clear('study', 'a|');
    expect(await db.list('study', 'a|')).toEqual([]);
    expect(await db.get('study', 'b|1')).toEqual({ x: 3 });
    expect(await db.get('study', 'a|2')).toBeUndefined();
  });
});
