import { content } from '../content/ar';
import { SectionHeading } from './ui/SectionHeading';
import { Reveal } from './ui/Reveal';
import { toArabicDigits } from '../lib/format';

export function HowItWorks() {
  const t = content.steps;

  return (
    <section className="section section--tinted" id="how" aria-labelledby="how-title">
      <div className="container">
        <SectionHeading id="how-title" title={t.title} subtitle={t.subtitle} />

        <Reveal>
          <ol className="steps">
            {t.items.map((item, index) => (
              <li className="step card" key={item.title}>
                <span className="step__num" aria-hidden="true">
                  {toArabicDigits(index + 1)}
                </span>
                <h3 className="step__title">{item.title}</h3>
                <p className="step__text">{item.text}</p>
              </li>
            ))}
          </ol>
        </Reveal>
      </div>
    </section>
  );
}
