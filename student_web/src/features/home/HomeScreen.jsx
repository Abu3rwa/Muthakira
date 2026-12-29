import { useState } from 'react';
import { Link } from 'react-router-dom';
import { useApp } from '../../core/l10n.js';
import { markSeen, seen } from '../../core/prefs.js';
import { Button, ContentText, EmptyView, ErrorView, Icon, Spinner } from '../../ui/index.jsx';
import { Enter, Flourish, LibraryPage, Stars } from '../../ui/manuscript.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { useSession } from '../auth/session.js';
import { listExams } from '../exams/exams.js';
import { classLabel, streamLabel } from '../profile/labels.js';
import { ShelfBook, StaleLine } from '../subjects/SubjectsScreen.jsx';
import { useLibrary } from '../subjects/library.js';
import { refreshWallet, useWallet } from '../wallet/wallet.js';
import { loadProgress, timeAgo } from './progress.js';

const MOTTOS = ['homeMottoA', 'homeMottoB', 'homeMottoC'];
const dayOfYear = (now) => Math.floor((now - new Date(now.getFullYear(), 0, 1)) / 86_400_000);

export function HomeScreen() {
  const { t } = useApp();
  const { user, profile } = useSession();
  const papers = useLoad((signal) => listExams({ limit: 4, signal }), [], 'home.papers');
  // Read again on every visit: the student may just have answered something.
  const progress = useLoad((signal) => loadProgress({ signal }), []);
  const about = [classLabel(t, profile?.class_level), streamLabel(t, profile?.stream)].filter(Boolean).join(' · ');
  const motto = t(MOTTOS[dayOfYear(new Date()) % MOTTOS.length]);
  return (
    <LibraryPage menu name={t('homeTitle')} actions={<BalanceChip />} className="flush home">
      <div style={{ paddingInline: 16 }}>
        <Enter name="greeting"><Greeting name={user?.name} streak={progress.data?.streak ?? 0} about={about || motto} /></Enter>
        <Enter name="resume" delay={60}>{progress.status === 'loading' ? <ResumeFrame /> : <ResumeCard resume={progress.data?.resume} motto={motto} />}</Enter>
      </div>
      <Enter name="actions" delay={120}><Actions /></Enter>
      <Enter name="shelf" delay={180}><SubjectShelf /></Enter>
      <Enter name="papers" delay={240} style={{ padding: '6px 16px 0' }}><PaperList list={papers} /></Enter>
    </LibraryPage>
  );
}

function BalanceChip() {
  const { t, fmt } = useApp();
  const { state, snapshot } = useWallet();
  const failed = state === 'error';
  const balance = snapshot && !failed ? fmt.integer(snapshot.available) : null;
  const inner = (sign) => <span><span className="gold-deep"><Icon name="monetization_on_outlined" size={16} /></span>{failed ? '—' : balance ?? <Spinner />}{sign}</span>;
  if (failed) return <button type="button" className="balance-chip" aria-label={`${t('walletUnavailable')} ${t('retry')}`} onClick={refreshWallet}>{inner(<Icon name="refresh_rounded" size={18} />)}</button>;
  return <Link className="balance-chip" to="/packages" aria-label={balance ? t('homeBalanceSemantics', { balance }) : t('homeTopUp')}>{inner(<span className="plus"><Icon name="add_rounded" size={15} /></span>)}</Link>;
}

function Greeting({ name, streak, about }) {
  const { t } = useApp();
  const first = name?.trim().split(/\s+/)[0];
  return (
    <div className="greeting">
      <h2>{first ? t(new Date().getHours() < 12 ? 'homeGreetingMorning' : 'homeGreetingEvening', { name: first }) : t('homeTitle')}</h2>
      <Flourish />
      <p>{streak > 0 && <span className="gold"><Icon name="local_fire_department_rounded" size={15} /></span>}<span>{[streak > 0 && t('homeStreak', { count: streak }), about].filter(Boolean).join(' · ')}</span></p>
    </div>
  );
}

const ResumeFrame = ({ to, children, ...rest }) => (
  <div className="resume-shadow" {...rest}>{to ? <Link className="resume" to={to}><Stars size={170} />{children}</Link> : <div className="resume"><Stars size={170} /></div>}</div>
);
const GoldButton = ({ children }) => <span className="gold-btn">{children}<Icon name="arrow_forward_rounded" size={18} /></span>;

