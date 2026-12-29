import { content } from '../content/ar';
import { SectionHeading } from './ui/SectionHeading';
import { Reveal } from './ui/Reveal';
import { Icon } from './ui/Icon';

export function FreeVsCredits() {
  const t = content.freeVsCredits;

  return (
    <section className="section" aria-labelledby="free-title">
      <div className="container">
        <SectionHeading id="free-title" title={t.title} subtitle={t.subtitle} />

        <Reveal className="split">
          <div className="card split__card">
            <div className="split__head">
              <span className="icon-tile">
                <Icon name="check" size={22} />
              </span>
              <h3 className="split__title">{t.freeTitle}</h3>
            </div>
            <p className="split__note">{t.freeNote}</p>
            <ul className="split__list">
              {t.free.map((item) => (
                <li className="split__item" key={item}>
                  <Icon name="check" size={16} />
                  <span>{item}</span>
                </li>
              ))}
            </ul>
          </div>

          <div className="card split__card">
            <div className="split__head">
              <span className="icon-tile">
                <Icon name="wallet" size={22} />
              </span>
              <h3 className="split__title">{t.paidTitle}</h3>
            </div>
            <p className="split__note">{t.paidNote}</p>
            <ul className="split__list">
              {t.paid.map((item) => (
                <li className="split__paid" key={item.label}>
                  <span>{item.label}</span>
                  <span className="split__cost">{item.cost}</span>
                </li>
              ))}
            </ul>
          </div>
        </Reveal>
      </div>
    </section>
  );
}
