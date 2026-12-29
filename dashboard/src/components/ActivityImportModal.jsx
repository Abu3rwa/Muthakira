import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useAppDispatch, useAppSelector } from '../app/hooks.js';
import { toast } from '../app/feedback.js';
import {
  applyActivityImport,
  clearImport,
  previewActivityImport,
} from '../features/simulations/simulationsSlice.js';
import { formatBytes } from '../lib/format.js';
import Icon from './Icon.jsx';
import Modal from './Modal.jsx';
import { InlineError } from './States.jsx';

const MAX_CSV_BYTES = 20 * 1024 * 1024;
const SAMPLE_FILE = 'activities.csv';

export default function ActivityImportModal({ onClose, onDone }) {
  const { t, i18n } = useTranslation();
  const dispatch = useAppDispatch();
  const state = useAppSelector((slice) => slice.simulations);
  const [csv, setCsv] = useState('');
  const [fileName, setFileName] = useState(null);
  const [readError, setReadError] = useState(null);
  const size = (value) => formatBytes(value, i18n.language);

  useEffect(() => () => dispatch(clearImport()), [dispatch]);

  const chooseFile = async (file) => {
    setReadError(null);
    if (!file) {
      setCsv('');
      setFileName(null);
      return;
    }
    if (!/\.csv$/i.test(file.name)) {
      setReadError(t('activities.importDialog.fileType'));
      return;
    }
    if (file.size > MAX_CSV_BYTES) {
      setReadError(t('activities.importDialog.fileTooLarge', { max: size(MAX_CSV_BYTES) }));
      return;
    }
    try {
      setCsv(await file.text());
      setFileName(file.name);
    } catch {
      setReadError(t('activities.importDialog.readFailed'));
    }
  };

  const check = async () => {
    if (!csv.trim()) {
      setReadError(t('activities.importDialog.empty'));
      return;
    }
    setReadError(null);
    try {
      await dispatch(previewActivityImport(csv)).unwrap();
    } catch {
      /* the slice keeps the translated error */
    }
  };

  const apply = async () => {
    try {
      const result = await dispatch(applyActivityImport(csv)).unwrap();
      toast(t('activities.importDialog.done', { count: result.created }), 'success');
      onDone();
    } catch {
      /* the slice keeps the translated error */
    }
  };

  const rows = state.preview?.rows ?? [];
  const errorRows = state.previewError?.details?.rows ?? [];
  const ready = state.previewStatus === 'ready' && rows.length > 0;

  return (
    <Modal
      title={t('activities.importDialog.title')}
      description={t('activities.importDialog.hint')}
      onClose={onClose}
      wide
      portal
      footer={(
        <>
          <button type="button" className="btn btn--ghost" onClick={onClose} disabled={state.applying}>
            {t('app.cancel')}
          </button>
          <button
            type="button"
            className="btn btn--outline"
            onClick={check}
            disabled={state.previewStatus === 'loading' || state.applying}
          >
            {state.previewStatus === 'loading' ? <span className="spinner" aria-hidden="true" /> : <Icon name="check" />}
            {state.previewStatus === 'loading' ? t('activities.importDialog.checking') : t('activities.importDialog.check')}
          </button>
          <button type="button" className="btn btn--primary" onClick={apply} disabled={!ready || state.applying}>
            {state.applying ? <span className="spinner" aria-hidden="true" /> : <Icon name="upload" />}
            {state.applying
              ? t('activities.importDialog.importing')
              : t('activities.importDialog.import', { count: state.preview?.total ?? 0 })}
          </button>
        </>
      )}
    >
      <div className="stack">
        <div className="row" style={{ flexWrap: 'wrap', gap: 10 }}>
          <label className="btn btn--outline btn--sm" style={{ cursor: 'pointer' }}>
            <Icon name="upload" size={14} />
            {t('activities.importDialog.choose')}
            <input
              type="file"
              accept=".csv,text/csv"
              hidden
              onChange={(event) => {
                const file = event.target.files?.[0];
                event.target.value = '';
                chooseFile(file);
              }}
            />
          </label>
          {fileName ? (
            <span className="muted" style={{ fontSize: 'var(--text-sm)' }}>
              {fileName} · {size(new TextEncoder().encode(csv).length)}
            </span>
          ) : null}
          <span className="grow" />
          <a className="btn btn--ghost btn--sm" href={`${import.meta.env.BASE_URL}samples/${SAMPLE_FILE}`} download>
            <Icon name="download" size={14} />
            {t('activities.importDialog.sample')}
          </a>
        </div>

        {readError ? <p className="field__error" role="alert">{readError}</p> : null}

        <label className="field__hint" htmlFor="activity-csv">
          {t('activities.importDialog.paste')}
        </label>
        <textarea
          id="activity-csv"
          className="textarea ltr"
          rows={7}
          value={csv}
          style={{ fontFamily: 'ui-monospace, SFMono-Regular, Menlo, monospace', fontSize: 12 }}
          onChange={(event) => {
            setReadError(null);
            setFileName(null);
            setCsv(event.target.value);
          }}
        />

        <InlineError error={state.applyError} />

        {errorRows.length ? (
          <div className="notice notice--danger" role="alert">
            <Icon name="alert" />
            <div className="grow">
              <div>{t('activities.importDialog.nothingSaved')}</div>
              <ul style={{ margin: '6px 0 0', paddingInlineStart: 18, listStyle: 'disc' }}>
                {errorRows.map((row, index) => (
                  <li key={`${row.line}-${index}`}>
                    {t('activities.importDialog.line', { line: row.line })}: {row.message}
                    {row.title ? ` (${row.title})` : ''}
                  </li>
                ))}
              </ul>
            </div>
          </div>
        ) : (
          <InlineError error={state.previewError} />
        )}

        {ready ? (
          <>
            <p className="muted" style={{ margin: 0 }}>
              {t('activities.importDialog.ready', { count: state.preview.total })}
            </p>
            <div className="table-wrap">
              <table className="table">
                <thead>
                  <tr>
                    <th>{t('activities.importDialog.columns.line')}</th>
                    <th>{t('activities.importDialog.columns.title')}</th>
                    <th>{t('activities.importDialog.columns.subject')}</th>
                    <th className="num">{t('activities.importDialog.columns.size')}</th>
                    <th>{t('activities.importDialog.columns.tracking')}</th>
                  </tr>
                </thead>
                <tbody>
                  {rows.map((row) => (
                    <tr key={row.line}>
                      <td className="num">{row.line}</td>
                      <td>{row.title}</td>
                      <td>{row.subject ?? t('activities.general')}</td>
                      <td className="num">{size(row.bytes)}</td>
                      <td>
                        <span className="badge badge--plain">{t(`activities.tracking.${row.tracking}`)}</span>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </>
        ) : null}
      </div>
    </Modal>
  );
}