function ResumeCard({ resume, motto }) {
  const { t, fmt } = useApp();
  if (!resume) {
    return (
      <ResumeFrame to="/practice">
        <span className="top"><span>{t('homeStartLabel')}</span></span>
        <h3>{t('homeStartTitle')}</h3>
        <p className="meta">{motto}</p>
        <span className="foot"><GoldButton>{t('homeStartCta')}</GoldButton></span>
      </ResumeFrame>
    );
  }
  const segments = Math.min(resume.total, 20);
  const next = segments ? Math.min(segments - 1, Math.floor((resume.answered / resume.total) * segments)) : 0;
  const answered = fmt.integer(resume.answered);
  const progress = t('homeResumeProgress', { answered, total: fmt.integer(resume.total) });
  return (
    <ResumeFrame to={`/practice/session/${resume.attemptId}`}>
      <span className="top"><span>{t('homeResumeLabel')}</span>{resume.at && <span>{timeAgo(t, resume.at)}</span>}</span>
      <h3 dir="auto">{resume.subject}</h3>
      <p className="meta">{[`${resume.session} ${fmt.shape(String(resume.year))}`, classLabel(t, resume.classLevel)].filter(Boolean).join(' · ')}</p>
      {segments > 0 && <span className="segments" aria-hidden="true">{Array.from({ length: segments }, (_, index) => <span key={index} className={index < next ? 'done' : index === next ? 'next' : ''} style={index < next ? { animationDelay: `${(index * 300) / segments}ms` } : undefined} />)}</span>}
      <span className="foot"><span>{progress.startsWith(answered) ? <><b>{answered}</b>{progress.slice(answered.length)}</> : progress}</span><GoldButton>{t('homeResumeCta')}</GoldButton></span>
    </ResumeFrame>
  );
}

function Actions() {
  const { t } = useApp();
  const [fresh] = useState(() => !seen('home.activities'));
  const actions = [
    { to: '/activities', icon: 'extension_outlined', label: t('activitiesTitle'), dot: fresh },
    { to: '/practice/adaptive', icon: 'track_changes_rounded', label: t('homeActionAdaptive') },
    { to: '/practice/materials', icon: 'sticky_note_2_outlined', label: t('homeActionMaterials') },
    { to: '/exams', icon: 'inventory_2_outlined', label: t('homeActionExamBank') },
  ];
  return (
    <div className="home-actions">
      {actions.map((action) => (
        <Link key={action.to} className="home-action" to={action.to} onClick={action.dot ? () => markSeen('home.activities') : undefined}>
          <span className="circle"><Icon name={action.icon} size={22} />{action.dot && <span className="new-dot" role="img" aria-label={t('homeNewBadge')} />}</span>
          <span className="name">{action.label}</span>
        </Link>
      ))}
    </div>
  );
}

const Head = ({ title, to }) => {
  const { t } = useApp();
  return <div className="home-head"><h2>{title}</h2><Link to={to} aria-label={`${t('seeAll')}: ${title}`}>{t('seeAll')}</Link></div>;
};

function SubjectShelf() {
  const { t } = useApp();
  const { books, checking, failure, refresh } = useLibrary();
  return (
    <section style={{ paddingBlockStart: 16 }}>
      <div style={{ paddingInlineStart: 16, paddingInlineEnd: 4 }}><Head title={t('shelfTitle')} to="/subjects" /></div>
      {failure && <div style={{ paddingInline: 16 }}>{books?.length ? <StaleLine failure={failure} busy={checking} onRetry={refresh} /> : <ErrorView compact failure={failure} onRetry={refresh} />}</div>}
      {books?.length ? <div className="book-row">{books.map((book) => <ShelfBook key={book.id} book={book} />)}</div>
        : checking ? <div style={{ height: 140, display: 'grid', placeItems: 'center' }}><Spinner large label={t('loading')} /></div>
          : !failure && <p className="t-body-small muted" style={{ paddingInline: 16 }}>{t('subjectsEmpty')} <Button variant="text" to="/subjects">{t('subjectsTitle')}</Button></p>}
    </section>
  );
}

function PaperList({ list }) {
  const { t, fmt } = useApp();
  return (
    <section>
      <Head title={t('newPapers')} to="/exams" />
      {list.status === 'loading' && <div role="status" aria-label={t('loading')}>{[0, 1, 2].map((key) => <div key={key} className="row" style={{ gap: 12, paddingBlock: 12 }}><div className="skeleton" style={{ width: 44, height: 22 }} /><div className="grow stack gap-xs"><div className="skeleton" style={{ height: 14 }} /><div className="skeleton" style={{ width: 120, height: 10 }} /></div></div>)}</div>}
      {list.status === 'failed' && <ErrorView compact failure={list.failure} onRetry={list.reload} />}
      {list.data?.items.length === 0 && <EmptyView title={t('noExams')} message={t('noExamsHint')} icon="menu_book_outlined" />}
      {list.data?.items.length > 0 && (
        <ul className="paper-rows">
          {list.data.items.map((exam) => (
            <li key={exam.id}>
              <Link className="paper-row" to={`/exams/${exam.id}`}>
                <span className="year">{fmt.shape(String(exam.exam_year))}</span>
                <span className="grow"><ContentText className="name follow">{exam.subject}</ContentText><span className="m-meta one-line" style={{ display: 'block' }}>{t('homePaperMeta', { session: exam.session, count: exam.question_count })}</span></span>
                {exam.is_free ? <span className="price free">{t('free')}</span> : <span className="price"><Icon name="monetization_on_outlined" size={14} /><span aria-hidden="true">{fmt.integer(exam.unlock_cost ?? 0)}</span><span className="sr-only">{t('creditsCount', { count: exam.unlock_cost ?? 0 })}</span></span>}
              </Link>
            </li>
          ))}
        </ul>
      )}
    </section>
  );
}
