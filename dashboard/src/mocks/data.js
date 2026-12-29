const oid = (n) => String(n).padStart(24, '0');
const ago = (minutes) => new Date(Date.now() - minutes * 60000).toISOString();

export const ADMIN_PASSWORD = 'Mothakira#2026';

const admins = [
  { id: oid(1), email: 'owner@mothakira.test', phone: '0912345678', name: 'أمينة المالك', role: 'owner' },
  { id: oid(2), email: 'reviewer@mothakira.test', phone: '0912345679', name: 'مراجع الدفعات', role: 'payment_reviewer' },
  { id: oid(3), email: 'editor@mothakira.test', phone: '0912345680', name: 'محرّر المحتوى', role: 'content_editor' },
];

const students = [
  { id: oid(11), email: 'sara@example.test', phone: '0911111111', name: 'سارة عبد الله', class_level: 'الصف الثالث الثانوي', stream: 'علمي', language: 'ar', balance: 240, reserved: 20 },
  { id: oid(12), email: 'mohamed@example.test', phone: '0922222222', name: 'محمد إبراهيم', class_level: 'الصف الثالث الثانوي', stream: 'أدبي', language: 'ar', balance: 60, reserved: 0 },
  { id: oid(13), email: 'reem@example.test', phone: '0933333333', name: 'ريم حسن', class_level: 'الصف الثاني الثانوي', stream: 'علمي', language: 'ar', balance: 0, reserved: 0 },
  { id: oid(14), email: 'omer@example.test', phone: null, name: 'Omer Khalid', class_level: 'Grade 12', stream: 'science', language: 'en', balance: 500, reserved: 0 },
];

const packages = [
  { id: oid(21), name: { ar: 'باقة البداية', en: 'Starter' }, credits: 100, price_sdg: 5000, active: true, sort_order: 1, created_at: ago(90000), updated_at: ago(90000) },
  { id: oid(22), name: { ar: 'باقة المراجعة', en: 'Revision' }, credits: 300, price_sdg: 14000, active: true, sort_order: 2, created_at: ago(80000), updated_at: ago(4000) },
  { id: oid(23), name: { ar: 'باقة الفصل الكامل', en: 'Full term' }, credits: 800, price_sdg: 35000, active: true, sort_order: 3, created_at: ago(70000), updated_at: ago(70000) },
  { id: oid(24), name: { ar: 'باقة 2025 القديمة', en: 'Legacy 2025' }, credits: 200, price_sdg: 8000, active: false, sort_order: 9, created_at: ago(200000), updated_at: ago(20000) },
];

const bank = { bank_name: 'بنك الخرطوم — بنكك', account_name: 'مذكرة للتعليم', account_number: '1234567890' };

const payments = [
  { id: oid(31), student: 11, pkg: 22, status: 'submitted', reference: 'BK-778120', minutes: 35, receipt: 'png', suffix: 17 },
  { id: oid(32), student: 12, pkg: 21, status: 'under_review', reference: 'BK-778121', minutes: 120, receipt: 'pdf', suffix: 42 },
  { id: oid(33), student: 13, pkg: 23, status: 'submitted', reference: 'BK-778122', minutes: 240, receipt: null, suffix: 8 },
  { id: oid(34), student: 14, pkg: 23, status: 'approved', reference: 'BK-770001', minutes: 2600, receipt: 'png', suffix: 3 },
  { id: oid(35), student: 12, pkg: 22, status: 'rejected', reference: 'BK-770002', minutes: 4300, receipt: 'png', suffix: 91 },
  { id: oid(36), student: 11, pkg: 21, status: 'pending_payment', reference: null, minutes: 15, receipt: null, suffix: 64 },
  { id: oid(37), student: 13, pkg: 21, status: 'needs_info', reference: 'BK-770003', minutes: 8000, receipt: 'png', suffix: 27 },
];

