/**
 * Editor-side mirror of the API content contract: block factories, projections
 * and local checks. The server remains authoritative; these helpers keep the
 * outline, previews and summaries readable while the author types.
 */
import { BLOCK_AUTHORING, blockFields, blockTemplate, fieldLabel, isBlankField } from './blockDataSchemas.js';

export const FACE_KEYS = ['front', 'hint', 'back'];

export const FACE_ROLE_FALLBACK = {
  front: ['prompt', 'stimulus', 'instruction'],
  hint: ['hint'],
  back: ['answer', 'explanation', 'evidence', 'worked_step'],
};

export const BLOCK_TYPES = ['text', 'quote', 'math', 'list', 'table', 'image', 'code'];

/** Card blocks keep the strict legacy shapes the card API accepts. */
const CARD_BLOCK_TEMPLATES = {
  text: () => ({ text: '' }),
  quote: () => ({ text: '', attribution: '' }),
  math: () => ({ tex: '', plain_text: '' }),
  list: () => ({ ordered: false, items: [''] }),
  table: () => ({ headers: ['', ''], rows: [['', '']], caption: '' }),
  image: () => ({ asset_id: '', alt: '', caption: '' }),
  code: () => ({ code: '', language: '', label: '' }),
};

export const CARD_LIMITS = {
  frontBlocks: 12,
  hintBlocks: 4,
  backBlocks: 20,
  frontText: 1200,
  hintText: 600,
  backText: 5000,
  refs: 10,
  kinds: 8,
  tags: 30,
};

const BLOCK_ID_PATTERN = /^[A-Za-z0-9][A-Za-z0-9_.:-]*$/;

let sequence = 0;
export function nextId(prefix) {
  sequence += 1;
  return `${prefix}-${sequence}`;
}

export function textOf(value) {
  if (typeof value === 'string') return value;
  if (value && typeof value.text === 'string') return value.text;
  return '';
}

export function clone(value) {
  return value == null ? value : JSON.parse(JSON.stringify(value));
}

const ARABIC_ALPHA = ['أ', 'ب', 'ج', 'د', 'هـ', 'و', 'ز', 'ح', 'ط', 'ي', 'ك', 'ل', 'م', 'ن', 'س', 'ع', 'ف', 'ص', 'ق', 'ر', 'ش', 'ت', 'ث', 'خ', 'ذ', 'ض', 'ظ', 'غ'];

function listMarker(style, index, start = 1) {
  const number = start + index;
  if (style === 'decimal') return `${number}.`;
  if (style === 'alpha') return `${String.fromCharCode(97 + ((number - 1) % 26))}.`;
  if (style === 'arabic_alpha') return `${ARABIC_ALPHA[(number - 1) % ARABIC_ALPHA.length]}.`;
  if (style === 'checklist') return '[ ]';
  return '•';
}

function listPlainText(items, style, start = 1, depth = 0) {
  return (Array.isArray(items) ? items : []).flatMap((entry, index) => {
    const label = entry && typeof entry === 'object' ? textOf(entry.text) : textOf(entry);
    const own = `${'  '.repeat(depth)}${listMarker(style, index, depth === 0 ? start : 1)} ${label}`;
    const children = entry && typeof entry === 'object' && Array.isArray(entry.children) ? entry.children : [];
    return [own, ...listPlainText(children, style, 1, depth + 1)];
  });
}

function quoteAttribution(value) {
  if (typeof value === 'string') return value.trim();
  if (!value || typeof value !== 'object') return '';
  return [value.author, value.work, value.locator]
    .map((part) => String(part ?? '').trim())
    .filter(Boolean)
    .join(' · ');
}

export function scriptureAttributionText(value) {
  if (!value || typeof value !== 'object') return '';
  const field = (key) => String(value[key] ?? '').trim();
  const parts = [];
  if (field('surah_name')) {
    const range =
      value.ayah_end && value.ayah_end !== value.ayah_start
        ? `${value.ayah_start}–${value.ayah_end}`
        : String(value.ayah_start ?? '');
    parts.push([field('surah_name'), range].filter(Boolean).join(' '));
  } else if (field('collection')) {
    parts.push(field('narrator'), field('collection'), field('locator'), field('grading'));
  } else if (field('book')) {
    const verses =
      value.verse_end && value.verse_end !== value.verse_start
        ? `${value.verse_start}-${value.verse_end}`
        : String(value.verse_start ?? '');
    parts.push(
      [field('book'), value.chapter ? `${value.chapter}${verses ? `:${verses}` : ''}` : verses]
        .filter(Boolean)
        .join(' '),
    );
  } else {
    parts.push(field('source_label'), field('locator'));
  }
  return parts.filter(Boolean).join(' · ');
}

function poetryPlainText(data) {
  const meta = [
    String(data.author ?? '').trim(),
    [String(data.meter ?? '').trim(), String(data.rhyme ?? '').trim()].filter(Boolean).join(' · '),
  ].filter(Boolean);
  const header = [textOf(data.title), meta.join(' — ')].filter(Boolean).join(' — ');
  const stanzas = (Array.isArray(data.stanzas) ? data.stanzas : []).map((stanza) =>
    (Array.isArray(stanza.lines) ? stanza.lines : [])
      .map((line) => [textOf(line.first), textOf(line.second)].filter(Boolean).join(' — '))
      .filter(Boolean)
      .join('\n'),
  );
  return [header, ...stanzas].filter((value) => value.trim()).join('\n\n');
}

