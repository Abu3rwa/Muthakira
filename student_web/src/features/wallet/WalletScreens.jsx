import { Fragment, useState } from 'react';
import { toFailure } from '../../core/errors.js';
import { hasText, useApp } from '../../core/l10n.js';
import { Button, Card, EmptyView, ErrorView, Icon, Loading, Page, SectionHeader, Tile } from '../../ui/index.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { listLedger, refreshWallet, useWallet } from './wallet.js';

const ENTRY = {
  signup_bonus: 'entrySignupBonus', purchase: 'entryPurchase', spend: 'entrySpend', expiry: 'entryExpiry', admin_adjust: 'entryAdminAdjust',
  exam_unlock: 'entryUnlockShort', payment_approved: 'entryPaymentApprovedShort',
  free_grant: 'entryFreeGrant', promo: 'entryPromo', referral: 'entryReferral', refund: 'entryRefund',
};
const THIRTY_DAYS = 30 * 86_400_000;

function LedgerRow({ entry, showDate = true }) {
  const { t, fmt } = useApp();
  const credit = entry.amount > 0;
  // The server marks what credits were spent on as `exam_unlock:<paper>`.
  const [, code] = /^([a-z_]+):/.exec(entry.reason ?? '') ?? [];
  const key = ENTRY[code] ?? ENTRY[entry.entry_type];
  const reason = code ? '' : (entry.reason ?? '').trim();
  return (
    <div className="ledger-row">
      <span style={{ color: credit ? 'var(--primary)' : 'var(--error)' }}><Icon name={credit ? 'add_circle_outline_filled' : 'remove_circle_outline_filled'} /></span>
      <div className="grow"><p className="t-body-medium">{key && hasText(key) ? t(key) : entry.entry_type}</p>
        {showDate && <p className="t-body-small muted">{fmt.dateTime(entry.created_at)}</p>}{reason && <p className="t-body-small muted" dir="auto" style={{ textAlign: 'start' }}>{reason}</p>}</div>
      <span className="t-title-small" dir="ltr" style={{ color: credit ? 'var(--primary)' : 'var(--error)' }}>{credit ? '+' : '−'}{fmt.integer(Math.abs(entry.amount))}</span>
    </div>
  );
}

const NoMovements = () => {
  const { t } = useApp();
  return <EmptyView title={t('ledgerEmpty')} message={t('ledgerEmptyHint')} icon="receipt_long_outlined" />;
};

export function WalletScreen() {
  const { t } = useApp();
  const wallet = useWallet();
  const ledger = useLoad((signal) => listLedger({ limit: 8, signal }), []);
  return (
    <Page title={t('walletTitle')}>
      <div className="stack stretch gap-lg">
        <div className="stack stretch gap-sm">
          {wallet.failure && <ErrorView compact failure={wallet.failure} onRetry={refreshWallet} />}
          {wallet.snapshot ? <BalancePanel wallet={wallet} /> : !wallet.failure && <Loading count={1} lines={6} />}
        </div>
        <section>
          <SectionHeader title={t('ledgerTitle')} action={<Button variant="text" to="/wallet/ledger">{t('seeAll')}</Button>} />
          {ledger.status === 'loading' && <Loading count={1} lines={5} />}
          {ledger.status === 'failed' && <ErrorView compact failure={ledger.failure} onRetry={ledger.reload} />}
          {ledger.data && (ledger.data.items.length ? <Card pad={false}>{ledger.data.items.map((entry) => <LedgerRow key={entry.id} entry={entry} />)}</Card> : <NoMovements />)}
        </section>
        <Card pad={false}><Tile icon="receipt_long_outlined" title={t('paymentsTitle')} to="/payments" /></Card>
      </div>
    </Page>
  );
}

