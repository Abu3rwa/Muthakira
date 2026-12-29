import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { Link, Navigate, useNavigate, useParams, useSearchParams } from 'react-router-dom';
import { toFailure } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { Badge, Button, Card, ConfirmDialog, ContentText, EmptyView, ErrorView, Icon, IconButton, Loading, Notice, Page, Spinner, usePageTitle } from '../../ui/index.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { useSession } from '../auth/session.js';
import { clearProgress, createAttemptSync, getActivity, getFreeContent, isPaid, listActivities, listSubjects, loadProgress, saveProgress } from './activities.js';
import { FRAME_PERMISSIONS, listenToFrame, mergeTasks, prepareDocument } from './bridge.js';

const KINDS = {
  map: ['kindMap', 'public_outlined'], experiment: ['kindExperiment', 'science_outlined'], matching: ['kindMatching', 'extension_outlined'],
  fill_in: ['kindFillIn', 'edit_note_outlined'], other: ['kindOther', 'auto_awesome_outlined'],
};
const DIFFICULTY = { easy: 'difficultyEasy', medium: 'difficultyMedium', hard: 'difficultyHard' };

function useFacts(activity) {
  const { t, fmt } = useApp();
  const [kind, icon] = KINDS[activity.kind] ?? KINDS.other;
  const facts = [
    activity.subject?.name, t(kind),
    activity.minutes ? t('durationMinutes', { count: activity.minutes }) : null,
    DIFFICULTY[activity.difficulty] ? t(DIFFICULTY[activity.difficulty]) : null,
  ].filter(Boolean);
  const price = isPaid(activity) && activity.price_credits
    ? t('activityPrice', { credits: t('creditsCount', { count: activity.price_credits }), days: t('daysCount', { count: activity.duration_days ?? 0 }) })
    : null;
  return { facts: facts.join(' · '), icon, price, fmt };
}

const AccessBadge = ({ activity }) => {
  const { t } = useApp();
  return isPaid(activity)
    ? <Badge tone="credit" icon="lock_outline_rounded">{activity.price_credits ? t('creditsCount', { count: activity.price_credits }) : t('locked')}</Badge>
    : <Badge tone="success" icon="lock_open_rounded">{t('free')}</Badge>;
};

export function ActivityCard({ activity }) {
  const { facts, icon } = useFacts(activity);
  return (
    <Link className="card" to={`/activities/${activity.id}`}>
      <div className="row" style={{ alignItems: 'flex-start', gap: 'var(--space-sm)' }}>
        <span className="mark" style={{ width: 44, height: 44, borderRadius: 'var(--radius-input)' }}><Icon name={icon} size={24} /></span>
        <div className="grow stack gap-xxs">
          <ContentText as="h3" className="t-title-medium">{activity.title}</ContentText>
          <p className="t-body-small muted">{facts}</p>
          <div style={{ paddingBlockStart: 4 }}><AccessBadge activity={activity} /></div>
        </div>
      </div>
    </Link>
  );
}

export function ActivityListScreen() {
  const { t } = useApp();
  const { status } = useSession();
  const [search, setSearch] = useSearchParams();
  const subject = search.get('subject') ?? '';
  const subjects = useLoad((signal) => listSubjects({ signal }), [], 'activities.subjects');
  const list = useLoad((signal) => listActivities({ subject, signal }), [], `activities.list.${subject}`);
  const [more, setMore] = useState({ busy: false, failure: null });
  const signedOut = status !== 'signedIn';

  async function loadMore() {
    setMore({ busy: true, failure: null });
    try {
      const next = await listActivities({ subject, skip: list.data.skip + list.data.limit });
      const seen = new Set(list.data.items.map((item) => item.id));
      list.setData((old) => ({ ...next, items: [...old.items, ...next.items.filter((item) => !seen.has(item.id))] }));
      setMore({ busy: false, failure: null });
    } catch (error) {
      setMore({ busy: false, failure: toFailure(error) });
    }
  }
  const choose = (value) => setSearch(value ? { subject: value } : {}, { replace: true });
  const groups = subjects.data?.items ?? [];
  const chip = (value, label, count) => (
    <button key={value} type="button" className="chip t-label-large" aria-pressed={subject === value} onClick={() => choose(value)}>
      <span dir="auto">{label}</span>{count !== undefined && <span className="muted">{t('plainNumber', { count })}</span>}
    </button>
  );
  const hasMore = list.data && list.data.skip + list.data.limit < list.data.total;
  return (
    <Page title={t('activitiesTitle')} back={signedOut ? '/welcome' : '/home'}
      actions={signedOut ? <Button variant="text" to="/login" state={{ from: '/activities' }}>{t('signIn')}</Button> : null}>
      <div className="stack stretch gap-md">
        <p className="t-body-medium muted">{t('activitiesIntro')}</p>
        {groups.length > 1 && (
          <div className="chips" role="group" aria-label={t('subject')}>
            {chip('', t('allActivities'))}
            {groups.map((group) => chip(group.id ?? 'general', group.name ?? t('generalActivities'), group.count))}
          </div>
        )}
        {list.status === 'loading' && <Loading count={4} lines={2} />}
        {list.status === 'failed' && <ErrorView failure={list.failure} onRetry={list.reload} />}
        {list.status === 'ready' && (list.data.items.length === 0
          ? <EmptyView title={t('activitiesEmpty')} message={t('activitiesEmptyHint')} icon="extension_outlined" />
          : (
            <>
              <ul className="stack stretch gap-sm">{list.data.items.map((activity) => <li key={activity.id}><ActivityCard activity={activity} /></li>)}</ul>
              {more.failure && <ErrorView compact failure={more.failure} onRetry={loadMore} />}
              {hasMore && !more.failure && <Button variant="outlined" loading={more.busy} onClick={loadMore}>{t('loadMore')}</Button>}
            </>
          ))}
      </div>
    </Page>
  );
}

