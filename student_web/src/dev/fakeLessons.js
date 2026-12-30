/** Sample lessons that use every kind of content a published lesson can hold. */
const b = (id, type, data) => ({ id, type, data });
const text = (id, words) => b(id, 'text', { text: words });
const rich = (...runs) => ({ text: runs.map((run) => run.text).join(''), runs });
const part = (id, role, heading, page, blocks) => ({ id, role, heading, kinds: [], page_start: page, page_end: page, blocks });
const lesson = (id, name, parts, extra = {}) => ({ id, name, position: 0, content: '', parts, exercises: [], topic_keys: [], revision: 1, content_version: 2, ...extra });

const poem = lesson('ar-poem', 'قصيدة العزم: أبو الطيب المتنبي', [
  part('goals', 'objectives', 'ماذا ستتعلم', 14, [b('g1', 'list', { style: 'checklist', items: [{ id: 'a', text: 'تقرأ الأبيات قراءة معبّرة.' }, { id: 'b', text: 'تشرح الحكمة في البيت الأول.' }, { id: 'c', text: 'تستخرج صورة بلاغية.' }] })]),
  part('poem', 'source_material', 'الأبيات', 14, [b('p1', 'poetry', { form: 'classical_arabic', title: 'على قدر أهل العزم', author: 'أبو الطيب المتنبي', meter: 'الطويل', rhyme: 'الميم المضمومة', stanzas: [{ id: 's1', lines: [
    { id: 'v1', first: 'عَلى قَدرِ أَهلِ العَزمِ تَأتي العَزائِمُ', second: 'وَتَأتي عَلى قَدرِ الكِرامِ المَكارِمُ', source_number: '١' },
    { id: 'v2', first: 'وَتَعظُمُ في عَينِ الصَغيرِ صِغارُها', second: 'وَتَصغُرُ في عَينِ العَظيمِ العَظائِمُ', source_number: '٢' }] }] }),
  b('p2', 'footnotes', { notes: [{ id: 'n1', label: '*', text: 'قيلت القصيدة في سيف الدولة الحمداني.' }] })]),
  part('words', 'terminology', 'المفردات', 15, [b('w1', 'glossary', { entries: [
    { id: 't1', term: 'العزائم', meaning: 'جمع عزيمة، وهي الإرادة القوية.', part_of_speech: 'اسم', root: 'ع ز م', pattern: 'فعائل', forms: [{ value: 'عزيمة' }, { value: 'عزم' }], example: 'بالعزائم تُبنى الأوطان.' },
    { id: 't2', term: 'المكارم', meaning: 'الأفعال الكريمة.', root: 'ك ر م' }] })]),
  part('explain', 'explanation', 'الشرح', 15, [
    b('e1', 'text', { text: rich({ text: 'يرى الشاعر أن ' }, { text: 'العزيمة', marks: ['strong'] }, { text: ' تأتي على قدر صاحبها، فمن كبرت همّته ' }, { text: 'كبرت أفعاله', marks: ['highlight'] }, { text: '.' }) }),
    b('e2', 'annotated_text', { text: 'تأتي العزائمُ على قدر أهل العزم.', presentation: 'inline', annotations: [{ id: 'x1', start: 5, end: 13, category: 'parsing', label: 'فاعل مرفوع', explanation: 'علامة رفعه الضمة الظاهرة على آخره.' }] }),
    b('e3', 'callout', { tone: 'tip', title: 'لتحفظ الأبيات', blocks: [text('e3t', 'اقرأ الشطر الأول ثم غطِّ الثاني وحاول تذكره.')] }),
    b('e4', 'layout', { variant: 'comparison', relationship_label: 'والمعنى المقابل', primary: [text('l1', 'صاحب الهمّة الصغيرة يرى الأمور الصغيرة عظيمة.')], secondary: [text('l2', 'صاحب الهمّة الكبيرة يرى الأمور العظيمة سهلة.')] })]),
  part('verse', 'reflection_extension', 'للتأمل', 16, [
    b('r1', 'scripture', { kind: 'quran', text: 'قُلْ هُوَ اللَّهُ أَحَدٌ', attribution: { surah_name: 'الإخلاص', surah_number: 112, ayah_start: 1, ayah_end: 1 }, translation: { language: 'en', text: 'Say: He is God, the One.' } }),
    b('r2', 'quote', { text: 'خير الكلام ما قلّ ودلّ.', attribution: { author: 'مثل عربي' }, presentation: 'pull_quote' }),
    b('r3', 'exercise_ref', { group_label: 'فكّر واكتب', instructions: 'أجب بأسلوبك.', exercise_ids: ['ar-x1'], ungraded_task: { prompt: 'متى احتجت إلى العزيمة؟' } }),
    b('r4', 'source_link', { label: 'ديوان المتنبي', description: 'النص الكامل للقصيدة.', target: { kind: 'source_page', printed_label: 'ص ١٤' } })]),
]);

