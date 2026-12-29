import { useEffect, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import { useAppDispatch, useAppSelector } from '../app/hooks.js';
import { toast } from '../app/feedback.js';
import {
  clearQueue,
  decideTarget,
  fetchAssignmentItems,
  fetchMyAssignments,
  localDecision,
} from '../features/reviews/reviewsSlice.js';
import { CountBadges } from '../components/ReviewPanel.jsx';
import Badge from '../components/Badge.jsx';
import Icon from '../components/Icon.jsx';
import Pagination from '../components/Pagination.jsx';
import { DateCell } from '../components/Data.jsx';
import { EmptyState, ErrorState, InlineError, Loading, SkeletonRows } from '../components/States.jsx';

const STATUS_TONE = { approved: 'success', changes_requested: 'warning', stale: 'info', pending: 'neutral' };

function statusLabel(t, status) {
  return t(`reviews.${status}`);
}

function moveFocus(event) {
  const keys = ['ArrowDown', 'ArrowUp'];
  if (!keys.includes(event.key)) return;
  const cards = [...(event.currentTarget.parentElement?.querySelectorAll('[data-review-item]') ?? [])];
  const index = cards.indexOf(event.currentTarget);
  const next = cards[event.key === 'ArrowDown' ? index + 1 : index - 1];
  if (!next) return;
  event.preventDefault();
  next.focus();
}

function AnswerBody({ item, t }) {
  if (item.target_type === 'lesson') {
    return (
      <div className="stack stack--tight">
        <span className="muted" style={{ fontSize: 'var(--text-xs)' }}>
          {item.unit ? `${t('reviews.unit')}: ${item.unit} · ` : ''}
          {t('reviews.revision')}: <span className="num">{item.revision}</span>
          {item.published ? ' · published' : null}
        </span>
        <p style={{ whiteSpace: 'pre-wrap', margin: 0 }}>{item.content || '—'}</p>
      </div>
    );
  }

  const key = item.key_raw ?? (item.key == null ? null : JSON.stringify(item.key));
  return (
    <div className="stack stack--tight">
      <div className="row wrap">
        <Badge tone="neutral" plain>
          {t(`questionType.${item.type}`, { defaultValue: item.type })}
        </Badge>
        <span className="muted">
          {t('reviews.marks')}: <span className="num">{item.marks}</span>
        </span>
      </div>
      <p style={{ whiteSpace: 'pre-wrap', margin: 0 }}>{item.text}</p>
      {item.options?.length ? (
        <div className="stack stack--tight">
          <strong className="field__label">{t('reviews.options')}</strong>
          <ol style={{ margin: 0, paddingInlineStart: 22 }}>
            {item.options.map((option, index) => (
              <li key={index}>{option}</li>
            ))}
          </ol>
        </div>
      ) : null}
      {key ? (
        <div className="field">
          <span className="field__label">{t('reviews.answerKey')}</span>
          <p className="ltr mono" style={{ whiteSpace: 'pre-wrap', margin: 0 }}>
            {key}
          </p>
        </div>
      ) : null}
      {item.model_answer ? (
        <div className="field">
          <span className="field__label">{t('reviews.modelAnswer')}</span>
          <p style={{ whiteSpace: 'pre-wrap', margin: 0 }}>{item.model_answer}</p>
        </div>
      ) : null}
      {item.criteria?.length ? (
        <div className="field">
          <span className="field__label">{t('reviews.criteria')}</span>
          <ul style={{ margin: 0, paddingInlineStart: 22 }}>
            {item.criteria.map((criterion, index) => (
              <li key={index}>
                {criterion.text} <span className="num muted">({criterion.marks})</span>
              </li>
            ))}
          </ul>
        </div>
      ) : null}
    </div>
  );
}

function ReviewItem({ item, deciding, onDecide, t }) {
  const [commentOpen, setCommentOpen] = useState(false);
  const [comment, setComment] = useState('');
  const [commentError, setCommentError] = useState(null);
  const decision = item.decision ?? { status: 'pending', effective_status: 'pending', stale: false };

  const submitChanges = async (event) => {
    event.preventDefault();
    const text = comment.trim();
    if (!text) {
      setCommentError(t('reviews.commentRequired'));
      return;
    }
    setCommentError(null);
    const saved = await onDecide(item, 'changes_requested', text);
    if (saved) {
      setCommentOpen(false);
      setComment('');
    }
  };

  return (
    <div
      className="card"
      data-review-item
      tabIndex={0}
      onKeyDown={moveFocus}
      aria-label={item.label}
      style={{ outlineOffset: 2 }}
    >
      <div className="card__head">
        <Icon name="paper" />
        <h3 className="grow" style={{ margin: 0 }}>
          {item.label}
        </h3>
        <Badge tone={STATUS_TONE[decision.effective_status] ?? 'neutral'}>
          {statusLabel(t, decision.effective_status)}
        </Badge>
        {decision.decided_at ? (
          <span className="muted" style={{ fontSize: 'var(--text-xs)' }}>
            <DateCell value={decision.decided_at} />
          </span>
        ) : null}
      </div>
      <div className="card__body stack">
        <AnswerBody item={item} t={t} />

        {decision.stale ? (
          <div className="notice notice--warning">
            <Icon name="alert" />
            <span>{t('reviews.staleHint')}</span>
          </div>
        ) : null}

        {decision.status !== 'pending' && decision.comment ? (
          <div className="field">
            <span className="field__label">{t('reviews.commentLabel')}</span>
            <p style={{ whiteSpace: 'pre-wrap', margin: 0 }}>{decision.comment}</p>
          </div>
        ) : null}

        {!commentOpen ? (
          <div className="row wrap">
            <button
              type="button"
              className="btn btn--success btn--sm"
              disabled={deciding}
              onClick={() => onDecide(item, 'approved', null)}
            >
              {deciding ? <span className="spinner" aria-hidden="true" /> : <Icon name="check" size={14} />}
              {t('reviews.approve')}
            </button>
            <button
              type="button"
              className="btn btn--outline btn--sm"
              disabled={deciding}
              onClick={() => setCommentOpen(true)}
            >
              {t('reviews.requestChanges')}
            </button>
          </div>
        ) : (
          <form className="stack stack--tight" onSubmit={submitChanges}>
            <label className="field__label" htmlFor={`comment-${item.id}`}>
              {t('reviews.commentLabel')}
            </label>
            <textarea
              id={`comment-${item.id}`}
              className="textarea"
              maxLength={2000}
              value={comment}
              aria-invalid={Boolean(commentError)}
              aria-describedby={`comment-hint-${item.id}`}
              onChange={(event) => setComment(event.target.value)}
              autoFocus
            />
            <span id={`comment-hint-${item.id}`} className="field__hint">
              {commentError ?? t('reviews.commentHint')}
            </span>
            <div className="row">
              <button type="submit" className="btn btn--warning btn--sm" disabled={deciding}>
                {deciding ? <span className="spinner" aria-hidden="true" /> : null}
                {t('reviews.submitChanges')}
              </button>
              <button
                type="button"
                className="btn btn--ghost btn--sm"
                onClick={() => {
                  setCommentOpen(false);
                  setCommentError(null);
                }}
              >
                {t('reviews.cancel')}
              </button>
            </div>
          </form>
        )}
      </div>
    </div>
  );
}

const FILTERS = ['', 'pending', 'changes_requested', 'approved', 'stale'];
const FILTER_LABEL = {
  '': 'reviews.filterAll',
  pending: 'reviews.filterPending',
  changes_requested: 'reviews.filterChanges',
  approved: 'reviews.filterApproved',
  stale: 'reviews.filterStale',
};

export default function ReviewsPage() {
  const { t } = useTranslation();
  const dispatch = useAppDispatch();
  const [params, setParams] = useSearchParams();
  const assignments = useAppSelector((slice) => slice.reviews.assignments);
  const queue = useAppSelector((slice) => slice.reviews.queue);
  const deciding = useAppSelector((slice) => slice.reviews.deciding);
  const decisionError = useAppSelector((slice) => slice.reviews.decisionError);
  const role = useAppSelector((slice) => slice.auth.user?.role);
  const selected = params.get('assignment');

  useEffect(() => {
    dispatch(fetchMyAssignments());
  }, [dispatch]);

  useEffect(() => {
    if (!selected) return;
    dispatch(fetchAssignmentItems({ id: selected, status: '', skip: 0 }));
    return () => dispatch(clearQueue());
  }, [dispatch, selected]);

  useEffect(() => {
    if (!selected) return;
    const current = assignments.items.find((item) => item.id === selected);
    if (!current && assignments.status === 'ready') setParams({}, { replace: true });
  }, [assignments.status, assignments.items, selected, setParams]);

  const open = (id) => setParams({ assignment: id });

  const changeFilter = (status) => {
    dispatch(fetchAssignmentItems({ id: selected, status, skip: 0 }));
  };

  const changePage = (skip) => {
    dispatch(fetchAssignmentItems({ id: selected, status: queue.filter, skip }));
  };

  const submitDecision = async (item, status, comment) => {
    const previous = item.decision;
    dispatch(
      localDecision({
        id: item.id,
        decision: {
          ...previous,
          status,
          effective_status: status,
          stale: false,
          comment: comment ?? previous?.comment ?? null,
          decided_at: new Date().toISOString(),
        },
      }),
    );
    try {
      await dispatch(
        decideTarget({
          type: item.target_type,
          id: item.id,
          assignmentId: queue.assignmentId,
          status,
          comment: comment ?? undefined,
        }),
      ).unwrap();
      dispatch(toast(t('reviews.decisionSaved'), 'success'));
      dispatch(fetchAssignmentItems({ id: queue.assignmentId, status: queue.filter, skip: queue.skip }));
      return true;
    } catch (error) {
      dispatch(localDecision({ id: item.id, decision: previous }));
      dispatch(toast(t('reviews.decisionFailed'), 'danger', error?.message ?? null));
      return false;
    }
  };

  if (selected) {
    const assignment = queue.assignment ?? assignments.items.find((item) => item.id === selected);
    return (
      <div className="page">
        <div className="page-head">
          <div className="page-head__title">
            <h1>{assignment?.scope?.name ?? t('reviews.title')}</h1>
            <p>
              {assignment ? t(`reviews.scopeType.${assignment.scope.type}`) : ''}
              {assignment?.teacher?.name ? ` · ${assignment.teacher.name}` : ''}
            </p>
          </div>
          <div className="page-head__actions">
            <button type="button" className="btn btn--ghost btn--sm" onClick={() => setParams({}, { replace: true })}>
              <Icon name="chevronRight" size={14} className="flip-rtl" />
              {t('reviews.back')}
            </button>
            <button
              type="button"
              className="btn btn--outline btn--sm"
              disabled={queue.status === 'loading'}
              onClick={() => dispatch(fetchAssignmentItems({ id: selected, status: queue.filter, skip: queue.skip }))}
            >
              <Icon name="refresh" size={14} />
              {t('app.refresh')}
            </button>
          </div>
        </div>

        <div className="card">
          <div className="card__body row wrap" style={{ justifyContent: 'space-between', gap: 12 }}>
            <CountBadges counts={queue.counts} t={t} />
            <span className="muted" style={{ fontSize: 'var(--text-xs)' }}>
              {t('reviews.keyboardHint')}
            </span>
          </div>
        </div>

        <div className="row wrap" role="group" aria-label={t('app.filters')}>
          {FILTERS.map((status) => {
            const count =
              status === ''
                ? queue.counts?.total
                : status === 'pending'
                  ? queue.counts?.pending
                  : queue.counts?.[status];
            return (
              <button
                key={status || 'all'}
                type="button"
                className={`chip${queue.filter === status ? ' chip--active' : ''}`}
                aria-pressed={queue.filter === status}
                onClick={() => changeFilter(status)}
              >
                {t(FILTER_LABEL[status])}
                {count !== undefined ? <span className="chip__count">{count}</span> : null}
              </button>
            );
          })}
        </div>

        {queue.status === 'loading' && !queue.items.length ? (
          <div className="card">
            <div className="card__body">
              <SkeletonRows rows={4} columns={2} />
            </div>
          </div>
        ) : null}

        {queue.status === 'error' ? (
          <div className="card">
            <ErrorState
              error={queue.error}
              title={t('reviews.queueFailed')}
              onRetry={() => dispatch(fetchAssignmentItems({ id: selected, status: queue.filter, skip: queue.skip }))}
            />
          </div>
        ) : null}

        {queue.status !== 'error' && !queue.items.length && queue.status !== 'idle' ? (
          <div className="card">
            <EmptyState text={t('reviews.noItems')} icon="inbox" />
          </div>
        ) : null}

        <div className="stack">
          {queue.items.map((item) => (
            <ReviewItem
              key={item.id}
              item={item}
              t={t}
              deciding={deciding === item.id}
              onDecide={submitDecision}
            />
          ))}
        </div>

        <InlineError error={decisionError} />
        <Pagination
          total={queue.total}
          limit={queue.limit}
          skip={queue.skip}
          onChange={changePage}
          loading={queue.status === 'loading'}
        />
      </div>
    );
  }

  return (
    <div className="page">
      <div className="page-head">
        <div className="page-head__title">
          <h1>{t('reviews.title')}</h1>
          <p>{t('reviews.subtitle')}</p>
        </div>
        <div className="page-head__actions">
          <button
            type="button"
            className="btn btn--outline btn--sm"
            disabled={assignments.status === 'loading'}
            onClick={() => dispatch(fetchMyAssignments())}
          >
            <Icon name="refresh" size={14} />
            {t('app.refresh')}
          </button>
        </div>
      </div>

      {assignments.status === 'loading' && !assignments.items.length ? <div className="card"><div className="card__body"><Loading /></div></div> : null}
      {assignments.status === 'error' ? (
        <div className="card">
          <ErrorState error={assignments.error} onRetry={() => dispatch(fetchMyAssignments())} />
        </div>
      ) : null}
      {assignments.status === 'ready' && !assignments.items.length ? (
        <div className="card">
          <EmptyState title={role === 'owner' ? t('reviews.allTitle') : t('reviews.myTitle')} text={t('reviews.empty')} icon="eye" />
        </div>
      ) : null}

      <div className="stack">
        {assignments.items.map((assignment) => (
          <div key={assignment.id} className="card">
            <div className="card__head">
              <Icon name="eye" />
              <h2 className="grow" style={{ margin: 0 }}>
                {assignment.scope.name ?? assignment.scope.id}
              </h2>
              <Badge tone={assignment.scope.type === 'exam' ? 'info' : 'neutral'} plain>
                {t(`reviews.scopeType.${assignment.scope.type}`)}
              </Badge>
            </div>
            <div className="card__body row wrap" style={{ justifyContent: 'space-between', gap: 12 }}>
              <span className="stack" style={{ gap: 4 }}>
                {role === 'owner' ? <strong>{assignment.teacher.name ?? assignment.teacher.id}</strong> : null}
                <CountBadges counts={assignment.counts} t={t} />
                <span className="muted" style={{ fontSize: 'var(--text-xs)' }}>
                  {t('reviews.assignedTeachers')}: <DateCell value={assignment.assigned_at} />
                </span>
              </span>
              <button type="button" className="btn btn--primary btn--sm" onClick={() => open(assignment.id)}>
                <Icon name="chevronRight" size={14} className="flip-rtl" />
                {t('reviews.open')}
              </button>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