function tablePlainText(data) {
  const headerRows = Array.isArray(data.header_rows) ? data.header_rows : [];
  const legacyHeaders = Array.isArray(data.headers) ? [data.headers] : [];
  const headers = headerRows.length ? headerRows : legacyHeaders;
  if (!headers.length && Array.isArray(data.columns)) {
    headers.push(data.columns.map((column) => column.label));
  }
  const rows = (Array.isArray(data.rows) ? data.rows : []).map((row) =>
    row && Array.isArray(row.cells) ? row.cells : row,
  );
  const cellText = (cell) =>
    cell && typeof cell === 'object' && !Array.isArray(cell) ? textOf(cell.text) : textOf(cell);
  return [...headers, ...rows]
    .map((row) => (Array.isArray(row) ? row : []).map(cellText).join(' | '))
    .join('\n');
}

export function blockPlainText(block) {
  if (!block || typeof block !== 'object' || !block.data) return '';
  const data = block.data;
  switch (block.type) {
    case 'text':
    case 'heading':
      return textOf(data.text);
    case 'quote': {
      const text = textOf(data.text);
      const attribution = quoteAttribution(data.attribution);
      return attribution ? `${text}\n— ${attribution}` : text;
    }
    case 'math':
      return String(data.plain_text ?? '').trim() || String(data.tex ?? '');
    case 'figure':
      return `[[fig:${String(data.figure_key ?? '').trim()}]]`;
    case 'list': {
      const items = Array.isArray(data.items) ? data.items : [];
      const style = typeof data.style === 'string' ? data.style : data.ordered ? 'decimal' : 'bullet';
      const start = Number.isInteger(data.start) && data.start > 0 ? data.start : 1;
      return listPlainText(items, style, start).join('\n');
    }
    case 'callout':
      return [textOf(data.title), blocksPlainText(data.blocks)].map((value) => value.trim()).filter(Boolean).join('\n');
    case 'glossary':
      return (Array.isArray(data.entries) ? data.entries : [])
        .map((entry) => [textOf(entry.term), textOf(entry.meaning)].map((value) => value.trim()).filter(Boolean).join(': '))
        .filter(Boolean)
        .join('\n');
    case 'dialogue': {
      const speakers = new Map(
        (Array.isArray(data.speakers) ? data.speakers : []).map((speaker) => [speaker.id, textOf(speaker.label)]),
      );
      return (Array.isArray(data.turns) ? data.turns : [])
        .map((turn) => [speakers.get(turn.speaker_id), textOf(turn.text)].map((value) => String(value ?? '').trim()).filter(Boolean).join(': '))
        .filter(Boolean)
        .join('\n');
    }
    case 'footnotes':
      return (Array.isArray(data.notes) ? data.notes : [])
        .map((note) => [String(note.label ?? '').trim(), textOf(note.text)].filter(Boolean).join(' '))
        .filter(Boolean)
        .join('\n');
    case 'source_link':
      return [textOf(data.label), textOf(data.description)].map((value) => value.trim()).filter(Boolean).join('\n');
    case 'layout':
      return [blocksPlainText(data.primary), String(data.relationship_label ?? '').trim(), blocksPlainText(data.secondary)]
        .map((value) => value.trim())
        .filter(Boolean)
        .join('\n\n');
    case 'poetry':
      return poetryPlainText(data);
    case 'scripture': {
      const translation = data.translation && typeof data.translation === 'object' ? data.translation : {};
      return [textOf(data.text), textOf(translation.text), scriptureAttributionText(data.attribution)]
        .map((value) => value.trim())
        .filter(Boolean)
        .join('\n');
    }
    case 'annotated_text':
      return [textOf(data.text), ...(Array.isArray(data.annotations) ? data.annotations : []).map((annotation) =>
        [textOf(annotation.label), textOf(annotation.explanation)].filter(Boolean).join(': '),
      )]
        .filter((value) => value.trim())
        .join('\n\n');
    case 'equation_steps':
      return (Array.isArray(data.steps) ? data.steps : [])
        .map((step) => [String(step.reference_label ?? '').trim(), String(step.plain_text ?? '').trim(), textOf(step.explanation).trim()]
          .filter(Boolean)
          .join(' — '))
        .filter(Boolean)
        .join('\n');
    case 'chemistry':
      return [String(data.plain_text ?? '').trim(), textOf(data.conditions_above).trim(), textOf(data.conditions_below).trim()]
        .filter(Boolean)
        .join(' ');
    case 'worked_example':
      return [
        textOf(data.title).trim(),
        blocksPlainText(data.problem),
        blocksPlainText(data.givens),
        (Array.isArray(data.steps) ? data.steps : [])
          .map((step) => [textOf(step.label).trim(), blocksPlainText(step.blocks)].filter(Boolean).join(': '))
          .filter(Boolean)
          .join('\n'),
        blocksPlainText(data.conclusion),
        blocksPlainText(data.check),
      ]
        .filter(Boolean)
        .join('\n\n');
    case 'procedure':
      return [
        textOf(data.title).trim(),
        (Array.isArray(data.materials) ? data.materials : [])
          .map((material) => textOf(material).trim())
          .filter(Boolean)
          .join('\n'),
        (Array.isArray(data.steps) ? data.steps : [])
          .map((step) => [String(step.source_number ?? '').trim() ? `${String(step.source_number).trim()}.` : '', textOf(step.title).trim(), blocksPlainText(step.blocks)]
            .filter(Boolean)
            .join(' '))
          .filter(Boolean)
          .join('\n'),
        blocksPlainText(data.observations),
        blocksPlainText(data.conclusion),
      ]
        .filter(Boolean)
        .join('\n\n');
    case 'table':
      return tablePlainText(data);
    case 'image':
      return [data.caption, data.alt]
        .map((value) => String(value ?? '').trim())
        .filter(Boolean)
        .join('\n');
    case 'code':
      return String(data.code ?? '');
    case 'gallery':
      return (Array.isArray(data.items) ? data.items : [])
        .map((item) => [textOf(item.caption), textOf(item.alt)].map((value) => value.trim()).filter(Boolean).join(' — '))
        .filter(Boolean)
        .join('\n');
    case 'diagram':
      return [textOf(data.caption), textOf(data.alt), textOf(data.long_description)]
        .map((value) => String(value ?? '').trim())
        .filter(Boolean)
        .join('\n');
    case 'chart':
      return [textOf(data.title), textOf(data.data_description)]
        .map((value) => value.trim())
        .filter(Boolean)
        .join('\n');
    case 'map':
      return [textOf(data.title), textOf(data.alt), textOf(data.long_description)]
        .map((value) => value.trim())
        .filter(Boolean)
        .join('\n');
    case 'timeline':
      return (Array.isArray(data.entries) ? data.entries : [])
        .map((entry) =>
          [String(entry.source_date_label ?? '').trim(), textOf(entry.title), textOf(entry.description)]
            .filter(Boolean)
            .join(' — '),
        )
        .filter(Boolean)
        .join('\n');
    case 'audio':
      return [textOf(data.title), textOf(data.transcript)].map((value) => value.trim()).filter(Boolean).join('\n');
    case 'video':
      return [textOf(data.title), textOf(data.transcript)].map((value) => value.trim()).filter(Boolean).join('\n');
    case 'document': {
      const metadata = data.metadata && typeof data.metadata === 'object' ? data.metadata : {};
      return [
        textOf(metadata.title),
        textOf(metadata.author),
        textOf(metadata.date_label),
        blocksPlainText(data.transcription),
      ]
        .map((value) => String(value ?? '').trim())
        .filter(Boolean)
        .join('\n');
    }
    case 'exercise_ref': {
      const task = data.ungraded_task && typeof data.ungraded_task === 'object' ? data.ungraded_task : {};
      return [
        textOf(data.group_label),
        textOf(data.instructions),
        textOf(task.prompt),
        blocksPlainText(task.stimulus),
        (Array.isArray(data.exercise_ids) ? data.exercise_ids : []).join(', '),
      ]
        .map((value) => String(value ?? '').trim())
        .filter(Boolean)
        .join('\n');
    }
    default:
      return '';
  }
}

