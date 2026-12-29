import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { Navbar } from '../components/Navbar';
import { Button } from '../components/ui/Button';
import { Icon } from '../components/ui/Icon';
import { content } from '../content/ar';
import { activityErrorText, activityRequest } from './api.js';
import { ActivityPlayer } from './ActivityPlayer';
import {
  DIFFICULTIES, DIFFICULTY_LABELS, KIND_ICONS, KIND_LABELS,
  artFor, availableKinds, filterActivities, kindKey, relatedActivities, shelves, subjectKey, subjectLabel,
} from './catalogue.js';
import {
  activityPath, browserTrialUsed, ensureVisitor, markBrowserTrialUsed, readVisitor, USED_KEY,
} from './trial.js';
import './activities.css';

const PAGE = 24;
const MAX_PAGES = 10;
const ARABIC_DIGITS = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
const arabicNumber = (value) => String(value).replace(/\d/g, (digit) => ARABIC_DIGITS[Number(digit)]);
const arabicDate = (value) => Number(value).toLocaleString('ar');
const endMessages = {
  complete: 'انتهت تجربتك عبر الموقع.',
  expired: 'انتهت مدة التجربة المتاحة عبر الموقع.',
  disabled: 'أُوقفت الأنشطة عبر الموقع. يمكنك المتابعة في التطبيق.',
  connection: 'توقفت التجربة لتعذّر التحقق من الاتصال بالخادم.',
  load: 'لم يتمكن هذا النشاط من بدء التجربة بصورة صحيحة.',
  invalid: 'تعذّر عرض ملف هذا النشاط بأمان.',
  navigation: 'توقفت التجربة لأن النشاط حاول فتح صفحة أخرى.',
  left: 'انتهت الجلسة عند مغادرة الصفحة.',
};

async function loadCatalogue(signal) {
  const first = await activityRequest(`/?limit=${PAGE}&skip=0`, { signal });
  let items = first.items ?? [];
  const total = first.total ?? items.length;
  for (let page = 1; page < MAX_PAGES && items.length < total; page += 1) {
    const next = await activityRequest(`/?limit=${PAGE}&skip=${page * PAGE}`, { signal });
    if (!next.items?.length) break;
    items = items.concat(next.items);
  }
  return { items, total };
}

function BrandMark({ subtitle }) {
  return (
    <span className="w-brand">
      <img src="/logo.png" alt="" width="36" height="36" />
      <span className="w-brand__text">
        <span className="w-brand__name">باكر</span>
        {subtitle && <span className="w-brand__sub">{subtitle}</span>}
      </span>
    </span>
  );
}

function SubjectCover({ subject, kind, size = 'card' }) {
  const art = artFor(subject);
  return (
    <div
      className={`w-cover w-cover--${size}`}
      style={{ backgroundImage: `linear-gradient(135deg, ${art.from}, ${art.to})` }}
      aria-hidden="true"
    >
      <span className="w-cover__grid" />
      <Icon name={art.icon} size={size === 'lg' ? 54 : 44} className="w-cover__watermark" />
      <span className="w-cover__kind"><Icon name={KIND_ICONS[kind] || KIND_ICONS.other} size={size === 'lg' ? 25 : 21} /></span>
    </div>
  );
}

function metaLabels(activity) {
  const labels = [
    KIND_LABELS[kindKey(activity)],
    DIFFICULTY_LABELS[activity.difficulty] || DIFFICULTY_LABELS.medium,
  ];
  if (activity.minutes > 0) labels.push(`${arabicDate(activity.minutes)} دقيقة`);
  labels.push(activity.language === 'en' ? 'English' : 'العربية');
  return labels;
}

