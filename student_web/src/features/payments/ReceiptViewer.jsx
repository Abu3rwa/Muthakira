import { useEffect, useMemo, useState } from 'react';
import { useApp } from '../../core/l10n.js';
import { Button, Dialog, ErrorView, Icon, Spinner } from '../../ui/index.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { receiptBlob, sizeLabel } from './payments.js';

/** An address for a picture or file held in memory, released afterwards. */
export function useBlobUrl(blob) {
  const [url, setUrl] = useState(null);
  useEffect(() => {
    if (!blob) { setUrl(null); return undefined; }
    const next = URL.createObjectURL(blob);
    setUrl(next);
    return () => URL.revokeObjectURL(next);
  }, [blob]);
  return url;
}

export function ReceiptViewer({ receipt, onClose }) {
  const { t, fmt } = useApp();
  const { status, data, failure, reload } = useLoad((signal) => receiptBlob(receipt.id, { signal }), [receipt.id]);
  const isPdf = receipt.content_type === 'application/pdf';
  // The type comes from the record, so a file can never open as a web page.
  const blob = useMemo(() => (data ? new Blob([data], { type: isPdf ? 'application/pdf' : receipt.content_type }) : null), [data, isPdf, receipt.content_type]);
  const url = useBlobUrl(blob);
  const [large, setLarge] = useState(false);
  return (
    <Dialog title={t('receiptPreview')} onClose={onClose} actions={<Button variant="text" onClick={onClose}>{t('close')}</Button>}>
      <p className="row t-body-small muted"><Icon name={isPdf ? 'picture_as_pdf_outlined' : 'image_outlined'} size={18} />{fmt.dateTime(receipt.uploaded_at)} · {sizeLabel(receipt.size_bytes, 1)}</p>
      {status === 'loading' && <div className="empty gap-md"><Spinner large /><p className="t-body-small" role="status">{t('loading')}</p></div>}
      {status === 'failed' && <ErrorView compact failure={failure} onRetry={reload} />}
      {url && isPdf && (
        <div className="empty gap-md">
          <span style={{ color: 'var(--outline)' }}><Icon name="picture_as_pdf_outlined" size={64} /></span>
          <p className="t-title-small">{t('receiptLabel')}</p>
          <a className="btn filled t-title-medium" href={url} target="_blank" rel="noreferrer"><Icon name="open_in_new_rounded" size={20} /><span>{t('openReceiptFile')}</span></a>
        </div>
      )}
      {url && !isPdf && (
        <button type="button" className={`receipt-image ${large ? 'large' : ''}`} aria-label={t(large ? 'zoomOut' : 'zoomIn')} onClick={() => setLarge(!large)}><img src={url} alt={t('receiptLabel')} /></button>
      )}
    </Dialog>
  );
}