const aiUsage = [
  { id: oid(81), minutes: 18, student: 11, feature: 'grading', model: 'mock-grading-model', input_tokens: 820, output_tokens: 190, cached_tokens: 0, cost_usd: 0.0021, credits: 2, status: 'ok', error_code: null },
  { id: oid(82), minutes: 55, student: 14, feature: 'grading', model: 'mock-grading-model', input_tokens: 760, output_tokens: 150, cached_tokens: 0, cost_usd: 0.0019, credits: 2, status: 'ok', error_code: null },
  { id: oid(83), minutes: 90, student: 12, feature: 'generation', model: 'mock-generation-model', input_tokens: 2100, output_tokens: 1400, cached_tokens: 512, cost_usd: 0.0094, credits: 4, status: 'ok', error_code: null },
  { id: oid(84), minutes: 150, student: null, feature: 'test', model: 'mock-grading-model', input_tokens: 120, output_tokens: 24, cached_tokens: 0, cost_usd: 0.0004, credits: 0, status: 'failed', error_code: 'AI_UPSTREAM_ERROR' },
];

const topics = [
  { key: 'algebra', name_ar: 'الجبر', name_en: 'Algebra' },
  { key: 'geometry', name_ar: 'الهندسة', name_en: 'Geometry' },
  { key: 'grammar', name_ar: 'النحو', name_en: 'Grammar' },
  { key: 'reading', name_ar: 'القراءة', name_en: 'Reading' },
  { key: 'mechanics', name_ar: 'الميكانيكا', name_en: 'Mechanics' },
  { key: 'organic_chemistry', name_ar: 'الكيمياء العضوية', name_en: 'Organic chemistry' },
];

const question = (examId, n, fields) => ({
  id: `${examId}q${n}`,
  parent_id: null,
  path: String(n),
  type: 'mcq',
  stimulus_id: null,
  text: '',
  options: [],
  marks: 1,
  sort_order: n,
  difficulty: 2,
  access: 'paid',
  practice_eligible: true,
  key_status: 'official',
  marking_method: 'auto_exact',
  is_container: false,
  children_count: 0,
  key: null,
  accepted_alternatives: [],
  criteria: [],
  rubric_version: null,
  rubric_kind: null,
  content_version: 1,
  model_answer: null,
  explanation: null,
  key_raw: null,
  topic_keys: [],
  normalisation: [],
  misconceptions: [],
  key_version: 1,
  key_verifier_ids: [],
  key_verified_at: ago(5000),
  created_at: ago(6000),
  updated_at: ago(5000),
  ...fields,
});

const mathQuestions = (examId) => [
  question(examId, 1, {
    type: 'container',
    text: 'السؤال الأول: الجبر والدوال',
    marks: 0,
    is_container: true,
    children_count: 3,
    access: 'paid',
    practice_eligible: false,
    key_status: 'official',
    marking_method: null,
  }),
  question(examId, 2, {
    parent_id: `${examId}q1`,
    path: '1.أ',
    text: 'إذا كانت د(س) = ٢س + ٣ فإن د(٤) تساوي:',
    options: ['١١', '١٠', '٩', '١٢'],
    key: 'أ',
    marks: 2,
    sort_order: 1,
    access: 'trial',
    topic_keys: ['algebra'],
    explanation: 'بالتعويض المباشر: ٢×٤ + ٣ = ١١.',
    normalisation: ['arabic_digits', 'trim'],
  }),
  question(examId, 3, {
    parent_id: `${examId}q1`,
    path: '1.ب',
    text: 'حل المعادلة: س² − ٥س + ٦ = ٠',
    type: 'short_answer',
    key: ['٢', '٣'],
    accepted_alternatives: ['2', '3', 'س=٢، س=٣'],
    marks: 3,
    sort_order: 2,
    marking_method: 'auto_set',
    topic_keys: ['algebra'],
    key_status: 'verified',
    criteria: [
      {
        id: 'roots',
        text: 'إيجاد جذري المعادلة',
        marks: 3,
        required_points: ['الجذر س = ٢', 'الجذر س = ٣'],
        acceptable_equivalents: ['س=2', 'س=3', '2 و 3'],
      },
    ],
    rubric_version: 1,
    rubric_kind: 'points',
    model_answer: 'بتحليل س² − ٥س + ٦ = (س − ٢)(س − ٣) = ٠ نجد س = ٢ أو س = ٣.',
  }),
  question(examId, 4, {
    parent_id: `${examId}q1`,
    path: '1.ج',
    text: 'اشرح خطوات إيجاد معكوس الدالة د(س) = (س − ١) / ٢.',
    type: 'essay',
    marks: 5,
    sort_order: 3,
    marking_method: 'self_mark',
    practice_eligible: false,
    key_status: 'draft',
    criteria: [
      {
        id: 'swap',
        text: 'استبدال د(س) بـ ص ثم تبادل المتغيرين',
        marks: 2,
        full_credit: 'يكتب ص = (س − ١)/٢ ثم يبدل المتغيرين صراحةً.',
        partial_credit: 'يذكر الاستبدال أو التبديل دون إتمام الخطوة الأخرى.',
        zero_credit: 'لا يذكر الاستبدال ولا التبديل.',
      },
      {
        id: 'solve',
        text: 'حل المعادلة بالنسبة إلى ص',
        marks: 2,
        full_credit: 'يعزل ص بخطوات جبرية صحيحة حتى ص = ٢س + ١.',
        partial_credit: 'يبدأ العزل بخطوة صحيحة ثم يخطئ في النتيجة.',
        zero_credit: 'لا يحاول الحل أو الخطوات كلها خاطئة.',
      },
      {
        id: 'final',
        text: 'كتابة المعكوس بصيغة صحيحة',
        marks: 1,
        full_credit: 'يكتب د⁻¹(س) = ٢س + ١ بصيغة نهائية سليمة.',
        partial_credit: 'النتيجة صحيحة لكن الصيغة النهائية ناقصة.',
        zero_credit: 'لا يكتب صيغة نهائية.',
      },
    ],
    rubric_version: 1,
    rubric_kind: 'writing',
    model_answer: 'نضع ص = (س − ١)/٢، نبدل: س = (ص − ١)/٢، ومنه ص = ٢س + ١، أي د⁻¹(س) = ٢س + ١.',
  }),
  question(examId, 5, {
    path: '2',
    type: 'container',
    text: 'السؤال الثاني: الهندسة',
    marks: 0,
    is_container: true,
    children_count: 1,
    sort_order: 2,
    marking_method: null,
    practice_eligible: false,
  }),
  question(examId, 6, {
    parent_id: `${examId}q5`,
    path: '2.أ',
    text: 'مساحة دائرة نصف قطرها ٧ سم تساوي (π = ٢٢/٧):',
    options: ['١٥٤ سم²', '٤٤ سم²', '٢٢ سم²', '٧٧ سم²'],
    key: 'أ',
    marks: 2,
    sort_order: 1,
    stimulus_id: `${examId}s1`,
    topic_keys: ['geometry'],
    access: 'paid',
  }),
];

