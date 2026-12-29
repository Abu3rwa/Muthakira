import { useNavigate } from 'react-router-dom';
import { useApp } from '../../core/l10n.js';
import { useLoad } from '../../ui/useLoad.js';
import { Button, Chevron, EmptyView, ErrorView, Icon, IconButton, Loading, Page, SectionHeader, Spinner } from '../../ui/index.jsx';
import { listActivities } from '../activities/activities.js';
import { ActivityCard } from '../activities/ActivityScreens.jsx';
import { useSession } from '../auth/session.js';
import { ExamCard } from '../exams/ExamCard.jsx';
import { listExams } from '../exams/exams.js';
import { classLabel, streamLabel } from '../profile/AccountScreens.jsx';
import { refreshWallet, useWallet } from '../wallet/wallet.js';

export function HomeScreen() {
  const { t } = useApp();
  const { user, profile } = useSession();
  const navigate = useNavigate();
  const papers = useLoad((signal) => listExams({ limit: 6, signal }), [], 'home.papers');
  const activities = useLoad((signal) => listActivities({ subject: '', signal }), [], 'home.activities');
  const context = [classLabel(t, profile?.class_level), streamLabel(t, profile?.stream)].filter(Boolean).join(' · ');
  return (
    <Page title={t('appName')} actions={<IconButton icon="settings_outlined" label={t('settingsTitle')} onClick={() => navigate('/settings')} />}>
      <div className="stack stretch gap-md">
        <div><h2 className="t-headline-small">{t('greeting', { name: user?.name || t('appName') })}</h2>{context && <p className="t-body-small muted">{context}</p>}</div>
        <HomeBalance />
        <div className="stack stretch gap-xs">
          <Button icon="menu_book_rounded" to="/exams">{t('browseExams')}</Button>
          <Shortcut icon="edit_note_rounded" label={t('practiceTitle')} to="/practice" />
          <Shortcut icon="receipt_long_outlined" label={t('paymentsTitle')} to="/payments" />
        </div>
        <Shelf title={t('newPapers')} to="/exams" list={papers} empty={<EmptyView title={t('noExams')} message={t('noExamsHint')} />} render={(exam) => <ExamCard exam={exam} />} />
        <Shelf title={t('activitiesTitle')} to="/activities" list={activities} limit={3} empty={<EmptyView title={t('activitiesEmpty')} message={t('activitiesEmptyHint')} icon="extension_outlined" />} render={(activity) => <ActivityCard activity={activity} />} />
      </div>
    </Page>
  );
}

function Shelf({ title, to, list, limit, empty, render }) {
  const { t } = useApp();
  return (
    <section>
      <SectionHeader title={title} action={<Button variant="text" to={to}>{t('seeAll')}</Button>} />
      {list.status === 'loading' && <Loading count={2} lines={2} />}
      {list.status === 'failed' && <ErrorView compact failure={list.failure} onRetry={list.reload} />}
      {list.data && (list.data.items.length === 0 ? empty : <ul className="stack stretch gap-sm">{list.data.items.slice(0, limit).map((item) => <li key={item.id}>{render(item)}</li>)}</ul>)}
    </section>
  );
}

const Shortcut = ({ icon, label, to }) => (
  <Button variant="outlined" className="shortcut" to={to}><span className="row" style={{ gap: 'var(--space-sm)' }}><span style={{ color: 'var(--primary)' }}><Icon name={icon} size={22} /></span><span className="grow">{label}</span><span className="muted"><Chevron /></span></span></Button>
);

function HomeBalance() {
  const { t, fmt } = useApp();
  const { state, snapshot, refreshing } = useWallet();
  return (
    <div className="card pad primary home-balance">
      <div className="row"><span className="t-label-large grow">{t('balanceShort')}</span>{refreshing && <Spinner />}<Button variant="text" icon="add_rounded" iconSize={18} to="/packages">{t('addCredit')}</Button></div>
      <span className="credit-bar" />
      {state === 'error'
        ? <div className="row"><span className="t-body-medium grow">{t('walletUnavailable')}</span><Button variant="text" onClick={refreshWallet}>{t('retry')}</Button></div>
        : <><p className="t-display-small" style={{ fontWeight: 700 }}>{snapshot ? fmt.integer(snapshot.available) : '—'}</p>{snapshot?.next_expiry_at && <p className="t-body-small">{t('nextExpiry')}: {fmt.date(snapshot.next_expiry_at)}</p>}</>}
    </div>
  );
}