export function blocksPlainText(blocks) {
  return (blocks ?? [])
    .map(blockPlainText)
    .map((value) => value.trim())
    .filter(Boolean)
    .join('\n\n');
}

export function faceLength(blocks) {
  return Array.from(blocksPlainText(blocks)).length;
}

export function defaultRole(face, type) {
  if (face === 'hint') return 'hint';
  if (face === 'back') return 'answer';
  if (face === 'front') return type === 'text' ? 'prompt' : 'stimulus';
  return undefined;
}

export function blankBlock(type, { face = null, id = null } = {}) {
  const block = {
    id: id ?? nextId(face ? `${face}-${type}` : 'block'),
    type,
    data: CARD_BLOCK_TEMPLATES[type]?.() ?? CARD_BLOCK_TEMPLATES.text(),
  };
  const role = defaultRole(face, type);
  if (role) block.role = role;
  return block;
}

/** A new canonical lesson block: any of the 30 v2 types, starting from its skeleton. */
export function blankCanonicalBlock(type, { id = null } = {}) {
  return {
    id: id ?? nextId(`part-${type}`),
    type,
    data: blockTemplate(type),
  };
}

export function changeBlockType(block, type, face) {
  const replacement = blankBlock(type, { face, id: block.id });
  if (block.data?.text && type === 'text') replacement.data.text = textOf(block.data.text);
  if (face && block.role) {
    const allowed = faceRoles(face, null);
    if (allowed.includes(block.role)) replacement.role = block.role;
  }
  return replacement;
}

export function faceRoles(face, catalog) {
  const fromCatalog = catalog?.face_roles?.[face];
  if (Array.isArray(fromCatalog) && fromCatalog.length) return fromCatalog.map((entry) => entry.id);
  return FACE_ROLE_FALLBACK[face] ?? [];
}

export function moveItem(list, index, delta) {
  const target = index + delta;
  if (target < 0 || target >= list.length) return list;
  const next = [...list];
  const [item] = next.splice(index, 1);
  next.splice(target, 0, item);
  return next;
}

export function truncate(value, max = 120) {
  const text = String(value ?? '').replace(/\s+/g, ' ').trim();
  if (Array.from(text).length <= max) return text;
  return `${Array.from(text).slice(0, max - 1).join('')}…`;
}

export function blockTypeList(...faceLists) {
  const seen = new Set();
  for (const list of faceLists) {
    for (const block of list ?? []) if (block?.type) seen.add(block.type);
  }
  return [...seen];
}

