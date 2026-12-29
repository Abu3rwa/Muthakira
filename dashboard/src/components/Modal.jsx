import { useEffect, useRef } from 'react';
import { createPortal } from 'react-dom';
import { useTranslation } from 'react-i18next';
import Icon from './Icon.jsx';

// Open dialogs, oldest first. Only the topmost one reacts to Escape and Tab so a
// dialog opened from inside another (e.g. the exercise editor) closes on its own.
const modalStack = [];

function isTopmost(node) {
  return modalStack[modalStack.length - 1] === node;
}

export default function Modal({
  title,
  description,
  onClose,
  children,
  footer,
  wide = false,
  labelledBy,
  portal = false,
}) {
  const { t } = useTranslation();
  const panel = useRef(null);
  const titleId = labelledBy ?? 'modal-title';
  const onCloseRef = useRef(onClose);
  onCloseRef.current = onClose;

  useEffect(() => {
    const node = panel.current;
    if (node) modalStack.push(node);
    const previous = document.activeElement;
    const focusable = panel.current?.querySelector(
      'input:not([type="hidden"]), textarea, select, button, [href], [tabindex]:not([tabindex="-1"])',
    );
    focusable?.focus();

    const onKeyDown = (event) => {
      if (!isTopmost(node)) return;
      if (event.key === 'Escape') {
        event.stopPropagation();
        onCloseRef.current?.();
        return;
      }
      if (event.key !== 'Tab' || !panel.current) return;
      const items = [
        ...panel.current.querySelectorAll(
          'input:not([type="hidden"]):not(:disabled), textarea:not(:disabled), select:not(:disabled), button:not(:disabled), [href], [tabindex]:not([tabindex="-1"])',
        ),
      ];
      if (!items.length) return;
      const first = items[0];
      const last = items[items.length - 1];
      if (event.shiftKey && document.activeElement === first) {
        event.preventDefault();
        last.focus();
      } else if (!event.shiftKey && document.activeElement === last) {
        event.preventDefault();
        first.focus();
      }
    };

    document.addEventListener('keydown', onKeyDown);
    return () => {
      document.removeEventListener('keydown', onKeyDown);
      const index = modalStack.indexOf(node);
      if (index >= 0) modalStack.splice(index, 1);
      if (previous instanceof HTMLElement) previous.focus();
    };
  }, []);

  const content = (
    <div
      className="modal"
      onMouseDown={(event) => {
        if (event.target === event.currentTarget && isTopmost(panel.current)) onClose?.();
      }}
    >
      <div
        className={`modal__panel${wide ? ' modal__panel--wide' : ''}`}
        role="dialog"
        aria-modal="true"
        aria-labelledby={titleId}
        ref={panel}
      >
        <div className="modal__head row">
          <div className="grow">
            <h2 id={titleId}>{title}</h2>
            {description ? <p>{description}</p> : null}
          </div>
          <button type="button" className="icon-btn" onClick={onClose} aria-label={t('app.close')}>
            <Icon name="close" />
          </button>
        </div>
        {children ? <div className="modal__body">{children}</div> : null}
        {footer ? <div className="modal__foot">{footer}</div> : null}
      </div>
    </div>
  );

  return portal ? createPortal(content, document.body) : content;
}