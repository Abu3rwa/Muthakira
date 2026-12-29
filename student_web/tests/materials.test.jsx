import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { createMemoryRouter } from 'react-router-dom';
import { beforeEach, expect, test } from 'vitest';
import { App, routes } from '../src/app/App.jsx';
import { setTransport, tokens } from '../src/core/api.js';
import { reloadPrefs, setPref } from '../src/core/prefs.js';
import { createFakeServer } from '../src/dev/fakeServer.js';
import { session } from '../src/features/auth/session.js';
import { prepareTextFile } from '../src/features/materials/materials.js';

let server;
let user;
let lose;
beforeEach(() => {
  server = createFakeServer();
  lose = null;
  setTransport(async (url, options) => {
    const reply = await server.fetch(url, options);
    if (lose?.test(`${options.method} ${url}`)) { lose = null; throw new TypeError('lost'); }
    return reply;
  });
  session.set({ status: 'unknown', user: null, profile: null, recoveryCode: null });
  reloadPrefs();
  setPref('locale', 'en');
  setPref('digits', 'western');
  tokens.save({ access_token: 'fake-access-0', refresh_token: 'fake-refresh-0' });
  user = userEvent.setup();
});
const open = (path) => {
  const router = createMemoryRouter(routes, { initialEntries: [path] });
  return Object.assign(router, render(<App router={router} />));
};
const asked = (method, pattern) => server.store.requests.filter((item) => item.method === method && pattern.test(item.path));
const material = (extra = {}) => ({ id: 'm1', class_level: '3', subject: 'التاريخ', language: 'ar', kind: 'text', original_name: 'pasted-text', bytes: 400, created_at: '2026-12-01T09:00:00.000Z', ...extra });

test('a pasted lesson is checked, saved, and listed', async () => {
  const router = open('/practice/materials');
  await screen.findByText('No materials yet');
  await user.click(screen.getByRole('link', { name: 'Add material' }));
  expect(await screen.findByRole('radio', { name: /^Secondary 3/ })).toBeChecked();
  await user.type(screen.getByLabelText('Material text'), 'قصير');
  await user.click(screen.getByRole('button', { name: 'Save' }));
  expect(screen.getByText('Enter a subject.')).toBeInTheDocument();
  expect(screen.getByText('The text is too short. Add at least 100 characters.')).toBeInTheDocument();
  expect(asked('POST', /materials/)).toHaveLength(0);
  await user.click(await screen.findByRole('button', { name: 'التاريخ' }));
  await user.click(screen.getByLabelText('Material text'));
  await user.paste('درس طويل عن تاريخ السودان. '.repeat(5));
  await user.click(screen.getByRole('button', { name: 'Save' }));
  await waitFor(() => expect(asked('POST', /materials\/text$/)).toHaveLength(1));
  expect(asked('POST', /materials\/text$/)[0].body).toMatchObject({ classLevel: '3', subject: 'التاريخ', language: 'en' });
  await waitFor(() => expect(router.state.location.pathname).toBe('/practice/materials'));
  expect(await screen.findByText('No questions yet')).toBeInTheDocument();
});

test('questions are made once, after the price and a yes, then the set opens', async () => {
  server.store.materials.push(material());
  server.store.generationSteps = 0;
  open('/practice/materials/m1/generate');
  expect(await screen.findByText('This costs 5 credits.')).toBeInTheDocument();
  const confirm = screen.getByRole('button', { name: 'Confirm generation' });
  expect(confirm).toBeDisabled();
  await user.click(screen.getByRole('radio', { name: '8' }));
  await user.click(screen.getByRole('checkbox'));
  await user.click(confirm);
  expect(await screen.findByText('Your private set is ready. Open it to practise.')).toBeInTheDocument();
  expect(asked('POST', /generations$/)).toHaveLength(1);
  expect(asked('POST', /generations$/)[0].body).toMatchObject({ materialId: 'm1', count: 8 });
  expect(screen.getByText('Charged 5 credits.')).toBeInTheDocument();
  expect(screen.getByRole('link', { name: 'Open the set' })).toHaveAttribute('href', '/exams/e1');
});

test('a lost reply finds the same request, and the list still shows it under way', async () => {
  server.store.materials.push(material());
  server.store.generationSteps = 50;
  const router = open('/practice/materials/m1/generate');
  await user.click(await screen.findByRole('checkbox'));
  lose = /POST .*generations$/;
  await user.click(screen.getByRole('button', { name: 'Confirm generation' }));
  expect(await screen.findByText('Generating questions…')).toBeInTheDocument();
  expect(server.store.operations.size).toBe(1);
  router.unmount();
  open('/practice/materials');
  expect(await screen.findByText('In progress')).toBeInTheDocument();
  expect(screen.queryByRole('link', { name: 'Generate questions' })).toBeNull();
});

test('a failed set says nothing was charged and can be tried again', async () => {
  server.store.materials.push(material({ kind: 'image', original_name: 'page.jpg' }));
  server.store.jobs.push({ id: 'j1', material_id: 'm1', class_level: '3', subject: 'التاريخ', count: 5, status: 'failed', credits_charged: 0, exam_id: null, error_code: 'AI_CONTENT_UNSAFE', created_at: '2026-12-02T09:00:00.000Z' });
  const router = open('/practice/materials');
  expect(await screen.findByText('page.jpg')).toBeInTheDocument();
  expect(screen.getByText('The questions failed the safety check; nothing was charged.')).toBeInTheDocument();
  expect(screen.getByRole('link', { name: 'Generate questions' })).toBeInTheDocument();
  router.unmount();
  open('/practice/materials/generations/j1');
  expect(await screen.findByText('Nothing was charged.')).toBeInTheDocument();
});

test('text files are read before they are sent', async () => {
  await expect(prepareTextFile(new File(['short'], 'a.txt'))).rejects.toMatchObject({ textKey: 'materialTooShort' });
  const ready = await prepareTextFile(new File(['x'.repeat(200)], 'lesson.md'));
  expect(ready.blob.type).toBe('text/markdown');
});