const scale = lesson('math-scale', 'المقياس والتناسب', [
  part('intro', 'introduction', 'تمهيد', 30, [text('i1', 'المقياس نسبة بين طول على الرسم وطوله في الحقيقة.'), b('i2', 'math', { tex: 'M = \\frac{I}{A}', plain_text: 'المقياس يساوي الطول على الرسم مقسومًا على الطول الحقيقي', display: 'block' }), b('i3', 'callout', { tone: 'remember', blocks: [text('i3t', 'حوّل الطولين إلى الوحدة نفسها أولًا.')] })]),
  part('solved', 'example', 'مثال محلول', 31, [b('s1', 'worked_example', { variant: 'solution', title: 'طول شارع', problem: [text('s1p', 'طول شارع على الخريطة 4 سم ومقياسها 1 : 50000. ما طوله الحقيقي؟')], givens: [b('s1g', 'list', { items: ['الطول على الخريطة 4 سم', 'المقياس 1 : 50000'] })],
    steps: [{ id: 'a', label: 'نضرب في المقياس', blocks: [b('s1a', 'math', { tex: '4 \\times 50000 = 200000', plain_text: '4 في 50000 يساوي 200000' })] }, { id: 'b', label: 'نحوّل إلى كيلومترات', blocks: [b('s1b', 'math', { tex: '\\frac{200000}{100000} = 2 \\text{ km}', plain_text: '2 كيلومتر' })] }], conclusion: [text('s1c', 'الطول الحقيقي 2 كيلومتر.')], check: [text('s1k', '2 كم تساوي 200000 سم، ونسبتها إلى 4 سم هي 50000.')] }),
  b('s2', 'equation_steps', { mode: 'solution', steps: [{ id: '1', tex: 'x^2 - 5x + 6 = 0', plain_text: 'س تربيع ناقص 5س زائد 6 يساوي صفرًا', explanation: 'نحلّل إلى قوسين.' }, { id: '2', tex: '(x-2)(x-3) = 0', plain_text: 'س ناقص 2 في س ناقص 3 يساوي صفرًا' }, { id: '3', tex: 'x \\in \\left\\{ 2, 3 \\right\\}', plain_text: 'س تساوي 2 أو 3' }] }),
  b('s3', 'math', { tex: '\\sum_{i=1}^{n} i = \\frac{n(n+1)}{2}, \\quad \\begin{pmatrix} 1 & 0 \\\\ 0 & 1 \\end{pmatrix}, \\quad \\sqrt[3]{27} = 3', plain_text: 'مجموع الأعداد من 1 إلى ن' }), b('s4', 'math', { tex: '\\unknowncommand{x}', plain_text: 'صيغة تُقرأ بالكلمات' })]),
  part('data', 'reasoning', 'اقرأ البيانات', 32, [
    b('d1', 'table', { caption: 'مقاييس شائعة', columns: [{ id: 'c1', label: 'الخريطة' }, { id: 'c2', label: 'المقياس', align: 'end' }, { id: 'c3', label: 'الاستعمال' }], header_rows: [[{ text: 'الخريطة' }, { text: 'المقياس' }, { text: 'الاستعمال' }]], rows: [{ id: 'r1', cells: [{ text: 'مدينة', header: true }, { text: '1 : 10000' }, { text: 'الشوارع' }] }, { id: 'r2', cells: [{ text: 'دولة', header: true }, { text: '1 : 4000000' }, { text: 'الولايات والمدن' }] }] }),
    b('d2', 'chart', { kind: 'bar', title: 'المسافة على الخريطة', axes: [{ label: 'الطريق' }, { label: 'الطول', unit: 'سم' }], series: [{ id: 'a', label: 'الخريطة الأولى', points: [{ x: 'أ', y: 4 }, { x: 'ب', y: 7 }, { x: 'ج', y: 3 }] }, { id: 'b', label: 'الخريطة الثانية', points: [{ x: 'أ', y: 2 }, { x: 'ب', y: 3.5 }, { x: 'ج', y: 1.5 }] }], legend: true, data_description: 'كل طول في الخريطة الثانية نصف مثيله في الأولى.' }),
    b('d3', 'chart', { kind: 'pie', title: 'أنواع الخرائط', series: [{ id: 'a', label: 'الخرائط', points: [{ x: 'طبيعية', y: 5 }, { x: 'سياسية', y: 3 }, { x: 'سكانية', y: 2 }] }] })]),
], { exercises: [] });

