import { expect, test, vi } from 'vitest';
import { cleanTask, FRAME_PERMISSIONS, listenToFrame, mergeTasks, prepareDocument } from '../src/features/activities/bridge.js';

test('the frame never shares this site\'s origin or opens windows', () => {
  expect(FRAME_PERMISSIONS).not.toMatch(/same-origin|top-navigation|popups/);
});

test('our script comes first and saved text cannot break out of it', () => {
  const page = prepareDocument('<!DOCTYPE html><html><head lang="ar"><title>x</title></head></html>', { note: '</script><script>alert(1)</script>' });
  expect(page.indexOf('<script>(')).toBe('<!DOCTYPE html><html><head lang="ar">'.length);
  expect(page).not.toContain('</script><script>alert');
  expect(prepareDocument('<body>hi</body>')).toMatch(/^<script>/);
  expect(prepareDocument('<!doctype html><p>hi')).toMatch(/^<!doctype html><script>/);
  // "$&" in a page or saved value must survive unchanged.
  expect(prepareDocument('<html><p>$& $1</p>', { a: '$&' })).toContain('$& $1');
});

test('only what the server accepts is kept', () => {
  expect(cleanTask({ id: ' q1 ', status: 'correct', attempts: 900, extra: 'x' })).toEqual({ id: 'q1', status: 'correct', attempts: 50 });
  expect(cleanTask({ id: 'q1', status: 'winner' })).toBeNull();
  expect(cleanTask(null)).toBeNull();
  const full = mergeTasks([], Array.from({ length: 250 }, (_, i) => ({ id: `q${i}`, status: 'correct' })));
  expect(full).toHaveLength(200);
  expect(mergeTasks(full, { id: 'q1', status: 'incorrect' }).find(({ id }) => id === 'q1').status).toBe('incorrect');
});

test('messages from any other window are ignored', () => {
  const frame = { contentWindow: window };
  const onTask = vi.fn();
  const stop = listenToFrame(() => frame, { onTask });
  const send = (source, data) => window.dispatchEvent(new MessageEvent('message', { source, data }));
  send(null, { channel: 'bakir-activity', type: 'task', value: 1 });
  send(window, { channel: 'other', type: 'task', value: 1 });
  expect(onTask).not.toHaveBeenCalled();
  send(window, { channel: 'bakir-activity', type: 'task', value: 1 });
  expect(onTask).toHaveBeenCalledOnce();
  stop();
});
