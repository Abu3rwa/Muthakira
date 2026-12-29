import { act, render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { api, ApiClientError } from '../lib/api.js';
import i18n from '../i18n/index.js';
import en from '../i18n/en.json';
import ar from '../i18n/ar.json';
import ActivityEditor from './ActivityEditor.jsx';
import ActivityWebPreview from './ActivityWebPreview.jsx';

vi.mock('../lib/api.js', async (importOriginal) => {
  const original = await importOriginal();
  return { ...original, api: { ...original.api, get: vi.fn(), put: vi.fn() } };
});

const copy = en.activities.webPreview;
const states = en.activities.webStates;
const status = (overrides = {}) => ({
  enabled: true,
  approved: true,
  approved_version: 3,
  stale: false,
  eligible: true,
  reason: null,
  version: 3,
  disabled: false,
  activity_id: 'a1',
  ...overrides,
});
const pausedStatus = (overrides = {}) => status({ disabled: true, ...overrides });
const failure = (code = 'INTERNAL_ERROR', httpStatus = 500) =>
  new ApiClientError({ status: httpStatus, code });
const deferred = () => {
  let resolve;
  const promise = new Promise((done) => { resolve = done; });
  return { promise, resolve };
};
const editorProps = {
  mode: 'edit',
  activity: { id: 'a1', title: 'Map', instructions: 'Explore the map.', html_version: 3 },
  subjects: [],
  currentHtml: '<p>Map</p>',
  saving: false,
  error: null,
  canManageAccess: true,
  onClose: () => {},
  onSubmit: () => {},
};

beforeEach(async () => {
  api.get.mockReset().mockResolvedValue(status());
  api.put.mockReset().mockResolvedValue(status());
  await i18n.changeLanguage('en');
});

describe('ActivityWebPreview', () => {
  it('explains the model while loading and offers no action until ready', async () => {
    const pending = deferred();
    api.get.mockReturnValueOnce(pending.promise);
    render(<ActivityWebPreview activityId="a1" />);

    expect(screen.getByText(copy.loading)).toBeInTheDocument();
    expect(screen.getByText(copy.independent)).toBeInTheDocument();
    expect(screen.getByText(copy.auto)).toBeInTheDocument();
    expect(screen.getByText(copy.trial)).toBeInTheDocument();
    expect(screen.getByText(copy.copyWarning)).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: copy.enable })).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: copy.disable })).not.toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Refresh' })).toBeDisabled();
    expect(api.get).toHaveBeenCalledWith('/admin/web-activities/a1');

    await act(async () => { pending.resolve(status()); });
    expect(screen.queryByText(copy.loading)).not.toBeInTheDocument();
    expect(screen.getByText(copy.live)).toBeInTheDocument();
    expect(screen.getByRole('button', { name: copy.disable })).toBeEnabled();
    expect(screen.queryByRole('button', { name: copy.enable })).not.toBeInTheDocument();
  });

  it('shows a normalized load failure and retries without writing', async () => {
    api.get.mockRejectedValueOnce(failure('NETWORK_ERROR', 0));
    const submit = vi.fn((event) => event.preventDefault());
    render(<form onSubmit={submit}><ActivityWebPreview activityId="a1" /></form>);

    expect(await screen.findByRole('alert')).toHaveTextContent(copy.loadFailed);
    expect(screen.getByRole('alert')).toHaveTextContent(en.errors.NETWORK_ERROR);
    expect(screen.queryByRole('button', { name: copy.enable })).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: copy.disable })).not.toBeInTheDocument();

    await userEvent.click(screen.getByRole('button', { name: 'Try again' }));
    expect(await screen.findByText(copy.live)).toBeInTheDocument();
    expect(api.get).toHaveBeenCalledTimes(2);
    expect(api.put).not.toHaveBeenCalled();
    expect(submit).not.toHaveBeenCalled();
  });

  it('pauses a live activity and pins the fetched version', async () => {
    const pending = deferred();
    api.put.mockReturnValueOnce(pending.promise);
    render(<ActivityWebPreview activityId="a1" />);

    expect(await screen.findByText(copy.live)).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: copy.disable }));

    expect(api.put).toHaveBeenCalledWith('/admin/web-activities/a1', {
      enabled: false, expected_version: 3,
    });
    expect(screen.getByText('Saving…')).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: copy.disable })).not.toBeInTheDocument();
    expect(screen.queryByText(copy.saved)).not.toBeInTheDocument();

    await act(async () => { pending.resolve(pausedStatus()); });
    expect(screen.getByText(copy.saved)).toBeInTheDocument();
    expect(screen.getByText(copy.paused)).toBeInTheDocument();
    expect(screen.getByRole('button', { name: copy.enable })).toBeEnabled();
  });

  it('re-enables a paused activity without touching the main form', async () => {
    api.get.mockResolvedValue(pausedStatus());
    api.put.mockResolvedValueOnce(status());
    render(<ActivityWebPreview activityId="a1" />);

    expect(await screen.findByText(copy.paused)).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: copy.enable }));

    expect(api.put).toHaveBeenCalledWith('/admin/web-activities/a1', {
      enabled: true, expected_version: 3,
    });
    expect(await screen.findByText(copy.live)).toBeInTheDocument();
    expect(screen.getByText(copy.saved)).toBeInTheDocument();
  });

  it.each([
    ['not_published', states.reason.not_published],
    ['archived', states.reason.archived],
    ['invalid_html', states.reason.invalid_html],
  ])('explains why %s cannot play and offers no switch', async (reason, message) => {
    api.get.mockResolvedValue(status({ eligible: false, reason, disabled: true }));
    render(<ActivityWebPreview activityId="a1" />);

    expect(await screen.findByText(copy.hidden)).toBeInTheDocument();
    expect(screen.getByText(message)).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: copy.enable })).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: copy.disable })).not.toBeInTheDocument();
    expect(api.put).not.toHaveBeenCalled();
  });

  it('still lets owners act when the global setting is off and notes a newer revision', async () => {
    api.get.mockResolvedValue(status({ enabled: false, stale: true }));
    render(<ActivityWebPreview activityId="a1" />);

    expect(await screen.findByText(copy.globallyDisabled)).toBeInTheDocument();
    expect(screen.getByText(copy.staleHint)).toBeInTheDocument();
    expect(screen.getByRole('button', { name: copy.disable })).toBeEnabled();
  });

  it('shows a failed write as an error and keeps the current state', async () => {
    api.put.mockRejectedValueOnce(failure());
    render(<ActivityWebPreview activityId="a1" />);

    await userEvent.click(await screen.findByRole('button', { name: copy.disable }));
    expect(await screen.findByRole('alert')).toHaveTextContent(copy.saveFailed);
    expect(screen.queryByText(copy.saved)).not.toBeInTheDocument();
    expect(screen.getByText(copy.live)).toBeInTheDocument();
    expect(screen.getByRole('button', { name: copy.disable })).toBeEnabled();
    expect(api.put).toHaveBeenCalledTimes(1);
  });

  it.each([
    ['WEB_ACTIVITY_VERSION_CHANGED', copy.versionChanged, status({ version: 4 })],
    ['WEB_ACTIVITY_NOT_ELIGIBLE', copy.notEligibleError, status({ eligible: false, reason: 'archived' })],
  ])('refreshes status on %s without retrying the write', async (code, message, refreshed) => {
    api.get.mockResolvedValueOnce(status()).mockResolvedValueOnce(refreshed);
    api.put.mockRejectedValueOnce(failure(code, 409));
    render(<ActivityWebPreview activityId="a1" />);

    await screen.findByText(copy.live);
    await userEvent.click(screen.getByRole('button', { name: copy.disable }));

    expect(await screen.findByRole('alert')).toHaveTextContent(message);
    await waitFor(() => expect(api.get).toHaveBeenCalledTimes(2));
    expect(screen.getByText(`Published version: ${refreshed.version}`)).toBeInTheDocument();
    expect(api.put).toHaveBeenCalledTimes(1);
    expect(screen.queryByText(copy.saved)).not.toBeInTheDocument();
  });

  it('blocks writes if the conflict refresh fails and offers a read retry', async () => {
    api.get.mockResolvedValueOnce(status()).mockRejectedValueOnce(failure('NETWORK_ERROR', 0));
    api.put.mockRejectedValueOnce(failure('WEB_ACTIVITY_VERSION_CHANGED', 409));
    render(<ActivityWebPreview activityId="a1" />);

    await screen.findByText(copy.live);
    await userEvent.click(screen.getByRole('button', { name: copy.disable }));

    expect(await screen.findByText(copy.loadFailed)).toBeInTheDocument();
    expect(screen.getByText(copy.versionChanged)).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: copy.disable })).not.toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'Try again' }));
    expect(await screen.findByText(copy.live)).toBeInTheDocument();
    expect(api.put).toHaveBeenCalledTimes(1);
  });

  it('reloads for a changed activity id and ignores an old pending read', async () => {
    const pending = deferred();
    api.get
      .mockReturnValueOnce(pending.promise)
      .mockResolvedValueOnce(status({ activity_id: 'a2', version: 8 }));
    const { rerender } = render(<ActivityWebPreview activityId="a1" />);
    rerender(<ActivityWebPreview activityId="a2" />);

    expect(await screen.findByText('Published version: 8')).toBeInTheDocument();
    await act(async () => { pending.resolve(pausedStatus({ version: 9 })); });
    expect(screen.queryByText('Published version: 9')).not.toBeInTheDocument();
    expect(screen.getByRole('button', { name: copy.disable })).toBeInTheDocument();
    expect(api.get).toHaveBeenNthCalledWith(2, '/admin/web-activities/a2');
    rerender(<ActivityWebPreview activityId="a2" />);
    expect(api.get).toHaveBeenCalledTimes(2);
  });

  it('ignores an old pending write when the activity changes', async () => {
    const pending = deferred();
    api.put.mockReturnValueOnce(pending.promise);
    const { rerender } = render(<ActivityWebPreview activityId="a1" />);
    await screen.findByText(copy.live);
    await userEvent.click(screen.getByRole('button', { name: copy.disable }));

    api.get.mockResolvedValueOnce(status({ activity_id: 'a2', version: 8 }));
    rerender(<ActivityWebPreview activityId="a2" />);
    await screen.findByText('Published version: 8');
    await act(async () => { pending.resolve(pausedStatus()); });

    expect(screen.queryByText(copy.saved)).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: copy.enable })).not.toBeInTheDocument();
    expect(screen.getByRole('button', { name: copy.disable })).toBeInTheDocument();
  });

  it('provides matching English and standard Arabic copy', async () => {
    expect(Object.keys(ar.activities.webPreview).sort()).toEqual(Object.keys(copy).sort());
    expect(Object.keys(ar.activities.webStates).sort()).toEqual(Object.keys(states).sort());
    await i18n.changeLanguage('ar');
    api.get.mockResolvedValue(status({ enabled: false }));
    render(<ActivityWebPreview activityId="a1" />);

    expect(screen.getByRole('heading', { name: 'التجربة عبر الموقع' })).toBeInTheDocument();
    expect(await screen.findByText(ar.activities.webPreview.globallyDisabled)).toBeInTheDocument();
    expect(screen.getByText(ar.activities.webPreview.trial)).toBeInTheDocument();
    expect(screen.getByText(ar.activities.webPreview.copyWarning)).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'إيقاف عبر الموقع' })).toBeEnabled();
  });
});