const exams = [
  {
    id: oid(41),
    exam_key: 'SD-MATH-2025-A',
    exam_year: 2025,
    session: 'الجلسة الأولى',
    class_level: 'الصف الثالث الثانوي',
    stream: 'علمي',
    subject: 'الرياضيات',
    language: 'ar',
    duration_minutes: 120,
    total_marks: 12,
    status: 'published',
    is_free: false,
    unlock_cost: null,
    practice_enabled: true,
    question_count: 6,
    leaf_question_count: 4,
    published_at: ago(3000),
    source: 'وزارة التربية — الخرطوم',
    rights_note: 'ورقة رسمية منشورة للاستخدام التعليمي.',
    rights_status: 'cleared',
    imported_at: ago(6000),
    blocked_reason: null,
    created_at: ago(6000),
    updated_at: ago(3000),
    instructions: 'أجب عن جميع الأسئلة. الزمن ساعتان. استخدم القلم الجاف الأزرق.',
    published_by: oid(1),
    unpublished_at: null,
    blocked_at: null,
    stimuli: [
      { id: `${oid(41)}s1`, stimulus_key: 'fig-1', kind: 'figure', title: 'شكل ١', text: 'دائرة مركزها م ونصف قطرها ٧ سم.', sort_order: 1 },
    ],
    questions: mathQuestions(oid(41)),
  },
  {
    id: oid(42),
    exam_key: 'SD-PHYS-2025-B',
    exam_year: 2025,
    session: 'الجلسة الثانية',
    class_level: 'الصف الثالث الثانوي',
    stream: 'علمي',
    subject: 'الفيزياء',
    language: 'ar',
    duration_minutes: 90,
    total_marks: 4,
    status: 'draft',
    is_free: false,
    unlock_cost: 40,
    practice_enabled: false,
    question_count: 2,
    leaf_question_count: 2,
    published_at: null,
    source: 'مراجعة داخلية',
    rights_note: 'مسودة بانتظار التحقق من المفتاح.',
    rights_status: 'pending',
    imported_at: ago(2000),
    blocked_reason: null,
    created_at: ago(2000),
    updated_at: ago(1500),
    instructions: null,
    published_by: null,
    unpublished_at: null,
    blocked_at: null,
    stimuli: [],
    questions: [
      question(oid(42), 1, {
        path: '1',
        text: 'وحدة قياس القوة في النظام الدولي هي:',
        options: ['نيوتن', 'جول', 'واط', 'باسكال'],
        key: 'أ',
        marks: 2,
        access: 'trial',
        topic_keys: ['mechanics'],
      }),
      question(oid(42), 2, {
        path: '2',
        text: 'جسم كتلته ٢ كجم يتسارع بمقدار ٣ م/ث². احسب القوة المؤثرة.',
        type: 'numeric',
        key: 6,
        marks: 2,
        marking_method: 'auto_numeric',
        topic_keys: ['mechanics'],
        explanation: 'ق = ك × ج = ٢ × ٣ = ٦ نيوتن.',
      }),
    ],
  },
  {
    id: oid(43),
    exam_key: 'SD-ENG-2024-A',
    exam_year: 2024,
    session: 'First session',
    class_level: 'Grade 12',
    stream: 'science',
    subject: 'English',
    language: 'en',
    duration_minutes: 100,
    total_marks: 0,
    status: 'blocked',
    is_free: true,
    unlock_cost: 0,
    practice_enabled: true,
    question_count: 0,
    leaf_question_count: 0,
    published_at: ago(90000),
    source: 'Imported bundle',
    rights_note: 'Taken down: rights unclear.',
    rights_status: 'disputed',
    imported_at: ago(95000),
    blocked_reason: 'حقوق النشر غير واضحة حتى إشعار آخر.',
    created_at: ago(95000),
    updated_at: ago(10000),
    instructions: 'Answer all questions.',
    published_by: oid(1),
    unpublished_at: null,
    blocked_at: ago(10000),
    stimuli: [],
    questions: [],
  },
];

