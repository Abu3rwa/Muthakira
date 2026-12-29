import { useEffect, useRef, useState } from 'react';
import { content } from '../content/ar';
import { SectionHeading } from './ui/SectionHeading';
import { Reveal } from './ui/Reveal';
import { Button } from './ui/Button';
import { Icon } from './ui/Icon';

function prefersReducedMotion() {
  return (
    typeof window !== 'undefined' &&
    typeof window.matchMedia === 'function' &&
    window.matchMedia('(prefers-reduced-motion: reduce)').matches
  );
}

export function AiMarkingDemo() {
  const t = content.ai;
  const [visible, setVisible] = useState(0);
  const timers = useRef([]);
  const resultRef = useRef(null);
  const startRef = useRef(null);

  useEffect(
    () => () => {
      timers.current.forEach((timer) => window.clearTimeout(timer));
    },
    [],
  );

  const start = () => {
    timers.current.forEach((timer) => window.clearTimeout(timer));
    timers.current = [];
    if (prefersReducedMotion()) {
      setVisible(t.criteria.length);
    } else {
      t.criteria.forEach((_, index) => {
        timers.current.push(
          window.setTimeout(() => setVisible(index + 1), 500 * (index + 1)),
        );
      });
    }
    window.requestAnimationFrame(() => resultRef.current?.focus());
  };

  const replay = () => {
    timers.current.forEach((timer) => window.clearTimeout(timer));
    timers.current = [];
    setVisible(0);
    window.requestAnimationFrame(() => startRef.current?.focus());
  };

  const done = visible >= t.criteria.length;
  const stateLabels = { met: t.met, partial: t.partial, missed: t.missed };

  return (
    <section className="section" id="ai" aria-labelledby="ai-title">
      <div className="container">
        <SectionHeading id="ai-title" title={t.title} subtitle={t.subtitle} />

        <Reveal>
          <div className="ai__grid">
            <div className="card ai__answer">
              <span className="badge badge--ai">{t.answerLabel}</span>
              <p className="ai__text">{t.answer}</p>
              <span className="chip ai__cost">{t.cost}</span>
            </div>

            <div
              className="card ai__result"
              ref={resultRef}
              tabIndex={-1}
              aria-live="polite"
            >
              {visible === 0 ? (
                <div className="ai__idle">
                  <Icon name="ai" size={30} />
                  <button type="button" className="btn btn--primary" ref={startRef} onClick={start}>
                    {t.action}
                  </button>
                </div>
              ) : null}

              {visible > 0 ? (
                <ul className="criteria">
                  {t.criteria.slice(0, visible).map((item) => (
                    <li className={`criterion is-${item.state}`} key={item.label}>
                      <div className="criterion__top">
                        <span className="criterion__label">{item.label}</span>
                        <span className="criterion__score" dir="ltr">
                          {item.score}
                        </span>
                      </div>
                      <p className="criterion__quote">«{item.quote}»</p>
                      <span className="criterion__state">{stateLabels[item.state]}</span>
                    </li>
                  ))}
                </ul>
              ) : null}

              {done ? (
                <div className="ai__summary">
                  <div className="ai__total">
                    <span>{t.totalLabel}</span>
                    <strong dir="ltr">{t.total}</strong>
                  </div>
                  <div className="ai__tip">
                    <span className="badge badge--gold">{t.tipLabel}</span>
                    <p>{t.tip}</p>
                  </div>
                  <p className="ai__label">{t.label}</p>
                  <p className="ai__review">{t.reviewNote}</p>
                  <Button variant="ghost" size="sm" onClick={replay}>
                    <Icon name="replay" size={16} />
                    {t.replay}
                  </Button>
                </div>
              ) : null}
            </div>
          </div>
        </Reveal>
      </div>
    </section>
  );
}
