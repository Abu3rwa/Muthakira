import { useEffect, useRef, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { failureMessage, toFailure } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { Button, Card, ConfirmDialog, ErrorView, Icon, Loading, Page, SectionHeader, Sheet, Spinner, TextField, Tile, snack } from '../../ui/index.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { MAX_RECEIPT_BYTES, ReceiptProblem, getRequest, localName, prepareReceipt, readUploadedReceipt, sizeLabel, submitReceipt, uploadReceipt } from './payments.js';
import { StatusChip } from './PaymentScreens.jsx';
import { ReceiptViewer, useBlobUrl } from './ReceiptViewer.jsx';

const SOURCES = [
  { id: 'camera', icon: 'photo_camera_outlined', label: 'takePhoto', accept: 'image/*', capture: 'environment', ask: ['cameraRationaleTitle', 'cameraRationaleBody'] },
  { id: 'gallery', icon: 'photo_library_outlined', label: 'chooseFromGallery', accept: 'image/jpeg,image/png,image/webp', ask: ['galleryRationaleTitle', 'galleryRationaleBody'] },
  { id: 'file', icon: 'picture_as_pdf_outlined', label: 'choosePdf', accept: '.pdf,.jpg,.jpeg,.png,.webp,application/pdf' },
];
/** A computer has no camera button to offer; it would only open its files. */
const sources = () => (window.matchMedia?.('(pointer: coarse)').matches ? SOURCES : SOURCES.slice(1));

export function SubmitReceiptScreen() {
  const { t } = useApp();
  const { id } = useParams();
  const { status, data, failure, reload } = useLoad((signal) => getRequest(id, { signal }), [id]);
  return (
    <Page title={t('submitReceipt')} back={`/payments/${id}`}>
      {status === 'loading' && <Loading count={2} lines={3} />}
      {status === 'failed' && <ErrorView failure={failure} onRetry={reload} />}
      {data && <SubmitForm request={data} />}
    </Page>
  );
}

function SubmitForm({ request }) {
  const { t, fmt, locale } = useApp();
  const navigate = useNavigate();
  const [reference, setReference] = useState('');
  const [sender, setSender] = useState('');
  const [draft, setDraft] = useState(null);
  const [receiptId, setReceiptId] = useState(null);
  const [preparing, setPreparing] = useState(false);
  const [uploading, setUploading] = useState(false);
  const [busy, setBusy] = useState(false);
  const [read, setRead] = useState('none');
  const [errors, setErrors] = useState({});
  const token = useRef(0);
  useEffect(() => () => { token.current += 1; }, []);

  /** Uploads at once so the server can read the number and name off the picture. */
  async function uploadAndRead(ready) {
    token.current += 1;
    const mine = token.current;
    const isCurrent = () => mine === token.current;
    setReceiptId(null);
    setUploading(true);
    setRead('reading');
    try {
      const uploaded = await uploadReceipt(ready);
      if (!isCurrent()) return;
      setReceiptId(uploaded.id);
      setUploading(false);
      if (uploaded.extraction_status !== 'pending') {
        setRead(uploaded.extraction_status === 'done' || uploaded.extraction_status === 'failed' ? 'manual' : 'none');
        return;
      }
      const settled = await readUploadedReceipt(uploaded.id, { isCurrent });
      if (!isCurrent()) return;
      const found = settled?.extracted_reference?.trim() ?? '';
      const name = settled?.extracted_sender_name?.trim() ?? '';
      // What the student typed always wins.
      if (found) setReference((typed) => (typed.trim() ? typed : found));
      if (name) setSender((typed) => (typed.trim() ? typed : name));
      setRead(found ? 'filled' : 'manual');
    } catch {
      // The file is still here, so sending tries the upload again.
      if (!isCurrent()) return;
      setUploading(false);
      setRead('manual');
    }
  }

  async function accept(file) {
    if (!file) return;
    setPreparing(true);
    setErrors((old) => ({ ...old, receipt: null }));
    try {
      const ready = await prepareReceipt(file);
      setDraft(ready);
      setPreparing(false);
      await uploadAndRead(ready);
    } catch (error) {
      setErrors((old) => ({ ...old, receipt: t(error instanceof ReceiptProblem ? error.textKey : 'receiptPrepareFailed') }));
      setPreparing(false);
    }
  }
  function remove() {
    token.current += 1;
    setDraft(null);
    setReceiptId(null);
    setUploading(false);
    setRead('none');
  }

  async function submit() {
    const typed = reference.trim();
    const missing = !draft && !request.receipt && !receiptId;
    const next = { reference: typed.length < 4 ? t('errorInvalidReference') : null, receipt: missing ? t('errorReceiptRequired') : null };
    setErrors(next);
    if (next.reference || next.receipt || preparing) return;
    setBusy(true);
    try {
      let id = receiptId;
      if (!id && draft) {
        setUploading(true);
        id = (await uploadReceipt(draft)).id;
        setReceiptId(id);
        setUploading(false);
      }
      await submitReceipt(request.id, { reference: typed, senderName: sender.trim(), receiptId: id });
      snack(t('paymentSubmitted'));
      if (window.history.state?.idx > 0) navigate(-1);
      else navigate(`/payments/${request.id}`, { replace: true });
    } catch (error) {
      const failure = toFailure(error);
      if (failure.fields.reference) setErrors({ reference: t('errorInvalidReference') });
      snack(failureMessage(t, failure));
      setUploading(false);
      setBusy(false);
    }
  }
  return (
    <div className="stack stretch gap-lg">
      <Card className="row">
        <div className="grow stack gap-xxs"><p className="t-title-small">{localName(request.package?.name, locale)}</p><p className="t-body-small">{t('expectedAmountLabel')}: {fmt.sdg(request.expected_amount_sdg)}</p></div>
        <StatusChip status={request.status} />
      </Card>
      <section>
        <SectionHeader title={t('receiptLabel')} />
        <ReceiptPicker draft={draft} attached={request.receipt} preparing={preparing} uploaded={Boolean(receiptId)} error={errors.receipt} onFile={accept} onRemove={remove} />
      </section>
      <section className="stack stretch gap-sm">
        {read !== 'none' && <ReadNote read={read} />}
        <SectionHeader title={t('referenceLabel')} />
        <TextField label={t('referenceLabel')} value={reference} onChange={setReference} hint={t('referenceHint')} error={errors.reference} dir="ltr" maxLength={64} autoComplete="off" />
        <TextField label={`${t('senderNameLabel')} (${t('optional')})`} value={sender} onChange={setSender} maxLength={80} autoComplete="name" />
      </section>
      <div className="stack stretch gap-sm">
        <Button icon="upload_file_outlined" loading={busy} disabled={preparing || read === 'reading'} onClick={submit}>{t(uploading ? 'receiptUploading' : 'submitReceipt')}</Button>
        <p className="t-body-small muted">{t('manualReviewNotice')}</p>
      </div>
    </div>
  );
}

function ReadNote({ read }) {
  const { t } = useApp();
  return (
    <p className="row t-body-small muted" role="status">
      {read === 'reading' ? <Spinner /> : <Icon name={read === 'filled' ? 'auto_awesome_outlined' : 'edit_outlined'} size={18} />}
      <span className="grow">{t({ reading: 'receiptReading', filled: 'receiptExtracted', manual: 'receiptExtractManual' }[read])}</span>
    </p>
  );
}

function ReceiptPicker({ draft, attached, preparing, uploaded, error, onFile, onRemove }) {
  const { t, fmt } = useApp();
  const input = useRef(null);
  const [asking, setAsking] = useState(null);
  const [choosing, setChoosing] = useState(false);
  const [viewing, setViewing] = useState(false);

  const browse = (source) => {
    const element = input.current;
    element.accept = source.accept;
    if (source.capture) element.setAttribute('capture', source.capture);
    else element.removeAttribute('capture');
    element.click();
  };
  const pick = (source) => {
    setChoosing(false);
    if (source.ask) setAsking(source);
    else browse(source);
  };
  const choices = sources().map((source) => <Tile key={source.id} icon={source.icon} title={t(source.label)} onClick={() => pick(source)} />);
  return (
    <div className="stack stretch gap-sm">
      <input ref={input} type="file" hidden data-testid="receipt-input" onChange={(event) => { const [file] = event.target.files; event.target.value = ''; void onFile(file); }} />
      {draft ? <SelectedFile draft={draft} preparing={preparing} onReplace={() => setChoosing(true)} onRemove={onRemove} />
        : preparing ? <Card className="row"><Spinner /><p className="t-body-small">{t('preparingReceipt')}</p></Card>
          : attached ? (
            <Card className="stack stretch gap-xs">
              <div className="row" style={{ gap: 'var(--space-md)' }}><span style={{ color: 'var(--primary)' }}><Icon name={attached.content_type === 'application/pdf' ? 'picture_as_pdf_outlined' : 'image_outlined'} /></span>
                <div className="grow"><p>{t('receiptLabel')}</p><p className="t-body-small muted">{fmt.dateTime(attached.uploaded_at)}</p></div></div>
              <div className="row"><Button variant="text" className="grow" onClick={() => setViewing(true)}>{t('viewReceipt')}</Button><Button variant="text" className="grow" onClick={() => setChoosing(true)}>{t('replaceFile')}</Button></div>
            </Card>
          ) : <Card pad={false} className="divided">{choices}</Card>}
      {error && <p className="t-body-small error-text" role="alert">{error}</p>}
      {uploaded && <p className="row t-body-small muted" style={{ alignItems: 'flex-start' }}><Icon name="cloud_done_outlined" size={18} /><span className="grow">{t('attachmentKeepNotice')}</span></p>}
      <div className="stack gap-xxs muted">
        <p className="t-label-medium">{t('receiptAcceptedTitle')}</p>
        <p className="t-body-small">{t('receiptAcceptedValue', { size: sizeLabel(MAX_RECEIPT_BYTES) })}</p>
        <p className="t-body-small">{t('receiptPickHint')}</p>
      </div>
      {choosing && <Sheet title={t('receiptSourceTitle')} onClose={() => setChoosing(false)}><div className="bleed">{choices}</div></Sheet>}
      {asking && <ConfirmDialog title={t(asking.ask[0])} body={t(asking.ask[1])} confirm={t('confirm')} onClose={() => setAsking(null)} onConfirm={() => { const source = asking; setAsking(null); browse(source); }} />}
      {viewing && <ReceiptViewer receipt={attached} onClose={() => setViewing(false)} />}
    </div>
  );
}

function SelectedFile({ draft, preparing, onReplace, onRemove }) {
  const { t } = useApp();
  const isPdf = draft.type === 'application/pdf';
  const url = useBlobUrl(isPdf ? null : draft.blob);
  return (
    <>
      <Card className="stack stretch gap-sm">
        <div className="row" style={{ gap: 'var(--space-md)' }}>
          <span style={{ color: 'var(--primary)' }}><Icon name={isPdf ? 'picture_as_pdf_outlined' : 'image_outlined'} /></span>
          <div className="grow"><p className="one-line" dir="auto">{draft.name}</p><p className="t-body-small muted">{t('fileTypeLabel')}: <bdi>{draft.type}</bdi> · {t('fileSizeLabel')}: <bdi>{sizeLabel(draft.size)}</bdi></p></div>
        </div>
        <div className="row t-body-small" style={{ alignItems: 'flex-start' }}>
          {preparing ? <><Spinner /><p className="grow">{t('preparingReceipt')}</p></> : (
            <><span style={{ color: 'var(--primary)' }}><Icon name="check_circle_outline_filled" size={18} /></span><div className="grow"><p>{t('receiptReady')}</p>{draft.compressed && <p className="muted">{t('receiptCompressedHint')}</p>}</div></>
          )}
        </div>
        <div className="row wrap"><Button variant="text" disabled={preparing} onClick={onReplace}>{t('replaceFile')}</Button><Button variant="text" disabled={preparing} onClick={onRemove}>{t('removeFile')}</Button></div>
      </Card>
      {url && <img className="receipt-thumb" src={url} alt={t('receiptPreview')} />}
    </>
  );
}
