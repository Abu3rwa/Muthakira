export function SectionHeading({ id, title, subtitle }) {
  return (
    <div className="section__head">
      <h2 className="section__title" id={id}>
        {title}
      </h2>
      {subtitle ? <p className="section__sub">{subtitle}</p> : null}
    </div>
  );
}
