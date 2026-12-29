import { useState } from 'react';
import { useApp } from '../../core/l10n.js';
import { Button, ContentText, Icon } from '../../ui/index.jsx';
import { RichText } from '../content/RichText.jsx';
import { CountUp, Sparkles } from '../practice/ResultScreen.jsx';
import { settled } from './exercises.js';

const LOOKS = {
  correct: { label: 'reviewChipCorrect', tone: 'look-good', icon: 'check_rounded' },
  partial: { label: 'reviewChipPartial', tone: 'look-part', icon: 'circle_outlined' },
  wrong: { label: 'reviewChipWrong', tone: 'look-bad', icon: 'close_rounded' },
  blank: { label: 'reviewStatusBlank', tone: 'look-plain', icon: 'remove_rounded' },
  pending: { label: 'reviewChipPending', tone: 'look-info', icon: 'schedule_rounded' },
  failed: { label: 'reviewChipFailed', tone: 'look-plain', icon: 'report_gmailerrorred_rounded' },
};
const sum = (items, pick) => items.reduce((total, item) => total + (pick(item) ?? 0), 0);

/**
 * A finished set, marked all at once: the score, then every question with what
 * it earned. While open answers are still being marked the score is provisional.
 */
export function ResultReview({ title, subtitle, items, grading, credit, onRetry, onReport, children }) {
  const { t, fmt, rtl } = useApp();
  const [filter, setFilter] = useState(null);
  const total = sum(items, (item) => item.most);
  const awarded = sum(items.filter(settled), (item) => item.awarded);
  const earned = (status) => sum(items.filter((item) => item.status === status), (item) => item.awarded);
  const waiting = items.filter((item) => !settled(item)).length;
  const ratio = total > 0 ? Math.min(1, awarded / total) : 0;
  const count = (status) => items.filter((item) => item.status === status).length;
  // Arabic digits on both sides of the dot would trade places in an English line without the mark.
  const score = (value) => [t('scoreOf', { awarded: fmt.marks(value), total: fmt.marks(total) }), total > 0 && t('percentOf', { percent: fmt.integer(Math.round(ratio * 100)) })].filter(Boolean).join(rtl ? ' · ' : ' \u200e· ');
  const chips = [[null, t('reviewFilterAll'), items.length], ...Object.keys(LOOKS).filter(count).map((status) => [status, t(LOOKS[status].label), count(status)])];
  // A filter whose last question has moved on shows everything again.
  const chosen = filter && count(filter) ? filter : null;
  return (
    <div className="stack stretch gap-sm">
      <div><ContentText as="h2" className="t-title-medium">{title}</ContentText>{subtitle && <p className="t-body-small muted" style={{ paddingBlockStart: 4 }}>{subtitle}</p>}</div>
      <section className="card primary score-panel stack stretch gap-xs center">
        <p className="t-label-large">{t(waiting ? 'provisionalScore' : 'finalScore')}</p>
        <div className="score"><p className="t-display-small"><CountUp value={waiting ? null : awarded} render={(value) => score(value ?? awarded)} /></p>{!waiting && <Sparkles />}</div>
        <div className="bar thick split" aria-hidden="true"><span className="full" style={{ width: `${total > 0 ? (earned('correct') / total) * 100 : 0}%` }} /><span className="part" style={{ width: `${total > 0 ? (earned('partial') / total) * 100 : 0}%` }} /></div>
        {grading ? (
          <div className="grading-note t-body-small" role="status">
            {grading.instant > 0 && <p>{t('batchAutoGraded', { count: grading.instant })}</p>}
            <p>{t('batchGradingProgress', { done: fmt.integer(grading.done), total: fmt.integer(grading.total) })}</p>
            <div className="bar" aria-hidden="true"><span style={{ width: `${grading.total ? Math.min(100, (grading.done / grading.total) * 100) : 0}%` }} /></div>
          </div>
        ) : waiting > 0 && (
          <div style={{ textAlign: 'start' }}>
            <p className="t-body-small">{onRetry ? t('batchPendingNote', { count: waiting }) : t('exercisePendingNote')}</p>
            {onRetry && <Button variant="outlined" wide={false} className="small-btn" icon="refresh_rounded" iconSize={18} onClick={onRetry}>{t('batchRetryAction')}</Button>}
          </div>
        )}
      </section>
      {!waiting && <p className="result-banner t-title-small"><Icon name={ratio >= 0.8 ? 'auto_awesome_rounded' : ratio >= 0.5 ? 'trending_up_rounded' : 'eco_rounded'} size={22} /><span className="grow">{t(ratio >= 0.8 ? 'resultBannerHigh' : ratio >= 0.5 ? 'resultBannerMid' : 'resultBannerLow')}</span></p>}
      {credit && <p className="t-body-small muted center">{credit}</p>}
      <div className="review-filters" role="group" aria-label={t('reviewAnswers')}>{chips.map(([status, label, number]) => (
        <button key={status ?? 'all'} type="button" className={`t-label-small ${status ? LOOKS[status].tone : ''}`} aria-pressed={chosen === status} onClick={() => setFilter(status)}>{status && <i />}{label} {fmt.integer(number)}</button>
      ))}</div>
      <div className="stack stretch gap-xs">{items.filter((item) => !chosen || item.status === chosen).map((item) => <ReviewCard key={item.id} item={item} onRetry={onRetry} onReport={onReport} />)}</div>
      {children && <div className="stack stretch gap-xs" style={{ paddingBlockStart: 4 }}>{children}</div>}
    </div>
  );
}

