import { useCallback, useEffect, useRef, useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { failureMessage, toFailure } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { Button, Card, Chevron, ConfirmDialog, CopyField, EmptyView, ErrorView, Icon, IconButton, Loading, Page, SectionHeader, Spinner, Tile, snack } from '../../ui/index.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { refreshWallet } from '../wallet/wallet.js';
import { canCancel, canSubmit, cancelRequest, createRequest, getRequest, isOpen, isWaiting, listPackages, listRequests, localName } from './payments.js';
import { ReceiptViewer } from './ReceiptViewer.jsx';

const STATUS = {
  pending_payment: ['statusPendingPayment', 'warning', 'schedule_outlined', 'paymentStatusExplainPending'],
  submitted: ['statusSubmitted', 'info', 'hourglass_top_rounded', 'paymentStatusExplainSubmitted'],
  under_review: ['statusUnderReview', 'info', 'hourglass_top_rounded', 'paymentStatusExplainUnderReview'],
  needs_info: ['statusNeedsInfo', 'warning', 'info_outlined', 'paymentStatusExplainNeedsInfo'],
  approved: ['statusApproved', 'success', 'check_circle_outline_filled', 'paymentStatusExplainApproved'],
  rejected: ['statusRejected', 'danger', 'error_outline_filled', 'paymentStatusExplainRejected'],
  expired: ['statusExpired', 'danger', 'event_busy_outlined', 'paymentStatusExplainExpired'],
  cancelled: ['statusCancelled', 'plain', 'block_outlined', 'paymentStatusExplainCancelled'],
};
const statusOf = (status) => {
  const [label, tone, icon, explain] = STATUS[status] ?? ['notAvailable', 'plain', 'help_outline_filled', 'paymentStatusExplainUnknown'];
  return { label, tone, icon, explain };
};

export function StatusChip({ status }) {
  const { t } = useApp();
  const { label, tone } = statusOf(status);
  return <span className={`status-chip t-label-medium tone-${tone}`}>{t(label)}</span>;
}

/* --------------------------------------------------------------- packages */

export function PackagesScreen() {
  const { t, fmt, locale } = useApp();
  const navigate = useNavigate();
  const { status, data, failure, reload } = useLoad(async (signal) => {
    const [packages, requests] = await Promise.all([listPackages({ signal }), listRequests({ signal })]);
    return { packages, hasOpen: requests.some((request) => isOpen(request.status)) };
  }, []);
  const [selectedId, setSelectedId] = useState(null);
  const [asking, setAsking] = useState(false);
  const [creating, setCreating] = useState(false);
  const [problem, setProblem] = useState(null);
  const selected = data?.packages.find((item) => item.id === selectedId);

  async function create() {
    setCreating(true);
    setProblem(null);
    try {
      const request = await createRequest(selected.id);
      navigate(`/payments/${request.id}`);
    } catch (error) {
      setProblem(failureMessage(t, toFailure(error)));
      setAsking(false);
      setCreating(false);
    }
  }
  return (
    <Page title={t('packagesTitle')} back="/wallet">
      {status === 'loading' && <Loading count={4} lines={2} />}
      {status === 'failed' && <ErrorView failure={failure} onRetry={reload} />}
      {data && (
        <div className="stack stretch gap-md">
          {data.hasOpen && (
            <div className="notice-panel row" style={{ alignItems: 'flex-start' }}>
              <span className="muted"><Icon name="info_outlined" size={20} /></span>
              <p className="t-body-small grow">{t('openRequestNotice')}</p>
              <Button variant="text" to="/payments" style={{ marginBlock: -12 }}>{t('seeAll')}</Button>
            </div>
          )}
          <section>
            <SectionHeader title={t('choosePackage')} />
            {data.packages.length === 0
              ? <EmptyView title={t('noPackages')} message={t('noPackagesHint')} />
              : (
                <div className="stack stretch gap-sm" role="radiogroup" aria-label={t('choosePackage')}>
                  <p className="t-body-small muted">{t('selectPackageHint')}</p>
                  {data.packages.map((item) => (
                    <PackageRow key={item.id} item={item} name={localName(item.name, locale)} selected={item.id === selectedId} disabled={creating} onSelect={() => setSelectedId(item.id)} />
                  ))}
                </div>
              )}
          </section>
          <p className="card pad t-body-small" style={{ border: 0 }}>{t('paymentHelpBody')}</p>
          {data.packages.length > 0 && (
            <div className="bottom-action stack stretch gap-xs">
              {problem && <p className="t-body-small error-text center" role="alert">{problem}</p>}
              <Button disabled={!selected} loading={creating} onClick={() => setAsking(true)}>{t('continueToPayment')}</Button>
            </div>
          )}
        </div>
      )}
      {asking && selected && (
        <ConfirmDialog title={t('confirmPackageTitle')} confirm={t('confirmPackage')} busy={creating} onConfirm={create} onClose={() => setAsking(false)}
          body={t('confirmPackageBody', { price: fmt.sdg(selected.price_sdg), credits: fmt.integer(selected.credits) })} />
      )}
    </Page>
  );
}

function PackageRow({ item, name, selected, disabled, onSelect }) {
  const { t, fmt } = useApp();
  const credits = t('packageCredits', { count: item.credits, credits: item.credits });
  return (
    <button type="button" role="radio" aria-checked={selected} className="card package" disabled={disabled} onClick={onSelect}>
      <span style={{ color: selected ? 'var(--primary)' : 'var(--outline)' }}><Icon name={selected ? 'radio_button_checked_filled' : 'radio_button_unchecked_filled'} /></span>
      <span className="grow stack gap-xxs">
        <span className="t-title-small">{name || credits}</span>
        <span className="t-body-small muted">{credits}</span>
        {item.credits > 0 && <span className="t-label-small muted">{t('pricePerCredit', { value: fmt.sdg(Math.round(item.price_sdg / item.credits)) })}</span>}
      </span>
      <span className="t-title-medium">{fmt.sdg(item.price_sdg)}</span>
    </button>
  );
}

/* ------------------------------------------------------------------- list */

export function PaymentsScreen() {
  const { t } = useApp();
  const navigate = useNavigate();
  const { status, data, failure, reload } = useLoad((signal) => listRequests({ signal }), []);
  const groups = data ? [['openPayments', data.filter((item) => isOpen(item.status))], ['paymentHistory', data.filter((item) => !isOpen(item.status))]] : [];
  return (
    <Page title={t('paymentsTitle')} back="/profile" actions={<IconButton icon="add_card_outlined" label={t('addCredit')} onClick={() => navigate('/packages')} />}>
      {status === 'loading' && <Loading count={3} lines={2} />}
      {status === 'failed' && <ErrorView failure={failure} onRetry={reload} />}
      {data?.length === 0 && (
        <EmptyView title={t('paymentsEmpty')} message={t('paymentsEmptyHint')} icon="receipt_long_outlined">
          <Button wide={false} icon="add_card_outlined" to="/packages">{t('addCredit')}</Button>
        </EmptyView>
      )}
      {data?.length > 0 && (
        <div className="stack stretch gap-lg">
          {groups.filter(([, items]) => items.length).map(([title, items]) => (
            <section key={title}>
              <SectionHeader title={t(title)} />
              <ul className="stack stretch gap-sm">{items.map((request) => <li key={request.id}><RequestTile request={request} /></li>)}</ul>
            </section>
          ))}
          <Button icon="add_card_outlined" to="/packages">{t('addCredit')}</Button>
        </div>
      )}
    </Page>
  );
}

function RequestTile({ request }) {
  const { t, fmt, locale } = useApp();
  const { label, tone } = statusOf(request.status);
  return (
    <Link className="card row" style={{ gap: 'var(--space-sm)', display: 'flex' }} to={`/payments/${request.id}`}>
      <span className="grow stack gap-xxs">
        <span className="t-title-small one-line">{localName(request.package?.name, locale) || t('paymentsTitle')}</span>
        <span className="t-body-small muted">{fmt.sdg(request.expected_amount_sdg)} · {fmt.dateTime(request.created_at)}</span>
        <span className={`row t-label-medium ink-${tone}`} style={{ gap: 4 }}><span className="dot" />{t(label)}</span>
      </span>
      <span className="muted"><Chevron size={24} /></span>
    </Link>
  );
}

/* ----------------------------------------------------------------- detail */

const POLL_EVERY = 30_000;
const POLL_FOR = 120_000;

/** Follows one request. While staff review it, it looks again for two minutes. */
function useRequest(id) {
  const { t } = useApp();
  const [state, setState] = useState({ request: null, failure: null, loading: true, refreshing: false });
  const busy = useRef(false);
  const last = useRef(null);

  const load = useCallback(async ({ quiet = false, tell = false } = {}) => {
    if (busy.current) return;
    busy.current = true;
    setState((old) => (quiet ? { ...old, refreshing: true } : { ...old, loading: true, failure: null }));
    try {
      const request = await getRequest(id);
      if (last.current && last.current !== 'approved' && request.status === 'approved') {
        void refreshWallet();
        snack(t('paymentApprovedTitle'));
      }
      last.current = request.status;
      setState({ request, failure: null, loading: false, refreshing: false });
    } catch (error) {
      const failure = toFailure(error);
      if (quiet && tell) snack(failureMessage(t, failure));
      setState((old) => ({ ...old, loading: false, refreshing: false, failure: quiet ? old.failure : failure }));
    } finally {
      busy.current = false;
    }
  }, [id, t]);

  useEffect(() => { void load(); }, [load]);
  const waiting = isWaiting(state.request?.status);
  useEffect(() => {
    if (!waiting) return undefined;
    const until = Date.now() + POLL_FOR;
    const timer = setInterval(() => {
      if (Date.now() > until) clearInterval(timer);
      else if (document.visibilityState !== 'hidden') void load({ quiet: true });
    }, POLL_EVERY);
    return () => clearInterval(timer);
  }, [waiting, load]);
  return { ...state, load, setRequest: (request) => setState((old) => ({ ...old, request: { ...old.request, ...request } })) };
}

export function PaymentDetailScreen() {
  const { t, fmt, locale } = useApp();
  const { id } = useParams();
  const { request, failure, loading, refreshing, load, setRequest } = useRequest(id);
  const [asking, setAsking] = useState(false);
  const [cancelling, setCancelling] = useState(false);
  const [viewing, setViewing] = useState(false);

  async function cancel() {
    setCancelling(true);
    try {
      setRequest(await cancelRequest(id));
      snack(t('requestCancelled'));
    } catch (error) {
      snack(failureMessage(t, toFailure(error)));
    }
    setCancelling(false);
    setAsking(false);
  }
  const status = request?.status;
  const closed = request && !isOpen(status) && !['approved', 'rejected'].includes(status);
  return (
    <Page title={t('paymentsTitle')} back="/payments" actions={(
      <IconButton icon="refresh_rounded" label={t('refreshStatus')} disabled={refreshing || loading} onClick={() => load({ quiet: true, tell: true })} />
    )}>
      {loading && <Loading count={3} lines={4} />}
      {!loading && failure && <ErrorView failure={failure} onRetry={() => load()} />}
      {!loading && !failure && request && (
        <div className="stack stretch gap-lg">
          <StatusPanel request={request} refreshing={refreshing} onRefresh={() => load({ quiet: true, tell: true })} />
          <section>
            <SectionHeader title={t('requestSummaryTitle')} />
            <Card className="stack stretch gap-sm">
              <div className="row"><h3 className="t-title-medium grow">{localName(request.package?.name, locale) || t('packagesTitle')}</h3><StatusChip status={status} /></div>
              <div><p className="t-label-medium muted">{t('expectedAmountLabel')}</p><p className="t-headline-medium">{fmt.sdg(request.expected_amount_sdg)}</p></div>
              <CopyField label={t('paymentCode')} value={request.payment_code} strong mono />
              <CopyField label={t('expectedAmountLabel')} value={String(request.expected_amount_sdg)} display={fmt.sdg(request.expected_amount_sdg)} />
              {!closed && <p className="row t-body-small ink-warning"><Icon name="info_outlined" size={18} /><span className="grow">{t('exactAmountWarning')}</span></p>}
            </Card>
          </section>
          {!closed && <section><SectionHeader title={t('paymentInstructionsTitle')} /><TransferCard request={request} /></section>}
          {(request.receipt || canSubmit(status)) && (
            <section className="stack stretch">
              <SectionHeader title={t('receiptLabel')} />
              {request.receipt
                ? <Card pad={false}><Tile icon={request.receipt.content_type === 'application/pdf' ? 'picture_as_pdf_outlined' : 'image_outlined'} title={t('receiptLabel')} subtitle={fmt.dateTime(request.receipt.uploaded_at)} onClick={() => setViewing(true)} /></Card>
                : <Card className="row muted" style={{ gap: 'var(--space-sm)', border: 0 }}><Icon name="receipt_long_outlined" /><p className="t-body-medium grow">{t('receiptMissing')}</p></Card>}
              {canSubmit(status) && <div style={{ paddingBlockStart: 'var(--space-sm)' }}><Button icon="upload_file_outlined" to={`/payments/${id}/submit`}>{t(status === 'pending_payment' ? 'submitReceipt' : 'resubmit')}</Button></div>}
            </section>
          )}
          {canCancel(status) && <Button variant="text" wide style={{ marginBlock: -12 }} onClick={() => setAsking(true)}>{t('cancelRequest')}</Button>}
          <section><SectionHeader title={t('timeline')} /><Timeline request={request} /></section>
          <p className="t-body-small muted">{t('paymentHelpBody')}</p>
        </div>
      )}
      {asking && <ConfirmDialog title={t('cancelConfirmTitle')} body={t('cancelConfirmBody')} confirm={t('cancelRequest')} busy={cancelling} onConfirm={cancel} onClose={() => setAsking(false)} />}
      {viewing && <ReceiptViewer receipt={request.receipt} onClose={() => setViewing(false)} />}
    </Page>
  );
}

function StatusPanel({ request, refreshing, onRefresh }) {
  const { t } = useApp();
  const { label, tone, icon, explain } = statusOf(request.status);
  const note = ['rejected', 'needs_info'].includes(request.status) ? (request.reject_reason ?? '').trim() : '';
  return (
    <div className={`status-panel tone-${tone}`}>
      <div className="row" style={{ alignItems: 'flex-start', gap: 'var(--space-sm)' }}>
        <Icon name={icon} />
        <div className="grow stack gap-xxs" role="status"><p className="t-title-small">{t(label)}</p><p className="t-body-small">{t(explain)}</p></div>
      </div>
      {note && <div className="status-note"><p className="t-label-medium">{t('rejectReasonLabel')}</p><p className="t-body-medium" dir="auto">{note}</p></div>}
      {['expired', 'cancelled'].includes(request.status) && <Button variant="text" to="/packages">{t('topUpBalance')}</Button>}
      {(isWaiting(request.status) || !STATUS[request.status]) && <Button variant="text" icon="refresh_rounded" loading={refreshing} onClick={onRefresh}>{t('refreshStatus')}</Button>}
    </div>
  );
}

const BANKAK = 'intent://#Intent;package=com.bankofkhartoum.bankak;end';

function TransferCard({ request }) {
  const { t, fmt } = useApp();
  const bank = request.bank ?? {};
  // Only Android can open another app from a web page.
  const openBankak = () => {
    if (/android/i.test(navigator.userAgent)) window.location.href = BANKAK;
    else snack(t('bankakNotInstalled'));
  };
  return (
    <Card className="stack stretch gap-md">
      <ol className="stack stretch gap-sm">
        {['stepAmount', 'stepBank', 'stepBankak', 'stepReceipt', 'stepStatus'].map((step, index) => (
          <li key={step} className="row" style={{ alignItems: 'flex-start', gap: 'var(--space-sm)' }}><span className="step-number t-label-small">{fmt.integer(index + 1)}</span><span className="t-body-medium grow">{t(step)}</span></li>
        ))}
      </ol>
      <div className="stack stretch gap-sm">
        {bank.bank_name?.trim() && <CopyField label={t('bankName')} value={bank.bank_name.trim()} />}
        {bank.account_name?.trim() && <CopyField label={t('accountName')} value={bank.account_name.trim()} />}
        <CopyField label={t('accountNumber')} value={request.receiving_account ?? ''} mono />
        <p className="row t-body-small muted" style={{ alignItems: 'flex-start' }}><Icon name="fact_check_outlined" size={18} /><span className="grow">{t('manualReviewNotice')}</span></p>
      </div>
      <Button variant="outlined" icon="open_in_new_rounded" disabled={!bank.account_number?.trim()} onClick={openBankak}>{t('openBankak')}</Button>
    </Card>
  );
}

function Timeline({ request }) {
  const { t, fmt } = useApp();
  const rows = [
    ['timelineCreated', request.created_at, true],
    ['timelineSubmitted', request.submitted_at, Boolean(request.submitted_at)],
    ['timelineReviewed', null, ['under_review', 'approved', 'rejected', 'needs_info'].includes(request.status)],
    ['timelineDecided', request.decided_at, Boolean(request.decided_at)],
  ];
  return (
    <Card><ol className="timeline">{rows.map(([title, at, done]) => (
      <li key={title} className={done ? 'done' : ''}><p className="t-body-medium">{t(title)}</p>{at && <p className="t-body-small muted">{fmt.dateTime(at)}</p>}</li>
    ))}</ol></Card>
  );
}
