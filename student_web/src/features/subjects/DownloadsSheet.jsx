import { useState } from 'react';
import { useApp } from '../../core/l10n.js';
import { Button, ConfirmDialog, Loading, Sheet } from '../../ui/index.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { downloadSubject, planFor, removeFiles, savedFiles, useDownload } from './downloads.js';

const size = (bytes) => { const units = ['B', 'KB', 'MB', 'GB']; const step = Math.min(3, bytes < 1 ? 0 : Math.floor(Math.log(bytes) / Math.log(1024))); const value = bytes / 1024 ** step; return `${step === 0 || value >= 100 ? Math.round(value) : value.toFixed(1)} ${units[step]}`; };

export function DownloadsSheet({ subjectId, onClose }) {
  const { t, fmt } = useApp();
  const now = useDownload(subjectId);
  const [message, setMessage] = useState(null);
  const [asking, setAsking] = useState(false);
  const { data, reload } = useLoad(async (signal) => {
    const [saved, plan, space] = await Promise.all([savedFiles(subjectId), planFor(subjectId, { signal }).catch(() => null), Promise.resolve(navigator.storage?.estimate?.()).catch(() => null)]);
    return { ...saved, plan, room: space?.quota ?? null };
  }, [subjectId]);
  async function download() {
    setMessage(null);
    try { await downloadSubject(subjectId, data.plan); setMessage('downloadsDone'); } catch (error) { setMessage(error?.name === 'QuotaExceededError' ? 'downloadsQuotaExceeded' : 'downloadsFailed'); }
    reload();
  }
  if (asking) return <ConfirmDialog title={t('downloadsRemove')} body={t('downloadsRemoveConfirm')} confirm={t('downloadsRemove')} danger onClose={() => setAsking(false)} onConfirm={async () => { setAsking(false); await removeFiles(subjectId).catch(() => setMessage('downloadsFailed')); reload(); }} />;
  if (!data) return <Sheet title={t('downloadsTitle')} onClose={onClose}><Loading count={1} /></Sheet>;
  const { plan, mine } = data;
  const files = (count, bytes) => t('downloadsIncluded', { count: fmt.integer(count), size: size(bytes) });
  const stored = mine.reduce((sum, file) => sum + file.bytes, 0);
  const newer = Boolean(plan && mine.length && mine.some((file) => file.release !== plan.release_id));
  const whole = Boolean(plan && !newer && mine.length >= plan.assets.length);
  return (
    <Sheet title={t('downloadsTitle')} onClose={onClose}>
      <div className="stack stretch gap-xs t-body-small muted">
        <p>{t('downloadsHintWeb')}</p>
        <p>{t('downloadsTextReady')}</p>
        <p>{plan ? files(plan.assets.length, plan.total_bytes ?? 0) : t('downloadsFailed')}</p>
        <p>{mine.length ? files(mine.length, stored) : t('downloadsNone')}</p>
        {newer && <p className="ink-primary">{t('downloadsUpdateAvailable')}</p>}
        <div className="bar thick"><span style={{ width: `${Math.round(100 * Math.min(1, now ? now.done / Math.max(1, now.total) : data.room ? data.all / data.room : 0))}%` }} /></div>
        {data.room !== null && <p>{t('downloadsQuota', { used: size(data.all), limit: size(data.room) })}</p>}
        {now && <p role="status">{t('downloadsProgress', { done: fmt.integer(now.done), total: fmt.integer(now.total) })}</p>}
        {message && <p role="status" className={message === 'downloadsDone' ? 'ink-success' : 'error-text'}>{t(message)}</p>}
        <div className="stack stretch gap-xs" style={{ paddingBlockStart: 'var(--space-xs)' }}>
          <Button icon="download_for_offline_outlined" loading={Boolean(now)} disabled={!plan || whole || plan.assets.length === 0} onClick={download}>{t(newer ? 'downloadsUpdate' : 'downloadsDownload')}</Button>
          {mine.length > 0 && <Button variant="outlined" icon="delete_outline_filled" disabled={Boolean(now)} onClick={() => setAsking(true)}>{t('downloadsRemove')}</Button>}
        </div>
      </div>
    </Sheet>
  );
}
