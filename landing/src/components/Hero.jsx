import { content } from '../content/ar';
import { Button } from './ui/Button';
import { Icon } from './ui/Icon';
import { PhoneMockup } from './PhoneMockup';

export function Hero() {
  const t = content.hero;

  return (
    <section className="hero" id="top" aria-labelledby="hero-title">
      <div className="container hero__grid">
        <div className="hero__copy">
          <span className="hero__eyebrow">{t.eyebrow}</span>
          <h1 className="hero__title" id="hero-title">
            {t.title} <span className="hero__highlight">{t.titleHighlight}</span>
          </h1>
          <p className="hero__sub">{t.subtitle}</p>

          <div className="hero__ctas">
            <Button href={content.download.apkUrl}>
              <Icon name="download" size={18} />
              {t.primaryCta}
            </Button>
            <Button variant="gold" href={content.webApp.href}>
              {content.webApp.label}
            </Button>
            <Button variant="ghost" href="#features">
              {t.secondaryCta}
              <Icon name="arrow" size={18} />
            </Button>
          </div>

          <p className="hero__micro">{t.microcopy}</p>

          <ul className="hero__chips">
            {t.chips.map((chip) => (
              <li key={chip} className="chip hero__chip">
                <Icon name="check" size={15} />
                {chip}
              </li>
            ))}
          </ul>
        </div>

        <div className="hero__visual">
          <span className="hero__glow" aria-hidden="true" />
          <PhoneMockup>
            <div className="hero__float hero__float--ai">
              <strong>
                {t.floats.ai.title}: {t.floats.ai.value}
              </strong>
              <small>{t.floats.ai.note}</small>
            </div>
            <div className="hero__float hero__float--timer">
              <strong>
                <bdi dir="ltr">{t.floats.timer.value}</bdi>
              </strong>
              <small>{t.floats.timer.note}</small>
            </div>
          </PhoneMockup>
        </div>
      </div>
    </section>
  );
}