const reports = [
  { id: oid(51), status: 'open', reason: 'المفتاح يقول (ب) والصحيح (أ) لأن التعويض يعطي ١١.', minutes: 90, student: 11, exam: 41, question: 2 },
  { id: oid(52), status: 'open', reason: 'نص السؤال غير واضح: لا توجد وحدة قياس في الخيارات.', minutes: 300, student: 12, exam: 41, question: 6 },
  { id: oid(53), status: 'open', reason: 'The model answer skips a step, please check the marking criteria.', minutes: 1500, student: 14, exam: 41, question: 4 },
  { id: oid(54), status: 'resolved', reason: 'خطأ مطبعي في الخيار (د).', minutes: 9000, student: 13, exam: 42, question: 1, note: 'صُحّح الخيار وأعيد نشر الورقة.', resolvedMinutes: 8000 },
  { id: oid(55), status: 'dismissed', reason: 'أعتقد أن الدرجة قليلة جداً.', minutes: 20000, student: 12, exam: 42, question: 2, note: 'الدرجة مطابقة لتوزيع الوزارة.', resolvedMinutes: 19000 },
];

const audit = [
  { id: oid(61), actor: 1, role: 'owner', action: 'payment.approved', target_type: 'payment_request', target_id: oid(34), minutes: 2500, before: { status: 'submitted', credits_granted: false }, after: { status: 'approved', credits_granted: true, credits: 800 } },
  { id: oid(62), actor: 2, role: 'payment_reviewer', action: 'payment.rejected', target_type: 'payment_request', target_id: oid(35), minutes: 4200, before: { status: 'under_review' }, after: { status: 'rejected', reject_reason: 'المبلغ غير مطابق' } },
  { id: oid(63), actor: 1, role: 'owner', action: 'exams.published', target_type: 'exam', target_id: oid(41), minutes: 3000, before: { status: 'draft' }, after: { status: 'published' } },
  { id: oid(64), actor: 1, role: 'owner', action: 'exams.blocked', target_type: 'exam', target_id: oid(43), minutes: 10000, before: { status: 'published' }, after: { status: 'blocked', blocked_reason: 'حقوق النشر غير واضحة' } },
  { id: oid(65), actor: 3, role: 'content_editor', action: 'exams.imported', target_type: 'exam', target_id: oid(42), minutes: 2000, before: null, after: { exam_key: 'SD-PHYS-2025-B', question_count: 2 } },
  { id: oid(66), actor: 1, role: 'owner', action: 'settings.updated', target_type: 'setting', target_id: 'credits.exam_unlock', minutes: 5000, before: { value: 25 }, after: { value: 30 } },
  { id: oid(67), actor: 1, role: 'owner', action: 'users.blocked', target_type: 'user', target_id: oid(13), minutes: 7000, before: { status: 'active' }, after: { status: 'blocked', blocked_reason: 'بلاغ إساءة استخدام' } },
  { id: oid(68), actor: null, role: null, action: 'exams.unlocked', target_type: 'exam', target_id: oid(41), minutes: 400, before: { unlocked: false }, after: { unlocked: true, cost: 30 } },
  { id: oid(69), actor: 3, role: 'content_editor', action: 'reports.resolved', target_type: 'question_report', target_id: oid(54), minutes: 8000, before: { status: 'open' }, after: { status: 'resolved' } },
];

