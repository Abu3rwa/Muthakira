import { content } from '../content/ar';
import { SectionHeading } from './ui/SectionHeading';
import { Reveal } from './ui/Reveal';
import { Icon } from './ui/Icon';

const ICONS = ['key', 'ai', 'wallet', 'replay', 'notes'];

export function Trust() {
  const t = content.trust;

  return (
    <section className="section section--tinted" aria-labelledby="trust-title">
      <div className="container">
        <SectionHeading id="trust-title" title={t.title} subtitle={t.subtitle} />

        <Reveal className="trust__grid">
          {t.items.map((item, index) => (
            <article className="card trust__item" key={item.title}>
              <span className="icon-tile">
                <Icon name={ICONS[index]} size={22} />
              </span>
              <h3 className="trust__title">{item.title}</h3>
              <p className="trust__text">{item.text}</p>
            </article>
          ))}
        </Reveal>
      </div>
    </section>
  );
}
