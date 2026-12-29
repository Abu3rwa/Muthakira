import { content } from '../content/ar';
import { SectionHeading } from './ui/SectionHeading';
import { Reveal } from './ui/Reveal';

export function ProblemSolution() {
  const t = content.problems;

  return (
    <section className="section section--tinted" aria-labelledby="problems-title">
      <div className="container">
        <SectionHeading id="problems-title" title={t.title} subtitle={t.subtitle} />

        <Reveal className="problems__grid">
          {t.items.map((item) => (
            <article key={item.problem} className="card problem">
              <div className="problem__row">
                <span className="problem__label problem__label--bad">{t.badLabel}</span>
              </div>
              <p className="problem__text">{item.problem}</p>

              <div className="problem__divider" aria-hidden="true" />

              <div className="problem__row">
                <span className="problem__label problem__label--good">{t.goodLabel}</span>
              </div>
              <p className="problem__text problem__text--solution">{item.solution}</p>
            </article>
          ))}
        </Reveal>
      </div>
    </section>
  );
}
