import { api } from '../../core/api.js';
import { optionLetterAt } from '../../core/bidi.js';
import { forget } from '../../core/kept.js';
import { storage } from '../../core/storage.js';
import { session } from '../auth/session.js';

export const cacheKey = (name) => {
  const id = session.get().user?.id;
  return id ? `cache.${id}.${name}` : null;
};

/** Reads through a copy kept for this student, used only when offline. */
export async function readThrough(name, load) {
  const key = cacheKey(name);
  try {
    const fresh = await load();
    if (key) storage.setJson(key, fresh);
    return fresh;
  } catch (failure) {
    const saved = key && failure.isOffline ? storage.getJson(key, null) : null;
    if (saved) return saved;
    throw failure;
  }
}

const filled = (query) => Object.fromEntries(Object.entries(query).filter(([, value]) => value !== undefined && value !== null && value !== ''));

export const listExams = ({ limit = 20, skip = 0, signal, ...filter } = {}) => {
  const query = filled({ ...filter, limit, skip });
  return readThrough(`exams.list.${new URLSearchParams(query)}`, () => api.get('/exams', { query, signal }));
};
export const getExam = (id, { signal } = {}) => readThrough(`exams.detail.${id}`, () => api.get(`/exams/${id}`, { signal }));
export const getKeys = (id, { signal } = {}) => readThrough(`exams.keys.${id}`, () => api.get(`/exams/${id}/keys`, { signal }));

export async function unlockExam(id) {
  const result = await api.post(`/exams/${id}/unlock`);
  for (const name of ['detail', 'keys']) {
    const key = cacheKey(`exams.${name}.${id}`);
    if (key) storage.remove(key);
  }
  forget(`exam.${id}`);
  return result;
}

/** The server has no filter list, so it comes from the papers themselves. */
export async function loadCatalogue({ signal } = {}) {
  const { items } = await listExams({ limit: 100, signal });
  const values = (field) => [...new Set(items.map((exam) => exam[field]).filter(Boolean))];
  return { subjects: values('subject').sort(), sessions: values('session').sort(), years: values('exam_year').sort((a, b) => b - a) };
}

export const canAnswerAll = (exam) => Boolean(exam.unlocked || exam.is_free);

/* ------------------------------------------------------------ question tree */

/** Natural order for paths like `1.10.b`. */
export function comparePaths(left, right) {
  const a = String(left).split('.');
  const b = String(right).split('.');
  for (let index = 0; index < Math.min(a.length, b.length); index += 1) {
    const [x, y] = [a[index], b[index]];
    const numbers = /^\d+$/.test(x) && /^\d+$/.test(y);
    const order = numbers ? Number(x) - Number(y) : x < y ? -1 : x > y ? 1 : 0;
    if (order) return order;
  }
  return a.length - b.length;
}

function ancestors(question, byId) {
  const chain = [];
  for (let parent = byId.get(question.parent_id); parent && chain.length < 10; parent = byId.get(parent.parent_id)) chain.push(parent);
  return chain;
}

/** The answerable questions in paper order, each with its headings and passage. */
export function flattenQuestions(exam) {
  const questions = exam.questions ?? [];
  const byId = new Map(questions.map((question) => [question.id, question]));
  return [...questions].sort((a, b) => comparePaths(a.path, b.path)).filter((question) => !question.is_container).map((question) => {
    const parents = ancestors(question, byId);
    // The choices of a matching question sit on its parent, once for all items.
    const bank = question.type === 'matching_item' && !question.options?.length ? parents.findLast((parent) => parent.type === 'matching') : null;
    const stimulusId = question.stimulus_id ?? parents.find((parent) => parent.stimulus_id)?.stimulus_id;
    return {
      question: { ...question, options: (bank ?? question).options ?? [] },
      sections: parents.filter((parent) => parent.is_container).reverse(),
      stimulus: (exam.stimuli ?? []).find((stimulus) => stimulus.id === stimulusId) ?? null,
    };
  });
}

export const topSection = (question, byId) => ancestors(question, byId).filter((parent) => parent.is_container).at(-1) ?? null;

/** An explicit jump wins, then the first unanswered question, then the start. */
export function resumeIndex(entries, answered, requested = 0) {
  if (requested > 0) return Math.min(requested, Math.max(0, entries.length - 1));
  return Math.max(0, entries.findIndex(({ question }) => !answered.has(question.id)));
}

/**
 * A `table_fill` question writes its grid inside its text as a pipe table: a
 * header row, then rows whose first cell is a label and the rest are blanks.
 */
export function splitTable(text) {
  const words = [];
  const lines = [];
  for (const line of String(text ?? '').split('\n')) {
    if (!line.includes('|')) { words.push(line); continue; }
    const cells = line.split('|').map((cell) => cell.trim());
    if (cells[0] === '') cells.shift();
    if (cells.at(-1) === '') cells.pop();
    if (cells.length && !cells.every((cell) => /^:?-{2,}:?$/.test(cell))) lines.push(cells);
  }
  if (lines.length < 2 || lines[0].length < 2) return { words: String(text ?? ''), table: null };
  const [headers, ...rows] = lines;
  return { words: words.join('\n').trim(), table: { headers, rows: rows.map((row) => headers.map((_, index) => row[index] ?? '')) } };
}

/* -------------------------------------------------------------- answer keys */

const list = (value) => (Array.isArray(value) ? value.join(' / ') : String(value ?? ''));

/** An answer key as a student reads it, whatever shape the server keeps it in. */
export function keyLines(key, { type, options = [], language = 'ar', text = '' } = {}) {
  if (key === null || key === undefined || key === '') return [];
  if (typeof key === 'boolean') return [key ? '✓' : '✗'];
  const withOption = (letter) => {
    const index = options.findIndex((_, at) => optionLetterAt(language, at) === letter || optionLetterAt('en', at) === letter || optionLetterAt('ar', at) === letter);
    return index < 0 ? String(letter) : `${letter}. ${options[index]}`;
  };
  if (['mcq', 'matching_item'].includes(type)) return [withOption(key)];
  if (!Array.isArray(key)) {
    if (typeof key !== 'object') return [String(key)];
    const { table } = splitTable(text);
    const cellName = (cell) => {
      const [row, column] = cell.split('.').map(Number);
      return [table?.rows[row - 1]?.[0], table?.headers[column]].filter(Boolean).join(' · ') || cell;
    };
    return Object.entries(key).map(([cell, value]) => `${cellName(cell)}: ${list(value)}`);
  }
  if (['multi_select', 'ordering'].includes(type)) return key.map((item, index) => (type === 'ordering' ? `${index + 1}. ${withOption(item).replace(/^\S+\. /, '')}` : withOption(item)));
  if (type === 'matrix_input') return key.map((row) => (Array.isArray(row) ? row.join('   ') : String(row)));
  if (['fill_blank', 'language_analysis'].includes(type) && key.length > 1) return key.map((blank, index) => `${index + 1}. ${list(blank)}`);
  return [key.map(list).join(' · ')];
}

/** Marking points are plain words on old papers and objects on newer ones. */
export const criterionText = (criterion) => (typeof criterion === 'string' ? criterion : criterion?.text ?? '');
