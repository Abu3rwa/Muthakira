import { useEffect, useRef, useState } from 'react';
import { useLocation, useNavigate } from 'react-router-dom';
import { markSeen } from '../../core/prefs.js';
import { AppMark, Button, IconButton, usePageTitle } from '../../ui/index.jsx';
import { Demo, ExamMock, LessonMock } from './onboardingArt.jsx';

/** Written in Arabic only, exactly as the phone app shows it. */
const STEPS = [
  { art: LessonMock, label: 'منهج كامل', title: 'الدروس كاملة، لا ملخصات', body: 'كل درس من منهج الشهادة السودانية كما هو في الكتاب المدرسي، بالتفصيل الذي تحتاجه.' },
  { art: ExamMock, label: 'امتحانات محلولة', title: 'السنوات السابقة بين يديك', body: 'تدرّب على امتحانات السنوات السابقة، وشاهد الإجابة الصحيحة محددة داخل ورقة الامتحان.' },
  { art: Demo, live: true, label: 'تدريب فوري', title: 'تدرّب بعد كل درس', body: 'بعد كل درس، أسئلة تختبر فهمك مباشرة. جرّب السؤال أعلاه: اضغط على الإجابة وشاهد النتيجة.' },
];

export function OnboardingScreen() {
  const navigate = useNavigate();
  const { state } = useLocation();
  const [page, setPage] = useState(0);
  const pages = useRef(null);
  usePageTitle(null);
  const calm = () => window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
  const go = (next) => {
    setPage(next);
    pages.current?.children[next]?.scrollIntoView?.({ behavior: calm() ? 'auto' : 'smooth', inline: 'start', block: 'nearest' });
  };
  // A swipe settles on a page; the dots and buttons follow it.
  useEffect(() => {
    const box = pages.current;
    let timer;
    const settle = () => {
      clearTimeout(timer);
      timer = setTimeout(() => { if (box.clientWidth) setPage(Math.min(STEPS.length - 1, Math.round(Math.abs(box.scrollLeft) / box.clientWidth))); }, 80);
    };
    box.addEventListener('scroll', settle, { passive: true });
    return () => { clearTimeout(timer); box.removeEventListener('scroll', settle); };
  }, []);
  const finish = (to) => {
    markSeen('onboarding');
    navigate(to, { replace: true, state });
  };
  const last = page === STEPS.length - 1;
  return (
    <main id="content" className="intro" dir="rtl" lang="ar">
      <header className="row intro-gutter" style={{ gap: 10, paddingBlock: 8 }}>
        <AppMark size={36} />
        <p className="grow t-headline-small intro-name">باكر</p>
        <Button variant="text" onClick={() => finish('/welcome')}>تخطي</Button>
      </header>
      <div className="intro-pages" ref={pages}>
        {STEPS.map(({ art: Art, live, label, title, body }, index) => (
          <section key={label} className="intro-step" aria-hidden={index !== page} inert={index !== page}>
            <div className={live ? 'intro-art live' : 'intro-art'} aria-hidden={!live}><Art /></div>
            <p className="intro-label t-label-large">{label}</p>
            <h1 className="t-headline-medium intro-title">{title}</h1>
            <p className="t-body-large muted" style={{ lineHeight: 1.65 }}>{body}</p>
          </section>
        ))}
      </div>
      <footer className="intro-gutter stack stretch" style={{ paddingBlock: '12px 8px' }}>
        <p className="intro-dots" role="status">
          <span className="sr-only">{`الخطوة ${'١٢٣'[page]} من ٣`}</span>
          {STEPS.map(({ label }, index) => <i key={label} className={index === page ? 'on' : ''} />)}
        </p>
        <div className="row" style={{ gap: 12, marginBlockStart: 20 }}>
          {page > 0 && <span className="intro-back"><IconButton icon="arrow_back_rounded" label="السابق" onClick={() => go(page - 1)} /></span>}
          <Button className="grow" icon="arrow_forward_rounded" onClick={() => (last ? finish('/signup') : go(page + 1))}>{last ? 'ابدأ الآن' : 'التالي'}</Button>
        </div>
        <div className="center" style={{ paddingBlockStart: 4 }}><Button variant="text" onClick={() => finish('/login')}>لديك حساب؟ تسجيل الدخول</Button></div>
      </footer>
    </main>
  );
}
