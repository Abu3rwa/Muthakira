import { useState } from 'react';
import { content } from '../content/ar';
import { SectionHeading } from './ui/SectionHeading';
import { Reveal } from './ui/Reveal';
import { Icon } from './ui/Icon';

export function Faq() {
  const t = content.faq;
  const [openIndex, setOpenIndex] = useState(null);

  const toggle = (index) => {
    setOpenIndex((current) => (current === index ? null : index));
  };

  return (
    <section className="section" id="faq" aria-labelledby="faq-title">
      <div className="container">
        <SectionHeading id="faq-title" title={t.title} subtitle={t.subtitle} />

        <Reveal>
          <div className="faq">
            {t.items.map((item, index) => {
              const isOpen = openIndex === index;
              return (
                <div className="faq__item" key={item.q}>
                  <h3 className="faq__h">
                    <button
                      type="button"
                      className="faq__q"
                      id={`faq-q-${index}`}
                      aria-expanded={isOpen}
                      aria-controls={`faq-a-${index}`}
                      onClick={() => toggle(index)}
                    >
                      <span>{item.q}</span>
                      <Icon name="chevron" size={18} className="faq__chevron" />
                    </button>
                  </h3>
                  {isOpen ? (
                    <div
                      className="faq__a"
                      id={`faq-a-${index}`}
                      role="region"
                      aria-labelledby={`faq-q-${index}`}
                    >
                      {item.a}
                    </div>
                  ) : null}
                </div>
              );
            })}
          </div>
        </Reveal>
      </div>
    </section>
  );
}
