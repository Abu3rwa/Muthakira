/** Reading lesson content as plain words: for direction, for search and for labels. */
export const textOf = (value) => (typeof value === 'string' ? value : typeof value?.text === 'string' ? value.text : '');
export const hasWords = (value) => textOf(value).trim() !== '';
export const list = (value) => (Array.isArray(value) ? value : []);
export const maps = (value) => list(value).filter((item) => item && typeof item === 'object' && !Array.isArray(item));
export const blocksOf = (value) => maps(value).filter((block) => typeof block.type === 'string' && block.type);
export const words = (...parts) => parts.map((part) => String(part ?? '').trim()).filter(Boolean);

export const numberOf = (value) => {
  const number = typeof value === 'number' ? value : typeof value === 'string' && value.trim() ? Number(value.replace(/[٠-٩]/g, (digit) => digit.charCodeAt(0) - 1632).replace('٫', '.')) : NaN;
  return Number.isFinite(number) ? number : null;
};
export const numberText = (value) => (value === null ? '—' : String(Number(value.toFixed(2))));

const ABJAD = ['أ', 'ب', 'ج', 'د', 'هـ', 'و', 'ز', 'ح', 'ط', 'ي', 'ك', 'ل', 'م', 'ن', 'س', 'ع', 'ف', 'ص', 'ق', 'ر', 'ش', 'ت', 'ث', 'خ', 'ذ', 'ض', 'ظ', 'غ'];
export function listMarker(style, number) {
  if (style === 'decimal') return `${number}.`;
  if (style === 'alpha') return `${String.fromCharCode(97 + ((number - 1) % 26))}.`;
  if (style === 'arabic_alpha') return `${ABJAD[(number - 1) % ABJAD.length]}.`;
  return '•';
}
export const listStyle = (data) => data.style ?? (data.ordered ? 'decimal' : 'bullet');

export const quoteSource = (value) => (typeof value === 'string' ? value.trim() : words(value?.author, value?.work, value?.locator).join(' · '));
const span = (from, to, dash) => (from == null ? '' : to == null || to <= from ? String(from) : `${from}${dash}${to}`);
export function scriptureSource(value) {
  if (!value || typeof value !== 'object') return '';
  if (words(value.surah_name).length) return words(value.surah_name, span(value.ayah_start, value.ayah_end, '–')).join(' ');
  if (words(value.collection).length) return words(value.narrator, value.collection, value.locator, value.grading).join(' · ');
  if (words(value.book).length) return words(value.book, words(value.chapter, span(value.verse_start, value.verse_end, '-')).join(':')).join(' ');
  return words(value.source_label, value.locator).join(' · ');
}

const all = (blocks) => blocksOf(blocks).map(blockText).filter((text) => text.trim()).join('\n\n');
const rows = (items, read) => maps(items).map(read).filter(Boolean).join('\n');
const cells = (row) => list(Array.isArray(row) ? row : row?.cells).map((cell) => textOf(cell?.text && typeof cell.text === 'object' ? cell.text : cell)).join(' | ');
const items = (nodes) => list(nodes).flatMap((node) => [textOf(node?.text ?? node), items(node?.children)]).filter(Boolean).join('\n');

