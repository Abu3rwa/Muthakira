import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useAppDispatch, useAppSelector } from '../app/hooks.js';
import { can } from '../app/permissions.js';
import { confirmAction, toast } from '../app/feedback.js';
import {
  clearHtml,
  clearImport,
  clearMutationError,
  clearSaveError,
  createActivity,
  deleteActivity,
  fetchActivities,
  fetchActivityHtml,
  fetchSubjectOptions,
  fetchWebStates,
  replaceActivityHtml,
  restoreActivity,
  setActivityAccess,
  setActivityPublished,
  setAllWebPreviews,
  updateActivity,
} from '../features/simulations/simulationsSlice.js';
import ActivityEditor from '../components/ActivityEditor.jsx';
import ActivityImportModal from '../components/ActivityImportModal.jsx';
import ActivityPreview from '../components/ActivityPreview.jsx';
import Icon from '../components/Icon.jsx';
import ListPanel from '../components/ListPanel.jsx';
import { DateCell } from '../components/Data.jsx';

const EMPTY_FILTERS = { status: '', placement: 'all', subject_id: '', archived: false };

const listArg = (filters) => {
  const arg = {};
  if (filters.status) arg.status = filters.status;
  if (filters.placement === 'general') arg.general = true;
  if (filters.placement === 'subject' && filters.subject_id) arg.subject_id = filters.subject_id;
  if (filters.archived) arg.archived = true;
  return arg;
};

const accessChanged = (selling, access) => {
  const current = {
    mode: selling?.mode ?? 'free',
    credits: selling?.price_credits ?? 0,
    days: selling?.duration_days ?? null,
  };
  return (
    current.mode !== access.access_mode ||
    (access.access_mode === 'paid' && (
      current.credits !== access.unlock_cost_credits ||
      current.days !== access.access_duration_days
    ))
  );
};

