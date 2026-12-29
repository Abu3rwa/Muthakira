const day = (ago) => new Date(Date.now() - ago * 86_400_000).toISOString();
const packages = [
  { id: 'p1', name: { ar: 'باقة البداية', en: 'Starter' }, credits: 20, price_sdg: 5000 },
  { id: 'p2', name: { ar: 'باقة المذاكرة', en: 'Study' }, credits: 50, price_sdg: 11000 },
  { id: 'p3', name: { ar: 'باقة الشهادة', en: 'Certificate' }, credits: 120, price_sdg: 24000 },
];
const request = (id, status, item, extra = {}) => ({
  id, status, payment_code: `BKR-${id.toUpperCase()}`, package: item, receiving_account: '0000000', base_amount_sdg: item.price_sdg, amount_increment: 7,
  bank: { bank_name: 'بنك تجريبي', account_name: 'حساب تجريبي', account_number: '0000000' },
  expected_amount_sdg: item.price_sdg + 7, duplicate_across_accounts: false, reference: null, sender_name: null,
  submitted_at: null, decided_at: null, reject_reason: null, created_at: day(0), receipt: null, ...extra,
});
const receipt = { id: 'r0', content_type: 'image/png', size_bytes: 91_000, uploaded_at: day(3), extraction_status: 'done' };

export const fakeMoney = () => ({
  packages,
  payments: [
    request('q1', 'needs_info', packages[1], { created_at: day(3), submitted_at: day(3), receipt, reject_reason: 'صورة الإشعار غير واضحة. أعد رفعها من فضلك.' }),
    request('q2', 'approved', packages[0], { created_at: day(20), submitted_at: day(20), decided_at: day(19), receipt }),
    request('q3', 'expired', packages[2], { created_at: day(40) }),
  ],
  receipts: new Map(),
  ledger: Array.from({ length: 57 }, (_, index) => ({
    id: `l${index}`, entry_type: ['spend', 'purchase', 'free_grant', 'expiry', 'admin_adjust'][index % 5], amount: [-10, 20, 5, -3, 2][index % 5],
    lot_id: null, payment_id: null, reason: index % 5 === 4 ? 'هدية تشجيع' : null, created_at: day(Math.floor(index / 3)),
  })),
});

export function moneyRoutes(store, FakeError) {
  const mine = (id) => {
    const found = store.payments.find((item) => item.id === id);
    if (!found) throw new FakeError(404, 'PAYMENT_REQUEST_NOT_FOUND');
    return found;
  };
  return [
    ['GET', /^\/wallet\/ledger$/, ({ query }) => {
      const limit = Number(query.get('limit') ?? 50);
      const from = Number(query.get('cursor') ?? 0);
      return [200, { items: store.ledger.slice(from, from + limit), next_cursor: from + limit < store.ledger.length ? String(from + limit) : null }];
    }],
    ['GET', /^\/payments\/requests$/, () => [200, { items: store.payments.map(({ receipt: _, ...item }) => item) }]],
    ['POST', /^\/payments\/requests$/, ({ body }) => {
      const created = request(`n${store.payments.length + 1}`, 'pending_payment', store.packages.find((item) => item.id === body.packageId));
      store.payments.unshift(created);
      return [201, { request: created }];
    }],
    ['GET', /^\/payments\/requests\/([^/]+)$/, ({ params: [id] }) => [200, mine(id)]],
    ['POST', /^\/payments\/requests\/([^/]+)\/cancel$/, ({ params: [id] }) => {
      if (mine(id).status !== 'pending_payment') throw new FakeError(409, 'PAYMENT_NOT_CANCELLABLE');
      return [200, Object.assign(mine(id), { status: 'cancelled' })];
    }],
    ['POST', /^\/payments\/requests\/([^/]+)\/receipt$/, ({ params: [id], body }) => [200, Object.assign(mine(id), {
      status: 'submitted', reference: body.reference, sender_name: body.senderName ?? null, submitted_at: day(0), receipt: store.receipts.get(body.receiptId) ?? mine(id).receipt,
    })]],
    ['POST', /^\/payments\/receipts$/, ({ body }) => {
      const file = body.get('file');
      const saved = { id: `r${store.receipts.size + 1}`, content_type: file.type, size_bytes: file.size, uploaded_at: day(0), extraction_status: file.type === 'application/pdf' ? 'off' : 'pending', file };
      store.receipts.set(saved.id, saved);
      return [201, { ...saved }];
    }],
    ['GET', /^\/payments\/receipts\/([^/]+)$/, ({ params: [id] }) => {
      const saved = store.receipts.get(id);
      return [200, Object.assign(saved, { extraction_status: 'done', extracted_reference: '20261229001', extracted_sender_name: 'اسم تجريبي' })];
    }],
    ['GET', /^\/payments\/receipts\/([^/]+)\/file$/, ({ params: [id] }) => {
      const saved = store.receipts.get(id);
      const pixel = Uint8Array.from(atob('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=='), (char) => char.charCodeAt(0));
      return [200, new Response(saved?.file ?? pixel, { headers: { 'Content-Type': saved?.content_type ?? 'image/png' } })];
    }],
  ];
}