const settingSpecs = [
  ['bankak.account_name', 'string', 1, 120, bank.account_name],
  ['bankak.account_number', 'string', 4, 40, bank.account_number],
  ['bankak.bank_name', 'string', 1, 120, bank.bank_name],
  ['credits.purchased_expiry_days', 'integer', 0, 3650, 365],
  ['credits.free_expiry_days', 'integer', 0, 3650, 30],
  ['credits.signup_bonus', 'integer', 0, 100000, 20],
  ['credits.default_multiplier', 'integer', 1, 10000, 1],
  ['credits.unit_sdg', 'integer', 1, 100000, 50],
  ['credits.exam_unlock', 'integer', 0, 100000, 30],
  ['payments.max_open_requests', 'integer', 1, 20, 3],
];

export function createSeed() {
  const users = [
    ...admins.map((admin) => ({
      ...admin,
      kind: 'admin',
      status: 'active',
      created_at: ago(120000),
      last_login_at: ago(30),
      blocked_reason: null,
      blocked_at: null,
      blocked_by: null,
      language: 'ar',
      wallet_available: 0,
      profile: null,
      wallet: { balance: 0, reserved: 0, available: 0, next_expiry_at: null },
      ledger: [],
      unlocks_count: 0,
    })),
    ...students.map((student, index) => ({
      id: student.id,
      email: student.email,
      phone: student.phone ?? null,
      name: student.name,
      kind: 'student',
      role: 'student',
      status: index === 2 ? 'blocked' : 'active',
      created_at: ago(50000 + index * 9000),
      last_login_at: ago(60 + index * 400),
      blocked_reason: index === 2 ? 'بلاغ إساءة استخدام' : null,
      blocked_at: index === 2 ? ago(7000) : null,
      blocked_by: index === 2 ? oid(1) : null,
      language: student.language,
      wallet_available: Math.max(0, student.balance - student.reserved),
      profile: { class_level: student.class_level, stream: student.stream, language: student.language },
      wallet: {
        balance: student.balance,
        reserved: student.reserved,
        available: Math.max(0, student.balance - student.reserved),
        next_expiry_at: student.balance ? ago(-40000) : null,
      },
      ledger: [
        { id: `${student.id}l1`, entry_type: 'signup_bonus', amount: 20, lot_id: null, payment_id: null, reason: 'مكافأة التسجيل', created_at: ago(50000 + index * 9000) },
        { id: `${student.id}l2`, entry_type: 'purchase', amount: student.balance, lot_id: `${student.id}lot`, payment_id: oid(34), reason: 'شراء باقة', created_at: ago(2600) },
        { id: `${student.id}l3`, entry_type: 'spend', amount: -30, lot_id: `${student.id}lot`, payment_id: null, reason: 'فتح ورقة', created_at: ago(400) },
      ],
      unlocks_count: index === 0 ? 3 : index,
    })),
  ];

  const paymentRequests = payments.map((entry) => {
    const student = students.find((item) => item.id === oid(entry.student));
    const pkg = packages.find((item) => item.id === oid(entry.pkg));
    const base = pkg.price_sdg;
    const decided = ['approved', 'rejected'].includes(entry.status);
    return {
      id: entry.id,
      status: entry.status,
      payment_code: `MO-${entry.id.slice(-6)}`,
      package: { id: pkg.id, name: pkg.name, credits: pkg.credits, price_sdg: base },
      receiving_account: bank.account_number,
      bank: { ...bank },
      base_amount_sdg: base,
      amount_increment: entry.suffix,
      expected_amount_sdg: base + entry.suffix,
      reference: entry.reference,
      sender_name: student.name,
      duplicate_across_accounts: entry.id === oid(33),
      submitted_at: entry.status === 'pending_payment' ? null : ago(entry.minutes),
      decided_at: decided ? ago(entry.minutes - 30) : null,
      reject_reason: entry.status === 'rejected' ? 'المبلغ المحوّل لا يطابق المبلغ المطلوب.' : null,
      created_at: ago(entry.minutes + 20),
      student: { id: student.id, name: student.name, email: student.email, phone: student.phone ?? null },
      checklist: { amount_matches: false, date_recent: false, reference_matches: false, receiver_account_ours: false },
      resubmission_count: entry.status === 'needs_info' ? 1 : 0,
      receipts: entry.receipt
        ? [
            {
              id: `${entry.id}r1`,
              content_type: entry.receipt === 'pdf' ? 'application/pdf' : 'image/png',
              size_bytes: entry.receipt === 'pdf' ? 18234 : 204800,
              sha256: '9f2c41aa77b0d3e5c1f8a6b4d2e0975318c6a4f2b8d0e6c4a2f8b6d4e0c2a8f6',
              uploaded_at: ago(entry.minutes),
              perceptual_hash: 'a1b2c3d4e5f60718',
              file_url: `/api/v1/admin/receipts/${entry.id}r1/file`,
              kind: entry.receipt,
            },
          ]
        : [],
    };
  });

  const reportRows = reports.map((entry) => {
    const exam = exams.find((item) => item.id === oid(entry.exam));
    const student = students.find((item) => item.id === oid(entry.student));
    const q = exam.questions.find((item) => item.id === `${exam.id}q${entry.question}`);
    return {
      id: entry.id,
      status: entry.status,
      reason: entry.reason,
      created_at: ago(entry.minutes),
      resolution_note: entry.note ?? null,
      resolved_at: entry.resolvedMinutes ? ago(entry.resolvedMinutes) : null,
      resolved_by: entry.resolvedMinutes ? oid(3) : null,
      question: q ? { id: q.id, path: q.path, text: q.text, type: q.type } : null,
      exam: { id: exam.id, exam_key: exam.exam_key, subject: exam.subject },
      user: { id: student.id, name: student.name, email: student.email, phone: student.phone ?? null },
    };
  });

  const aiUsageRows = aiUsage.map((entry) => {
    const student = entry.student ? students.find((item) => item.id === oid(entry.student)) : null;
    return {
      id: entry.id,
      created_at: ago(entry.minutes),
      user: student ? { id: student.id, name: student.name } : null,
      feature: entry.feature,
      model: entry.model,
      input_tokens: entry.input_tokens,
      output_tokens: entry.output_tokens,
      cached_tokens: entry.cached_tokens,
      cost_usd: entry.cost_usd,
      credits_charged: entry.credits,
      status: entry.status,
      error_code: entry.error_code,
    };
  });

  return {
      id: entry.id,
      kind: entry.kind,
      ref_id: entry.ref_id,
      reason: entry.reason,
      payload: entry.payload,
      status: entry.status,
      user: { id: student.id, name: student.name },
      resolution_note: entry.resolution_note ?? null,
      resolved_at: entry.status === 'pending' ? null : ago(entry.minutes - 30),
      created_at: ago(entry.minutes),
    };
  });

  return {
    users,
    packages: packages.map((pkg) => ({ ...pkg })),
    payments: paymentRequests,
    exams: exams.map((exam) => ({ ...exam })),
    topics: topics.map((topic, index) => ({ ...topic, created_at: ago(90000 - index * 1000) })),
    reports: reportRows,
    aiUsage: aiUsageRows,
    audit: audit.map((entry) => ({
      id: entry.id,
      _id: entry.id,
      actor_user_id: entry.actor ? oid(entry.actor) : null,
      actor_role: entry.role,
      action: entry.action,
      target_type: entry.target_type,
      target_id: entry.target_id,
      before: entry.before,
      after: entry.after,
      ip: '197.251.14.22',
      user_agent: 'Mozilla/5.0 (dashboard)',
      created_at: ago(entry.minutes),
    })),
    settings: settingSpecs.map(([key, type, min, max, value]) => ({
      key,
      value,
      default_value: value,
      overridden: false,
      updated_at: null,
      type,
      min,
      max,
    })),
    sessions: new Map(),
    nextId: 100,
  };
}

export { admins, oid };