const GONE = ['WEB_ACTIVITY_NOT_AVAILABLE', 'SIMULATION_NOT_FOUND', 'VALIDATION_ERROR'];

export function ActivityDetailScreen() {
  const { t } = useApp();
  const { id } = useParams();
  const { status, user } = useSession();
  const { status: loading, data: activity, failure, reload } = useLoad((signal) => getActivity(id, { signal }), [id]);
  return (
    <Page title={t('activities')} back="/activities">
      {loading === 'loading' && <Loading count={1} lines={5} />}
      {loading === 'failed' && (GONE.includes(failure.code)
        ? <EmptyView title={t('activityNotFound')} message={t('activityNotFoundHint')} icon="explore_off_outlined"><Button wide={false} to="/activities">{t('allActivities')}</Button></EmptyView>
        : <ErrorView failure={failure} onRetry={reload} />)}
      {activity && <ActivityDetail activity={activity} signedIn={status === 'signedIn'} userId={user?.id} />}
    </Page>
  );
}

function ActivityDetail({ activity, signedIn, userId }) {
  const { t } = useApp();
  const { facts, icon, price } = useFacts(activity);
  const paid = isPaid(activity);
  const started = !paid && loadProgress(userId, activity.id).tasks.length > 0;
  return (
    <div className="stack stretch gap-md">
      <div className="row" style={{ gap: 'var(--space-md)', alignItems: 'flex-start' }}>
        <span className="mark" style={{ width: 56, height: 56, borderRadius: 'var(--radius-card)' }}><Icon name={icon} size={30} /></span>
        <div className="grow stack gap-xs" style={{ alignItems: 'flex-start' }}>
          <ContentText as="h2" className="t-headline-small">{activity.title}</ContentText>
          <p className="t-body-small muted">{facts}</p>
          <AccessBadge activity={activity} />
        </div>
      </div>
      {activity.instructions && (
        <Card><h3 className="t-title-small" style={{ paddingBlockEnd: 'var(--space-xs)' }}>{t('instructions')}</h3>
          <ContentText as="p" className="t-body-large" style={{ whiteSpace: 'pre-line' }}>{activity.instructions}</ContentText></Card>
      )}
      {activity.objectives?.length > 0 && (
        <Card><h3 className="t-title-small" style={{ paddingBlockEnd: 'var(--space-xs)' }}>{t('activityObjectives')}</h3>
          <ul className="stack gap-xs">{activity.objectives.map((objective) => (
            <li key={objective} className="row" style={{ alignItems: 'flex-start' }}><span style={{ color: 'var(--success)' }}><Icon name="check_circle_outline_rounded" size={20} /></span><ContentText className="t-body-medium grow">{objective}</ContentText></li>
          ))}</ul></Card>
      )}
      {paid ? <PaidPanel activity={activity} signedIn={signedIn} price={price} /> : activity.preview_available === false ? <Notice tone="warning">{t('errorWebActivityNotAvailable')}</Notice> : (
        <div className="stack stretch gap-xs">
          <Button icon="play_arrow_rounded" to={`/activities/${activity.id}/play`}>{started ? t('continueLabel') : t('startActivity')}</Button>
          <p className="t-body-small muted center">{t(signedIn ? 'progressInAccount' : 'progressOnDevice')}</p>
        </div>
      )}
    </div>
  );
}

