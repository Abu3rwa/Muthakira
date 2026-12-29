import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import { useAppDispatch, useAppSelector } from '../app/hooks.js';
import { can } from '../app/permissions.js';
import { confirmAction, toast } from '../app/feedback.js';
import {
  assignReview,
  fetchScopeSummary,
  revokeReviewAssignment,
  scopeKey,
} from '../features/reviews/reviewsSlice.js';
import { fetchTeachers } from '../features/teachers/teachersSlice.js';
import Badge from './Badge.jsx';
import Icon from './Icon.jsx';
import { DateCell } from './Data.jsx';
import { EmptyState, ErrorState, InlineError, Loading } from './States.jsx';

export function CountBadges({ counts, t }) {
  if (!counts) return null;
  return (
    <span className="row wrap" style={{ gap: 6 }}>
      <Badge tone="success" plain>
        {t('reviews.countsApproved')} <span className="num">{counts.approved}</span>
      </Badge>
      <Badge tone="warning" plain>
        {t('reviews.countsChanges')} <span className="num">{counts.changes_requested}</span>
      </Badge>
      <Badge tone="neutral" plain>
        {t('reviews.countsPending')} <span className="num">{counts.pending}</span>
      </Badge>
      {counts.stale ? (
        <Badge tone="info" plain>
          {t('reviews.countsStale')} <span className="num">{counts.stale}</span>
        </Badge>
      ) : null}
    </span>
  );
}

