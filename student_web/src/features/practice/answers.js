import { optionLettersFor } from '../../core/bidi.js';
import { toWesternDigits } from '../../core/digits.js';

/** The server's own rule for whether there is anything to mark. */
export function hasAnswer(value) {
  if (value === null || value === undefined) return false;
  if (typeof value === 'string') return value.trim() !== '';
  if (typeof value === 'number') return Number.isFinite(value);
  if (typeof value === 'boolean') return true;
  return Object.values(value).some(hasAnswer);
}

/** Typed spaces at the ends go; every box keeps its place. */
export function tidyAnswer(value) {
  if (typeof value === 'string') return value.trim();
  if (Array.isArray(value)) return value.map(tidyAnswer);
  if (value && typeof value === 'object') return Object.fromEntries(Object.entries(value).map(([cell, text]) => [cell, tidyAnswer(text)]).filter(([, text]) => hasAnswer(text)));
  return value;
}

/** Items already stand in some order, so an untouched ordering question has an answer. */
export const startingAnswer = (question, language) =>
  (question.type === 'ordering' ? optionLettersFor(language).slice(0, question.options.length) : undefined);

/** Only full marks count as correct; anything between is partly correct. */
export function creditOf({ marking_status: status, awarded_marks: awarded }, total) {
  if (status !== 'marked' || awarded === null || awarded === undefined) return 'pending';
  if (total > 0 && awarded >= total - 1e-9) return 'full';
  return awarded > 0 ? 'partial' : 'zero';
}

/** The server is marking this answer now, or has it in its queue. */
export const markingNow = (record) => Boolean(record.ai_inflight || (record.marking_status === 'pending_ai' && ['queued', 'replayed'].includes(record.ai_auto?.status)));

/** Questions with one known answer, marked at once. */
export const isObjective = ({ type }) => ['mcq', 'multi_select', 'true_false', 'matching_item', 'fill_blank', 'table_fill', 'matrix_input', 'truth_table'].includes(type);

/** `___`, `.....` and `…` each stand for one blank. */
export const splitBlanks = (text) => String(text ?? '').split(/_{3,}|\.{3,}|…+/);

export function matrixSize(options) {
  if (options.length !== 1) return null;
  const match = toWesternDigits(options[0]).replace(/\s/g, '').match(/^([1-6])[x×*]([1-6])$/i);
  return match ? { rows: Number(match[1]), columns: Number(match[2]) } : null;
}

/** Inputs of one truth-table row; the first variable is the highest bit. */
export const truthRow = (variables, row) => Array.from({ length: variables }, (_, index) => String((row >> (variables - 1 - index)) & 1));

export const INSTRUCTIONS = {
  fill_blank: 'fillBlankInstruction', language_analysis: 'fillBlankInstruction', matching_item: 'matchingInstruction', multi_select: 'multiInstruction',
  ordering: 'orderingInstruction', table_fill: 'tableInstruction', matrix_input: 'matrixInstruction', truth_table: 'truthTableInstruction', diacritics: 'diacriticsInstruction',
};
/** These questions are answered inside their own words. */
export const answersInline = ({ type }) => type === 'fill_blank' || type === 'language_analysis';
