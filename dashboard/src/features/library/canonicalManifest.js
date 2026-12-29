import golden from '../../../../shared/content-v2/golden.json';

export const CANONICAL_CONTENT_VERSION = golden.content_version;
export const CANONICAL_CATALOG = golden.catalog;
export const CANONICAL_BLOCK_TYPES = Object.freeze(golden.catalog.block_types);
export const CANONICAL_CONTENT_LIMITS = Object.freeze(golden.catalog.limits);
export const CANONICAL_SECTION_ROLES = Object.freeze(golden.catalog.section_roles);
export const CANONICAL_KNOWLEDGE_KINDS = Object.freeze(golden.catalog.knowledge_kinds);

const byId = new Map(golden.catalog.block_types.map((entry) => [entry.id, entry]));

export const canonicalBlockType = (id) => byId.get(id) ?? null;

// Flashcard faces accept these blocks: 'direct' ones as-is, 'excerpt' ones as a
// faithful bounded excerpt. The server refuses every other type on a face.
export const CANONICAL_CARD_SAFE_BLOCK_TYPES = Object.freeze(
  golden.catalog.block_types.filter((entry) => entry.card_support !== 'none').map((entry) => entry.id),
);

export const canonicalTypeLabel = (id, locale = 'en') => {
  const entry = byId.get(id);
  return entry?.labels?.[locale] ?? entry?.labels?.en ?? id;
};
