import { content } from '../content/ar';
import { SectionHeading } from './ui/SectionHeading';
import { Reveal } from './ui/Reveal';
import { Icon } from './ui/Icon';

export function FeatureGrid() {
  const t = content.features;

  return (
    <section className="section section--tinted" id="features" aria-labelledby="features-title">
      <div className="container">
        <SectionHeading id="features-title" title={t.title} subtitle={t.subtitle} />

        <Reveal className="features__grid">
          {t.items.map((feature) => (
            <article className="card feature" key={feature.title}>
              <span className="icon-tile">
                <Icon name={feature.icon} size={22} />
              </span>
              <h3 className="feature__title">{feature.title}</h3>
              <p className="feature__text">{feature.text}</p>
            </article>
          ))}
        </Reveal>
      </div>
    </section>
  );
}