const nile = lesson('his-nile', 'حضارات على النيل', [
  part('when', 'introduction', 'متى حدث ذلك؟', 8, [b('h1', 'timeline', { presentation: 'vertical', entries: [{ id: 'a', source_date_label: '2500 ق.م', title: 'قيام مملكة كرمة', era: 'العصور القديمة', precision: 'approximate' }, { id: 'b', source_date_label: '750 ق.م', title: 'مملكة نبتة تحكم مصر', description: 'أسّس بعانخي الأسرة الخامسة والعشرين.' }, { id: 'c', source_date_label: '350 م', title: 'نهاية مملكة مروي' }] })]),
  part('where', 'explanation', 'أين؟', 9, [
    b('h2', 'map', { asset_id: 'asset-map', title: 'ممالك النوبة', alt: 'خريطة لوادي النيل بين الشلالات', legend: [{ id: 'k', label: 'عاصمة' }], scale: { value: 5000000, unit: 'سم' }, orientation_note: 'الشمال أعلى الخريطة.', hotspots: [{ id: 'm', label: 'مروي', description: 'مدينة صهر الحديد', x: 0.5, y: 0.5 }] }),
    b('h3', 'figure', { figure_key: 'mogran', display: 'full' }), text('h4', 'يلتقي النيلان في الخرطوم كما في الشكل: [[fig:mogran]] ثم يجري النهر شمالًا.'),
    b('h5', 'diagram', { kind: 'flow', representation: 'nodes_edges', alt: 'تتابع الممالك', nodes: [{ id: '1', label: 'كرمة' }, { id: '2', label: 'نبتة' }, { id: '3', label: 'مروي' }], edges: [{ id: 'e', from: '1', to: '2' }, { id: 'f', from: '2', to: '3', label: 'انتقال العاصمة' }] })]),
  part('source', 'source_material', 'من المصادر', 10, [
    b('h6', 'document', { kind: 'primary_source', metadata: { title: 'لوحة النصر', author: 'الملك بعانخي', date_label: 'نحو 727 ق.م' }, pages: [{ printed_label: 'ص 1', asset_id: 'asset-stela' }], transcription: [text('h6t', 'نقش يروي حملة الملك إلى الشمال.')] }),
    b('h7', 'gallery', { presentation: 'grid', items: [{ id: 'a', asset_id: 'asset-stela', alt: 'لوحة حجرية', purpose: 'photo', caption: 'لوحة النصر' }, { id: 'b', asset_id: 'asset-gone', alt: 'أهرامات مروي', purpose: 'illustration' }] }),
    b('h8', 'audio', { asset_id: 'asset-audio', title: 'استمع إلى الدرس', duration_ms: 2000, transcript: 'قامت على النيل ممالك عظيمة.', cues: [{ id: 'c', start_ms: 0, end_ms: 1000, text: 'قامت على النيل' }, { id: 'd', start_ms: 1000, end_ms: 2000, text: 'ممالك عظيمة' }], attribution: 'تسجيل تجريبي' }),
    b('h9', 'video', { asset_id: 'asset-video', poster_asset_id: 'asset-map', captions_asset_id: 'asset-captions', title: 'رحلة إلى مروي', transcript: 'جولة قصيرة بين الأهرامات.' })]),
]);

