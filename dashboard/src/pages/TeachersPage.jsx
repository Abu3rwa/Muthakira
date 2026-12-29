import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useAppDispatch, useAppSelector } from '../app/hooks.js';
import { confirmAction, toast } from '../app/feedback.js';
import {
  fetchInvitations,
  fetchTeachers,
  inviteTeacher,
  resendInvitation,
  resetInvite,
  revokeInvitation,
  updateTeacher,
} from '../features/teachers/teachersSlice.js';
import Badge from '../components/Badge.jsx';
import Field from '../components/Field.jsx';
import Icon from '../components/Icon.jsx';
import Modal from '../components/Modal.jsx';
import { DateCell, Ltr } from '../components/Data.jsx';
import { EmptyState, ErrorState, InlineError, Loading } from '../components/States.jsx';

const emptyForm = { name: '', email: '', language: 'ar' };

export default function TeachersPage() {
  const { t, i18n } = useTranslation();
  const dispatch = useAppDispatch();
  const state = useAppSelector((slice) => slice.teachers);
  const [form, setForm] = useState(emptyForm);
  const [formError, setFormError] = useState(null);
  const [renaming, setRenaming] = useState(null);
  const [renameValue, setRenameValue] = useState('');
  const [renameError, setRenameError] = useState(null);

  const load = () => {
    dispatch(fetchTeachers());
    dispatch(fetchInvitations());
  };

  useEffect(() => {
    load();
    return () => dispatch(resetInvite());
  }, [dispatch]);

  const pending = state.invitations.items.filter((item) => item.status === 'pending');

  const submitInvite = async (event) => {
    event.preventDefault();
    const name = form.name.trim();
    const email = form.email.trim();
    if (name.length < 2) {
      setFormError(t('teachers.name'));
      return;
    }
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      setFormError(t('errors.INVALID_EMAIL'));
      return;
    }
    setFormError(null);
    try {
      const result = await dispatch(inviteTeacher({ name, email, language: form.language })).unwrap();
      setForm(emptyForm);
      if (result.email_sent) dispatch(toast(t('teachers.sent', { email }), 'success'));
      else dispatch(toast(t('teachers.sendFailed', { error: result.email_error ?? 'MAIL_SEND_FAILED' }), 'warning'));
      load();
    } catch {
      /* shown by the slice */
    }
  };

  const resend = async (invitation) => {
    try {
      const result = await dispatch(resendInvitation(invitation.id)).unwrap();
      if (result.email_sent) dispatch(toast(t('teachers.sent', { email: invitation.email }), 'success'));
      else dispatch(toast(t('teachers.sendFailed', { error: result.email_error ?? 'MAIL_SEND_FAILED' }), 'warning'));
    } catch {
      dispatch(toast(t('teachers.actionFailed'), 'danger'));
    }
  };

  const revoke = (invitation) => {
    dispatch(
      confirmAction(
        {
          title: t('teachers.revokeConfirm'),
          body: t('teachers.revokeConfirmBody'),
          confirmLabel: t('teachers.revoke'),
          tone: 'danger',
        },
        async () => {
          try {
            await dispatch(revokeInvitation(invitation.id)).unwrap();
            dispatch(toast(t('teachers.updated'), 'success'));
            load();
          } catch {
            dispatch(toast(t('teachers.actionFailed'), 'danger'));
          }
        },
      ),
    );
  };

  const toggleTeacher = (teacher) => {
    const nextActive = teacher.status !== 'active';
    const apply = async () => {
      try {
        await dispatch(updateTeacher({ id: teacher.id, active: nextActive })).unwrap();
        dispatch(toast(t('teachers.updated'), 'success'));
        load();
      } catch {
        dispatch(toast(t('teachers.actionFailed'), 'danger'));
      }
    };
    if (nextActive) {
      apply();
      return;
    }
    dispatch(
      confirmAction(
        {
          title: t('teachers.deactivateConfirm'),
          body: t('teachers.deactivateConfirmBody'),
          confirmLabel: t('teachers.deactivate'),
          tone: 'danger',
        },
        apply,
      ),
    );
  };

  const submitRename = async (event) => {
    event.preventDefault();
    const name = renameValue.trim();
    if (name.length < 2) {
      setRenameError(t('teachers.name'));
      return;
    }
    setRenameError(null);
    try {
      await dispatch(updateTeacher({ id: renaming.id, name })).unwrap();
      setRenaming(null);
      dispatch(toast(t('teachers.updated'), 'success'));
      load();
    } catch {
      /* the modal stays open with the server message */
    }
  };

  const inviteResult = state.invite.result;

  return (
    <div className="page">
      <div className="page-head">
        <div className="page-head__title">
          <h1>{t('teachers.title')}</h1>
          <p>{t('teachers.subtitle')}</p>
        </div>
        <div className="page-head__actions">
          <button
            type="button"
            className="btn btn--outline btn--sm"
            onClick={load}
            disabled={state.list.status === 'loading' || state.invitations.status === 'loading'}
          >
            <Icon name="refresh" size={14} />
            {t('app.refresh')}
          </button>
        </div>
      </div>

      <div className="split">
        <div className="card">
          <div className="card__head">
            <Icon name="plus" />
            <h2 className="grow">{t('teachers.inviteTitle')}</h2>
          </div>
          <div className="card__body">
            <form className="stack" onSubmit={submitInvite} noValidate>
              <p className="muted" style={{ margin: 0 }}>{t('teachers.inviteHint')}</p>
              <Field label={t('teachers.name')} required htmlFor="teacher-name" error={formError}>
                <input
                  id="teacher-name"
                  className="input"
                  maxLength={120}
                  value={form.name}
                  onChange={(event) => setForm((current) => ({ ...current, name: event.target.value }))}
                />
              </Field>
              <Field label={t('teachers.email')} required htmlFor="teacher-email">
                <input
                  id="teacher-email"
                  className="input"
                  type="email"
                  dir="ltr"
                  maxLength={160}
                  value={form.email}
                  onChange={(event) => setForm((current) => ({ ...current, email: event.target.value }))}
                />
              </Field>
              <Field label={t('teachers.language')} htmlFor="teacher-language">
                <select
                  id="teacher-language"
                  className="select"
                  value={form.language}
                  onChange={(event) => setForm((current) => ({ ...current, language: event.target.value }))}
                >
                  <option value="ar">{t('app.arabic')}</option>
                  <option value="en">{t('app.english')}</option>
                </select>
              </Field>
              <InlineError error={state.invite.status === 'error' ? state.invite.error : null} />
              <button type="submit" className="btn btn--primary" disabled={state.invite.status === 'saving'}>
                {state.invite.status === 'saving' ? (
                  <span className="spinner" aria-hidden="true" />
                ) : (
                  <Icon name="upload" size={14} />
                )}
                {state.invite.status === 'saving' ? t('teachers.sending') : t('teachers.send')}
              </button>
            </form>

            {inviteResult ? (
              <div className={`notice ${inviteResult.email_sent ? 'notice--success' : 'notice--warning'}`} style={{ marginTop: 12 }}>
                <Icon name={inviteResult.email_sent ? 'check' : 'alert'} />
                <span className="grow">
                  {inviteResult.email_sent
                    ? t('teachers.sent', { email: inviteResult.invitation.email })
                    : t('teachers.sendFailed', {
                        error: inviteResult.invitation.send_error ?? inviteResult.email_error ?? 'MAIL_SEND_FAILED',
                      })}
                </span>
              </div>
            ) : null}
          </div>
        </div>

        <div className="card">
          <div className="card__head">
            <Icon name="inbox" />
            <h2 className="grow">{t('teachers.pendingTitle')}</h2>
            <span className="muted">{t('teachers.assignmentCount', { count: pending.length })}</span>
          </div>
          <div className="card__body">
            {state.invitations.status === 'loading' && !state.invitations.items.length ? <Loading /> : null}
            {state.invitations.status === 'error' ? (
              <ErrorState error={state.invitations.error} onRetry={() => dispatch(fetchInvitations())} />
            ) : null}
            {state.invitations.status === 'ready' && !pending.length ? (
              <EmptyState text={t('teachers.pendingEmpty')} icon="inbox" />
            ) : null}
            <div className="stack">
              {pending.map((invitation) => (
                <div key={invitation.id} className="row" style={{ justifyContent: 'space-between', gap: 12 }}>
                  <div className="stack" style={{ gap: 2 }}>
                    <strong>{invitation.name}</strong>
                    <Ltr className="muted">{invitation.email}</Ltr>
                    <span className="muted" style={{ fontSize: 'var(--text-xs)' }}>
                      {t('teachers.expiresAt')}: <DateCell value={invitation.expires_at} />
                      {invitation.send_error ? ` · ${invitation.send_error}` : ''}
                    </span>
                  </div>
                  <span className="row" style={{ gap: 6 }}>
                    <button
                      type="button"
                      className="btn btn--outline btn--sm"
                      disabled={state.savingId === invitation.id}
                      onClick={() => resend(invitation)}
                    >
                      <Icon name="refresh" size={14} />
                      {state.savingId === invitation.id ? t('teachers.resending') : t('teachers.resend')}
                    </button>
                    <button
                      type="button"
                      className="btn btn--danger btn--sm"
                      disabled={state.savingId === invitation.id}
                      onClick={() => revoke(invitation)}
                    >
                      {t('teachers.revoke')}
                    </button>
                  </span>
                </div>
              ))}
            </div>
          </div>
        </div>
      </div>

      <div className="card">
        <div className="card__head">
          <Icon name="users" />
          <h2 className="grow">{t('teachers.activeTitle')}</h2>
          <span className="muted">{t('teachers.assignmentCount', { count: state.list.items.length })}</span>
        </div>
        <div className="card__body">
          {state.list.status === 'loading' && !state.list.items.length ? <Loading /> : null}
          {state.list.status === 'error' ? (
            <ErrorState error={state.list.error} onRetry={() => dispatch(fetchTeachers())} />
          ) : null}
          {state.list.status === 'ready' && !state.list.items.length ? (
            <EmptyState text={t('teachers.activeEmpty')} icon="users" />
          ) : null}
          <div className="stack">
            {state.list.items.map((teacher) => (
              <div key={teacher.id} className="row" style={{ justifyContent: 'space-between', gap: 12, flexWrap: 'wrap' }}>
                <div className="stack" style={{ gap: 2 }}>
                  <span className="row" style={{ gap: 8 }}>
                    <strong>{teacher.name}</strong>
                    <Badge tone={teacher.status === 'active' ? 'success' : 'warning'}>
                      {teacher.status === 'active' ? t('teachers.statusActive') : t('teachers.statusBlocked')}
                    </Badge>
                  </span>
                  <Ltr className="muted">{teacher.email}</Ltr>
                  <span className="muted" style={{ fontSize: 'var(--text-xs)' }}>
                    {t('teachers.assignmentCount', { count: teacher.assignment_count ?? 0 })} · {t('app.updatedAt')}:{' '}
                    <DateCell value={teacher.last_login_at ?? teacher.created_at} />
                  </span>
                </div>
                <span className="row" style={{ gap: 6 }}>
                  <button
                    type="button"
                    className="btn btn--outline btn--sm"
                    disabled={state.savingId === teacher.id}
                    onClick={() => {
                      setRenaming(teacher);
                      setRenameValue(teacher.name);
                      setRenameError(null);
                    }}
                  >
                    <Icon name="edit" size={14} />
                    {t('teachers.rename')}
                  </button>
                  <button
                    type="button"
                    className={`btn btn--sm ${teacher.status === 'active' ? 'btn--danger' : 'btn--success'}`}
                    disabled={state.savingId === teacher.id}
                    onClick={() => toggleTeacher(teacher)}
                  >
                    {teacher.status === 'active' ? t('teachers.deactivate') : t('teachers.reactivate')}
                  </button>
                </span>
              </div>
            ))}
          </div>
          <InlineError error={state.actionError} />
        </div>
      </div>

      {renaming ? (
        <Modal
          title={t('teachers.renameTitle')}
          onClose={() => setRenaming(null)}
          labelledBy="rename-teacher-title"
          footer={
            <>
              <button type="button" className="btn btn--ghost" onClick={() => setRenaming(null)}>
                {t('app.cancel')}
              </button>
              <button type="submit" form="rename-teacher-form" className="btn btn--primary" disabled={state.savingId === renaming.id}>
                {state.savingId === renaming.id ? <span className="spinner" aria-hidden="true" /> : null}
                {t('teachers.saveName')}
              </button>
            </>
          }
        >
          <form id="rename-teacher-form" className="stack" onSubmit={submitRename} noValidate>
            <Field label={t('teachers.name')} required error={renameError} htmlFor="rename-teacher-name">
              <input
                id="rename-teacher-name"
                className="input"
                maxLength={120}
                value={renameValue}
                onChange={(event) => setRenameValue(event.target.value)}
              />
            </Field>
          </form>
        </Modal>
      ) : null}
    </div>
  );
}
