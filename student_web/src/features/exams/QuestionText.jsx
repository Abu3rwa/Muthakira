import { ContentText } from '../../ui/index.jsx';
import { FigureByKey, RichText } from '../content/RichText.jsx';
import { splitTable } from './exams.js';

export const Path = ({ children }) => <span className="path-pill t-label-small" dir="ltr">{children}</span>;

export function StimulusBlock({ stimulus }) {
  return (
    <div className="stimulus stack stretch gap-xxs">
      {stimulus.title && <ContentText as="p" className="t-label-large muted">{stimulus.title}</ContentText>}
      {stimulus.kind === 'figure'
        ? <FigureByKey name={stimulus.figure_key ?? stimulus.text} />
        : <RichText className={`reading ${stimulus.text.length > 600 ? 'reading-long' : ''}`}>{stimulus.text}</RichText>}
    </div>
  );
}

/** What a question asks. A table inside it is drawn as one, unless the student fills it in. */
export function QuestionText({ question, className = 't-body-large prompt', withTable = true }) {
  const { words, table } = question.type === 'table_fill' ? splitTable(question.text) : { words: question.text, table: null };
  return (
    <>
      {words && <RichText className={className}>{words}</RichText>}
      {table && withTable && (
        <div className="grid-scroll"><table className="grid t-body-medium">
          <thead><tr>{table.headers.map((header, index) => <th key={index}><RichText>{header}</RichText></th>)}</tr></thead>
          <tbody>{table.rows.map((row, at) => <tr key={at}>{row.map((cell, index) => <td key={index}><RichText>{cell}</RichText></td>)}</tr>)}</tbody>
        </table></div>
      )}
    </>
  );
}