describe('ActivityEditor website preview integration', () => {
  it.each([
    ['content editor / nonowner', { canManageAccess: false }],
    ['unspecified permission', { canManageAccess: undefined }],
    ['new activity', { mode: 'create', activity: null }],
    ['edit without a persisted id', { activity: { title: 'Unsaved' } }],
  ])('does not mount or fetch for %s', (_, overrides) => {
    render(<ActivityEditor {...editorProps} {...overrides} />);
    expect(screen.queryByRole('heading', { name: copy.title })).not.toBeInTheDocument();
    expect(api.get).not.toHaveBeenCalled();
    expect(api.put).not.toHaveBeenCalled();
  });

  it('saves owner switches independently and leaves the main form intact', async () => {
    const onSubmit = vi.fn();
    api.put.mockResolvedValueOnce(pausedStatus()).mockResolvedValueOnce(status());
    render(<ActivityEditor {...editorProps} onSubmit={onSubmit} />);
    const panel = screen.getByRole('region', { name: copy.title });
    expect(await within(panel).findByText(copy.live)).toBeInTheDocument();

    await userEvent.clear(screen.getByLabelText(/^Title/));
    await userEvent.type(screen.getByLabelText(/^Title/), 'Unsaved title');
    await userEvent.click(within(panel).getByRole('button', { name: copy.disable }));
    await within(panel).findByText(copy.paused);
    await userEvent.click(within(panel).getByRole('button', { name: copy.enable }));
    await within(panel).findByText(copy.saved);
    await userEvent.click(within(panel).getByRole('button', { name: 'Refresh' }));
    await within(panel).findByText(copy.live);

    for (const button of within(panel).getAllByRole('button')) {
      expect(button).toHaveAttribute('type', 'button');
    }
    expect(onSubmit).not.toHaveBeenCalled();
    expect(screen.getByLabelText(/^Title/)).toHaveValue('Unsaved title');
    expect(api.put).toHaveBeenCalledTimes(2);

    await userEvent.click(screen.getByRole('button', { name: 'Save activity' }));
    expect(onSubmit).toHaveBeenCalledTimes(1);
    expect(onSubmit).toHaveBeenCalledWith(expect.objectContaining({
      meta: expect.objectContaining({ title: 'Unsaved title' }),
      html: null,
      access: { access_mode: 'free', unlock_cost_credits: 0, access_duration_days: null },
    }));
    expect(api.put).toHaveBeenCalledTimes(2);
  });
});