function BalancePanel({ wallet: { snapshot, updatedAt, failure } }) {
  const { t, fmt } = useApp();
  const left = snapshot.next_expiry_at ? new Date(snapshot.next_expiry_at) - Date.now() : null;
  const expiry = left === null ? null : left > 0 && left < THIRTY_DAYS + 86_400_000
    ? t('expirySoon', { date: fmt.date(snapshot.next_expiry_at) }) : `${t('nextExpiry')}: ${fmt.date(snapshot.next_expiry_at)}`;
  return (
    <div className="balance-panel stack stretch">
      <svg className="terrace mirror" viewBox="0 0 120 96" width="120" height="96" aria-hidden="true">{[0, 10, 20, 30].map((inset) => <path key={inset} d={`M${21.6 + inset} 96L120 ${30.7 + inset * 0.55}`} />)}</svg>
      <p className="t-label-large soft">{t('availableCredits')}</p>
      <p className="balance-figure">{fmt.integer(snapshot.available)}</p>
      <p className="t-body-small soft">{t('availableNow')}</p>
      <hr />
      <div className="row">
        {[['balance', snapshot.balance], ['reserved', snapshot.reserved]].map(([label, value]) => <div key={label} className="grow"><p className="t-title-medium">{fmt.integer(value)}</p><p className="t-label-small soft">{t(label)}</p></div>)}
      </div>
      {snapshot.reserved > 0 && <p className="t-body-small soft" style={{ paddingBlockStart: 'var(--space-xs)' }}>{t('reservedNotSpendable')}</p>}
      {expiry && <p className="row t-body-small soft" style={{ paddingBlockStart: 'var(--space-sm)', alignItems: 'flex-start' }}><Icon name="event_outlined" size={18} /><span className="grow">{expiry}</span></p>}
      <div style={{ paddingBlockStart: 'var(--space-md)' }}><Button icon="add_rounded" to="/packages">{t('topUpBalance')}</Button></div>
      {updatedAt && <p className="t-body-small soft" style={{ paddingBlockStart: 'var(--space-xs)' }}>{failure ? t('balanceStaleHint') : t('lastUpdated', { time: fmt.time(updatedAt) })}</p>}
    </div>
  );
}

export function LedgerScreen() {
  const { t, fmt } = useApp();
  const { status, data, failure, reload, setData } = useLoad((signal) => listLedger({ signal }), []);
  const [more, setMore] = useState({ busy: false, failure: null });
  async function loadMore() {
    setMore({ busy: true, failure: null });
    try {
      const next = await listLedger({ cursor: data.next_cursor });
      setData((old) => ({ items: [...old.items, ...next.items], next_cursor: next.next_cursor }));
      setMore({ busy: false, failure: null });
    } catch (error) {
      setMore({ busy: false, failure: toFailure(error) });
    }
  }
  let lastDay = null;
  return (
    <Page title={t('ledgerTitle')} back="/wallet">
      {status === 'loading' && <Loading count={2} lines={5} />}
      {status === 'failed' && <ErrorView failure={failure} onRetry={reload} />}
      {data && (data.items.length === 0 ? <NoMovements /> : (
        <div className="stack stretch">
          {data.items.map((entry) => {
            const day = fmt.date(entry.created_at);
            const heading = day !== lastDay;
            lastDay = day;
            return <Fragment key={entry.id}>{heading && <h2 className="t-label-medium muted" style={{ paddingBlock: 'var(--space-md) var(--space-xxs)' }}>{day}</h2>}<LedgerRow entry={entry} showDate={false} /></Fragment>;
          })}
          {data.next_cursor ? (
            <div className="stack stretch gap-xs center" style={{ paddingBlockStart: 'var(--space-md)' }}>
              {more.failure && <ErrorView compact failure={more.failure} />}
              <Button variant="outlined" loading={more.busy} onClick={loadMore}>{t('loadMoreLedger')}</Button>
            </div>
          ) : <p className="t-body-small muted center" style={{ paddingBlockStart: 'var(--space-lg)' }}>{t('ledgerAllShown')}</p>}
        </div>
      ))}
    </Page>
  );
}
