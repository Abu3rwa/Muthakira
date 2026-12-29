// Pure catalogue helpers: shelf grouping, filtering and built-in subject art.
// Framework-free so the node tests can exercise every ordering rule.

export const GENERAL = 'general';

export const KIND_LABELS = {
  map: 'خرائط',
  experiment: 'تجارب',
  matching: 'مطابقة',
  fill_in: 'إكمال',
  other: 'تفاعلي',
};

export const KIND_ICONS = {
  map: 'globe',
  experiment: 'flask',
  matching: 'cards',
  fill_in: 'practice',
  other: 'activity',
};

export const DIFFICULTIES = ['easy', 'medium', 'hard'];
export const DIFFICULTY_LABELS = { easy: 'سهل', medium: 'متوسط', hard: 'متقدم' };

const collator = new Intl.Collator('ar');

export function subjectKey(item) {
  return item?.subject?.name || GENERAL;
}

export function subjectLabel(key) {
  return key === GENERAL ? 'أنشطة عامة' : key;
}

export function kindKey(item) {
  return KIND_LABELS[item?.kind] ? item.kind : 'other';
}

export function normalize(text) {
  return String(text ?? '')
    .toLowerCase()
    .replace(/[\u064b-\u0652\u0670\u0640]/g, '')
    .replace(/\s+/g, ' ')
    .trim();
}

// Subjects ordered by how many activities they hold, with the general shelf last.
export function shelves(items) {
  const groups = new Map();
  for (const item of items) {
    const key = subjectKey(item);
    if (!groups.has(key)) groups.set(key, []);
    groups.get(key).push(item);
  }
  const keys = [...groups.keys()]
    .filter((key) => key !== GENERAL)
    .sort((a, b) => groups.get(b).length - groups.get(a).length || collator.compare(a, b));
  if (groups.has(GENERAL)) keys.push(GENERAL);
  return keys.map((key) => ({
    key,
    label: subjectLabel(key),
    count: groups.get(key).length,
    items: groups.get(key),
  }));
}

export function matchesFilters(item, { query = '', subject = 'all', kind = 'all', difficulty = 'all' } = {}) {
  if (subject !== 'all' && subjectKey(item) !== subject) return false;
  if (kind !== 'all' && kindKey(item) !== kind) return false;
  if (difficulty !== 'all' && (item.difficulty ?? 'medium') !== difficulty) return false;
  const text = normalize(query);
  if (!text) return true;
  return normalize(`${item.title} ${item.subject?.name ?? ''}`).includes(text);
}

export function filterActivities(items, filters) {
  return items.filter((item) => matchesFilters(item, filters));
}

export function availableKinds(items) {
  return Object.keys(KIND_LABELS).filter((kind) => items.some((item) => kindKey(item) === kind));
}

// Same subject first, then matching type and difficulty, keeping catalogue order for ties.
export function relatedActivities(items, current, limit = 4) {
  const target = subjectKey(current);
  const kind = kindKey(current);
  const score = (item) => (subjectKey(item) === target ? 4 : 0)
    + (kindKey(item) === kind ? 2 : 0)
    + (item.difficulty === current.difficulty ? 1 : 0);
  return items
    .filter((item) => item.id !== current.id)
    .map((item, index) => ({ item, index, score: score(item) }))
    .sort((a, b) => b.score - a.score || a.index - b.index)
    .slice(0, limit)
    .map((entry) => entry.item);
}

const SUBJECT_ART = {
  'اللغة العربية': { icon: 'library', from: '#6E2539', to: '#451827' },
  'الرياضيات': { icon: 'topics', from: '#2B3F6B', to: '#1B2947' },
  English: { icon: 'language', from: '#5A2E5C', to: '#381A39' },
  'الفيزياء': { icon: 'topics', from: '#1F5A5E', to: '#123639' },
  'الكيمياء': { icon: 'flask', from: '#7A4527', to: '#4A2814' },
  'الأحياء': { icon: 'activity', from: '#2F5A3E', to: '#1B3524' },
  'التاريخ': { icon: 'library', from: '#6B4E2E', to: '#412D18' },
  'الجغرافيا': { icon: 'globe', from: '#4E5A2B', to: '#2E3617' },
  'التربية الإسلامية': { icon: 'star', from: '#1E4D3A', to: '#102D21' },
};

const GENERAL_ART = { icon: 'activity', from: '#8E3B52', to: '#54212F' };

function hash(text) {
  let value = 0;
  for (const char of String(text)) value = (value * 31 + char.codePointAt(0)) >>> 0;
  return value;
}

export function artFor(subjectName) {
  const key = subjectName || GENERAL;
  if (key === GENERAL) return GENERAL_ART;
  if (SUBJECT_ART[key]) return SUBJECT_ART[key];
  const hue = hash(key) % 360;
  return { icon: 'star', from: `hsl(${hue} 34% 33%)`, to: `hsl(${hue} 40% 18%)` };
}
