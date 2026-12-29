import { prefs } from './prefs.js';

/** Short sounds that follow an answer, the same files as the phone app. Silent when the browser refuses. */
const FILES = { correct: 'answer_correct', incorrect: 'answer_incorrect', sent: 'answer_sent', complete: 'session_complete' };
const players = {};

export function playSound(cue, { always = false } = {}) {
  if ((!always && !prefs.get().sound) || typeof Audio === 'undefined') return;
  try {
    players[cue] ??= Object.assign(new Audio(`${import.meta.env.BASE_URL}sounds/${FILES[cue]}.wav`), { volume: 0.75 });
    players[cue].currentTime = 0;
    players[cue].play()?.catch?.(() => {});
  } catch { /* only decoration */ }
}
/** An open answer is only kept for now, so it sounds like neither right nor wrong. */
export const playAnswer = (correct) => playSound(correct === true ? 'correct' : correct === false ? 'incorrect' : 'sent');
