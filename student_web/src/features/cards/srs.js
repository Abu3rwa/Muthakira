/**
 * When a card comes back, with the same steps and numbers as the phone app
 * (SM-2 with a ten-minute learning step). Nothing here reads the clock.
 */
export const GRADES = ['again', 'hard', 'good', 'easy'];
const MINUTE = 60_000;
export const DAY = 24 * 60 * MINUTE;
const LEARNING_STEP = 10 * MINUTE;
const EASE = { first: 2.5, least: 1.3, most: 3 };
const LONGEST = 3650;

export const FRESH = Object.freeze({ phase: 'new', ease: EASE.first, interval: 0, reps: 0, lapses: 0, due: 0, last: null, rev: 0 });
export const isNew = (state) => state.phase === 'new';
export const isDue = (state, now) => !isNew(state) && state.due <= now;

const eased = (value) => Math.min(EASE.most, Math.max(EASE.least, value));
const days = (value, least = 1) => Math.min(LONGEST, Math.max(least, Math.round(value)));

/** The card's next state after one rating. */
export function rated(state, grade, now) {
  const next = { ...state, last: now, rev: state.rev + 1 };
  if (grade === 'again') {
    return { ...next, phase: 'learning', ease: eased(state.ease - 0.2), interval: 0, reps: 0, lapses: state.lapses + (state.phase === 'review' ? 1 : 0), due: now + LEARNING_STEP };
  }
  const ease = eased(state.ease + { hard: -0.15, good: 0, easy: 0.15 }[grade]);
  const interval = grade === 'hard' ? (state.interval <= 0 ? 1 : days(state.interval * 1.2))
    : grade === 'easy' ? (state.interval <= 0 ? 4 : days(state.interval * ease * 1.3, 2))
      : state.reps === 0 ? 1 : state.reps === 1 ? 6 : days(state.interval * ease);
  return { ...next, phase: 'review', ease, interval, reps: state.reps + 1, due: now + interval * DAY };
}

/** How long until the card would come back: what each rating button promises. */
export const waitAfter = (state, grade) => rated(state, grade, 0).due;