export function cardSummary(card) {
  const rich = (card?.content_version ?? 0) > 0;
  const prompt = rich ? blocksPlainText(card.front_blocks) : String(card?.front ?? '');
  const answer = rich ? blocksPlainText(card.back_blocks) : String(card?.back ?? '');
  const hint = rich ? blocksPlainText(card.hint_blocks) : String(card?.hint ?? '');
  return {
    prompt: truncate(prompt),
    answer: truncate(answer),
    hint: truncate(hint),
    kinds: rich ? blockTypeList(card.front_blocks, card.back_blocks, card.hint_blocks) : [],
    format: card?.study_format ?? 'recall',
    rich,
  };
}

export function legacyFaces(card) {
  const block = (id, role, text) => ({ id, type: 'text', role, data: { text: String(text ?? '') } });
  return {
    front_blocks: String(card?.front ?? '').trim() ? [block('legacy-front', 'prompt', card.front)] : [],
    hint_blocks: String(card?.hint ?? '').trim() ? [block('legacy-hint', 'hint', card.hint)] : [],
    back_blocks: String(card?.back ?? '').trim() ? [block('legacy-back', 'answer', card.back)] : [],
  };
}

export function newCardDraft(card) {
  const faces =
    card && (card.content_version ?? 0) > 0
      ? {
          front_blocks: clone(card.front_blocks ?? []),
          hint_blocks: clone(card.hint_blocks ?? []),
          back_blocks: clone(card.back_blocks ?? []),
        }
      : card
        ? legacyFaces(card)
        : {
            front_blocks: [blankBlock('text', { face: 'front' })],
            hint_blocks: [],
            back_blocks: [blankBlock('text', { face: 'back' })],
          };
  return {
    ...faces,
    lesson_id: card?.lesson_id ?? '',
    study_format: card?.study_format ?? 'recall',
    knowledge_kinds: clone(card?.knowledge_kinds ?? []),
    assessment_action: card?.assessment_action ?? '',
    tags: (card?.tags ?? []).join(', '),
    source_refs: clone(card?.source_refs ?? []),
  };
}

function pruneEmpty(data) {
  const next = { ...data };
  for (const key of ['attribution', 'caption', 'language', 'label', 'plain_text']) {
    if (typeof next[key] === 'string' && next[key].trim() === '') delete next[key];
  }
  if (typeof next.plain_text === 'string') next.plain_text = next.plain_text.trim();
  return next;
}

export function pruneBlock(block) {
  const next = { id: block.id, type: block.type };
  if (block.role) next.role = block.role;
  next.data = pruneEmpty(clone(block.data ?? {}));
  return next;
}

export function pruneRef(ref) {
  const next = { id: ref.id };
  next.origin = ref.lesson_id ? 'admin_library' : 'manual_attribution';
  if (ref.lesson_id) next.lesson_id = ref.lesson_id;
  if (ref.part_id) next.part_id = ref.part_id;
  if (ref.relation) next.relation = ref.relation;
  const quote = String(ref.quote ?? '').trim();
  if (quote) next.quote = quote;
  for (const key of ['page_start', 'page_end']) {
    const value = Number(ref[key]);
    if (Number.isInteger(value) && value >= 1) next[key] = value;
  }
  return next;
}

export function splitTags(value) {
  return [...new Set(String(value ?? '').split(',').map((tag) => tag.trim()).filter(Boolean))];
}

export function newPart() {
  return {
    id: nextId('part'),
    role: 'explanation',
    heading: '',
    page_start: null,
    page_end: null,
    kinds: [],
    blocks: [blankCanonicalBlock('text')],
  };
}

export function normalizePart(part) {
  const pageStart = Number(part.page_start);
  const pageEnd = Number(part.page_end);
  return {
    id: String(part.id ?? '').trim(),
    role: part.role,
    heading: String(part.heading ?? '').trim() || null,
    kinds: Array.isArray(part.kinds) ? part.kinds : [],
    page_start: Number.isInteger(pageStart) && pageStart >= 1 ? pageStart : null,
    page_end: Number.isInteger(pageEnd) && pageEnd >= 1 ? pageEnd : null,
    blocks: (part.blocks ?? []).map(pruneBlock).map((block) => {
      const { role, ...rest } = block;
      return rest;
    }),
  };
}

export function blockIssues(block) {
  const issues = [];
  if (!BLOCK_ID_PATTERN.test(String(block?.id ?? ''))) issues.push('badId');
  const data = block?.data ?? {};
  switch (block?.type) {
    case 'text':
    case 'quote':
      if (!textOf(data.text).trim()) issues.push('emptyText');
      break;
    case 'math':
      if (!String(data.tex ?? '').trim()) issues.push('emptyFormula');
      break;
    case 'list':
      if (!(data.items ?? []).some((entry) => textOf(entry).trim())) issues.push('emptyList');
      break;
    case 'table': {
      const headers = data.headers ?? [];
      const rows = data.rows ?? [];
      if (!headers.length || headers.every((cell) => !textOf(cell).trim())) issues.push('emptyTable');
      else if (rows.some((row) => (row ?? []).length !== headers.length)) issues.push('tableColumns');
      break;
    }
    case 'image':
      if (!String(data.asset_id ?? '').trim()) issues.push('imageAsset');
      if (!String(data.alt ?? '').trim()) issues.push('imageAlt');
      break;
    case 'code':
      if (!String(data.code ?? '').trim()) issues.push('emptyCode');
      break;
    default:
      issues.push('badType');
  }
  return issues;
}

