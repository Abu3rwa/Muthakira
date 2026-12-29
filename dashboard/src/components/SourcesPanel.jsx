import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useAppDispatch, useAppSelector } from '../app/hooks.js';
import { toast } from '../app/feedback.js';
import {
  createSource,
  fetchSources,
  updateSource,
  verifySource,
} from '../features/library/librarySlice.js';
import Icon from './Icon.jsx';
import Modal from './Modal.jsx';
import Field from './Field.jsx';
import { DateCell, Ltr } from './Data.jsx';
import { InlineError, Loading } from './States.jsx';

const SOURCE_KINDS = ['textbook', 'workbook', 'teacher_guide', 'other'];
const RIGHTS_STATUSES = [
  'owner_authored',
  'licensed',
  'public_domain_verified',
  'permission_documented',
  'unverified',
  'restricted',
];

const EMPTY_FORM = {
  id: null,
  title: '',
  kind: 'textbook',
  edition: '',
  publisher: '',
  isbn: '',
  language: '',
  page_count: '',
  rights_status: 'unverified',
  rights_holder: '',
  rights_note: '',
  notes: '',
};

function formFrom(source) {
  return {
    id: source.id,
    title: source.title ?? '',
    kind: source.kind ?? 'textbook',
    edition: source.edition ?? '',
    publisher: source.publisher ?? '',
    isbn: source.isbn ?? '',
    language: source.language ?? '',
    page_count: source.page_count ?? '',
    rights_status: source.rights_status ?? 'unverified',
    rights_holder: source.rights_holder ?? '',
    rights_note: source.rights_note ?? '',
    notes: source.notes ?? '',
  };
}

function formBody(form) {
  return {
    title: form.title.trim(),
    kind: form.kind,
    edition: form.edition.trim() || null,
    publisher: form.publisher.trim() || null,
    isbn: form.isbn.trim() || null,
    language: form.language || null,
    page_count: form.page_count ? Number(form.page_count) : null,
    rights_status: form.rights_status,
    rights_holder: form.rights_holder.trim() || null,
    rights_note: form.rights_note.trim() || null,
    notes: form.notes.trim() || null,
  };
}

