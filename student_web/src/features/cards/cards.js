import { useEffect, useState } from 'react';
import { blockText, blocksOf } from '../subjects/content/text.js';
import { roundAt, startRound, useStudy } from '../subjects/study.js';
import { DAY, isDue, isNew } from './srs.js';

const FACES = { front: 'front_blocks', hint: 'hint_blocks', back: 'back_blocks' };
/** What one side of a card shows: its blocks, or its plain words as one. */
export function faceOf(card, face) {
  const blocks = blocksOf(card[FACES[face]]);
  if (blocks.length) return blocks;
  const words = card[face]?.trim();
  return words ? [{ id: `${card.id}-${face}`, type: 'text', data: { text: words } }] : [];
}
export const plainFace = (card, face) => card[face]?.trim() || faceOf(card, face).map(blockText).join(' ');

/** "10 min" or "6 days", as the rating buttons and the end of a round say it. */
export const waitLabel = (t, wait) => (wait < DAY ? t('studyMinutes', { count: Math.max(1, Math.round(wait / 60_000)) }) : t('studyDays', { count: Math.round(wait / DAY) }));

export function scheduleLabel(t, state, now) {
  if (isNew(state)) return t('cardNewBadge');
  if (isDue(state, now)) return t('cardDueBadge');
  return t('cardNextIn', { count: Math.max(1, Math.ceil(Math.floor((state.due - now) / 3_600_000) / 24)) });
}

export const ROUND_SIZE = 20;
export const scopeOf = { all: 'all', book: (id) => `book:${id}`, lesson: (id) => `lesson:${id}` };

/**
 * The round for one place: the one left open there, or a new one. A finished
 * round stays on screen until the student leaves, and the next visit starts anew.
 */
export function useRound(scope, { ready, has, queue }) {
  const study = useStudy();
  const [begun, setBegun] = useState(null);
  const open = ready && study.ready;
  useEffect(() => {
    if (!open || begun === scope) return;
    const old = study.round[scope];
    if (!old || roundAt(old, has) < 0) startRound(scope, queue(study)).catch(() => {});
    setBegun(scope);
  });
  const round = open && begun === scope ? study.round[scope] ?? null : null;
  const at = round ? roundAt(round, has) : -1;
  return { study, round, at, cardId: at < 0 ? null : round.queue[at] };
}
