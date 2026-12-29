import { useState } from 'react';
import { Icon } from '../../ui/index.jsx';

/* The three pictures of the intro, drawn as small copies of real screens. The last one can be tried. */

const Pill = ({ tone = '', icon, children }) => <span className={`mock-pill t-label-small ${tone}`}>{icon && <Icon name={icon} size={13} />}{children}</span>;

export const LessonMock = () => (
  <div className="mock">
    <p className="row wrap" style={{ gap: '4px 8px' }}><Pill>النحو</Pill><Pill tone="plain">الصف الثالث الثانوي</Pill></p>
    <p className="t-title-medium naskh" style={{ paddingBlockStart: 12, fontWeight: 700 }}>المرفوعات من الأسماء</p>
    <p className="t-label-small muted" style={{ paddingBlockStart: 2 }}>الدرس ٢ من ١٢</p>
    <hr className="divider" style={{ marginBlock: 12 }} />
    <p className="naskh muted mock-text">العلمُ نورٌ يهدي صاحبه، و<mark>المرفوعاتُ</mark> أربعة: الفاعل، ونائب الفاعل، والمبتدأ، وخبر المبتدأ.</p>
    <p className="row t-label-small muted" style={{ paddingBlockStart: 12 }}><span className="mock-bar grow"><span /></span>٣٥٪</p>
  </div>
);

const Answer = ({ letter, state = '', onClick, children }) => {
  const Tag = onClick ? 'button' : 'div';
  return (
    <Tag className={`mock-answer t-body-small ${state}`} {...(onClick ? { type: 'button', onClick } : {})}>
      <span className="t-label-small">{letter}</span><span className="grow one-line">{children}</span>
      {state && <Icon name={state === 'right' ? 'check_circle_rounded' : 'cancel_rounded'} size={17} />}
    </Tag>
  );
};

export const ExamMock = () => (
  <div className="mock">
    <p className="row wrap" style={{ gap: '4px 8px' }}><Pill>امتحان ٢٠٢٤</Pill><Pill tone="good" icon="check_rounded">الإجابات ظاهرة</Pill></p>
    <p className="t-body-medium mock-question">٤) ما إعراب كلمة «نورٌ» في «العلمُ نورٌ»؟</p>
    <div className="stack stretch" style={{ gap: 6 }}><Answer letter="أ" state="right">خبر مرفوع</Answer><Answer letter="ب">فاعل مرفوع</Answer><Answer letter="ج">مفعول به منصوب</Answer></div>
    <p className="row t-label-small mock-good" style={{ gap: 6, paddingBlockStart: 12 }}><Icon name="check_circle_rounded" size={15} />الإجابة الصحيحة محددة بالأخضر</p>
  </div>
);

const OPTIONS = ['مبتدأ مرفوع', 'فاعل مرفوع', 'مفعول به منصوب'];

export function Demo() {
  const [picked, setPicked] = useState(null);
  const answered = picked !== null;
  const right = picked === 0;
  return (
    <div className="mock">
      <div className="row" style={{ minHeight: 32 }}>
        <Pill>سؤال تجريبي</Pill>
        <span className="grow t-label-small muted" style={{ textAlign: 'end' }}>{answered ? 'أعد المحاولة' : 'اضغط على الإجابة'}</span>
        {answered && <button type="button" className="mock-again" aria-label="إعادة السؤال" onClick={() => setPicked(null)}><Icon name="refresh_rounded" size={18} /></button>}
      </div>
      <p className="t-body-medium mock-question" style={{ paddingBlockStart: 6 }}>ما إعراب «العلمُ» في «العلمُ نورٌ»؟</p>
      <div className="stack stretch" style={{ gap: 6 }}>
        {OPTIONS.map((option, index) => <Answer key={option} letter={'أبج'[index]} state={!answered ? '' : index === 0 ? 'right' : index === picked ? 'wrong' : ''} onClick={answered ? undefined : () => setPicked(index)}>{option}</Answer>)}
      </div>
      <p className={`row t-label-medium ${!answered ? 'muted' : right ? 'mock-good' : 'error-text'}`} role="status" style={{ gap: 6, paddingBlockStart: 12 }}>
        <Icon name={!answered ? 'touch_app_rounded' : right ? 'check_circle_rounded' : 'info_rounded'} size={16} />
        <span className="grow one-line">{!answered ? 'اختر إجابة واحدة' : right ? 'أحسنت! «العلمُ» مبتدأ مرفوع.' : 'ليست هذه. الصحيح: «مبتدأ مرفوع».'}</span>
      </p>
    </div>
  );
}