/**
 * Older lessons store the seven v1 block shapes. They convert at publication,
 * so the editor must not refuse to save an unrelated fix just because the
 * legacy data has not been rewritten in the canonical fields yet.
 */
function isLegacyLessonBlock(type, data) {
  if (type === 'table') {
    return (
      !Array.isArray(data.columns) &&
      (Array.isArray(data.headers) || Array.isArray(data.rows?.[0]))
    );
  }
  if (type === 'math') return data.display === undefined;
  if (type === 'code') return data.kind === undefined;
  return false;
}

/**
 * Local checks for a canonical lesson block. The API validates the full schema
 * at save and publication; here we only name the id and required fields so the
 * author sees what is still missing while typing.
 */
export function canonicalBlockIssues(block, language = 'en') {
  const issues = [];
  if (!BLOCK_ID_PATTERN.test(String(block?.id ?? ''))) issues.push({ key: 'badId' });
  const type = String(block?.type ?? '');
  if (!BLOCK_AUTHORING[type]) {
    issues.push({ key: 'badType' });
    return issues;
  }
  const data = block?.data && typeof block.data === 'object' ? block.data : {};
  if (isLegacyLessonBlock(type, data)) return issues;
  for (const field of blockFields(type)) {
    if (field.required && isBlankField(field, data[field.key])) {
      issues.push({ key: 'missingField', params: { field: fieldLabel(field, language) } });
    }
  }
  return issues;
}

const FACE_BUDGET = { front: CARD_LIMITS.frontText, hint: CARD_LIMITS.hintText, back: CARD_LIMITS.backText };
const FACE_BLOCKS = { front: CARD_LIMITS.frontBlocks, hint: CARD_LIMITS.hintBlocks, back: CARD_LIMITS.backBlocks };

export function draftIssues(draft) {
  const issues = [];
  const ids = new Set();
  for (const face of FACE_KEYS) {
    const blocks = draft[`${face}_blocks`] ?? [];
    if (blocks.length > FACE_BLOCKS[face]) {
      issues.push({ field: `${face}_blocks`, key: 'tooManyBlocks', params: { face, max: FACE_BLOCKS[face] } });
    }
    if (faceLength(blocks) > FACE_BUDGET[face]) {
      issues.push({ field: `${face}_blocks`, key: 'faceBudget', params: { face, max: FACE_BUDGET[face] } });
    }
    const seen = new Set();
    blocks.forEach((block, index) => {
      if (ids.has(block.id) || seen.has(block.id)) {
        issues.push({ field: `${face}_blocks.${index}.id`, key: 'duplicateBlock' });
      }
      seen.add(block.id);
      ids.add(block.id);
      for (const key of blockIssues(block)) {
        issues.push({ field: `${face}_blocks.${index}`, key, params: { index: index + 1, type: block.type } });
      }
    });
  }
  const prompt = (draft.front_blocks ?? []).filter(
    (block) => block.role === 'prompt' || block.role === 'instruction',
  );
  if (!blocksPlainText(prompt).trim()) issues.push({ field: 'front_blocks', key: 'frontPrompt' });
  if (!(draft.back_blocks ?? []).some((block) => block.role === 'answer')) {
    issues.push({ field: 'back_blocks', key: 'backAnswer' });
  }
  for (const [index, ref] of (draft.source_refs ?? []).entries()) {
    if (!ref.lesson_id && !String(ref.quote ?? '').trim()) {
      issues.push({ field: `source_refs.${index}`, key: 'refSource' });
    }
    if (Number(ref.page_end) && (!Number(ref.page_start) || Number(ref.page_end) < Number(ref.page_start))) {
      issues.push({ field: `source_refs.${index}.pages`, key: 'refPages' });
    }
  }
  if ((draft.source_refs ?? []).length > CARD_LIMITS.refs) {
    issues.push({ field: 'source_refs', key: 'tooManyRefs', params: { max: CARD_LIMITS.refs } });
  }
  return issues;
}

export function catalogLabel(entry, language) {
  if (!entry) return '';
  return entry[language === 'ar' ? 'ar' : 'en'] ?? entry.en ?? entry.id ?? '';
}

export function catalogLabelFor(list, id, language) {
  return catalogLabel((list ?? []).find((entry) => entry.id === id), language) || id || '';
}

export function familyLabel(catalog, id, language) {
  return catalogLabelFor(catalog?.subject_families, id ?? 'general', language) || id;
}

export function partLabel(part, catalog, language) {
  return (
    String(part?.heading ?? '').trim() ||
    catalogLabelFor(catalog?.lesson_roles, part?.role, language) ||
    String(part?.id ?? '')
  );
}

export function lessonOptions(subject) {
  const options = [];
  for (const unit of subject?.units ?? []) {
    for (const lesson of unit.lessons ?? []) {
      options.push({ ...lesson, unit_name: unit.name });
    }
  }
  return options;
}