function ActivityCard({ activity, used }) {
  return (
    <article className="w-card">
      <SubjectCover subject={activity.subject?.name} kind={activity.kind} />
      <div className="w-card__body">
        <span className="w-card__subject" dir="auto">{subjectLabel(subjectKey(activity))}</span>
        <h3 className="w-card__title"><a href={`/activities/${activity.id}`} dir="auto">{activity.title}</a></h3>
        <div className="w-card__meta">{metaLabels(activity).map((label) => <span key={label}>{label}</span>)}</div>
        <span className="w-card__cta">
          {used ? 'عرض التفاصيل' : activity.preview_available ? 'جرّبه الآن' : 'التفاصيل والتطبيق'}
          <Icon name="arrow" size={16} />
        </span>
      </div>
    </article>
  );
}

function DownloadGate({ reason }) {
  return (
    <section className="w-gate" aria-labelledby="web-gate-title">
      <span className="w-gate__icon"><Icon name="download" size={26} /></span>
      <div>
        <p className="w-eyebrow">تابع رحلتك مع باكر</p>
        <h2 id="web-gate-title">الخطوة التالية داخل التطبيق</h2>
        <p>{endMessages[reason] || 'لديك تجربة واحدة لجميع الأنشطة، وقد استُخدمت في هذا المتصفح.'} للعب مجددًا أو تجربة نشاط آخر، حمّل التطبيق وأنشئ حسابًا، حتى للأنشطة المجانية.</p>
        <Button href={content.download.apkUrl}><Icon name="download" size={18} />حمّل تطبيق باكر</Button>
        <p className="w-muted">لأندرويد {content.download.minAndroid} فأحدث. بعد التثبيت، أنشئ حسابًا أو سجّل الدخول إذا كان لديك حساب.</p>
      </div>
    </section>
  );
}

function pendingLabel(startError) {
  return startError ? 'إعادة محاولة بدء التجربة' : 'ابدأ تجربتي المجانية';
}

function DetailPage({ activity, items, used, starting, startError, onStart }) {
  const related = relatedActivities(items, activity);
  const art = artFor(activity.subject?.name);
  return (
    <>
      <section className="w-story" style={{ backgroundImage: `linear-gradient(120deg, ${art.from}, ${art.to})` }}>
        <div className="w-story__grid">
          <SubjectCover subject={activity.subject?.name} kind={activity.kind} size="lg" />
          <div className="w-story__text">
            <p className="w-story__eyebrow" dir="auto">{subjectLabel(subjectKey(activity))}</p>
            <h1 dir="auto">{activity.title}</h1>
            <div className="w-story__chips">{metaLabels(activity).map((label) => <span key={label}>{label}</span>)}</div>
            <p className="w-story__access">{activity.access_mode === 'paid'
              ? 'نشاط مدفوع داخل التطبيق · التجربة عبر الموقع مجانية دائمًا'
              : 'نشاط مجاني داخل التطبيق'}</p>
          </div>
        </div>
      </section>

      <div className="w-detail">
        <div className="w-detail__main">
          <section className="w-panel">
            <h2>عن النشاط</h2>
            <p className="w-prose" dir="auto">{activity.instructions}</p>
          </section>
          {activity.objectives?.length > 0 && (
            <section className="w-panel">
              <h2>ماذا ستتعلّم؟</h2>
              <ul className="w-objectives">
                {activity.objectives.map((objective, index) => <li key={index} dir="auto">{objective}</li>)}
              </ul>
            </section>
          )}
        </div>

        <aside className="w-detail__side">
          <div className="w-start">
            <span className="w-start__icon"><Icon name={KIND_ICONS[kindKey(activity)]} size={26} /></span>
            <h2>{used ? 'تابع داخل التطبيق' : activity.preview_available ? 'جرّب النشاط الآن' : 'التجربة غير متاحة'}</h2>
            <p className="w-muted">{used
              ? 'استُخدمت تجربة هذا المتصفح. كل الأنشطة تنتظرك داخل التطبيق بعد إنشاء حساب.'
              : activity.preview_available
                ? 'تجربة تفاعلية كاملة داخل المتصفح، دون حساب أو دفع.'
                : 'التجربة عبر الموقع متوقفة لهذا النشاط حاليًا. يمكنك متابعته داخل التطبيق.'}</p>
            {!used && activity.preview_available ? (
              <>
                <p className="w-start__rules">تجربة واحدة لهذا المتصفح لجميع الأنشطة، حتى ٣٠ دقيقة. مغادرة الصفحة أو تحديثها تُنهي الجلسة.</p>
                <Button disabled={starting || startError?.code === 'WEB_ACTIVITY_STORAGE'} onClick={onStart}>
                  {starting ? 'جارٍ بدء التجربة…' : pendingLabel(startError)}
                  {!starting && <Icon name="arrow" size={17} />}
                </Button>
                <Button variant="ghost" href={content.download.apkUrl}><Icon name="download" size={17} />حمّل التطبيق</Button>
              </>
            ) : (
              <>
                <Button disabled variant="ghost">{used ? 'استُخدمت تجربة هذا المتصفح' : 'غير متاح عبر الموقع'}</Button>
                <Button href={content.download.apkUrl}><Icon name="download" size={17} />حمّل تطبيق باكر</Button>
              </>
            )}
            {startError && <p className="w-error" role="alert">{activityErrorText(startError)}</p>}
            <p className="w-start__note">لا تحتاج إلى حساب أو دفع لبدء التجربة.</p>
          </div>
        </aside>
      </div>

      {related.length > 0 && (
        <section className="w-section">
          <div className="w-section__head"><h2>أنشطة مشابهة</h2></div>
          <div className="w-grid">{related.map((item) => <ActivityCard key={item.id} activity={item} used={used} />)}</div>
        </section>
      )}
    </>
  );
}