/** Phase 6 replaces the signed-in half with unlocking by credits. */
function PaidPanel({ activity, signedIn, price }) {
  const { t } = useApp();
  return (
    <Card className="stack stretch gap-sm">
      {price && <p className="t-title-medium">{price}</p>}
      <p className="t-body-medium muted">{t(signedIn ? 'paidActivityOnPhone' : 'paidActivityBody')}</p>
      {!signedIn && (
        <>
          <Button icon="lock_open_rounded" to="/login" state={{ from: `/activities/${activity.id}` }}>{t('signInToOpen')}</Button>
          <Button variant="outlined" to="/signup" state={{ from: `/activities/${activity.id}` }}>{t('signUp')}</Button>
        </>
      )}
    </Card>
  );
}

export function ActivityPlayScreen() {
  const { t } = useApp();
  const { id } = useParams();
  const navigate = useNavigate();
  const { status, user } = useSession();
  const userId = status === 'signedIn' ? user?.id : undefined;
  const { status: loading, data, failure, reload } = useLoad(async (signal) => {
    const [activity, content] = await Promise.all([getActivity(id, { signal }), getFreeContent(id, { signal })]);
    return { activity, content };
  }, [id]);
  usePageTitle(data?.activity.title);

  const frame = useRef(null);
  const progress = useRef(null);
  const [run, setRun] = useState(0);
  const [asking, setAsking] = useState(false);
  const page = useMemo(() => {
    if (!data) return null;
    progress.current = loadProgress(userId, id);
    return prepareDocument(data.content.html, progress.current.storage);
    // A new run rebuilds the page from cleared progress.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [data, id, userId, run]);

  useEffect(() => {
    if (!page) return undefined;
    const sync = userId ? createAttemptSync(id) : null;
    const keep = (patch) => {
      progress.current = { ...progress.current, ...patch };
      saveProgress(userId, id, progress.current);
    };
    const stop = listenToFrame(() => frame.current, {
      onTask: (task) => { keep({ tasks: mergeTasks(progress.current.tasks, task) }); sync?.add(task); },
      onStorage: (all) => keep({ storage: all }),
      onComplete: (tasks) => { if (tasks) keep({ tasks: mergeTasks(progress.current.tasks, tasks) }); void sync?.complete(tasks); },
    });
    const leaving = () => { if (document.visibilityState === 'hidden') void sync?.flush(); };
    document.addEventListener('visibilitychange', leaving);
    return () => {
      stop();
      document.removeEventListener('visibilitychange', leaving);
      void sync?.flush();
    };
  }, [page, id, userId]);

  const exit = useCallback(() => {
    if (window.history.state?.idx > 0) navigate(-1);
    else navigate(`/activities/${id}`, { replace: true });
  }, [navigate, id]);
  const restart = () => {
    clearProgress(userId, id);
    setAsking(false);
    setRun((value) => value + 1);
  };

  if (failure?.code === 'ACTIVITY_LOGIN_REQUIRED') return <Navigate to={`/activities/${id}`} replace />;
  return (
    <main id="content" className="player">
      <header className="app-bar has-back">
        <IconButton icon="close_rounded" label={t('exitActivity')} onClick={exit} />
        <h1 className="t-title-small player-title" dir="auto">{data?.activity.title ?? t('activities')}</h1>
        {page && <IconButton icon="replay_rounded" label={t('restartActivity')} onClick={() => setAsking(true)} />}
      </header>
      {loading === 'loading' && <div className="player-wait"><Spinner large /><p className="t-title-medium" role="status">{t('openingActivity')}</p><p className="t-body-small muted">{t('serverWakingHint')}</p></div>}
      {loading === 'failed' && <div className="player-wait"><ErrorView failure={failure} onRetry={reload} /></div>}
      {page && <iframe key={run} ref={frame} title={data.activity.title} srcDoc={page} sandbox={FRAME_PERMISSIONS} allow="autoplay; fullscreen" referrerPolicy="no-referrer" />}
      {asking && <ConfirmDialog title={t('restartConfirmTitle')} body={t('restartConfirmBody')} confirm={t('restartActivity')} onConfirm={restart} onClose={() => setAsking(false)} />}
    </main>
  );
}
