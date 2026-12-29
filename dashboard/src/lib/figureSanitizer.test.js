import { describe, expect, it } from 'vitest';
import cases from '../test/fixtures/figure-xss.json';
import { sanitizeFigureContent } from './figureSanitizer.js';

const hasTag = (html, tag) => new RegExp(`<${tag}(?![-a-z0-9])`, 'i').test(html);

describe('sanitizeFigureContent', () => {
  it.each(cases.map((entry) => [entry.name, entry]))('neutralises %s', (_, entry) => {
    const result = sanitizeFigureContent({ content: entry.content, format: 'svg' });
    expect(result.ok).toBe(true);
    const lower = result.html.toLowerCase();
    for (const tag of entry.tags ?? []) {
      if (entry.name === 'javascript link') expect(hasTag(result.html, 'a')).toBe(false);
      else expect(hasTag(result.html, tag)).toBe(false);
    }
    for (const value of entry.values ?? []) expect(lower).not.toContain(value.toLowerCase());
    if (entry.events) {
      expect(lower).not.toContain('onload');
      expect(lower).not.toContain('onclick');
      expect(lower).not.toContain('alert(1)');
    }
    expect(lower).not.toContain('<script');
  });

  it('keeps a safe SVG intact and reports what it removed', () => {
    const content =
      '<svg viewBox="0 0 20 20" role="img" aria-label="مربع">' +
      '<style>.x{fill:red}</style>' +
      '<rect class="x" width="20" height="20" onmouseover="alert(1)"/></svg>';
    const result = sanitizeFigureContent({ content, format: 'svg' });

    expect(result.ok).toBe(true);
    expect(result.html).toContain('<svg');
    expect(result.html).toContain('viewBox="0 0 20 20"');
    expect(result.html).toContain('aria-label="مربع"');
    expect(result.html).not.toContain('onmouseover');
    expect(result.html).not.toContain('<style');
    expect(result.html).not.toContain('alert(1)');
    expect(result.removed.tags).toContain('style');
    expect(result.removed.attributes).toContain('onmouseover');
  });

  it('rewrites an unsafe url reference but keeps a local one', () => {
    const unsafe = sanitizeFigureContent({
      content: '<svg viewBox="0 0 10 10"><rect fill="url(https://x.test/a)" width="10" height="10"/></svg>',
      format: 'svg',
    });
    expect(unsafe.ok).toBe(true);
    expect(unsafe.html).not.toContain('url(https');
    expect(unsafe.removed.attributes).toContain('fill');

    const safe = sanitizeFigureContent({
      content: '<svg viewBox="0 0 10 10"><rect fill="url(#grad)" width="10" height="10"/></svg>',
      format: 'svg',
    });
    expect(safe.ok).toBe(true);
    expect(safe.html).toContain('url(#grad)');
  });

  it('rejects drawings without an svg or without a viewBox', () => {
    expect(sanitizeFigureContent({ content: '', format: 'svg' })).toEqual({ ok: false, reason: 'empty' });
    expect(sanitizeFigureContent({ content: '<p>old content</p>', format: 'svg' })).toEqual({
      ok: false,
      reason: 'no_svg',
    });
    expect(sanitizeFigureContent({ content: '<svg><rect/></svg>', format: 'svg' })).toEqual({
      ok: false,
      reason: 'no_viewbox',
    });
    expect(
      sanitizeFigureContent({ content: '<p>lead</p><svg viewBox="0 0 1 1"></svg>', format: 'svg' }),
    ).toEqual({ ok: false, reason: 'not_svg' });
  });

  it('lets an html figure wrap the svg in prose', () => {
    const result = sanitizeFigureContent({
      content: '<p><strong>خريطة</strong></p><svg viewBox="0 0 5 5"><rect width="5" height="5"/></svg>',
      format: 'html',
    });
    expect(result.ok).toBe(true);
    expect(result.html).toContain('<p><strong>خريطة</strong></p>');
    expect(result.html).toContain('<svg');
  });

  it('passes an interactive document through untouched for the sandbox frame', () => {
    const content = '<!doctype html><html><body><script>1</script></body></html>';
    const result = sanitizeFigureContent({ content, format: 'interactive' });
    expect(result).toEqual({
      ok: true,
      html: content,
      removed: { tags: [], attributes: [], styles: [] },
    });
  });
});