const PRESET_TEXT = {
  ar: {
    question: 'اكتب السؤال هنا',
    instruction: 'اقرأ ثم أجب',
    answer: 'اكتب الإجابة هنا',
    hint: 'تلميح اختياري',
    quote: 'ألصق النص المقتبس حرفيًا',
    attribution: 'المصدر والصفحة',
    formula: '\\text{اكتب القانون هنا}',
    formulaPlain: 'اكتب القانون بالكلمات',
    explanation: 'اشرح لماذا هذه الإجابة صحيحة',
    evidence: 'ألصق الدليل من الدرس',
    step: 'اكتب خطوة الحل',
    first: 'العنصر الأول',
    second: 'العنصر الثاني',
    aspect: 'وجه المقارنة',
    item: 'اكتب الخطوة',
  },
  en: {
    question: 'Write the question here',
    instruction: 'Read, then answer',
    answer: 'Write the answer here',
    hint: 'Optional hint',
    quote: 'Paste the quoted text exactly',
    attribution: 'Source and page',
    formula: '\\text{Write the formula here}',
    formulaPlain: 'Write the formula in words',
    explanation: 'Explain why this answer is right',
    evidence: 'Paste the evidence from the lesson',
    step: 'Write the working step',
    first: 'First item',
    second: 'Second item',
    aspect: 'Comparison aspect',
    item: 'Write the step',
  },
};

const text = (role, value) => ({ id: nextId(`${role}-text`), type: 'text', role, data: { text: value } });

export const CARD_PRESETS = [
  {
    id: 'qa',
    labelKey: 'presetQa',
    format: 'recall',
    action: '',
    build: (words) => ({ front_blocks: [text('prompt', words.question)], hint_blocks: [], back_blocks: [text('answer', words.answer)] }),
  },
  {
    id: 'quote',
    labelKey: 'presetQuote',
    format: 'recall',
    action: 'cite',
    build: (words) => ({
      front_blocks: [
        text('prompt', words.question),
        { id: nextId('stimulus-quote'), type: 'quote', role: 'stimulus', data: { text: words.quote, attribution: words.attribution } },
      ],
      hint_blocks: [],
      back_blocks: [
        text('answer', words.answer),
        { id: nextId('evidence-quote'), type: 'quote', role: 'evidence', data: { text: words.evidence, attribution: words.attribution } },
      ],
    }),
  },
  {
    id: 'formula_recall',
    labelKey: 'presetFormulaRecall',
    format: 'recall',
    action: 'state',
    build: (words) => ({
      front_blocks: [text('prompt', words.question)],
      hint_blocks: [text('hint', words.hint)],
      back_blocks: [
        { id: nextId('answer-math'), type: 'math', role: 'answer', data: { tex: words.formula, plain_text: words.formulaPlain } },
      ],
    }),
  },
  {
    id: 'formula_application',
    labelKey: 'presetFormulaApplication',
    format: 'recall',
    action: 'calculate',
    build: (words) => ({
      front_blocks: [
        text('prompt', words.question),
        { id: nextId('given-math'), type: 'math', role: 'stimulus', data: { tex: words.formula, plain_text: words.formulaPlain } },
      ],
      hint_blocks: [],
      back_blocks: [
        { id: nextId('answer-math'), type: 'math', role: 'answer', data: { tex: words.formula, plain_text: words.formulaPlain } },
        text('worked_step', words.step),
      ],
    }),
  },
  {
    id: 'comprehension',
    labelKey: 'presetComprehension',
    format: 'recall',
    action: 'infer',
    build: (words) => ({
      front_blocks: [
        { id: nextId('stimulus-quote'), type: 'quote', role: 'stimulus', data: { text: words.quote, attribution: words.attribution } },
        text('instruction', words.instruction),
      ],
      hint_blocks: [],
      back_blocks: [text('answer', words.answer), { id: nextId('evidence-quote'), type: 'quote', role: 'evidence', data: { text: words.evidence, attribution: words.attribution } }],
    }),
  },
  {
    id: 'diagram',
    labelKey: 'presetDiagram',
    format: 'recall',
    action: 'identify',
    build: (words) => ({
      front_blocks: [
        text('prompt', words.question),
        { id: nextId('stimulus-image'), type: 'image', role: 'stimulus', data: { asset_id: '', alt: words.instruction, caption: '' } },
      ],
      hint_blocks: [],
      back_blocks: [text('answer', words.answer)],
    }),
  },
  {
    id: 'comparison',
    labelKey: 'presetComparison',
    format: 'comparison',
    action: 'compare',
    build: (words) => ({
      front_blocks: [
        text('prompt', words.question),
        {
          id: nextId('stimulus-table'),
          type: 'table',
          role: 'stimulus',
          data: { headers: [words.aspect, words.first, words.second], rows: [['', '', '']], caption: '' },
        },
      ],
      hint_blocks: [],
      back_blocks: [text('answer', words.answer), text('explanation', words.explanation)],
    }),
  },
  {
    id: 'process',
    labelKey: 'presetProcess',
    format: 'sequence',
    action: 'sequence',
    build: (words) => ({
      front_blocks: [text('prompt', words.question)],
      hint_blocks: [],
      back_blocks: [
        { id: nextId('answer-list'), type: 'list', role: 'answer', data: { ordered: true, items: [words.item, words.item, words.item] } },
        text('explanation', words.explanation),
      ],
    }),
  },
  {
    id: 'cloze',
    labelKey: 'presetCloze',
    format: 'cloze',
    action: '',
    build: (words) => ({
      front_blocks: [text('prompt', words.answer)],
      hint_blocks: [],
      back_blocks: [text('answer', words.answer)],
    }),
  },
];

