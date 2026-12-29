import { content } from '../content/ar';
import { SectionHeading } from './ui/SectionHeading';
import { Reveal } from './ui/Reveal';

export function SubjectShelf() {
  const t = content.subjects;

  return (
    <section className="subjects" aria-labelledby="subjects-title">
      <div className="container">
        <SectionHeading id="subjects-title" title={t.title} subtitle={t.subtitle} />

        <Reveal>
          <div className="shelf">
            <ul className="shelf__row">
              {t.books.map((book) => (
                <li key={book.name} className="spine" style={{ '--spine': book.color }}>
                  <span className="spine__name">{book.name}</span>
                </li>
              ))}
            </ul>
            <div className="shelf__plank" aria-hidden="true" />
          </div>
        </Reveal>
      </div>
    </section>
  );
}
