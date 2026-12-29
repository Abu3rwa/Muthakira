import { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { failureMessage, toFailure } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { setLastAttempt } from '../../core/prefs.js';
import { Button, Card, Chevron, EmptyView, ErrorView, Icon, Loading, Notice, Page, Spinner, snack } from '../../ui/index.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { useSession } from '../auth/session.js';
import { ExamCard } from '../exams/ExamCard.jsx';
import { listExams } from '../exams/exams.js';
import { classLabel } from '../profile/labels.js';
import { loadOpenAttempts, loadOpenPapers, startAttempt } from './practice.js';

const PAGE = 8;

const Entry = ({ to, icon, title, body }) => (
  <Link className="card row" to={to} style={{ display: 'flex', gap: 'var(--space-sm)' }}>
    <span style={{ color: 'var(--primary)' }}><Icon name={icon} /></span>
    <span className="grow"><span className="t-title-small" style={{ display: 'block' }}>{title}</span><span className="t-body-small muted">{body}</span></span>
    <span style={{ color: 'var(--primary)' }}><Chevron /></span>
  </Link>
);

const NoPapers = () => {
  const { t } = useApp();
  return <EmptyView title={t('emptyPractice')} message={t('emptyPracticeHint')} icon="edit_note_rounded"><Button wide={false} icon="menu_book_rounded" to="/exams">{t('browseExams')}</Button></EmptyView>;
};

export function PracticeHubScreen() {
  const { t } = useApp();
  const { data, failure, reload } = useLoad((signal) => loadOpenPapers({ signal }), []);
  const open = useLoad((signal) => loadOpenAttempts({ signal }), []);
  const [shown, setShown] = useState(PAGE);
  return (
    <Page title={t('practiceTitle')}>
      <div className="stack stretch gap-md">
        {data?.failed > 0 && <Notice>{t('partialPapersFailed', { count: data.failed })} <Button variant="text" onClick={reload}>{t('retry')}</Button></Notice>}
        <div className="stack stretch gap-xs">
          {open.data?.map(({ id, subject: name }) => <Link key={id} className="card primary row continue-card" to={`/practice/session/${id}`}><Icon name="play_circle_outline_rounded" /><span className="grow"><span className="t-title-small" style={{ display: 'block' }}>{t('continueLabel')}</span><span className="t-body-small">{t('continueBody', { paper: name })}</span></span><Chevron /></Link>)}
          <Entry to="/subjects" icon="library_books_outlined" title={t('subjectsTitle')} body={t('subjectsEntryHint')} />
          <Entry to="/practice/adaptive" icon="insights_outlined" title={t('adaptivePractice')} body={t('adaptiveEntryHint')} />
          <Entry to="/practice/materials" icon="auto_awesome_mosaic_outlined" title={t('myMaterials')} body={t('materialsEntryHint')} />
        </div>
        {!data && !failure && <Loading count={2} lines={3} />}
        {failure && <ErrorView failure={failure} onRetry={reload} />}
        {data && data.papers.length === 0 && data.failed === 0 && <NoPapers />}
        {data?.papers.length > 0 && (
          <section className="stack stretch gap-sm">
            <h2 className="t-title-medium">{t('yourOpenPapers')}</h2>
            <ul className="stack stretch gap-sm">{data.papers.slice(0, shown).map((exam) => <li key={exam.id}><ExamCard exam={exam} /></li>)}</ul>
            {data.papers.length > shown && <Button variant="outlined" onClick={() => setShown(shown + PAGE)}>{t('showMore')}</Button>}
          </section>
        )}
      </div>
    </Page>
  );
}

/** The server picks every question; the student only picks a paper. */
export function AdaptiveSetupScreen() {
  const { t } = useApp();
  const { profile } = useSession();
  const navigate = useNavigate();
  const { data, failure, reload } = useLoad((signal) => listExams({ limit: 100, signal }), [], 'practice.adaptive');
  const [subject, setSubject] = useState(null);
  const [starting, setStarting] = useState(null);
  const papers = (data?.items ?? []).filter((exam) => exam.practice_enabled);
  const subjects = [...new Set(papers.map((exam) => exam.subject))];
  async function start(exam) {
    if (starting) return;
    setStarting(exam.id);
    try {
      const attempt = await startAttempt(exam.id);
      setLastAttempt(exam.id, attempt.id);
      navigate(`/practice/adaptive/${attempt.id}`);
    } catch (error) {
      snack(failureMessage(t, toFailure(error)));
      setStarting(null);
    }
  }
  return (
    <Page title={t('adaptivePractice')} back="/practice">
      {failure && <ErrorView failure={failure} onRetry={reload} />}
      {!data && !failure && <Loading count={3} lines={3} />}
      {data && papers.length === 0 && <NoPapers />}
      {papers.length > 0 && (
        <div className="stack stretch gap-md">
          <Card className="stack stretch gap-xs">
            <p className="t-title-small">{t('adaptiveClassContext', { className: classLabel(t, profile?.class_level) ?? '—' })}</p>
            {['adaptiveEntryHint', 'adaptiveNoControls', 'adaptiveFreeNote'].map((key) => <p key={key} className="t-body-small muted">{t(key)}</p>)}
          </Card>
          <section className="stack stretch gap-sm">
            <h2 className="t-title-medium">{t('adaptivePickPaper')}</h2>
            <div className="row wrap">{[null, ...subjects].map((name) => <button key={name ?? ''} type="button" className="chip t-label-large" aria-pressed={subject === name} onClick={() => setSubject(name)}><bdi>{name ?? t('all')}</bdi></button>)}</div>
            <ul className="stack stretch gap-sm">{papers.filter((exam) => !subject || exam.subject === subject).map((exam) => <li key={exam.id}><ExamCard exam={exam} onOpen={() => start(exam)} trailing={starting === exam.id && <Spinner />} /></li>)}</ul>
          </section>
        </div>
      )}
    </Page>
  );
}