const seed = lesson('bio-seed', 'تجربة: ماذا تحتاج البذرة لتنبت؟', [
  part('do', 'investigation', 'التجربة', 21, [
    b('safe', 'callout', { tone: 'safety', title: 'قبل أن تبدأ', blocks: [text('safet', 'اغسل يديك بعد لمس التربة.')] }),
    b('b1', 'procedure', { title: 'زراعة الفول', materials: ['ثلاثة أكواب', 'بذور فول', 'قطن'], safety_block_ids: ['safe'], steps: [{ id: '1', title: 'ضع القطن في كل كوب', blocks: [text('b1a', 'رطّب قطن كوبين فقط.')] }, { id: '2', source_number: '٢', title: 'ضع ثلاث بذور في كل كوب', blocks: [] }], observations: [text('b1o', 'تنبت البذور في القطن الرطب.')], conclusion: [text('b1c', 'تحتاج البذرة إلى الماء.')] }),
    b('b2', 'chemistry', { mode: 'reaction', arrow: 'forward', plain_text: 'سكر وأكسجين ينتجان ثاني أكسيد الكربون وماء', conditions_above: 'إنزيمات', reactants: [{ tokens: [{ kind: 'atom', symbol: 'C', count: 6 }, { kind: 'atom', symbol: 'H', count: 12 }, { kind: 'atom', symbol: 'O', count: 6 }] }, { coefficient: 6, tokens: [{ kind: 'atom', symbol: 'O', count: 2 }], state: 'g' }], products: [{ coefficient: 6, tokens: [{ kind: 'atom', symbol: 'C' }, { kind: 'atom', symbol: 'O', count: 2 }] }, { coefficient: 6, tokens: [{ kind: 'atom', symbol: 'H', count: 2 }, { kind: 'atom', symbol: 'O' }] }] }),
    b('b3', 'chemistry', { mode: 'formula', plain_text: 'أيون الكبريتات', tokens: [{ kind: 'atom', symbol: 'S' }, { kind: 'atom', symbol: 'O', count: 4, charge: { magnitude: 2, sign: 'negative' } }] }),
    b('b4', 'chart', { kind: 'line', title: 'طول النبات', axes: [{ label: 'اليوم' }, { label: 'الطول', unit: 'سم' }], series: [{ id: 'a', label: 'رطب', points: [{ x: 1, y: 0 }, { x: 3, y: 1.5 }, { x: 5, y: null }, { x: 7, y: 6 }, { x: 9, y: 8 }] }, { id: 'b', label: 'جاف', points: [{ x: 1, y: 0 }, { x: 9, y: 0 }] }], legend: true })]),
]);

const market = lesson('en-market', 'At the market', [
  part('talk', 'source_material', 'Read the dialogue', 5, [b('m1', 'dialogue', { speakers: [{ id: 'a', label: 'Amal' }, { id: 'b', label: 'Seller' }], turns: [{ id: '1', speaker_id: 'a', text: 'How much are these mangoes?' }, { id: '2', speaker_id: 'b', text: 'Two for a pound. They are very sweet!' }] }), b('m2', 'heading', { level: 3, text: 'Useful words' }), b('m3', 'glossary', { entries: [{ id: 'x', term: 'bargain', meaning: 'to talk about a price until both people agree', part_of_speech: 'verb', ipa: '/ˈbɑːɡɪn/', example: 'We bargained for the basket.' }] })]),
  part('rule', 'explanation', 'How much, how many', 6, [b('m4', 'text', { text: rich({ text: 'Use ' }, { text: 'how many', marks: ['strong'] }, { text: ' with things you can count, and ' }, { text: 'how much', marks: ['strong'] }, { text: ' with things you cannot. Water is H' }, { text: '2', marks: ['subscript'] }, { text: 'O, so we ask ' }, { text: 'how much water', marks: ['em', 'underline'] }, { text: '.' }) }), b('m5', 'list', { style: 'alpha', items: [{ id: 'a', text: 'How many eggs?', children: [{ id: 'a1', text: 'Six, please.' }] }, { id: 'b', text: 'How much rice?' }] }), b('m6', 'code', { label: 'Price list', language: 'python', code: 'prices = {"mango": 0.5}\nprint(prices["mango"] * 4)' }), b('m7', 'hologram', {})]),
]);

