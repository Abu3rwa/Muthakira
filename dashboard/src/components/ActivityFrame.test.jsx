import { act, fireEvent, render, screen } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import ActivityFrame from './ActivityFrame.jsx';
import { ACTIVITY_BLOCKED_DOCUMENT } from '../lib/activityHtml.js';

const HTML = '<!doctype html><html><head><title>Sudan</title></head><body>map</body></html>';

function frame() {
  return screen.getByTitle('Sudan map');
}

describe('ActivityFrame', () => {
  it('runs the document in an opaque origin with no permissions', () => {
    render(<ActivityFrame html={HTML} title="Sudan map" />);
    const element = frame();
    expect(element).toHaveAttribute('sandbox', 'allow-scripts');
    expect(element.getAttribute('allow')).toContain("camera 'none'");
    expect(element).toHaveAttribute('referrerpolicy', 'no-referrer');
    expect(element.getAttribute('srcdoc')).toContain('Content-Security-Policy');
  });

  it('stops the frame and reports once when the document navigates itself', () => {
    const onBlocked = vi.fn();
    render(<ActivityFrame html={HTML} title="Sudan map" onBlocked={onBlocked} />);
    const element = frame();

    fireEvent.load(element);
    expect(onBlocked).not.toHaveBeenCalled();

    fireEvent.load(element);
    expect(onBlocked).toHaveBeenCalledTimes(1);
    expect(element.getAttribute('srcdoc')).toBe(ACTIVITY_BLOCKED_DOCUMENT);

    fireEvent.load(element);
    expect(onBlocked).toHaveBeenCalledTimes(1);
  });

  it('runs a newly pasted document normally after an earlier block', () => {
    const onBlocked = vi.fn();
    const { rerender } = render(<ActivityFrame html={HTML} title="Sudan map" onBlocked={onBlocked} />);
    const first = frame();
    act(() => {
      fireEvent.load(first);
      fireEvent.load(first);
    });
    expect(onBlocked).toHaveBeenCalledTimes(1);

    rerender(<ActivityFrame html="<p>second</p>" title="Second" onBlocked={onBlocked} />);
    const second = screen.getByTitle('Second');
    expect(second.getAttribute('srcdoc')).toContain('<p>second</p>');
    expect(second.getAttribute('srcdoc')).not.toBe(ACTIVITY_BLOCKED_DOCUMENT);

    act(() => {
      fireEvent.load(second);
    });
    expect(onBlocked).toHaveBeenCalledTimes(1);
  });

  it('refuses to run a document over the upload limit', () => {
    render(<ActivityFrame html={'a'.repeat(6 * 1024 * 1024)} title="Huge" />);
    expect(screen.queryByTitle('Huge')).toBeNull();
    expect(screen.getByText('This activity is too large to preview.')).toBeInTheDocument();
  });

  it('shows guidance instead of an empty frame before anything is pasted', () => {
    render(<ActivityFrame html="" title="Empty" />);
    expect(screen.queryByTitle('Empty')).toBeNull();
    expect(screen.getByText('Paste an HTML document to preview it.')).toBeInTheDocument();
  });
});
