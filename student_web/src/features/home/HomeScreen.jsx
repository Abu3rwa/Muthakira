import { useApp } from '../../core/l10n.js';
import { useLoad } from '../../ui/useLoad.js';
import { Button, EmptyView, ErrorView, IconButton, Loading, Page, SectionHeader } from '../../ui/index.jsx';
import { listActivities } from '../activities/activities.js';
import { ActivityCard } from '../activities/ActivityScreens.jsx';
import { useSession } from '../auth/session.js';
import { classLabel, streamLabel } from '../profile/AccountScreens.jsx';
import { useNavigate } from 'react-router-dom';

export function HomeScreen() {
  const { t } = useApp();
  const { user, profile } = useSession();
  const navigate = useNavigate();
  const activities = useLoad((signal) => listActivities({ subject: '', signal }), []);
  const context = [classLabel(t, profile?.class_level), streamLabel(t, profile?.stream)].filter(Boolean).join(' · ');
  return (
    <Page title={t('appName')} actions={<IconButton icon="settings_outlined" label={t('settingsTitle')} onClick={() => navigate('/settings')} />}>
      <div className="stack stretch gap-md">
        <div><h2 className="t-headline-small">{t('greeting', { name: user?.name || t('appName') })}</h2>{context && <p className="t-body-small muted">{context}</p>}</div>
        <section>
          <SectionHeader title={t('activitiesTitle')} action={<Button variant="text" to="/activities">{t('seeAll')}</Button>} />
          {activities.status === 'loading' && <Loading count={2} lines={2} />}
          {activities.status === 'failed' && <ErrorView compact failure={activities.failure} onRetry={activities.reload} />}
          {activities.data && (activities.data.items.length === 0
            ? <EmptyView title={t('activitiesEmpty')} message={t('activitiesEmptyHint')} icon="extension_outlined" />
            : <ul className="stack stretch gap-sm">{activities.data.items.slice(0, 3).map((activity) => <li key={activity.id}><ActivityCard activity={activity} /></li>)}</ul>)}
        </section>
      </div>
    </Page>
  );
}