function ReviewCard({ item, onRetry, onReport }) {
  const { t, fmt } = useApp();
  const { label, tone, icon } = LOOKS[item.status];
  const more = item.model ?? item.explanation;
  const how = { pending: null, failed: null, blank: 'batchHowMarkedBlank' }[item.status] ?? (settled(item) ? (item.byAi ? 'batchHowMarkedAi' : 'batchHowMarkedAuto') : null);
  return (
    <article className={`review-card ${tone} ${item.status}`}>
      <p className="row wrap" style={{ justifyContent: 'space-between', gap: 'var(--space-xxs) var(--space-xs)' }}>
        <span className="row"><span className="t-label-medium muted">{t('reviewQuestionNumber', { number: fmt.integer(item.number) })}</span><span className="status-pill t-label-small"><Icon name={icon} size={13} />{label && t(label)}</span></span>
        <bdi className="t-label-medium toned strong">{settled(item) ? fmt.marks(item.awarded) : '—'} / {fmt.marks(item.most)}</bdi>
      </p>
      {item.stimulus && <RichText className="t-body-small muted roomy">{item.stimulus}</RichText>}
      <RichText className="t-body-large review-words">{item.text}</RichText>
      {item.choices.length > 0 ? <ul className="review-choices">{item.choices.map((choice, index) => (
        <li key={index} className={choice.correct ? 'right' : choice.chosen ? 'wrong' : ''}><RichText className="grow t-body-medium">{choice.text}</RichText>{(choice.correct || choice.chosen) && <span className="t-label-small">{t(choice.correct && choice.chosen ? 'reviewOptionYourCorrect' : choice.correct ? 'answerKey' : 'yourAnswer')}</span>}</li>
      ))}</ul>
        : item.answerText ? <div className="review-answer"><p className="t-label-small muted">{t('yourAnswer')}</p><RichText className="t-body-medium roomy">{item.answerText}</RichText></div>
          : item.status === 'blank' && <div className="review-answer"><p className="t-label-small muted">{t('reviewStatusBlank')}</p><p className="t-body-medium muted">{t('reviewBlankAnswerNote')}</p></div>}
      {item.status === 'pending' && <div className="stack gap-xxs" style={{ paddingBlockStart: 'var(--space-sm)' }} aria-hidden="true"><div className="skeleton" style={{ width: '85%', height: 10 }} /><div className="skeleton" style={{ width: '60%', height: 10 }} /></div>}
      {item.status === 'failed' && <div style={{ paddingBlockStart: 'var(--space-sm)' }}><p className="t-body-small muted">{t('batchFailedNote')}</p>{onRetry && <Button variant="outlined" wide={false} className="small-btn" onClick={onRetry}>{t('batchRetryAction')}</Button>}</div>}
      {settled(item) && item.criteria.length > 0 && (
        <div style={{ paddingBlockStart: 'var(--space-sm)' }}>
          <h4 className="t-label-small muted">{t('reviewMarkingPoints')}</h4>
          <ul className="points">{item.criteria.map((point, index) => {
            const state = point.most <= 0 || point.awarded >= point.most - 1e-9 ? 'correct' : point.awarded > 0 ? 'partial' : 'wrong';
            return <li key={index} className={LOOKS[state].tone}><i><Icon name={LOOKS[state].icon} size={12} /></i><span className="grow t-body-small" dir="auto">{point.text}</span><bdi className="t-label-small toned strong">{fmt.marks(point.awarded)} / {fmt.marks(point.most)}</bdi></li>;
          })}</ul>
        </div>
      )}
      {item.feedback && (item.status === 'partial' || item.status === 'wrong') && <p className="feedback-line t-body-small"><Icon name="lightbulb_outline_rounded" size={18} /><span className="grow" dir="auto">{item.feedback}</span></p>}
      {settled(item) && more && <details open={item.status === 'blank'}><summary className="t-label-medium"><Icon name="chevron_right_rounded" size={20} />{t(item.byAi || item.criteria.length ? 'modelAnswer' : 'explanation')}</summary><RichText className="model-box t-body-medium">{more}</RichText></details>}
      {item.byAi && onReport && <div><Button variant="text" icon="flag_outlined" iconSize={16} onClick={() => onReport(item)}>{t('exerciseReportGrade')}</Button></div>}
      {how && <p className="t-label-small muted" style={{ paddingBlockStart: 4 }}>{t(how)}</p>}
    </article>
  );
}