function PortalSkeleton() {
  return (
    <div className="w-skeleton" role="status" aria-label="جارٍ تحميل الأنشطة">
      <div className="w-sk-toolbar"><span className="w-sk-line" /><span className="w-sk-line" /></div>
      <div className="w-sk-grid">
        {Array.from({ length: 6 }, (_, index) => (
          <div className="w-sk-card" key={index}>
            <span className="w-sk-cover" />
            <span className="w-sk-line" style={{ inlineSize: '72%' }} />
            <span className="w-sk-line" style={{ inlineSize: '92%' }} />
            <span className="w-sk-line" style={{ inlineSize: '45%' }} />
          </div>
        ))}
      </div>
      <span className="w-sr-only">جارٍ تحميل الأنشطة…</span>
    </div>
  );
}

function FilterBar({ items, allItems, filters, onChange, onClear, active }) {
  const kinds = availableKinds(allItems);
  return (
    <div className="w-toolbar">
      <label className="w-search">
        <Icon name="search" size={18} />
        <input
          type="search"
          value={filters.query}
          onChange={(event) => onChange({ query: event.target.value })}
          placeholder="ابحث باسم النشاط أو المادة…"
          aria-label="بحث في الأنشطة"
          dir="auto"
        />
        {filters.query && (
          <button type="button" className="w-search__clear" onClick={() => onChange({ query: '' })} aria-label="مسح البحث">
            <Icon name="close" size={14} />
          </button>
        )}
      </label>

      <div className="w-chips" role="group" aria-label="تصفية حسب المادة">
        <button
          type="button"
          className={`w-chip${filters.subject === 'all' ? ' is-active' : ''}`}
          aria-pressed={filters.subject === 'all'}
          onClick={() => onChange({ subject: 'all' })}
        >
          الكل <span>{arabicNumber(allItems.length)}</span>
        </button>
        {shelves(allItems).map((shelf) => (
          <button
            key={shelf.key}
            type="button"
            className={`w-chip${filters.subject === shelf.key ? ' is-active' : ''}`}
            aria-pressed={filters.subject === shelf.key}
            onClick={() => onChange({ subject: shelf.key })}
          >
            {shelf.label} <span>{arabicNumber(shelf.count)}</span>
          </button>
        ))}
      </div>

      <div className="w-selects">
        <label>
          <span>النوع</span>
          <select value={filters.kind} onChange={(event) => onChange({ kind: event.target.value })}>
            <option value="all">كل الأنواع</option>
            {kinds.map((kind) => <option key={kind} value={kind}>{KIND_LABELS[kind]}</option>)}
          </select>
        </label>
        <label>
          <span>المستوى</span>
          <select value={filters.difficulty} onChange={(event) => onChange({ difficulty: event.target.value })}>
            <option value="all">كل المستويات</option>
            {DIFFICULTIES.map((difficulty) => <option key={difficulty} value={difficulty}>{DIFFICULTY_LABELS[difficulty]}</option>)}
          </select>
        </label>
        {active && <button type="button" className="w-clear" onClick={onClear}>مسح التصفية</button>}
      </div>
      <span className="w-sr-only" role="status">{active ? `${arabicNumber(items.length)} نشاط مطابق` : ''}</span>
    </div>
  );
}