export function buildPreset(id, language) {
  const preset = CARD_PRESETS.find((entry) => entry.id === id);
  if (!preset) return null;
  const words = PRESET_TEXT[language === 'ar' ? 'ar' : 'en'];
  return { ...preset.build(words), study_format: preset.format, assessment_action: preset.action };
}

export function projectParts(parts) {
  return (parts ?? [])
    .map((part) =>
      [String(part.heading ?? '').trim(), ...(part.blocks ?? []).map(blockPlainText)]
        .filter((line) => line && line.trim())
        .join('\n\n'),
    )
    .filter(Boolean)
    .join('\n\n');
}

/**
 * Editor-side mirror of the textbook exercise contract. The server validates
 * everything again; these helpers only keep the sheet honest while typing and
 * produce the exact body the create/update/validate endpoints expect.
 */
export const EXERCISE_TYPES = ['mcq', 'true_false', 'fill_blank', 'short_answer', 'essay'];

export const EXERCISE_LETTERS = ['A', 'B', 'C', 'D'];

const ARABIC_LETTERS = ['أ', 'ب', 'ج', 'د'];

export const EXERCISE_LIMITS = {
  text: 10000,
  stimulus: 20000,
  options: 4,
  option: 1000,
  marks: 100,
  criteriaMin: 2,
  criteriaMax: 4,
  criterionText: 1000,
  criterionList: 20,
  criterionGuidance: 600,
  alternatives: 20,
  blanks: 10,
  modelAnswer: 10000,
  explanation: 5000,
};

const blankCriterion = () => ({
  text: '',
  marks: '',
  points: '',
  equivalents: '',
  partial: '',
  full: '',
  zero: '',
});

export function blankCriteria() {
  return [blankCriterion(), blankCriterion()];
}

function splitLines(value) {
  return String(value ?? '')
    .split('\n')
    .map((entry) => entry.trim())
    .filter(Boolean)
    .slice(0, EXERCISE_LIMITS.criterionList);
}

function splitAlternatives(value) {
  return String(value ?? '')
    .split('||')
    .map((entry) => entry.trim())
    .filter(Boolean)
    .slice(0, EXERCISE_LIMITS.alternatives);
}

export function exerciseKeyIndex(key) {
  const value = String(key ?? '').trim();
  if (!value) return 0;
  let index = EXERCISE_LETTERS.indexOf(value.toUpperCase());
  if (index < 0) index = ARABIC_LETTERS.indexOf(value);
  return index >= 0 ? index : 0;
}

/** Type-specific fields reset when the admin switches the exercise type. */
export function blankExerciseType() {
  return {
    options: Array.from({ length: EXERCISE_LIMITS.options }, () => ''),
    keyIndex: 0,
    booleanKey: true,
    blanks: [{ value: '', alternatives: '' }],
    criteria: blankCriteria(),
    model_answer: '',
  };
}

function blankDrafts(exercise) {
  if (!exercise || exercise.type !== 'fill_blank') return [{ value: '', alternatives: '' }];
  const keys = Array.isArray(exercise.key) ? exercise.key : exercise.key != null ? [exercise.key] : [''];
  const raw = exercise.accepted_alternatives ?? [];
  const perBlank = raw.length > 0 && raw.every((entry) => Array.isArray(entry));
  return (keys.length ? keys : ['']).map((value, index) => ({
    value: String(value ?? ''),
    alternatives: (perBlank ? raw[index] ?? [] : index === 0 ? raw : []).join('||'),
  }));
}

function criterionDrafts(exercise) {
  if (!exercise || !['short_answer', 'essay'].includes(exercise.type)) return blankCriteria();
  const list = exercise.criteria ?? [];
  if (!list.length) return blankCriteria();
  return list.map((criterion) => ({
    text: String(criterion.text ?? ''),
    marks: criterion.marks != null ? String(criterion.marks) : '',
    points: (criterion.required_points ?? []).join('\n'),
    equivalents: (criterion.acceptable_equivalents ?? []).join('||'),
    partial: String(criterion.partial_credit ?? ''),
    full: String(criterion.full_credit ?? ''),
    zero: String(criterion.zero_credit ?? ''),
  }));
}

export function newExerciseDraft(exercise = null) {
  const type = EXERCISE_TYPES.includes(exercise?.type) ? exercise.type : 'mcq';
  return {
    type,
    text: String(exercise?.text ?? ''),
    stimulus_text: String(exercise?.stimulus_text ?? ''),
    marks: exercise?.marks != null ? String(exercise.marks) : type === 'mcq' || type === 'true_false' ? '1' : '',
    key_status: exercise?.key_status ?? 'draft',
    explanation: String(exercise?.explanation ?? ''),
    part_id: exercise?.part_id ?? '',
    external_id: exercise?.external_id ?? '',
    options: Array.from({ length: EXERCISE_LIMITS.options }, (_, index) =>
      String(exercise?.options?.[index] ?? ''),
    ),
    keyIndex: type === 'mcq' ? exerciseKeyIndex(exercise?.key) : 0,
    booleanKey: exercise?.key === false ? false : true,
    blanks: blankDrafts(exercise),
    criteria: criterionDrafts(exercise),
    model_answer: String(exercise?.model_answer ?? ''),
  };
}

