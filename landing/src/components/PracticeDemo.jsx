import { useEffect, useRef, useState } from 'react';
import { content } from '../content/ar';
import { SectionHeading } from './ui/SectionHeading';
import { Reveal } from './ui/Reveal';
import { Button } from './ui/Button';
import { useCountdown } from '../hooks/useCountdown';
import { formatClock } from '../lib/format';

const practice = content.practice;

function FreeQuiz({ data }) {
  const [picked, setPicked] = useState(null);
  const firstOptionRef = useRef(null);
  const answered = picked !== null;
  const isCorrect = picked === data.correct;

  const reset = () => {
    setPicked(null);
    window.requestAnimationFrame(() => firstOptionRef.current?.focus());
  };

  return (
    <div className="quiz">
      <p className="quiz__prompt">{data.prompt}</p>
      <div className="quiz__options">
        {data.options.map((option, index) => {
          let state = '';
          if (answered && index === data.correct) state = 'is-correct';
          else if (answered && index === picked) state = 'is-wrong';
          return (
            <button
              key={option}
              ref={index === 0 ? firstOptionRef : undefined}
              type="button"
              className={`quiz__option ${state}`.trim()}
              onClick={() => setPicked(index)}
              disabled={answered}
              aria-pressed={picked === index}
            >
              <span className="quiz__letter" aria-hidden="true">
                {practice.letters[index]}
              </span>
              <span>{option}</span>
            </button>
          );
        })}
      </div>

      {answered ? (
        <div className={`quiz__feedback ${isCorrect ? '' : 'is-no'}`.trim()} role="status">
          <strong>{isCorrect ? data.feedbackCorrect : data.feedbackWrong}</strong>
          <p>{data.explanation}</p>
          <Button variant="ghost" size="sm" onClick={reset}>
            {data.reset}
          </Button>
        </div>
      ) : null}
    </div>
  );
}

function MockPanel({ data }) {
  const { remaining, reset } = useCountdown(data.seconds, true);
  const [toastVisible, setToastVisible] = useState(true);

  useEffect(() => {
    let hideTimer = window.setTimeout(() => setToastVisible(false), 2600);
    const interval = window.setInterval(() => {
      setToastVisible(true);
      window.clearTimeout(hideTimer);
      hideTimer = window.setTimeout(() => setToastVisible(false), 2600);
    }, 12000);
    return () => {
      window.clearInterval(interval);
      window.clearTimeout(hideTimer);
    };
  }, []);

  const restart = () => {
    reset();
    setToastVisible(true);
  };

  return (
    <div className="mock">
      <p className="mock__clock" dir="ltr">
        {formatClock(remaining)}
      </p>
      <div className="mock__meta">
        <span>{data.prompt}</span>
        <span className="mock__live">{data.running}</span>
      </div>
      <div className="mock__bar" aria-hidden="true">
        <span />
      </div>
      <p className="mock__toast" aria-live="polite">
        {toastVisible ? `${data.autosave} ✓` : ''}
      </p>
      <p className="mock__note">
        {data.detail} — {data.note}
      </p>
      <Button variant="ghost" size="sm" onClick={restart}>
        {data.start}
      </Button>
    </div>
  );
}

function AdaptivePanel({ data }) {
  const [picked, setPicked] = useState(null);
  const [level, setLevel] = useState(data.level);
  const answered = picked !== null;
  const isCorrect = picked === data.correct;

  const pick = (index) => {
    if (answered) return;
    setPicked(index);
    setLevel((value) =>
      index === data.correct
        ? Math.min(value + 1, data.levels.length - 1)
        : Math.max(value - 1, 0),
    );
  };

  return (
    <div className="quiz">
      <div className="adaptive__meter" aria-hidden="true">
        {data.levels.map((_, index) => (
          <span key={index} className={`adaptive__seg ${index <= level ? 'is-on' : ''}`.trim()} />
        ))}
      </div>
      <p className="adaptive__level">{data.levels[level]}</p>

      <p className="quiz__prompt">{data.prompt}</p>
      <div className="quiz__options">
        {data.options.map((option, index) => {
          let state = '';
          if (answered && index === data.correct) state = 'is-correct';
          else if (answered && index === picked) state = 'is-wrong';
          return (
            <button
              key={option}
              type="button"
              className={`quiz__option ${state}`.trim()}
              onClick={() => pick(index)}
              disabled={answered}
              aria-pressed={picked === index}
            >
              <span className="quiz__letter" aria-hidden="true">
                {practice.letters[index]}
              </span>
              <span>{option}</span>
            </button>
          );
        })}
      </div>

      {answered ? (
        <div className={`quiz__feedback ${isCorrect ? '' : 'is-no'}`.trim()} role="status">
          <strong>{isCorrect ? practice.free.feedbackCorrect : practice.free.feedbackWrong}</strong>
          <Button variant="ghost" size="sm" onClick={() => setPicked(null)}>
            {practice.free.reset}
          </Button>
        </div>
      ) : null}

      <p className="adaptive__note">{data.note}</p>
    </div>
  );
}

export function PracticeDemo() {
  const tabs = [
    { id: 'free', label: practice.tabs.free },
    { id: 'mock', label: practice.tabs.mock },
    { id: 'adaptive', label: practice.tabs.adaptive },
  ];
  const [active, setActive] = useState('free');
  const tabRefs = useRef({});

  const onKeyDown = (event, index) => {
    if (event.key !== 'ArrowLeft' && event.key !== 'ArrowRight') return;
    event.preventDefault();
    const step = event.key === 'ArrowLeft' ? 1 : -1;
    const next = (index + step + tabs.length) % tabs.length;
    setActive(tabs[next].id);
    tabRefs.current[tabs[next].id]?.focus();
  };

  return (
    <section className="section section--tinted" id="practice" aria-labelledby="practice-title">
      <div className="container">
        <SectionHeading id="practice-title" title={practice.title} subtitle={practice.subtitle} />

        <Reveal>
          <div className="card practice__card">
            <div className="tabs" role="tablist" aria-label={practice.tabsLabel}>
              {tabs.map((tab, index) => (
                <button
                  key={tab.id}
                  ref={(node) => {
                    tabRefs.current[tab.id] = node;
                  }}
                  type="button"
                  role="tab"
                  id={`tab-${tab.id}`}
                  aria-selected={active === tab.id}
                  aria-controls={`panel-${tab.id}`}
                  tabIndex={active === tab.id ? 0 : -1}
                  className={`tabs__btn ${active === tab.id ? 'is-active' : ''}`.trim()}
                  onClick={() => setActive(tab.id)}
                  onKeyDown={(event) => onKeyDown(event, index)}
                >
                  {tab.label}
                </button>
              ))}
            </div>

            <div
              className="practice__panel"
              role="tabpanel"
              id={`panel-${active}`}
              aria-labelledby={`tab-${active}`}
              tabIndex={0}
            >
              {active === 'free' ? <FreeQuiz data={practice.free} /> : null}
              {active === 'mock' ? <MockPanel data={practice.mock} /> : null}
              {active === 'adaptive' ? <AdaptivePanel data={practice.adaptive} /> : null}
            </div>
          </div>
        </Reveal>
      </div>
    </section>
  );
}
