import { storage } from '../../core/storage.js';
import { getExam } from '../exams/exams.js';
import { dayNumber, getAttempt, readWork } from '../practice/practice.js';

/** Days in a row with an answer, ending today or yesterday. */
export function streakOf(days, today = dayNumber()) {
  const known = new Set(days);
  let day = known.has(today) ? today : today - 1;
  let streak = 0;
  while (known.has(day)) { streak += 1; day -= 1; }
  return streak;
}

/** The newest paper still open, looking back over the last five. */
export async function loadProgress({ signal } = {}) {
  const { attempts, days } = readWork();
  const streak = streakOf(days);
  const recent = Object.entries(attempts).sort((a, b) => b[1] - a[1]).map(([id]) => id);
  const started = Object.values(storage.getJson('practice.last_attempts', {})).reverse();
  for (const id of [...new Set([...recent, ...started])].slice(0, 5)) {
    try {
      const { attempt } = await getAttempt(id, { signal });
      if (attempt.status !== 'open') continue;
      const exam = await getExam(attempt.exam_id, { signal });
      return {
        streak,
        resume: {
          attemptId: id, subject: exam.subject, session: exam.session, year: exam.exam_year, classLevel: exam.class_level,
          answered: attempt.answers_count ?? 0, total: exam.leaf_question_count || exam.question_count || 0, at: attempt.last_activity_at ?? attempts[id] ?? null,
        },
      };
    } catch { if (signal?.aborted) break; }
  }
  return { streak, resume: null };
}

/** How long ago, in the words of the phone app. */
export function timeAgo(t, at) {
  const minutes = Math.floor((Date.now() - new Date(at).getTime()) / 60_000);
  if (!(minutes >= 1)) return t('homeTimeNow');
  if (minutes < 60) return t('homeTimeMinutes', { count: minutes });
  if (minutes < 1440) return t('homeTimeHours', { count: Math.floor(minutes / 60) });
  return t('homeTimeDays', { count: Math.floor(minutes / 1440) });
}