export default function SourcesPanel({ subjectId, writable }) {
  const { t } = useTranslation();
  const dispatch = useAppDispatch();
  const state = useAppSelector((slice) => slice.library);
  const [form, setForm] = useState(null);

  useEffect(() => {
    dispatch(fetchSources(subjectId));
  }, [dispatch, subjectId]);

  const submit = async () => {
    const body = formBody(form);
    try {
      const result = form.id
        ? await dispatch(updateSource({ id: form.id, body })).unwrap()
        : await dispatch(createSource({ subjectId, body })).unwrap();
      if (result?.source) {
        dispatch(toast(t('library.sourceSaved'), 'success'));
        setForm(null);
      }
    } catch {
      // InlineError below the table names the rejected field or rule.
    }
  };

  const setVerification = (source, status) => {
    dispatch(verifySource({ id: source.id, status }))
      .unwrap()
      .then(() => dispatch(toast(t('library.sourceVerified'), 'success')))
      .catch(() => {});
  };

  const busy = (id) => state.sourceMutatingId === id;

  return (
    <div className="stack">
      <div className="row row--between wrap">
        <strong className="grow">
          {t('library.sourcesTitle')} <span className="muted">{state.sources.length}</span>
        </strong>
        {writable ? (
          <button type="button" className="btn btn--outline btn--sm" onClick={() => setForm({ ...EMPTY_FORM })}>
            <Icon name="plus" size={14} />
            {t('library.sourceAdd')}
          </button>
        ) : null}
      </div>
      <p className="muted" style={{ margin: 0, fontSize: 'var(--text-sm)' }}>
        {t('library.sourcesHint')}
      </p>
      {state.sourceStatus === 'loading' ? <Loading label={t('library.sourcesLoading')} /> : null}
      <InlineError error={state.sourceError} />
      <InlineError error={state.sourceMutationError} />
      {state.sourceStatus === 'ready' && state.sources.length === 0 ? (
        <p className="muted">{t('library.sourcesEmpty')}</p>
      ) : null}
      {state.sources.length ? (
        <div className="table-wrap" style={{ maxHeight: 280 }}>
          <table className="table table--responsive">
            <thead>
              <tr>
                <th>{t('library.sourceTitle')}</th>
                <th>{t('library.sourceKind')}</th>
                <th>{t('library.sourceEdition')}</th>
                <th>{t('library.rights')}</th>
                <th>{t('library.verification')}</th>
                <th>{t('library.updatedAt')}</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {state.sources.map((source) => {
                const verified = source.verification_status === 'verified';
                return (
                  <tr key={source.id}>
                    <td>
                      <strong>{source.title}</strong>
                      {source.isbn ? (
                        <div className="muted" style={{ fontSize: 'var(--text-xs)' }}>
                          <Ltr>{source.isbn}</Ltr>
                        </div>
                      ) : null}
                    </td>
                    <td>{t(`library.sourceKind_${source.kind}`)}</td>
                    <td>
                      {source.edition || source.publisher ? (
                        <span>
                          {source.edition ?? ''}
                          {source.edition && source.publisher ? ' · ' : ''}
                          {source.publisher ?? ''}
                        </span>
                      ) : (
                        <span className="muted">—</span>
                      )}
                    </td>
                    <td>
                      <span
                        className={`badge badge--${source.rights_status === 'unverified' ? 'warning' : 'neutral'}`}
                      >
                        {t(`library.rights_${source.rights_status}`)}
                      </span>
                    </td>
                    <td>
                      <span
                        className={`badge badge--${
                          verified ? 'success' : source.verification_status === 'rejected' ? 'danger' : 'warning'
                        }`}
                      >
                        {t(`library.verification_${source.verification_status}`)}
                      </span>
                      {verified && source.verified_at ? (
                        <div className="muted" style={{ fontSize: 'var(--text-xs)' }}>
                          <DateCell value={source.verified_at} withTime={false} />
                        </div>
                      ) : null}
                    </td>
                    <td>
                      <DateCell value={source.updated_at} withTime={false} />
                    </td>
                    <td>
                      {writable ? (
                        <span className="row" style={{ gap: 6 }}>
                          {verified ? (
                            <button
                              type="button"
                              className="btn btn--outline btn--sm"
                              disabled={busy(source.id)}
                              onClick={() => setVerification(source, 'unverified')}
                            >
                              {t('library.sourceUnverify')}
                            </button>
                          ) : (
                            <button
                              type="button"
                              className="btn btn--outline btn--sm"
                              disabled={busy(source.id)}
                              onClick={() => setVerification(source, 'verified')}
                            >
                              <Icon name="check" size={14} />
                              {t('library.sourceVerify')}
                            </button>
                          )}
                          <button
                            type="button"
                            className="btn btn--outline btn--sm"
                            disabled={busy(source.id)}
                            onClick={() => setForm(formFrom(source))}
                          >
                            <Icon name="edit" size={14} />
                            {t('library.editCard')}
                          </button>
                        </span>
                      ) : null}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      ) : null}

      {form ? (
        <Modal
          title={form.id ? t('library.sourceEditTitle') : t('library.sourceNewTitle')}
          description={t('library.sourceFormHint')}
          onClose={() => setForm(null)}
          labelledBy="source-form-title"
          footer={
            <>
              <button type="button" className="btn btn--ghost" onClick={() => setForm(null)}>
                {t('app.cancel')}
              </button>
              <button
                type="button"
                className="btn btn--primary"
                disabled={!form.title.trim() || busy(form.id ?? subjectId)}
                onClick={submit}
              >
                {busy(form.id ?? subjectId) ? (
                  <span className="spinner" aria-hidden="true" />
                ) : (
                  <Icon name="check" />
                )}
                {t('library.sourceSave')}
              </button>
            </>
          }
        >
          <div className="stack">
            <Field label={t('library.sourceTitle')} htmlFor="source-title">
              <input
                id="source-title"
                className="input"
                value={form.title}
                onChange={(event) => setForm({ ...form, title: event.target.value })}
              />
            </Field>
            <div className="row wrap" style={{ gap: 8 }}>
              <Field label={t('library.sourceKind')} htmlFor="source-kind">
                <select
                  id="source-kind"
                  className="select"
                  value={form.kind}
                  onChange={(event) => setForm({ ...form, kind: event.target.value })}
                >
                  {SOURCE_KINDS.map((kind) => (
                    <option key={kind} value={kind}>
                      {t(`library.sourceKind_${kind}`)}
                    </option>
                  ))}
                </select>
              </Field>
              <Field label={t('library.sourceLanguage')} htmlFor="source-language">
                <select
                  id="source-language"
                  className="select"
                  value={form.language}
                  onChange={(event) => setForm({ ...form, language: event.target.value })}
                >
                  <option value="">—</option>
                  <option value="ar">العربية</option>
                  <option value="en">English</option>
                </select>
              </Field>
              <Field label={t('library.sourcePages')} htmlFor="source-pages">
                <input
                  id="source-pages"
                  className="input"
                  type="number"
                  min="1"
                  value={form.page_count}
                  onChange={(event) => setForm({ ...form, page_count: event.target.value })}
                />
              </Field>
            </div>
            <div className="row wrap" style={{ gap: 8 }}>
              <Field label={t('library.sourceEdition')} htmlFor="source-edition">
                <input
                  id="source-edition"
                  className="input"
                  value={form.edition}
                  onChange={(event) => setForm({ ...form, edition: event.target.value })}
                />
              </Field>
              <Field label={t('library.sourcePublisher')} htmlFor="source-publisher">
                <input
                  id="source-publisher"
                  className="input"
                  value={form.publisher}
                  onChange={(event) => setForm({ ...form, publisher: event.target.value })}
                />
              </Field>
              <Field label={t('library.sourceIsbn')} htmlFor="source-isbn">
                <input
                  id="source-isbn"
                  className="input"
                  value={form.isbn}
                  onChange={(event) => setForm({ ...form, isbn: event.target.value })}
                />
              </Field>
            </div>
            <div className="row wrap" style={{ gap: 8 }}>
              <Field label={t('library.rights')} htmlFor="source-rights">
                <select
                  id="source-rights"
                  className="select"
                  value={form.rights_status}
                  onChange={(event) => setForm({ ...form, rights_status: event.target.value })}
                >
                  {RIGHTS_STATUSES.map((status) => (
                    <option key={status} value={status}>
                      {t(`library.rights_${status}`)}
                    </option>
                  ))}
                </select>
              </Field>
              <Field label={t('library.sourceRightsHolder')} htmlFor="source-rights-holder">
                <input
                  id="source-rights-holder"
                  className="input"
                  value={form.rights_holder}
                  onChange={(event) => setForm({ ...form, rights_holder: event.target.value })}
                />
              </Field>
            </div>
            <Field label={t('library.sourceRightsNote')} htmlFor="source-rights-note">
              <textarea
                id="source-rights-note"
                className="input"
                rows={2}
                value={form.rights_note}
                onChange={(event) => setForm({ ...form, rights_note: event.target.value })}
              />
            </Field>
            <Field label={t('library.sourceNotes')} htmlFor="source-notes">
              <textarea
                id="source-notes"
                className="input"
                rows={2}
                value={form.notes}
                onChange={(event) => setForm({ ...form, notes: event.target.value })}
              />
            </Field>
            <InlineError error={state.sourceMutationError} />
          </div>
        </Modal>
      ) : null}
    </div>
  );
}