export const sampleLessons = { 'lib-ar': poem, 'lib-math': scale, 'lib-his': nile, 'lib-bio': seed, 'lib-en': market };
const textBlock = (id, text) => ({ id, type: 'text', role: 'prompt', data: { text } });
const card = (id, lesson_id, front, back, rest = {}) => ({ id, lesson_id, front, back, hint: null, tags: [], front_blocks: [], hint_blocks: [], back_blocks: [], source_refs: [], study_format: 'recall', knowledge_kinds: [], assessment_action: null, content_version: 1, content_revision: 1, ...rest });
const from = (lesson_id, part_id, page_start, quote) => ({ origin: 'admin_library', lesson_id, part_id, page_start, page_end: page_start, quote, lesson_revision: 1 });
export const sampleCards = {
  'lib-ar': [
    card('ac1', 'ar-poem', 'ما معنى «العزائم»؟', 'جمع عزيمة، وهي الإرادة القوية.', { hint: 'فكّر في كلمة «عزم».', tags: ['مفردات'], knowledge_kinds: ['vocabulary'], source_refs: [from('ar-poem', 'words', 15, 'العزائم: جمع عزيمة.')] }),
    card('ac2', 'ar-poem', 'أكمل: على قدر أهل العزم …', 'تأتي العزائم.', { source_refs: [from('ar-poem', 'poem', 14, 'على قدر أهل العزم تأتي العزائم')] }),
    card('ac3', 'ar-poem', 'من ممدوح القصيدة؟', 'سيف الدولة الحمداني.', { hint: 'أمير حلب.' }),
    card('ac4', 'ar-poem', 'ما الصورة البلاغية في البيت الثاني؟', 'المقابلة', { back_blocks: [textBlock('b1', 'المقابلة بين الصغير والعظيم:'), { id: 'b2', type: 'list', role: 'explanation', data: { ordered: false, items: ['تعظم الصغار في عين الصغير', 'وتصغر العظائم في عين العظيم'] } }] }),
  ],
  'lib-math': [
    card('mc1', 'math-scale', 'ما قانون مقياس الرسم؟', 'المقياس = الطول على الخريطة ÷ الطول الحقيقي', { back_blocks: [{ id: 'b1', type: 'math', role: 'answer', data: { tex: 'M = \\frac{I}{A}', plain_text: 'المقياس = الطول على الخريطة ÷ الطول الحقيقي' } }] }),
    card('mc2', 'math-scale', 'كم سنتيمترًا في الكيلومتر؟', '100000 سم'),
  ],
};

