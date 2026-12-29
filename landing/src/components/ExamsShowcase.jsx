import { content } from '../content/ar';
import { SectionHeading } from './ui/SectionHeading';
import { Reveal } from './ui/Reveal';
import { Badge } from './ui/Badge';
import { Icon } from './ui/Icon';

export function ExamsShowcase() {
  const t = content.exams;

  return (
    <section className="section" id="exams" aria-labelledby="exams-title">
      <div className="container">
        <SectionHeading id="exams-title" title={t.title} subtitle={t.subtitle} />

        <div className="exams__grid">
          <Reveal className="exam-stack">
            {t.cards.map((card) => (
              <article className="card exam-card" key={`${card.subject}-${card.session}`}>
                <div className="exam-card__top">
                  <h3 className="exam-card__subject">{card.subject}</h3>
                  <Icon name="key" size={19} />
                </div>
                <div className="exam-card__meta">
                  <span>{card.session}</span>
                  <span>{card.marks}</span>
                  <span>{card.duration}</span>
                </div>
                <div className="exam-card__badges">
                  {card.badges.map((badge) => (
                    <Badge key={badge} variant={badge}>
                      {t.badges[badge]}
                    </Badge>
                  ))}
                  <span className="exam-card__report">
                    <Icon name="alert" size={13} />
                    {t.badges.report}
                  </span>
                </div>
              </article>
            ))}
          </Reveal>

          <Reveal>
            <div className="card topics">
              <div className="topics__head">
                <h3 className="topics__title">{t.topicsTitle}</h3>
                <Badge variant="example">{t.topicsNote}</Badge>
              </div>
              <ul className="topics__list">
                {t.topics.map((topic) => (
                  <li key={topic.name}>
                    <div className="topic__row">
                      <span>{topic.name}</span>
                      <span className="topic__count">{topic.count}</span>
                    </div>
                    <div
                      className="topic__bar"
                      role="img"
                      aria-label={`${topic.name}: ${topic.count}`}
                    >
                      <span className="topic__fill" style={{ '--w': `${topic.value}%` }} />
                    </div>
                  </li>
                ))}
              </ul>
              <p className="topics__note">{t.topicsFootnote}</p>
            </div>
          </Reveal>
        </div>
      </div>
    </section>
  );
}