/** Every word a block shows, so searching a lesson finds what is on the page. */
export function blockText({ type, data = {} }) {
  switch (type) {
    case 'text': case 'heading': return textOf(data.text);
    case 'quote': return words(textOf(data.text), quoteSource(data.attribution)).join('\n— ');
    case 'math': return words(data.plain_text)[0] ?? data.tex ?? '';
    case 'list': return items(data.items);
    case 'callout': return words(textOf(data.title), all(data.blocks)).join('\n');
    case 'glossary': return rows(data.entries, (entry) => words(textOf(entry.term), textOf(entry.meaning), textOf(entry.example)).join(': '));
    case 'dialogue': return rows(data.turns, (turn) => words(textOf(maps(data.speakers).find((speaker) => speaker.id === turn.speaker_id)?.label), textOf(turn.text)).join(': '));
    case 'footnotes': return rows(data.notes, (note) => words(note.label, textOf(note.text)).join(' '));
    case 'source_link': return words(textOf(data.label), textOf(data.description)).join(' — ');
    case 'layout': return words(textOf(data.relationship_label), all(data.primary), all(data.secondary)).join('\n\n');
    case 'poetry': return words(textOf(data.title), data.author, rows(data.stanzas, (stanza) => rows(stanza.lines, (line) => words(textOf(line.first), textOf(line.second)).join(' — ')))).join('\n');
    case 'scripture': return words(textOf(data.text), textOf(data.translation?.text), scriptureSource(data.attribution)).join('\n');
    case 'annotated_text': return words(textOf(data.text), rows(data.annotations, (note) => words(textOf(note.label), textOf(note.explanation)).join(': '))).join('\n\n');
    case 'equation_steps': return rows(data.steps, (step) => words(step.reference_label, step.plain_text, textOf(step.explanation)).join(' — '));
    case 'chemistry': return words(data.plain_text, textOf(data.conditions_above), textOf(data.conditions_below)).join(' ');
    case 'worked_example': return words(textOf(data.title), all(data.problem), all(data.givens), rows(data.steps, (step) => words(textOf(step.label), all(step.blocks)).join(': ')), all(data.conclusion), all(data.check)).join('\n\n');
    case 'procedure': return words(textOf(data.title), list(data.materials).map(textOf).join('\n'), rows(data.steps, (step) => words(textOf(step.title), all(step.blocks)).join(' ')), all(data.observations), all(data.conclusion)).join('\n\n');
    case 'table': return words(textOf(data.caption), cells(data.headers), ...list(data.header_rows).map(cells), ...list(data.rows).map(cells)).join('\n');
    case 'image': return words(textOf(data.caption), data.alt, textOf(data.long_description)).join('\n');
    case 'gallery': return maps(data.items).map((item) => blockText({ type: 'image', data: item })).join('\n');
    case 'diagram': return words(data.alt, ...maps(data.nodes).map((node) => textOf(node.label)), textOf(data.long_description)).join('\n');
    case 'chart': return words(textOf(data.title), ...maps(data.series).map((series) => textOf(series.label)), textOf(data.data_description)).join('\n');
    case 'map': return words(textOf(data.title), data.alt, ...maps(data.legend).map((item) => textOf(item.label)), ...maps(data.hotspots).map((spot) => words(textOf(spot.label), textOf(spot.description)).join(': ')), textOf(data.long_description)).join('\n');
    case 'timeline': return rows(data.entries, (event) => words(event.source_date_label, textOf(event.title), textOf(event.description)).join(' '));
    case 'document': return words(textOf(data.metadata?.title), data.metadata?.author, all(data.transcription)).join('\n');
    case 'audio': case 'video': return words(textOf(data.title), textOf(data.transcript)).join('\n');
    case 'code': return data.code ?? '';
    case 'exercise_ref': return words(textOf(data.group_label), textOf(data.instructions), textOf(data.ungraded_task?.prompt), all(data.ungraded_task?.stimulus)).join('\n');
    default: return '';
  }
}

/** Arabic is searched by its letters: vowel marks and the ways of writing alef or yaa don't matter. */
const FOLDED = { آ: 'ا', أ: 'ا', إ: 'ا', ى: 'ي', ی: 'ي', ة: 'ه', ک: 'ك' };
const fold = (char) => (/[\u064B-\u065F\u0670\u0640]/.test(char) ? '' : FOLDED[char] ?? char.toLowerCase());
export const foldText = (text) => [...String(text ?? '')].map(fold).join('').replace(/\s+/g, ' ').trim();

/** The words around the first match, or null. */
export function findIn(text, needle) {
  let folded = '';
  const from = [];
  for (let at = 0; at < text.length; at += 1) {
    let char = fold(text[at]);
    if (!char) continue;
    if (/\s/.test(char)) { if (folded.endsWith(' ')) continue; char = ' '; }
    folded += char;
    for (let step = 0; step < char.length; step += 1) from.push(at);
  }
  const at = folded.indexOf(needle);
  if (at < 0) return null;
  const end = (from[at + needle.length - 1] ?? text.length - 1) + 1;
  return text.slice(Math.max(0, from[at] - 40), end + 40).replace(/\s+/g, ' ').trim();
}

const MOST_HITS = 60;
export function searchLesson(lesson, query, titleOf) {
  const needle = foldText(query);
  if (!needle) return [];
  const hits = [];
  if (!lesson.parts.some((part) => blocksOf(part.blocks).length)) {
    const snippet = findIn(lesson.content, needle);
    return snippet ? [{ part: null, title: lesson.title, snippet }] : [];
  }
  for (const part of lesson.parts) {
    const title = titleOf(part);
    if (foldText(title).includes(needle)) hits.push({ part: part.id, title, snippet: title });
    for (const block of blocksOf(part.blocks)) {
      const snippet = findIn(blockText(block).replace(/\[\[\s*fig\s*:[^\]]*\]\]/gi, ' '), needle);
      if (snippet) hits.push({ part: part.id, title, snippet });
      if (hits.length >= MOST_HITS) return hits;
    }
  }
  return hits;
}