function SiteFooter() {
  return (
    <footer className="w-footer">
      <BrandMark />
      <nav className="w-footer__links" aria-label="روابط التذييل">
        <a href="/">الرئيسية</a>
        <a href="/activities">الأنشطة</a>
        <a href={content.download.apkUrl}>حمّل التطبيق</a>
      </nav>
      <span className="w-footer__copy">باكر · خطوة أقرب إلى هدفك</span>
    </footer>
  );
}

export default function ActivitiesPortal() {
  const [route] = useState(() => activityPath(window.location.pathname));
  const [reload, setReload] = useState(0);
  const [state, setState] = useState({
    loading: true, enabled: true, error: null, missing: false, items: [], total: 0, activity: null,
  });
  const [filters, setFilters] = useState({ query: '', subject: 'all', kind: 'all', difficulty: 'all' });
  const [used, setUsed] = useState(false);
  const [session, setSession] = useState(null);
  const [token, setToken] = useState(null);
  const [starting, setStarting] = useState(false);
  const [startError, setStartError] = useState(null);
  const [endReason, setEndReason] = useState(null);
  const pending = useRef(null);
  const startingRef = useRef(false);
  const sessionRef = useRef(null);
  sessionRef.current = session;

  useEffect(() => {
    const abort = new AbortController();
    const load = async () => {
      setState((current) => ({ ...current, loading: true, error: null, missing: false }));
      try {
        const capabilities = await activityRequest('/capabilities', { signal: abort.signal });
        if (abort.signal.aborted) return;
        if (!capabilities.enabled) {
          setState({ loading: false, enabled: false, error: null, missing: false, items: [], total: 0, activity: null });
          return;
        }
        if (route.kind === 'not-found') {
          setState({ loading: false, enabled: true, error: null, missing: false, items: [], total: 0, activity: null });
          return;
        }
        let visitor = null;
        let remembered = false;
        try {
          visitor = readVisitor();
          remembered = browserTrialUsed();
        } catch (error) {
          setStartError(error);
        }
        const [catalogue, progress] = await Promise.all([
          route.kind === 'detail'
            ? Promise.all([loadCatalogue(abort.signal), activityRequest(`/${route.id}`, { signal: abort.signal })])
            : loadCatalogue(abort.signal),
          visitor ? activityRequest('/trial', { token: visitor, signal: abort.signal }).catch((error) => {
            if (['WEB_ACTIVITY_NOT_AVAILABLE', 'WEB_ACTIVITY_TRIAL_EXPIRED'].includes(error.code)) return { trial: { status: 'closed' } };
            throw error;
          }) : { trial: null },
        ]);
        if (abort.signal.aborted) return;
        const data = route.kind === 'detail'
          ? { items: catalogue[0].items, total: catalogue[0].total, activity: catalogue[1].activity }
          : catalogue;
        setUsed(remembered || Boolean(progress.trial));
        setState({ loading: false, enabled: true, error: null, missing: false, items: data.items, total: data.total, activity: data.activity ?? null });
      } catch (error) {
        if (abort.signal.aborted) return;
        if (error.code === 'WEB_ACTIVITY_NOT_AVAILABLE' && route.kind === 'detail') {
          setState({ loading: false, enabled: true, error: null, missing: true, items: [], total: 0, activity: null });
        } else {
          setState((current) => ({ ...current, loading: false, error }));
        }
      }
    };
    void load();
    return () => abort.abort();
  }, [route, reload]);

  useEffect(() => {
    document.title = state.activity ? `${state.activity.title} | باكر` : 'الأنشطة التفاعلية | باكر';
  }, [state.activity]);

  useEffect(() => {
    const changed = (event) => { if (event.key === USED_KEY && event.newValue === '1') setUsed(true); };
    const restored = (event) => {
      if (event.persisted) {
        setSession(null);
        setReload((value) => value + 1);
      }
    };
    window.addEventListener('storage', changed);
    window.addEventListener('pageshow', restored);
    return () => {
      window.removeEventListener('storage', changed);
      window.removeEventListener('pageshow', restored);
    };
  }, []);

  const end = useCallback((reason) => {
    setSession(null);
    setUsed(true);
    setEndReason(reason);
  }, []);

  const start = async () => {
    if (startingRef.current || used || sessionRef.current || route.kind !== 'detail') return;
    startingRef.current = true;
    setStarting(true);
    setStartError(null);
    try {
      const visitor = await ensureVisitor();
      pending.current ??= { play_id: crypto.randomUUID() };
      const result = await activityRequest(`/${route.id}/trial`, { token: visitor, body: pending.current });
      markBrowserTrialUsed();
      setUsed(true);
      setToken(visitor);
      setSession(result);
    } catch (error) {
      if (['WEB_ACTIVITY_TRIAL_USED', 'WEB_ACTIVITY_TRIAL_EXPIRED', 'WEB_ACTIVITY_PLAY_MISMATCH'].includes(error.code)) {
        setUsed(true);
        try { markBrowserTrialUsed(); } catch { /* Server quota remains authoritative without browser storage. */ }
      } else setStartError(error);
    } finally {
      startingRef.current = false;
      setStarting(false);
    }
  };

  const filtered = useMemo(() => filterActivities(state.items, filters), [state.items, filters]);
  const active = filters.query.trim() !== '' || filters.subject !== 'all'
    || filters.kind !== 'all' || filters.difficulty !== 'all';
  const groups = useMemo(() => shelves(filtered), [filtered]);

  if (session && state.activity) {
    return <ActivityPlayer activity={state.activity} session={session} token={token} onEnd={end} />;
  }

  const unavailable = !state.enabled || state.error?.code === 'WEB_ACTIVITIES_DISABLED';

  return (
    <>
      <a className="skip-link" href="#activities-main">تجاوز إلى الأنشطة</a>
      <Navbar />
      <main className="w-page container" id="activities-main">
        <nav className="w-crumb" aria-label="مسار الصفحة">
          <a href="/">الرئيسية</a>
          <span aria-hidden="true">/</span>
          {route.kind === 'detail' && state.activity ? <a href="/activities">الأنشطة</a> : <span>الأنشطة</span>}
          {route.kind === 'detail' && state.activity && (
            <>
              <span aria-hidden="true">/</span>
              <span className="w-crumb__current" dir="auto">{state.activity.title}</span>
            </>
          )}
        </nav>

        {state.loading ? <PortalSkeleton />
          : unavailable ? (
            <section className="w-notice">
              <Icon name="activity" size={32} />
              <h2>الأنشطة متاحة داخل التطبيق</h2>
              <p>التجربة عبر الموقع متوقفة حاليًا. يمكنك تحميل باكر ومتابعة أنشطتك.</p>
              <Button href={content.download.apkUrl}>حمّل تطبيق باكر</Button>
            </section>
          )
            : state.error ? (
              <section className="w-notice" role="alert">
                <h2>تعذّر تحميل الأنشطة</h2>
                <p>{activityErrorText(state.error)}</p>
                <Button variant="ghost" onClick={() => setReload((value) => value + 1)}>إعادة المحاولة</Button>
              </section>
            )
              : route.kind === 'not-found' ? (
                <section className="w-notice">
                  <h2>هذه الصفحة غير موجودة</h2>
                  <Button href="/activities">تصفح الأنشطة</Button>
                </section>
              )
                : state.missing ? (
                  <section className="w-notice">
                    <h2>هذا النشاط غير متاح عبر الموقع</h2>
                    <p>قد يكون نُقل أو لم يُنشر بعد. تصفّح بقية الأنشطة أو تابع داخل التطبيق.</p>
                    <Button href="/activities">تصفح الأنشطة</Button>
                  </section>
                )
                  : route.kind === 'detail' && state.activity ? (
                    <DetailPage
                      activity={state.activity}
                      items={state.items}
                      used={used}
                      starting={starting}
                      startError={startError}
                      onStart={start}
                    />
                  ) : (
                    <>
                      <header className="w-head">
                        <div>
                          <p className="w-eyebrow">اكتشف · جرّب · تعلّم</p>
                          <h1>الأنشطة التفاعلية</h1>
                          <p className="w-head__sub">تعلّم بالممارسة: محاكاة وألعاب قصيرة في مواد الشهادة السودانية، تعمل داخل المتصفح دون تثبيت.</p>
                        </div>
                        <a className="w-app-link" href={content.download.apkUrl}><Icon name="download" size={18} />تطبيق باكر</a>
                      </header>

                      {used ? <DownloadGate reason={endReason} /> : (
                        <div className="w-banner">
                          <Icon name="activity" size={20} />
                          <p><strong>تجربة واحدة مجانية لهذا المتصفح.</strong> اختر أي نشاط وجرّبه كاملًا. بعد انتهاء الجلسة تابع كل الأنشطة داخل التطبيق، حتى المجانية منها.</p>
                        </div>
                      )}

                      {state.items.length === 0 ? (
                        <section className="w-notice"><h2>لا توجد أنشطة منشورة حاليًا</h2><p>عد لاحقًا للاطلاع على الأنشطة الجديدة.</p></section>
                      ) : (
                        <>
                          <FilterBar
                            items={filtered}
                            allItems={state.items}
                            filters={filters}
                            onChange={(patch) => setFilters((current) => ({ ...current, ...patch }))}
                            onClear={() => setFilters({ query: '', subject: 'all', kind: 'all', difficulty: 'all' })}
                            active={active}
                          />
                          {filtered.length === 0 ? (
                            <section className="w-notice">
                              <h2>لا توجد أنشطة مطابقة</h2>
                              <p>جرّب كلمة أقصر أو أزل بعض عوامل التصفية.</p>
                              <Button variant="ghost" onClick={() => setFilters({ query: '', subject: 'all', kind: 'all', difficulty: 'all' })}>مسح التصفية</Button>
                            </section>
                          ) : active ? (
                            <section className="w-section">
                              <div className="w-section__head">
                                <h2>{filters.subject === 'all' ? 'نتائج البحث' : subjectLabel(filters.subject)}</h2>
                                <span className="w-section__count">{arabicNumber(filtered.length)} نشاط</span>
                              </div>
                              <div className="w-grid">{filtered.map((item) => <ActivityCard key={item.id} activity={item} used={used} />)}</div>
                            </section>
                          ) : (
                            groups.map((group) => (
                              <section className="w-section" key={group.key} aria-labelledby={`shelf-${group.key}`}>
                                <div className="w-section__head">
                                  <h2 id={`shelf-${group.key}`} dir="auto">{group.label}</h2>
                                  <span className="w-section__count">{arabicNumber(group.count)} {group.count === 1 ? 'نشاط' : 'أنشطة'}</span>
                                </div>
                                <div className="w-grid">{group.items.map((item) => <ActivityCard key={item.id} activity={item} used={used} />)}</div>
                              </section>
                            ))
                          )}
                        </>
                      )}
                    </>
                  )}

        <SiteFooter />
      </main>
    </>
  );
}
