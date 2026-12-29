import { beforeEach, describe, expect, it } from 'vitest';
import { screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { Route, Routes } from 'react-router-dom';
import PaymentDetailPage from './PaymentDetailPage.jsx';
import {
  OWNER,
  authenticatedState,
  english,
  jsonResponse,
  renderWithProviders,
  stubFetch,
} from '../test/helpers.jsx';

const payment = (overrides = {}) => ({
  id: 'p1',
  payment_code: 'MO-000031',
  status: 'submitted',
  student: { id: 'u1', name: 'Sara Ahmed', email: 'sara@example.test', phone: null },
  package: { name: { ar: 'حزمة', en: 'Revision pack' }, credits: 300 },
  base_amount_sdg: 14000,
  amount_increment: 17,
  expected_amount_sdg: 14017,
  reference: 'BK-778120',
  sender_name: 'Sara',
  receiving_account: '1234567890',
  bank: { account_name: 'Mothakira', account_number: '1234567890', bank_name: 'Bankak' },
  created_at: '2026-11-11T10:00:00.000Z',
  submitted_at: '2026-11-11T10:05:00.000Z',
  decided_at: null,
  resubmission_count: 0,
  duplicate_across_accounts: false,
  checklist: {
    amount_matches: true,
    date_recent: true,
    reference_matches: false,
    receiver_account_ours: false,
  },
  receipts: [],
  ...overrides,
});

function stubDetail(payload) {
  return stubFetch((url) => {
    if (url.endsWith('/admin/payments/p1')) return jsonResponse(payload);
    if (url.endsWith('/approve')) return jsonResponse({ message: 'ok', request_id: 'p1', credits: 300 });
    return jsonResponse({ items: [], total: 0 });
  });
}

function renderDetail(user = OWNER) {
  return renderWithProviders(
    <Routes>
      <Route path="/payments/:id" element={<PaymentDetailPage />} />
    </Routes>,
    { preloadedState: authenticatedState(user), route: '/payments/p1' },
  );
}

beforeEach(async () => {
  await english();
  localStorage.clear();
});

describe('PaymentDetailPage', () => {
  it('hydrates the checklist saved by an earlier review', async () => {
    stubDetail(payment());
    renderDetail();

    const amount = await screen.findByLabelText(/Amount matches the exact amount/);
    const date = screen.getByLabelText(/Transfer date is recent/);
    const reference = screen.getByLabelText(/Reference matches the receipt/);
    const receiver = screen.getByLabelText(/Receiver account is ours/);

    expect(amount).toBeChecked();
    expect(date).toBeChecked();
    expect(reference).not.toBeChecked();
    expect(receiver).not.toBeChecked();
    expect(screen.getByRole('button', { name: 'Approve and grant credits' })).toBeDisabled();
  });

  it('enables approval only once every checklist item is ticked', async () => {
    stubDetail(payment({ checklist: null }));
    renderDetail();

    const amount = await screen.findByLabelText(/Amount matches the exact amount/);
    const date = screen.getByLabelText(/Transfer date is recent/);
    const reference = screen.getByLabelText(/Reference matches the receipt/);
    const receiver = screen.getByLabelText(/Receiver account is ours/);
    const approve = screen.getByRole('button', { name: 'Approve and grant credits' });

    expect(approve).toBeDisabled();
    await userEvent.click(amount);
    await userEvent.click(date);
    await userEvent.click(reference);
    await userEvent.click(receiver);
    expect(approve).not.toBeDisabled();
  });

  it('shows read-only details to a role without payments.review', async () => {
    stubDetail(payment());
    renderDetail({ ...OWNER, role: 'content_editor' });

    expect(
      await screen.findByText('Only payment reviewers can decide this request. You can read the details.'),
    ).toBeInTheDocument();
    expect(screen.getByLabelText(/Amount matches the exact amount/)).toBeDisabled();
    expect(screen.getByRole('button', { name: 'Approve and grant credits' })).toBeDisabled();
    expect(screen.getByRole('button', { name: 'Reject' })).toBeDisabled();
  });
});
