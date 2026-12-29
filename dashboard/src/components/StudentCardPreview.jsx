import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import Icon from './Icon.jsx';
import BlockView from './BlockView.jsx';
import { blocksPlainText } from '../lib/libraryContent.js';

/**
 * Reads like the phone: front first, hint and answer only after the reader
 * asks. The answer blocks are not rendered before the reveal, so a screenshot
 * of the front cannot leak them.
 */
export default function StudentCardPreview({ frontBlocks, hintBlocks, backBlocks, language = 'ar' }) {
  const { t } = useTranslation();
  const [hintOpen, setHintOpen] = useState(false);
  const [answerOpen, setAnswerOpen] = useState(false);
  const hasHint = Boolean(blocksPlainText(hintBlocks).trim());
  const dir = language === 'ar' ? 'rtl' : 'ltr';

  return (
    <div className="card-preview">
      <div className="card-preview__screen" dir={dir} lang={language} data-testid="student-card-preview">
        <span className="card-preview__label">{t('library.cardPrompt')}</span>
        <BlockView blocks={frontBlocks} />

        {hasHint && !answerOpen ? (
          hintOpen ? (
            <div className="card-preview__hint">
              <span className="card-preview__label">{t('library.hintLabel')}</span>
              <BlockView blocks={hintBlocks} />
            </div>
          ) : (
            <button type="button" className="btn btn--ghost btn--sm" onClick={() => setHintOpen(true)}>
              <Icon name="spark" size={14} />
              {t('library.showHint')}
            </button>
          )
        ) : null}

        {answerOpen ? (
          <div className="card-preview__answer">
            <span className="card-preview__label">{t('library.cardAnswer')}</span>
            <BlockView blocks={backBlocks} />
          </div>
        ) : (
          <button type="button" className="btn btn--primary btn--sm" onClick={() => setAnswerOpen(true)}>
            <Icon name="eye" size={14} />
            {t('library.showAnswer')}
          </button>
        )}
      </div>
      <p className="muted card-preview__caption">{t('library.previewHint')}</p>
    </div>
  );
}