export default function ReviewPanel({ scopeType, scopeId }) {
  const { t } = useTranslation();
  const dispatch = useAppDispatch();
  const role = useAppSelector((slice) => slice.auth.user?.role);
  const summary = useAppSelector((slice) => slice.reviews.summaries[scopeKey(scopeType, scopeId)]);
  const teachers = useAppSelector((slice) => slice.teachers.list.items);
  const saving = useAppSelector((slice) => slice.reviews.saving);
  const decisionError = useAppSelector((slice) => slice.reviews.decisionError);
  const [teacherId, setTeacherId] = useState('');

  const canManage = can(role, 'reviews.manage');
  const canRead = can(role, 'reviews.read');
  const enabled = Boolean(scopeId) && (canManage || canRead);

  const load = () => dispatch(fetchScopeSummary({ scopeType, scopeId }));

  useEffect(() => {
    if (!enabled) return;
    load();
  }, [dispatch, enabled, scopeType, scopeId]);

  useEffect(() => {
    if (enabled && canManage && !teachers.length) dispatch(fetchTeachers());
  }, [dispatch, enabled, canManage, teachers.length]);

  if (!enabled) return null;

  const data = summary?.data;
  const assignedIds = new Set((data?.assignments ?? []).map((item) => item.teacher.id));

  const submitAssign = async (event) => {
    event.preventDefault();
    if (!teacherId) return;
    try {
      await dispatch(assignReview({ teacherId, scopes: [{ type: scopeType, id: scopeId }] })).unwrap();
      dispatch(toast(t('reviews.assigned'), 'success'));
      setTeacherId('');
      load();
    } catch {
      /* InlineError shows the server message */
    }
  };

  const revoke = (assignment) => {
    dispatch(
      confirmAction(
        {
          title: t('reviews.revokeConfirm'),
          body: t('reviews.revokeConfirmBody'),
          confirmLabel: t('reviews.revoke'),
          tone: 'danger',
        },
        async () => {
          try {
            await dispatch(revokeReviewAssignment(assignment.id)).unwrap();
            dispatch(toast(t('reviews.assigned'), 'success'));
            load();
          } catch {
            dispatch(toast(t('reviews.revokeFailed'), 'danger'));
          }
        },
      ),
    );
  };

  return (
    <div className="card">
      <div className="card__head">
        <Icon name="eye" />
        <h2 className="grow">{t('reviews.summaryTitle')}</h2>
        {data?.item_counts ? <CountBadges counts={data.item_counts} t={t} /> : null}
      </div>
      <div className="card__body stack">
        {summary?.status === 'loading' && !data ? <Loading label={t('reviews.panelLoading')} /> : null}
        {summary?.status === 'error' ? (
          <ErrorState error={summary.error} onRetry={load} title={t('reviews.panelFailed')} />
        ) : null}

        {data ? (
          <>
            {data.item_counts?.stale ? (
              <div className="notice notice--warning">
                <Icon name="alert" />
                <span className="grow">
                  {t('reviews.staleHint')} <span className="num">{data.item_counts.stale}</span>
                </span>
              </div>
            ) : null}

            <div className="stack stack--tight">
              <strong>{t('reviews.assignedTeachers')}</strong>
              {data.assignments.length ? (
                data.assignments.map((assignment) => (
                  <div
                    key={assignment.id}
                    className="row"
                    style={{ justifyContent: 'space-between', gap: 12, flexWrap: 'wrap' }}
                  >
                    <span className="stack" style={{ gap: 2 }}>
                      <strong>{assignment.teacher.name ?? assignment.teacher.id}</strong>
                      {assignment.teacher.email ? (
                        <span className="muted ltr">{assignment.teacher.email}</span>
                      ) : null}
                      <CountBadges counts={assignment.counts} t={t} />
                    </span>
                    <span className="row" style={{ gap: 6 }}>
                      <Link
                        to={`/reviews?assignment=${assignment.id}`}
                        className="btn btn--outline btn--sm"
                      >
                        <Icon name="eye" size={14} />
                        {t('reviews.open')}
                      </Link>
                      {canManage ? (
                        <button
                          type="button"
                          className="btn btn--danger btn--sm"
                          disabled={saving}
                          onClick={() => revoke(assignment)}
                        >
                          {t('reviews.revoke')}
                        </button>
                      ) : null}
                    </span>
                  </div>
                ))
              ) : (
                <EmptyState text={t('reviews.summaryEmpty')} icon="users" />
              )}
            </div>

            {data.comments.length ? (
              <div className="stack stack--tight">
                <strong>{t('reviews.outstandingComments')}</strong>
                {data.comments.map((comment, index) => (
                  <div key={`${comment.target_id}-${index}`} className="field">
                    <span className="field__label row">
                      <Badge tone="warning" plain>
                        {comment.target_label}
                      </Badge>
                      <span>{comment.teacher.name ?? comment.teacher.id}</span>
                      <span className="muted">
                        <DateCell value={comment.decided_at} />
                      </span>
                    </span>
                    <p style={{ whiteSpace: 'pre-wrap', margin: 0 }}>{comment.comment}</p>
                  </div>
                ))}
              </div>
            ) : null}

            {canManage ? (
              <form className="stack stack--tight" onSubmit={submitAssign}>
                <strong>{t('reviews.assignTitle')}</strong>
                <p className="field__hint" style={{ margin: 0 }}>
                  {t('reviews.assignHint')}
                </p>
                <div className="row wrap">
                  <select
                    className="select"
                    aria-label={t('reviews.assignTeacher')}
                    value={teacherId}
                    onChange={(event) => setTeacherId(event.target.value)}
                    style={{ minWidth: 220 }}
                  >
                    <option value="">{t('reviews.assignTeacher')}</option>
                    {teachers
                      .filter((teacher) => teacher.status === 'active' && !assignedIds.has(teacher.id))
                      .map((teacher) => (
                        <option key={teacher.id} value={teacher.id}>
                          {teacher.name}
                        </option>
                      ))}
                  </select>
                  <button type="submit" className="btn btn--primary btn--sm" disabled={!teacherId || saving}>
                    {saving ? <span className="spinner" aria-hidden="true" /> : <Icon name="plus" size={14} />}
                    {saving ? t('reviews.assigning') : t('reviews.assign')}
                  </button>
                </div>
                <InlineError error={decisionError} />
              </form>
            ) : (
              <p className="field__hint" style={{ margin: 0 }}>
                {t('reviews.manageHint')}
              </p>
            )}

            <Link to="/reviews" className="btn btn--ghost btn--sm" style={{ alignSelf: 'flex-start' }}>
              <Icon name="eye" size={14} />
              {t('reviews.reviewPanelLink')}
            </Link>
          </>
        ) : null}
      </div>
    </div>
  );
}
