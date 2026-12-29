import { beforeEach, describe, expect, it } from 'vitest';
import { makeStore } from '../../app/store.js';
import { fetchAiUsage, runAiTest } from './aiSlice.js';
import { errorResponse, jsonResponse, signIn, stubFetch, urlOf } from '../../test/helpers.jsx';

const SUMMARY = {
  month: '2026-11',
  enabled: true,
  configured: true,
  model: 'gpt-5.4-mini',
  budget_usd: 50,
  spend_usd: 0.01,
  remaining_usd: 49.99,
  calls: 2,
  failed_calls: 0,
  credits_charged: 4,
  input_tokens: 1000,
  output_tokens: 400,
  by_feature: [{ feature: 'grading', calls: 2, spend_usd: 0.01, credits: 4 }],
};

const usageRow = (overrides = {}) => ({
  id: 'u1',
  user: { id: 's1', name: 'سارة' },
  feature: 'grading',
  model: 'gpt-5.4-mini',
  prompt_version: 'grading-v1',
  input_tokens: 800,
  output_tokens: 200,
  cached_tokens: 0,
  cost_usd: 0.005,
  credits_charged: 2,
  status: 'ok',
  error_code: null,
  created_at: '2026-11-11T10:00:00.000Z',
  ...overrides,
});

describe('ai slice', () => {
  beforeEach(() => {
    localStorage.clear();
    signIn();
  });

  it('loads usage with the summary and server pagination', async () => {
    const fetchMock = stubFetch(() => jsonResponse({ summary: SUMMARY, items: [usageRow()], total: 1 }));
    const store = makeStore();

    await store.dispatch(fetchAiUsage({ skip: 0 }));

    const state = store.getState().ai.usage;
    expect(state.status).toBe('ready');
    expect(state.items).toHaveLength(1);
    expect(state.summary.model).toBe('gpt-5.4-mini');
    expect(state.summary.remaining_usd).toBe(49.99);
    expect(urlOf(fetchMock.mock.calls[0])).toContain('/admin/ai/usage?limit=50&skip=0');
  });

  it('passes the feature filter to the server', async () => {
    const fetchMock = stubFetch(() => jsonResponse({ summary: SUMMARY, items: [], total: 0 }));
    const store = makeStore();

    await store.dispatch(fetchAiUsage({ filters: { feature: 'generation' }, skip: 0 }));

    expect(urlOf(fetchMock.mock.calls[0])).toContain('/admin/ai/usage?feature=generation&limit=50&skip=0');
    expect(store.getState().ai.usage.filters.feature).toBe('generation');
  });

  it('stores the self-test result', async () => {
    const result = { ok: true, configured: true, enabled: true, model: 'gpt-5.4-mini', base_url: 'https://api.openai.com/v1', latency_ms: 120, code: null, error: null };
    const fetchMock = stubFetch(() => jsonResponse(result));
    const store = makeStore();

    await store.dispatch(runAiTest());

    expect(store.getState().ai.test.result).toEqual(result);
    expect(store.getState().ai.test.running).toBe(false);
    const call = fetchMock.mock.calls[0];
    expect(urlOf(call)).toContain('/admin/ai/test');
    expect(call[1].method).toBe('POST');
  });

  it('keeps a failed usage fetch distinguishable from an empty ledger', async () => {
    stubFetch(() => errorResponse(500, 'INTERNAL_ERROR'));
    const store = makeStore();

    await store.dispatch(fetchAiUsage({ skip: 0 }));

    const state = store.getState().ai.usage;
    expect(state.status).toBe('error');
    expect(state.error.code).toBe('INTERNAL_ERROR');
    expect(state.items).toEqual([]);
    expect(state.summary).toBeNull();
  });
});