/** Fields an admin may not leave empty to reach a gradable exercise. */
export function exerciseDraftIssues(draft) {
  const issues = [];
  if (!EXERCISE_TYPES.includes(draft.type)) issues.push('exerciseType');
  if (!String(draft.text ?? '').trim()) issues.push('exerciseText');
  const marks = Number(draft.marks);
  if (!Number.isFinite(marks) || marks < 0.5 || marks > EXERCISE_LIMITS.marks) {
    issues.push('exerciseMarks');
  }
  if (draft.type === 'mcq') {
    const options = draft.options.map((option) => String(option ?? '').trim());
    if (options.some((option) => !option)) issues.push('exerciseOptions');
    else if (new Set(options).size !== options.length) issues.push('exerciseOptionsUnique');
  }
  if (draft.type === 'fill_blank') {
    const blanks = draft.blanks ?? [];
    if (!blanks.length || blanks.some((blank) => !String(blank.value ?? '').trim())) {
      issues.push('exerciseBlankKey');
    } else if (blanks.length > EXERCISE_LIMITS.blanks) {
      issues.push('exerciseBlanksMax');
    }
    const markers = String(draft.text ?? '').match(/_{3,}/g) ?? [];
    if (markers.length !== blanks.length) issues.push('exerciseBlankMarkers');
  }
  if (draft.type === 'short_answer' || draft.type === 'essay') {
    if (!String(draft.model_answer ?? '').trim()) issues.push('exerciseModelAnswer');
    const criteria = draft.criteria ?? [];
    if (criteria.length < EXERCISE_LIMITS.criteriaMin || criteria.length > EXERCISE_LIMITS.criteriaMax) {
      issues.push('exerciseCriteriaCount');
    }
    if (criteria.some((criterion) => !String(criterion.text ?? '').trim())) issues.push('exerciseCriterionText');
    if (criteria.some((criterion) => !(Number(criterion.marks) > 0))) issues.push('exerciseCriterionMarks');
    const total = criteria.reduce((sum, criterion) => sum + (Number(criterion.marks) || 0), 0);
    if (Number.isFinite(marks) && Math.abs(total - marks) > 0.001) issues.push('exerciseCriteriaSum');
    if (draft.type === 'short_answer' && criteria.some((criterion) => !splitLines(criterion.points).length)) {
      issues.push('exerciseCriterionPoints');
    }
    if (
      draft.type === 'essay' &&
      criteria.some(
        (criterion) =>
          !String(criterion.full ?? '').trim() ||
          !String(criterion.partial ?? '').trim() ||
          !String(criterion.zero ?? '').trim(),
      )
    ) {
      issues.push('exerciseEssayBands');
    }
  }
  return [...new Set(issues)];
}

function criterionBody(type) {
  return (criterion) => {
    const next = { text: String(criterion.text ?? '').trim(), marks: Number(criterion.marks) || 0 };
    if (type === 'short_answer') {
      const points = splitLines(criterion.points);
      if (points.length) next.required_points = points;
      const equivalents = splitAlternatives(criterion.equivalents);
      if (equivalents.length) next.acceptable_equivalents = equivalents;
      const partial = String(criterion.partial ?? '').trim();
      if (partial) next.partial_credit = partial;
    } else {
      for (const [field, source] of [
        ['full_credit', 'full'],
        ['partial_credit', 'partial'],
        ['zero_credit', 'zero'],
      ]) {
        const value = String(criterion[source] ?? '').trim();
        if (value) next[field] = value;
      }
    }
    return next;
  };
}

/** Always emits every field, so switching type cannot leave a stale key behind. */
export function exerciseDraftBody(draft) {
  const marks = Number(draft.marks);
  const body = {
    type: draft.type,
    text: String(draft.text ?? '').trim(),
    stimulus_text: String(draft.stimulus_text ?? '').trim() || null,
    options: [],
    key: null,
    accepted_alternatives: [],
    marks: Number.isFinite(marks) ? marks : 0,
    criteria: [],
    model_answer: null,
    explanation: String(draft.explanation ?? '').trim() || null,
    key_status: draft.key_status,
    part_id: String(draft.part_id ?? '').trim() || null,
    external_id: String(draft.external_id ?? '').trim() || null,
  };
  if (draft.type === 'mcq') {
    body.options = draft.options.map((option) => String(option ?? '').trim());
    body.key = EXERCISE_LETTERS[draft.keyIndex] ?? 'A';
  } else if (draft.type === 'true_false') {
    body.key = Boolean(draft.booleanKey);
  } else if (draft.type === 'fill_blank') {
    body.key = draft.blanks.map((blank) => String(blank.value ?? '').trim()).filter(Boolean);
    const alternatives = draft.blanks.map((blank) => splitAlternatives(blank.alternatives));
    body.accepted_alternatives = alternatives.some((list) => list.length) ? alternatives : [];
  } else {
    body.model_answer = String(draft.model_answer ?? '').trim() || null;
    body.criteria = draft.criteria.map(criterionBody(draft.type));
  }
  return body;
}

export function exerciseSummary(exercise) {
  return {
    text: truncate(exercise?.text, 110),
    type: exercise?.type ?? '',
    marks: exercise?.marks ?? 0,
    keyStatus: exercise?.key_status ?? 'draft',
    revision: exercise?.content_revision ?? 1,
  };
}
