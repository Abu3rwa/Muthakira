import { useEffect, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { AppFailure, failureMessage, toFailure } from '../../core/errors.js';
import { useApp } from '../../core/l10n.js';
import { setLastAttempt } from '../../core/prefs.js';
import { Button, Card, Checkbox, EmptyView, ErrorView, Icon, IconButton, Loading, Notice, Page, TextField, snack } from '../../ui/index.jsx';
import { useLoad } from '../../ui/useLoad.js';
import { useSession } from '../auth/session.js';
import { loadCatalogue } from '../exams/exams.js';
import { startAttempt } from '../practice/practice.js';
import { sizeLabel } from '../payments/payments.js';
import { useBlobUrl } from '../payments/ReceiptViewer.jsx';
import { refreshWallet } from '../wallet/wallet.js';
import { COUNTS, MIN_TEXT, MaterialProblem, addFile, addText, generate, generationOffer, getGeneration, gradeOf, isPasted, listMaterials, loadMaterials, materialName, preparePhoto, prepareTextFile } from './materials.js';

const gradeText = (t, grade) => (['1', '2', '3'].includes(grade) ? t(`secondary${grade}`) : grade);
const LOOKS = {
  working: { tone: 'tone-info', ink: 'ink-info', icon: 'hourglass_top_rounded', chip: 'materialStatusWorking', title: 'generationProcessing', body: 'generationWorkingBody' },
  review: { tone: 'tone-warning', ink: 'ink-warning', icon: 'hourglass_top_rounded', chip: 'materialStatusReview', title: 'generationReviewStatus', body: 'generationReviewBody' },
  ready: { tone: 'tone-success', ink: 'ink-success', icon: 'check_circle_outline_rounded', chip: 'materialStatusReady', title: 'materialStatusReady', body: 'generationReadyNow' },
  failed: { tone: 'tone-danger', ink: 'ink-danger', icon: 'error_outline_filled', chip: 'materialStatusFailed', title: 'generationFailedStatus', body: 'generationFailedBody' },
  rejected: { tone: 'tone-danger', ink: 'ink-danger', icon: 'block_outlined', chip: 'materialStatusRejected', title: 'materialStatusRejected', body: 'generationRejectedBody' },
  unknown: { tone: 'tone-plain', ink: 'ink-plain', icon: 'help_outline_filled', chip: 'generationUnknown', title: 'generationUnknown', body: 'generationUnknownBody' },
};
const EXPLAINED = { AI_CONTENT_UNSAFE: 'generationUnsafe', AI_SOURCE_TOO_SHORT: 'errorAiSourceTooShort', AI_SOURCE_TOO_LONG: 'errorAiSourceTooLong', AI_INSUFFICIENT_SOURCE: 'errorAiInsufficientSource' };
const bodyOf = (job) => (job.status === 'failed' && EXPLAINED[job.errorCode]) || LOOKS[job.status].body;

/* ----------------------------------------------------------------- the list */

export function MaterialsScreen() {
  const { t } = useApp();
  const { data, failure, reload } = useLoad((signal) => loadMaterials({ signal }), []);
  return (
    <Page title={t('myMaterials')} back="/practice">
      <div className="stack stretch gap-lg">
        <div className="stack stretch gap-md"><p className="t-body-medium muted">{t('materialsEntryHint')}</p><Button icon="note_add_outlined" to="/practice/materials/add">{t('materialAdd')}</Button></div>
        {failure && <ErrorView failure={failure} onRetry={reload} />}
        {!data && !failure && <Loading count={2} lines={3} />}
        {data?.length === 0 && <EmptyView title={t('materialsEmpty')} message={t('materialsEmptyHint')} icon="library_books_outlined" />}
        {data?.length > 0 && <ul className="stack stretch gap-sm">{data.map((item) => <li key={item.material.id}><MaterialCard {...item} /></li>)}</ul>}
      </div>
    </Page>
  );
}

function MaterialCard({ material, job }) {
  const { t, fmt } = useApp();
  const look = job && LOOKS[job.status];
  const kind = t(material.kind === 'image' ? 'materialSourcePhoto' : isPasted(material) ? 'materialSourcePaste' : 'materialSourceFile');
  return (
    <Card className="stack stretch gap-xs">
      <div className="row" style={{ alignItems: 'flex-start', gap: 'var(--space-sm)' }}>
        <span style={{ color: 'var(--primary)' }}><Icon name={material.kind === 'image' ? 'image_outlined' : 'article_outlined'} /></span>
        <h2 dir="auto" className="t-title-medium grow two-lines">{materialName(material)}</h2>
        <span className={`status-chip t-label-small ${look?.tone ?? 'tone-plain'}`}>{t(look?.chip ?? 'materialNoGeneration')}</span>
      </div>
      <p className="t-body-small muted"><bdi>{material.subject}</bdi> · {gradeText(t, material.class_level)} · {kind}</p>
      <p className="t-label-small muted">{t('materialCreatedAt', { date: fmt.date(material.created_at) })}</p>
      {job?.status === 'failed' && <p className="t-body-small error-text">{t(bodyOf(job))}</p>}
      <div>
        {['working', 'review'].includes(job?.status)
          ? <Button variant="text" icon="hourglass_top_rounded" iconSize={18} to={`/practice/materials/generations/${job.id}`}>{t('generationStatusTitle')}</Button>
          : job?.status === 'ready' && job.examId
            ? <Button variant="tonal" wide={false} icon="menu_book_rounded" iconSize={18} to={`/exams/${job.examId}`}>{t('generationOpen')}</Button>
            : <Button variant="text" icon="auto_awesome_outlined" iconSize={18} to={`/practice/materials/${material.id}/generate`}>{t('materialGenerate')}</Button>}
      </div>
    </Card>
  );
}

/* ----------------------------------------------------------- adding material */

const SOURCES = [['paste', 'materialSourcePaste'], ['file', 'materialSourceFile'], ['photo', 'materialSourcePhoto']];

const Chips = ({ label, options, value, onChange }) => (
  <div className="row wrap" role="radiogroup" aria-label={label}>{options.map(([id, text]) => <button key={id} type="button" role="radio" className="chip t-label-large" aria-checked={value === id} onClick={() => onChange(id)}>{text}</button>)}</div>
);

export function AddMaterialScreen() {
  const { t, fmt, locale } = useApp();
  const navigate = useNavigate();
  const { profile } = useSession();
  const catalogue = useLoad((signal) => loadCatalogue({ signal }), [], 'exams.catalogue');
  const [grade, setGrade] = useState(() => gradeOf(profile?.class_level));
  const [subject, setSubject] = useState('');
  const [source, setSource] = useState('paste');
  const [text, setText] = useState('');
  const [files, setFiles] = useState({});
  const [errors, setErrors] = useState({});
  const [busy, setBusy] = useState(false);
  const file = files[source];
  const preview = useBlobUrl(source === 'photo' ? file?.blob : null);
  const clear = (name) => setErrors((old) => ({ ...old, [name]: null }));

  async function choose(picked) {
    if (!picked) return;
    clear('source');
    setBusy(true);
    try {
      const ready = await (source === 'photo' ? preparePhoto(picked) : prepareTextFile(picked));
      setFiles((old) => ({ ...old, [source]: ready }));
    } catch (error) {
      setErrors((old) => ({ ...old, source: t(error instanceof MaterialProblem ? error.textKey : 'errorMaterialFileMissing') }));
    }
    setBusy(false);
  }
  async function save() {
    const missing = source === 'paste' ? text.trim().length < MIN_TEXT && 'materialTooShort' : !file && 'materialNoFile';
    const next = { grade: grade ? null : t('materialGradeRequired'), subject: subject.trim() ? null : t('materialSubjectRequired'), source: missing ? t(missing) : null };
    setErrors(next);
    if (Object.values(next).some(Boolean)) return;
    setBusy(true);
    const meta = { classLevel: grade, subject: subject.trim(), language: locale };
    try {
      await (source === 'paste' ? addText(meta, text.trim()) : addFile(meta, file));
      snack(t('materialSaved'));
      if (window.history.state?.idx > 0) navigate(-1);
      else navigate('/practice/materials', { replace: true });
    } catch (error) {
      const failure = toFailure(error);
      if (failure.isOffline) setErrors({ source: t('materialDraftKept') });
      snack(failureMessage(t, failure));
      setBusy(false);
    }
  }
  return (
    <Page title={t('materialAdd')} back="/practice/materials">
      <div className="stack stretch gap-sm">
        <Card className="stack stretch gap-sm">
          <h2 className="t-title-medium">{t('classLevel')}</h2>
          <Chips label={t('classLevel')} options={['1', '2', '3'].map((id) => [id, gradeText(t, id)])} value={grade} onChange={(id) => { setGrade(id); clear('grade'); }} />
          {errors.grade && <p className="t-body-small error-text" role="alert">{errors.grade}</p>}
        </Card>
        <Card className="stack stretch gap-sm">
          <h2 className="t-title-medium">{t('subject')}</h2>
          <TextField label={t('subject')} hint={t('materialSubjectHint')} value={subject} maxLength={120} error={errors.subject} onChange={(value) => { setSubject(value); clear('subject'); }} />
          {catalogue.data?.subjects.length > 0 && <div className="row wrap">{catalogue.data.subjects.map((name) => <button key={name} type="button" className="chip t-label-large" onClick={() => { setSubject(name); clear('subject'); }}><bdi>{name}</bdi></button>)}</div>}
        </Card>
        <Card className="stack stretch gap-sm">
          <h2 className="t-title-medium">{t('materialSource')}</h2>
          <div className="row wrap"><Chips label={t('materialSource')} options={SOURCES.map(([id, key]) => [id, t(key)])} value={source} onChange={(id) => { setSource(id); clear('source'); }} /><button type="button" className="chip t-label-large" disabled>PDF</button></div>
          <p className="row t-body-small muted" style={{ alignItems: 'flex-start' }}><Icon name="info_outline_rounded" size={18} /><span className="grow">{t('materialPdfDisabled')}</span></p>
          {source === 'paste'
            ? <TextField label={t('materialTextLabel')} hint={t('materialTextHint')} value={text} multiline rows={8} onChange={(value) => { setText(value); clear('source'); }} />
            : (
              <>
                <p className="t-body-small muted">{t('materialFileHint')}</p>
                <label className={`btn outlined wide t-title-medium ${busy ? 'busy' : ''}`}><Icon name="upload_file_outlined" size={20} /><span>{t('materialPickFile')}</span>
                  <input key={source} className="sr-only" type="file" accept={source === 'photo' ? 'image/jpeg,image/png' : '.txt,.md,text/plain,text/markdown'} onChange={(event) => { void choose(event.target.files[0]); event.target.value = ''; }} />
                </label>
                {file && (
                  <div className="stack stretch gap-xxs">
                    {preview ? <img className="receipt-thumb" src={preview} alt={file.name} /> : <p className="row"><span style={{ color: 'var(--primary)' }}><Icon name="description_outlined" /></span><bdi className="grow two-lines">{file.name}</bdi></p>}
                    <p className="t-label-small muted"><bdi>{fmt.shape(sizeLabel(file.size))}</bdi></p>
                  </div>
                )}
              </>
            )}
          {errors.source && <p className="t-body-small error-text" role="alert">{errors.source}</p>}
        </Card>
        <p className="t-body-small muted">{t('materialPrivacyNote')}</p>
        <Button loading={busy} onClick={save}>{t('save')}</Button>
      </div>
    </Page>
  );
}

/* ---------------------------------------------------------- making questions */

export function GenerationConfirmScreen() {
  const { t } = useApp();
  const { id } = useParams();
  const { data, failure, reload } = useLoad(async (signal) => {
    const [materials, offer] = await Promise.all([listMaterials({ signal }), generationOffer({ signal })]);
    const material = materials.find((item) => item.id === id);
    if (!material) throw new AppFailure({ kind: 'api', code: 'MATERIAL_NOT_FOUND', status: 404 });
    return { material, offer };
  }, [id]);
  return (
    <Page title={t('generationConfirmTitle')} back="/practice/materials">
      {failure ? <ErrorView failure={failure} onRetry={reload} /> : data ? <ConfirmForm {...data} /> : <Loading count={2} lines={3} />}
    </Page>
  );
}

const Point = ({ icon, strong, children }) => <p className={`row ${strong ? 't-title-small' : 't-body-small muted'}`} style={{ alignItems: 'flex-start' }}><span className="muted"><Icon name={icon} size={18} /></span><span className="grow">{children}</span></p>;

function ConfirmForm({ material, offer }) {
  const { t, fmt } = useApp();
  const navigate = useNavigate();
  const [count, setCount] = useState(COUNTS[0]);
  const [agreed, setAgreed] = useState(false);
  const [busy, setBusy] = useState(false);
  const [failure, setFailure] = useState(null);
  async function confirm() {
    setBusy(true);
    setFailure(null);
    try {
      const job = await generate(material.id, count);
      navigate(`/practice/materials/generations/${job.id}`, { replace: true });
    } catch (error) {
      setFailure(toFailure(error));
      setBusy(false);
    }
    void refreshWallet();
  }
  return (
    <div className="stack stretch gap-sm">
      <Card className="stack stretch gap-xxs"><h2 dir="auto" className="t-title-medium">{materialName(material)}</h2><p className="t-body-small muted"><bdi>{material.subject}</bdi> · {gradeText(t, material.class_level)}</p></Card>
      <Card className="stack stretch gap-sm"><h2 className="t-title-medium">{t('generationCount')}</h2><Chips label={t('generationCount')} options={COUNTS.map((value) => [value, fmt.integer(value)])} value={count} onChange={setCount} /></Card>
      <Card className="stack stretch gap-xs">
        <Point icon="category_outlined">{t('generationTypes')}</Point>
        <Point icon="fact_check_outlined">{t('generationChecked')}</Point>
        {offer.enabled && <Point icon="payments_outlined" strong>{t('costsCredits', { credits: t('creditsCount', { count: offer.credits }) })}</Point>}
        <Point icon="info_outline_rounded">{t('generationNoWaste')}</Point>
      </Card>
      {!offer.enabled && <Notice tone="warning">{t('generationOff')}</Notice>}
      <Checkbox checked={agreed} onChange={setAgreed}>{t('generationUnderstood')}</Checkbox>
      {failure && (
        <div role="alert"><p className="t-body-small error-text">{EXPLAINED[failure.code] ? t(EXPLAINED[failure.code]) : failureMessage(t, failure)}</p>{failure.code === 'INSUFFICIENT_CREDITS' && <Button variant="text" to="/packages">{t('addCredit')}</Button>}</div>
      )}
      <Button icon="auto_awesome_outlined" loading={busy} disabled={!agreed || !offer.enabled} onClick={confirm}>{t('generationConfirm')}</Button>
    </div>
  );
}

/** Looking again only reads; it never starts or pays for anything. */
export function GenerationScreen({ every = 4000 }) {
  const { t } = useApp();
  const { id } = useParams();
  const [job, setJob] = useState(null);
  const [failure, setFailure] = useState(null);
  const [round, setRound] = useState(0);
  const [looking, setLooking] = useState(true);
  useEffect(() => {
    const controller = new AbortController();
    let timer;
    const look = () => {
      setLooking(true);
      getGeneration(id, { signal: controller.signal }).then((next) => {
        if (controller.signal.aborted) return;
        setJob(next);
        setFailure(null);
        setLooking(false);
        if (next.status === 'working') timer = setTimeout(look, every);
        else void refreshWallet();
      }, (error) => {
        if (controller.signal.aborted) return;
        setFailure(toFailure(error));
        setLooking(false);
      });
    };
    look();
    return () => { controller.abort(); clearTimeout(timer); };
  }, [id, round, every]);
  const again = () => setRound((value) => value + 1);
  return (
    <Page title={t('generationStatusTitle')} back="/practice/materials" actions={<IconButton icon="refresh_rounded" label={t('generationRefresh')} disabled={looking} onClick={again} />}>
      {!job && (failure ? <ErrorView failure={failure} onRetry={again} /> : <Loading count={1} lines={3} />)}
      {job && (
        <div className="stack stretch gap-md">
          {failure && <p className="t-body-small error-text" role="alert">{t('generationRefreshFailed')}</p>}
          <JobCard job={job} />
          {job.status !== 'ready' && <Button variant="outlined" icon="refresh_rounded" disabled={looking} onClick={again}>{t('generationRefresh')}</Button>}
          <Button variant="text" to="/practice/materials">{t('generationBack')}</Button>
        </div>
      )}
    </Page>
  );
}

function JobCard({ job }) {
  const { t } = useApp();
  const navigate = useNavigate();
  const [starting, setStarting] = useState(false);
  async function start() {
    setStarting(true);
    try {
      const attempt = await startAttempt(job.examId);
      setLastAttempt(job.examId, attempt.id);
      navigate(`/practice/session/${attempt.id}/start`);
    } catch (error) { snack(failureMessage(t, toFailure(error))); setStarting(false); }
  }
  const look = LOOKS[job.status];
  const facts = [job.subject, job.classLevel && gradeText(t, job.classLevel), job.count && t('questionCount', { count: job.count })].filter(Boolean);
  const charge = job.charged > 0 ? t('generationCharged', { credits: job.charged }) : ['failed', 'ready'].includes(job.status) ? t('generationNoCharge') : null;
  return (
    <Card className="stack stretch gap-xs" role="status">
      <p className={`row t-title-medium ${look.ink}`}><Icon name={look.icon} /><span className="grow">{t(look.title)}</span></p>
      <p className="t-body-medium roomy">{t(bodyOf(job))}</p>
      {job.status === 'working' && <div className="bar moving"><span /></div>}
      {facts.length > 0 && <p dir="auto" className="t-body-small muted">{facts.join(' · ')}</p>}
      {job.status === 'ready' && <p className="t-body-small muted">{t('generationMadeBy')}</p>}
      {charge && <p className="t-label-medium">{charge}</p>}
      {job.status === 'ready' && job.examId && (
        <div className="stack stretch gap-xs" style={{ paddingBlockStart: 12 }}>
          <Button icon="play_arrow_rounded" loading={starting} onClick={start}>{t('startPractice')}</Button>
          <Button variant="outlined" icon="menu_book_rounded" to={`/exams/${job.examId}`}>{t('generationOpen')}</Button>
        </div>
      )}
    </Card>
  );
}
