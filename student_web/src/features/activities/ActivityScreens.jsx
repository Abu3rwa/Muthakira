import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { Navigate, useNavigate, useParams, useSearchParams } from 'react-router-dom';
import { toFailure } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { Button, Card, ConfirmDialog, ContentText, EmptyView, ErrorView, Icon, IconButton, Loading, Notice, Page, SelectField, Sheet, Spinner, usePageTitle } from '../../ui/index.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { useSession } from '../auth/session.js';
import { clearProgress, createAttemptSync, getActivity, getFreeContent, isPaid, listActivities, listSubjects, loadProgress, saveProgress } from './activities.js';
import { AccessBadge, ActivityCard, useFacts } from './ActivityCard.jsx';
import { FRAME_PERMISSIONS, listenToFrame, mergeTasks, prepareDocument } from './bridge.js';

export function ActivityListScreen() {
  const { t, fmt } = useApp();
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
  const hasMore = list.data && list.data.skip + list.data.limit < list.data.total;
  return (
    <Page title={t('activitiesTitle')} back={signedOut ? '/welcome' : '/home'}
      actions={(
        <>
          {signedOut && <Button variant="text" to="/login" state={{ from: '/activities' }}>{t('signIn')}</Button>}
          <IconButton icon="refresh_rounded" label={t('activitiesRefresh')} disabled={list.status === 'loading'} onClick={() => { subjects.reload(); list.reload(); }} />
        </>
      )}>
      <div className="stack stretch gap-md">
        {groups.length > 1 && <SelectField label={t('subject')} icon="menu_book_outlined" value={subject} noneLabel={t('allActivities')} onChange={choose} options={groups.map((group) => ({ value: group.id ?? 'general', label: group.name ?? t('activitiesGeneral') }))} />}
        {list.status === 'loading' && <Loading count={4} lines={2} />}
        {list.status === 'failed' && <ErrorView failure={list.failure} onRetry={list.reload} />}
        {list.status === 'ready' && (list.data.items.length === 0
          ? <EmptyView title={t('activitiesEmpty')} message={t(subject ? 'activitiesSubjectEmptyHint' : 'activitiesEmptyHint')} icon="widgets_outlined" />
          : (
            <>
              <ul className="stack stretch gap-xs">{list.data.items.map((activity) => <li key={activity.id}><ActivityCard activity={activity} /></li>)}</ul>
              <p className="t-body-small muted center">{t('activitiesLoaded', { loaded: fmt.integer(list.data.items.length), total: fmt.integer(list.data.total) })}</p>
              {more.failure && <ErrorView compact failure={more.failure} onRetry={loadMore} />}
              {hasMore && !more.failure && <div className="center"><Button variant="outlined" wide={false} icon="expand_more_rounded" loading={more.busy} onClick={loadMore}>{t('activitiesLoadMore')}</Button></div>}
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
  const [shown, setShown] = useState(false);
  const [slow, setSlow] = useState(false);
  const [summary, setSummary] = useState(null);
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
      onComplete: (tasks) => {
        if (tasks) keep({ tasks: mergeTasks(progress.current.tasks, tasks) });
        void sync?.complete(tasks);
        setSummary(summaryOf(progress.current.tasks));
      },
    });
    const leaving = () => { if (document.visibilityState === 'hidden') void sync?.flush(); };
    document.addEventListener('visibilitychange', leaving);
    return () => {
      stop();
      document.removeEventListener('visibilitychange', leaving);
      void sync?.flush();
    };
  }, [page, id, userId]);

  // The page covers itself until it is drawn; a slow one offers to load again.
  useEffect(() => {
    if (!page || shown) return undefined;
    const timer = setTimeout(() => setSlow(true), 12_000);
    return () => clearTimeout(timer);
  }, [page, shown, run]);

  const exit = useCallback(() => {
    if (window.history.state?.idx > 0) navigate(-1);
    else navigate(`/activities/${id}`, { replace: true });
  }, [navigate, id]);
  const again = () => { setShown(false); setSlow(false); setRun((value) => value + 1); };
  const restart = () => {
    clearProgress(userId, id);
    setAsking(false);
    setSummary(null);
    again();
  };

  if (failure?.code === 'ACTIVITY_LOGIN_REQUIRED') return <Navigate to={`/activities/${id}`} replace />;
  return (
    <main id="content" className="player">
      <header className="app-bar has-back">
        <IconButton icon="arrow_back_rounded" label={t('exitActivity')} onClick={exit} />
        <h1 className="t-title-large player-title follow" dir="auto">{data?.activity.title ?? t('activities')}</h1>
        {page && <IconButton icon="restart_alt_rounded" label={t('restartActivity')} onClick={() => setAsking(true)} />}
      </header>
      {loading === 'loading' && <div className="player-wait"><Spinner large /><p className="t-title-medium" role="status">{t('openingActivity')}</p><p className="t-body-small muted">{t('serverWakingHint')}</p></div>}
      {loading === 'failed' && <div className="player-wait"><ErrorView failure={failure} onRetry={reload} /></div>}
      {page && (
        <div className="player-stage">
          <iframe key={run} ref={frame} title={data.activity.title} srcDoc={page} sandbox={FRAME_PERMISSIONS} allow="autoplay; fullscreen" referrerPolicy="no-referrer" onLoad={() => setShown(true)} />
          {!shown && (
            <div className="player-wait player-cover">
              <Spinner large /><p role="status">{t('activityLoading')}</p>
              {slow && <><p className="t-body-small muted">{t('activitySlowLoad')}</p><Button variant="text" icon="refresh_rounded" onClick={again}>{t('activityReload')}</Button></>}
            </div>
          )}
        </div>
      )}
      {summary && <SummarySheet summary={summary} onAgain={restart} onClose={exit} onDismiss={() => setSummary(null)} />}
      {asking && <ConfirmDialog title={t('restartConfirmTitle')} body={t('restartConfirmBody')} confirm={t('restartActivity')} onConfirm={restart} onClose={() => setAsking(false)} />}
    </main>
  );
}