export default function SimulationsPage() {
  const { t } = useTranslation();
  const dispatch = useAppDispatch();
  const state = useAppSelector((slice) => slice.simulations);
  const role = useAppSelector((slice) => slice.auth.user?.role);
  const writable = can(role, 'library.write');
  const deletable = can(role, 'library.delete');
  const canManageAccess = role === 'owner';
  const owner = role === 'owner';
  const [filters, setFilters] = useState(EMPTY_FILTERS);
  const [editor, setEditor] = useState(null);
  const [previewId, setPreviewId] = useState(null);
  const [importOpen, setImportOpen] = useState(false);

  useEffect(() => {
    dispatch(fetchActivities(listArg(EMPTY_FILTERS)));
    dispatch(fetchSubjectOptions());
  }, [dispatch]);

  useEffect(() => {
    if (owner) dispatch(fetchWebStates());
  }, [dispatch, owner]);

  const refresh = (next = filters) => {
    dispatch(fetchActivities({ ...listArg(next), skip: 0 }));
    if (owner) dispatch(fetchWebStates());
  };

  const updateFilters = (patch) => {
    const next = { ...filters, ...patch };
    if (patch.placement && patch.placement !== 'subject') next.subject_id = '';
    setFilters(next);
    refresh(next);
  };

  const openCreate = () => {
    dispatch(clearHtml());
    dispatch(clearSaveError());
    setEditor({ mode: 'create', activity: null });
  };

  const openEdit = (activity) => {
    dispatch(clearHtml());
    dispatch(clearSaveError());
    dispatch(fetchActivityHtml(activity.id));
    setEditor({ mode: 'edit', activity });
  };

  const openPreview = (activity) => {
    dispatch(clearHtml());
    dispatch(fetchActivityHtml(activity.id));
    setPreviewId(activity.id);
  };

  const openImport = () => {
    dispatch(clearImport());
    setImportOpen(true);
  };

  const saveEditor = async ({ meta, html, access }) => {
    if (!editor) return;
    try {
      if (editor.mode === 'create') {
        await dispatch(createActivity({ meta, html })).unwrap();
        dispatch(toast(t('activities.created'), 'success'));
        dispatch(clearSaveError());
        if (owner) dispatch(fetchWebStates());
        setEditor(null);
        return;
      }
      await dispatch(updateActivity({ id: editor.activity.id, meta })).unwrap();
      if (html) {
        await dispatch(replaceActivityHtml({ id: editor.activity.id, html })).unwrap();
        dispatch(toast(t('activities.htmlReplaced'), 'success'));
      } else {
        dispatch(toast(t('activities.updated'), 'success'));
      }
      // Pricing is a separate owner-only action. Content is already saved, so a
      // pricing failure is reported on its own rather than closing silently.
      if (access && accessChanged(editor.activity.selling, access)) {
        try {
          await dispatch(
            setActivityAccess({
              id: editor.activity.id,
              ...access,
              pricing_version: editor.activity.selling?.pricing_version,
            }),
          ).unwrap();
          dispatch(toast(t('activities.access.saved'), 'success'));
        } catch {
          dispatch(toast(t('activities.access.partialFailure'), 'danger'));
          return;
        }
      }
      dispatch(clearSaveError());
      if (owner) dispatch(fetchWebStates());
      setEditor(null);
    } catch {
      /* the slice keeps the translated error and the dialog stays open */
    }
  };

  const togglePublished = async (activity) => {
    const published = activity.status !== 'published';
    try {
      await dispatch(setActivityPublished({ id: activity.id, published })).unwrap();
      dispatch(toast(published ? t('activities.published') : t('activities.unpublished'), 'success'));
      if (owner) dispatch(fetchWebStates());
    } catch {
      /* the slice keeps the translated error */
    }
  };

  const restore = async (activity) => {
    try {
      await dispatch(restoreActivity(activity.id)).unwrap();
      dispatch(toast(t('activities.restored'), 'success'));
      refresh();
    } catch {
      /* the slice keeps the translated error */
    }
  };

  const remove = (activity) => {
    dispatch(
      confirmAction(
        {
          title: t('activities.delete.title'),
          body: t('activities.delete.body', { title: activity.title }),
          confirmLabel: t('activities.delete.confirm'),
          tone: 'danger',
        },
        async () => {
          try {
            await dispatch(deleteActivity(activity.id)).unwrap();
            dispatch(toast(t('activities.delete.done'), 'success'));
            if (owner) dispatch(fetchWebStates());
          } catch {
            /* the slice keeps the translated error */
          }
        },
      ),
    );
  };

  const bulkWeb = (enabled) => {
    const key = enabled ? 'enableAllConfirm' : 'disableAllConfirm';
    dispatch(
      confirmAction(
        {
          title: t(`activities.webStates.${key}.title`),
          body: t(`activities.webStates.${key}.body`),
          confirmLabel: t(`activities.webStates.${key}.confirm`),
          tone: enabled ? undefined : 'danger',
        },
        async () => {
          try {
            const result = await dispatch(setAllWebPreviews(enabled)).unwrap();
            dispatch(toast(t(
              enabled ? 'activities.webStates.enabledAll' : 'activities.webStates.disabledAll',
              { updated: result.updated, skipped: result.skipped },
            ), 'success'));
            refresh();
          } catch {
            /* the slice keeps the translated error */
          }
        },
      ),
    );
  };

  const columns = [
    {
      key: 'title',
      label: t('activities.columns.title'),
      render: (row) => (
        <div className="stack" style={{ gap: 2 }}>
          <strong>{row.title}</strong>
          <span className="muted" style={{ fontSize: 'var(--text-xs)' }}>
            {t(`activities.tracking.${row.tracking}`)}
          </span>
        </div>
      ),
    },
    {
      key: 'subject',
      label: t('activities.columns.subject'),
      render: (row) => row.subject?.name ?? <span className="muted">{t('activities.general')}</span>,
    },
    {
      key: 'access',
      label: t('activities.columns.access'),
      render: (row) => (row.selling?.mode === 'paid' ? (
        <div className="stack" style={{ gap: 2 }}>
          <span className="badge badge--warning">{t('activities.access.paid')}</span>
          <span className="muted" style={{ fontSize: 'var(--text-xs)' }}>
            {t('activities.access.priceDays', {
              credits: row.selling.price_credits,
              days: row.selling.duration_days,
            })}
          </span>
        </div>
      ) : (
        <span className="badge badge--success">{t('activities.access.free')}</span>
      )),
    },
    {
      key: 'status',
      label: t('activities.columns.status'),
      render: (row) => {
        const archived = Boolean(row.archived_at);
        const label = archived
          ? t('activities.status.archived')
          : t(`activities.status.${row.status}`);
        return (
          <span className={`badge ${archived ? 'badge--neutral' : row.status === 'published' ? 'badge--success' : 'badge--neutral'}`}>
            {label}
          </span>
        );
      },
    },
    ...(owner ? [{
      key: 'web',
      label: t('activities.columns.web'),
      render: (row) => {
        if (row.archived_at) return <span className="muted">—</span>;
        const webState = state.web.items[row.id];
        if (!webState) {
          return (
            <span className="muted">
              {state.web.status === 'error' ? t('activities.webStates.unavailable') : '…'}
            </span>
          );
        }
        if (!webState.eligible) {
          const reason = ['not_published', 'archived', 'invalid_html'].includes(webState.reason)
            ? webState.reason : 'invalid_html';
          return (
            <div className="stack" style={{ gap: 2 }}>
              <span className="badge badge--neutral">{t('activities.webStates.hidden')}</span>
              <span className="muted" style={{ fontSize: 'var(--text-xs)' }}>
                {t(`activities.webStates.reason.${reason}`)}
              </span>
            </div>
          );
        }
        return (
          <span className={`badge ${webState.disabled ? 'badge--warning' : 'badge--success'}`}>
            {webState.disabled ? t('activities.webStates.paused') : t('activities.webStates.live')}
          </span>
        );
      },
    }] : []),
    {
      key: 'updated_at',
      label: t('activities.columns.updated'),
      render: (row) => <DateCell value={row.updated_at} withTime={false} />,
    },
    {
      key: 'actions',
      label: t('activities.columns.actions'),
      align: 'num',
      render: (row) => {
        const busy = state.mutatingId === row.id;
        const archived = Boolean(row.archived_at);
        return (
          <div className="row" style={{ gap: 2, justifyContent: 'flex-end' }} onClick={(event) => event.stopPropagation()}>
            <button
              type="button"
              className="icon-btn"
              title={t('activities.actions.preview')}
              aria-label={t('activities.actions.preview')}
              onClick={() => openPreview(row)}
            >
              <Icon name="eye" />
            </button>
            {archived ? (
              deletable ? (
                <button
                  type="button"
                  className="icon-btn"
                  title={t('activities.actions.restore')}
                  aria-label={t('activities.actions.restore')}
                  disabled={busy}
                  onClick={() => restore(row)}
                >
                  <Icon name="refresh" />
                </button>
              ) : null
            ) : (
              <>
                {writable ? (
                  <button
                    type="button"
                    className="icon-btn"
                    title={t('activities.actions.edit')}
                    aria-label={t('activities.actions.edit')}
                    onClick={() => openEdit(row)}
                  >
                    <Icon name="edit" />
                  </button>
                ) : null}
                {writable ? (
                  <button
                    type="button"
                    className="icon-btn"
                    title={row.status === 'published' ? t('activities.actions.unpublish') : t('activities.actions.publish')}
                    aria-label={row.status === 'published' ? t('activities.actions.unpublish') : t('activities.actions.publish')}
                    disabled={busy}
                    onClick={() => togglePublished(row)}
                  >
                    <Icon name={row.status === 'published' ? 'lock' : 'check'} />
                  </button>
                ) : null}
                {deletable ? (
                  <button
                    type="button"
                    className="icon-btn"
                    title={t('activities.actions.delete')}
                    aria-label={t('activities.actions.delete')}
                    disabled={busy}
                    onClick={() => remove(row)}
                  >
                    <Icon name="trash" />
                  </button>
                ) : null}
              </>
            )}
          </div>
        );
      },
    },
  ];

  const previewActivity = state.items.find((item) => item.id === previewId) ?? null;

  return (
    <div className="page">
      <div className="page-head">
        <div className="page-head__title">
          <h1>{t('activities.title')}</h1>
          <p>{t('activities.subtitle')}</p>
        </div>
        <div className="page-head__actions">
          {writable ? (
            <>
              <button type="button" className="btn btn--outline btn--sm" onClick={openImport}>
                <Icon name="upload" size={14} />
                {t('activities.import')}
              </button>
              <button type="button" className="btn btn--primary btn--sm" onClick={openCreate}>
                <Icon name="plus" size={14} />
                {t('activities.new')}
              </button>
            </>
          ) : null}
        </div>
      </div>

      <div className="toolbar">
        <select
          className="select"
          aria-label={t('activities.filters.status')}
          value={filters.status}
          onChange={(event) => updateFilters({ status: event.target.value })}
        >
          <option value="">{t('activities.filters.allStatuses')}</option>
          <option value="draft">{t('activities.status.draft')}</option>
          <option value="published">{t('activities.status.published')}</option>
        </select>
        <select
          className="select"
          aria-label={t('activities.filters.placement')}
          value={filters.placement}
          onChange={(event) => updateFilters({ placement: event.target.value })}
        >
          <option value="all">{t('activities.filters.allPlacements')}</option>
          <option value="general">{t('activities.filters.general')}</option>
          <option value="subject">{t('activities.filters.subject')}</option>
        </select>
        {filters.placement === 'subject' ? (
          <select
            className="select"
            aria-label={t('activities.filters.subject')}
            value={filters.subject_id}
            onChange={(event) => updateFilters({ subject_id: event.target.value })}
          >
            <option value="">{t('activities.filters.allSubjects')}</option>
            {state.subjects.map((subject) => (
              <option key={subject.id} value={subject.id}>
                {subject.name} · {subject.class_level} · {subject.academic_year}
              </option>
            ))}
          </select>
        ) : null}
        <select
          className="select"
          aria-label={t('activities.filters.archived')}
          value={filters.archived ? 'true' : 'false'}
          onChange={(event) => updateFilters({ archived: event.target.value === 'true' })}
        >
          <option value="false">{t('activities.filters.active')}</option>
          <option value="true">{t('activities.filters.onlyArchived')}</option>
        </select>
        <span className="grow" />
        <span className="muted mono">{t('activities.count', { count: state.total })}</span>
        {owner ? (
          <>
            <button
              type="button"
              className="btn btn--outline btn--sm"
              disabled={state.web.bulkBusy || state.web.status === 'loading'}
              onClick={() => bulkWeb(true)}
            >
              <Icon name="check" size={14} />
              {t('activities.webStates.enableAll')}
            </button>
            <button
              type="button"
              className="btn btn--ghost btn--sm"
              disabled={state.web.bulkBusy || state.web.status === 'loading'}
              onClick={() => bulkWeb(false)}
            >
              <Icon name="lock" size={14} />
              {t('activities.webStates.disableAll')}
            </button>
          </>
        ) : null}
        <button
          type="button"
          className="btn btn--outline btn--sm"
          onClick={() => refresh()}
          disabled={state.status === 'loading'}
        >
          <Icon name="refresh" size={14} />
          {t('app.refresh')}
        </button>
      </div>

      {owner && state.web.status === 'ready' && !state.web.enabled ? (
        <div className="notice notice--warning">
          <Icon name="alert" />
          <span className="grow">{t('activities.webStates.globalOff')}</span>
        </div>
      ) : null}

      {owner && state.web.status === 'error' ? (
        <div className="notice notice--warning" role="alert">
          <Icon name="alert" />
          <span className="grow">{t('activities.webStates.loadFailed')}</span>
          <button
            type="button"
            className="btn btn--outline btn--sm"
            onClick={() => dispatch(fetchWebStates())}
          >
            {t('activities.webStates.retry')}
          </button>
        </div>
      ) : null}

      {owner && state.web.status === 'ready' && state.web.error ? (
        <div className="notice notice--danger" role="alert">
          <Icon name="alert" />
          <span className="grow">{t('activities.webStates.bulkFailed')}</span>
          <button type="button" className="icon-btn" onClick={() => dispatch(fetchWebStates())} aria-label={t('app.refresh')}>
            <Icon name="refresh" size={14} />
          </button>
        </div>
      ) : null}

      {state.mutationError ? (
        <div className="notice notice--danger" role="alert">
          <Icon name="alert" />
          <span className="grow">{state.mutationError.message || state.mutationError.code}</span>
          <button type="button" className="icon-btn" onClick={() => dispatch(clearMutationError())} aria-label={t('app.close')}>
            <Icon name="close" size={14} />
          </button>
        </div>
      ) : null}

      <ListPanel
        state={state}
        columns={columns}
        onRowClick={openPreview}
        onRetry={() => refresh()}
        onPage={(skip) => dispatch(fetchActivities({ ...listArg(filters), skip, limit: state.limit }))}
        emptyText={t('activities.empty')}
        emptyIcon="map"
      />

      {editor ? (
        <ActivityEditor
          key={editor.mode === 'edit' ? editor.activity.id : 'new'}
          mode={editor.mode}
          activity={editor.activity}
          subjects={state.subjects}
          currentHtml={state.html}
          saving={state.saving}
          error={state.saveError}
          canManageAccess={canManageAccess}
          onClose={() => {
            dispatch(clearSaveError());
            setEditor(null);
          }}
          onSubmit={saveEditor}
        />
      ) : null}

      {previewActivity ? (
        <ActivityPreview
          activity={previewActivity}
          htmlState={{ id: state.htmlId, status: state.htmlStatus, html: state.html, error: state.htmlError }}
          onClose={() => setPreviewId(null)}
          onRetry={() => dispatch(fetchActivityHtml(previewActivity.id))}
        />
      ) : null}

      {importOpen ? (
        <ActivityImportModal
          onClose={() => setImportOpen(false)}
          onDone={() => {
            setImportOpen(false);
            refresh();
          }}
        />
      ) : null}
    </div>
  );
}