/** What a student answers after a lesson; `key`, `explanation` and `model_answer` stay on the server until an answer is marked. */
const exercise = (id, type, text, marks, rest = {}) => ({ id, type, text, marks, options: [], stimulus_text: null, part_id: null, content_revision: 1, marking_method: ['short_answer', 'essay'].includes(type) ? 'ai_rubric' : 'auto_exact', ...rest });
export const sampleExercises = {
  'ar-poem': [
    exercise('ax1', 'mcq', 'من قائل هذه القصيدة؟', 2, { options: ['المتنبي', 'أبو تمام', 'البحتري', 'المعري'], key: 'أ', explanation: 'قالها أبو الطيب المتنبي في سيف الدولة.' }),
    exercise('ax2', 'true_false', 'العزائم جمع عزيمة.', 1, { key: true, explanation: 'المفرد عزيمة، والجمع عزائم على وزن فعائل.' }),
    exercise('ax3', 'fill_blank', 'على قدر أهل ______ تأتي العزائم.', 1, { key: [['العزم']] }),
    exercise('ax4', 'short_answer', 'ما معنى «المكارم» في البيت الأول؟', 2, { stimulus_text: 'وتأتي على قدر الكرام المكارم', model_answer: 'المكارم: الأفعال الكريمة.' }),
    exercise('ax5', 'essay', 'اكتب ثلاث جمل عن موقف احتجت فيه إلى العزيمة.', 4, { model_answer: 'أحضر مثالًا من حياتك، واذكر ما فعلت، ثم اربطه بمعنى البيت.' }),
  ],
  'math-scale': [
    exercise('mx1', 'mcq', 'طريق طوله على الخريطة 3 سم ومقياسها 1 : 100000. كم طوله الحقيقي؟', 2, { options: ['300 م', '3 كم', '30 كم', '300 كم'], key: 'ب', explanation: '3 × 100000 = 300000 سم، أي 3 كم.' }),
    exercise('mx2', 'true_false', 'المقياس 1 : 10000 يبيّن تفاصيل أكثر من 1 : 1000000.', 1, { key: true }),
  ],
  'en-market': [
    exercise('ex1', 'mcq', 'Which word goes with things you can count?', 1, { options: ['how much', 'how many'], key: 'B' }),
    exercise('ex2', 'fill_blank', 'How ______ water do you need?', 1, { key: [['much']] }),
  ],
};
for (const item of Object.values(sampleLessons)) item.exercises = (sampleExercises[item.id] ?? []).map(({ key, explanation, model_answer: model, ...shown }, position) => ({ ...shown, lesson_id: item.id, position }));

export const plainLesson = { content: 'هذا درس قصير بلا أقسام.\n\nيقرؤه الطالب من أوله إلى آخره، ثم يعلّمه كمكتمل.' };

const picture = (body) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 240"><rect width="400" height="240" fill="#f3e6d3"/>${body}</svg>`;
/** A short tone, so playing sound can be tried without a recording. */
function tone() {
  const rate = 8000;
  const data = new DataView(new ArrayBuffer(44 + rate * 2));
  [...'RIFF'].forEach((char, at) => data.setUint8(at, char.charCodeAt(0)));
  data.setUint32(4, 36 + rate * 2, true);
  [...'WAVEfmt '].forEach((char, at) => data.setUint8(8 + at, char.charCodeAt(0)));
  data.setUint32(16, 16, true); data.setUint16(20, 1, true); data.setUint16(22, 1, true); data.setUint32(24, rate, true); data.setUint32(28, rate, true); data.setUint16(32, 1, true); data.setUint16(34, 8, true);
  [...'data'].forEach((char, at) => data.setUint8(36 + at, char.charCodeAt(0)));
  data.setUint32(40, rate * 2, true);
  for (let at = 0; at < rate * 2; at += 1) data.setUint8(44 + at, 128 + Math.round(40 * Math.sin((at / rate) * 2 * Math.PI * (at < rate ? 440 : 554))));
  return data.buffer;
}
export const sampleFiles = {
  'asset-map': ['image/svg+xml', () => picture('<path d="M200 0C160 70 250 110 200 160S210 220 200 240" fill="none" stroke="#2f5d78" stroke-width="14"/><circle cx="212" cy="130" r="8" fill="#8e3b52"/><text x="230" y="136" font-size="20">مروي</text>')],
  'asset-stela': ['image/svg+xml', () => picture('<path d="M130 220V90a70 70 0 0 1 140 0v130z" fill="#b99b72" stroke="#6b4a24" stroke-width="4"/><g stroke="#6b4a24" stroke-width="3"><path d="M155 120h90M155 145h90M155 170h70"/></g>')],
  'asset-audio': ['audio/wav', tone],
  'asset-captions': ['text/vtt', () => 'WEBVTT\n\n00:00.000 --> 00:01.000\nأهلًا بكم في مروي\n\n00:01.000 --> 00:02.000\n<i>هذه أهراماتها</i>\n'],
};