/** The same counting as the phone app and the server. */
const summaryOf = (tasks) => ({
  total: tasks.length,
  first: tasks.filter((task) => task.status === 'correct' && task.attempts <= 1).length,
  review: tasks.filter((task) => task.status !== 'correct').length,
  hints: tasks.reduce((sum, task) => sum + (task.hints ?? 0), 0),
  reveals: tasks.reduce((sum, task) => sum + (task.reveals ?? 0), 0),
});

function SummarySheet({ summary, onAgain, onClose, onDismiss }) {
  const { t, fmt } = useApp();
  const row = (icon, key, count) => <li className="row t-body-medium" style={{ paddingBlock: 4 }}><span className="muted"><Icon name={icon} size={18} /></span><span className="grow">{t(key, { count: fmt.integer(count) })}</span></li>;
  return (
    <Sheet title={t('activityFinishedTitle')} onClose={onDismiss}>
      <ul>
        {row('checklist_rounded', 'activitySummaryTotal', summary.total)}
        {row('check_circle_outline_filled', 'activitySummaryFirstTry', summary.first)}
        {row('flag_outlined', 'activitySummaryReview', summary.review)}
        {row('lightbulb_outlined', 'activitySummaryHints', summary.hints)}
        {row('visibility_outlined', 'activitySummaryReveals', summary.reveals)}
      </ul>
      <div className="stack stretch gap-xs" style={{ paddingBlockStart: 16 }}>
        <Button icon="refresh_rounded" onClick={onAgain}>{t('activityTryAgain')}</Button>
        <Button variant="outlined" onClick={onClose}>{t('activityClose')}</Button>
      </div>
    </Sheet>
  );
}
