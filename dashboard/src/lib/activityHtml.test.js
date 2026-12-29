import { describe, expect, it } from 'vitest';
import {
  ACTIVITY_BLOCKED_DOCUMENT,
  ACTIVITY_CSP,
  ACTIVITY_MAX_HTML_BYTES,
  ACTIVITY_SANDBOX,
  activityHtmlBytes,
  isActivityHtmlTooLarge,
  isUnexpectedFrameLoad,
  prepareActivityHtml,
} from './activityHtml.js';

describe('activity isolation policy', () => {
  it('grants scripts only, with no origin, navigation, popup or form access', () => {
    expect(ACTIVITY_SANDBOX).toBe('allow-scripts');
    for (const token of [
      'allow-same-origin',
      'allow-top-navigation',
      'allow-popups',
      'allow-forms',
      'allow-downloads',
      'allow-modals',
    ]) {
      expect(ACTIVITY_SANDBOX).not.toContain(token);
    }
  });

  it('denies every fetch-capable directive that is not inline or data', () => {
    expect(ACTIVITY_CSP).toContain("default-src 'none'");
    expect(ACTIVITY_CSP).toContain("connect-src 'none'");
    expect(ACTIVITY_CSP).toContain("script-src 'unsafe-inline'");
    expect(ACTIVITY_CSP).toContain("style-src 'unsafe-inline'");
    expect(ACTIVITY_CSP).toContain('img-src data: blob:');
    expect(ACTIVITY_CSP).toContain("frame-src 'none'");
    expect(ACTIVITY_CSP).toContain("worker-src 'none'");
    expect(ACTIVITY_CSP).toContain("form-action 'none'");
    expect(ACTIVITY_CSP).toContain("base-uri 'none'");
    expect(ACTIVITY_CSP).not.toMatch(/https?:/);
    expect(ACTIVITY_CSP).not.toContain("'unsafe-eval'");
  });

  it('keeps the replacement document script-free', () => {
    expect(ACTIVITY_BLOCKED_DOCUMENT).not.toContain('<script');
    expect(ACTIVITY_BLOCKED_DOCUMENT).toContain('Content-Security-Policy');
  });
});

describe('prepareActivityHtml', () => {
  it('injects the policy inside an existing head, before authored content', () => {
    const source = '<!doctype html><html><head><title>Sudan</title></head><body>x</body></html>';
    const { html, injected } = prepareActivityHtml(source);
    expect(injected).toBe(true);
    expect(html.indexOf('Content-Security-Policy')).toBeLessThan(html.indexOf('<title>'));
    expect(html).toContain('<title>Sudan</title>');
  });

  it('prepends the policy when the author omitted a head', () => {
    const { html, injected } = prepareActivityHtml('<p>hello</p>');
    expect(injected).toBe(true);
    expect(html.startsWith('<meta http-equiv="Content-Security-Policy"')).toBe(true);
    expect(html.endsWith('<p>hello</p>')).toBe(true);
  });

  it('leaves an empty document empty so nothing runs', () => {
    expect(prepareActivityHtml('')).toEqual({ html: '', injected: false });
    expect(prepareActivityHtml('   ')).toEqual({ html: '', injected: false });
    expect(prepareActivityHtml(null)).toEqual({ html: '', injected: false });
  });

  it('does not let an authored policy replace the injected one', () => {
    const source =
      '<html><head><meta http-equiv="Content-Security-Policy" content="default-src *"></head><body></body></html>';
    const { html } = prepareActivityHtml(source);
    expect(html.indexOf("default-src 'none'")).toBeLessThan(html.indexOf('default-src *'));
  });
});

describe('size limit', () => {
  it('counts UTF-8 bytes rather than characters', () => {
    expect(activityHtmlBytes('abc')).toBe(3);
    expect(activityHtmlBytes('السودان')).toBe(14);
  });

  it('allows a document at the limit and refuses one byte over', () => {
    const atLimit = 'a'.repeat(10);
    expect(isActivityHtmlTooLarge(atLimit, 10)).toBe(false);
    expect(isActivityHtmlTooLarge(`${atLimit}a`, 10)).toBe(true);
    expect(ACTIVITY_MAX_HTML_BYTES).toBe(5 * 1024 * 1024);
  });
});

describe('frame load policy', () => {
  it('accepts only the first load', () => {
    expect(isUnexpectedFrameLoad(1)).toBe(false);
    expect(isUnexpectedFrameLoad(2)).toBe(true);
    expect(isUnexpectedFrameLoad(3)).toBe(true);
  });
});
