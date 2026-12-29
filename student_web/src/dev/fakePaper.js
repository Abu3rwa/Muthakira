/** One question of every kind the server knows, written only for testing. */
const ask = (path, type, text, extra = {}) => ({
  id: `q${path}`, parent_id: path.includes('.') ? `q${path.split('.').slice(0, -1).join('.')}` : null, path, type, stimulus_id: null, text, options: [], marks: 2,
  sort_order: 0, difficulty: 2, access: 'paid', practice_eligible: true, key_status: 'verified', marking_method: 'auto_exact', is_container: false, children_count: 0, ...extra,
});
const section = (path, text, extra = {}) => ask(path, 'container', text, { is_container: true, marking_method: null, marks: 0, ...extra });

export const stimuli = [
  { id: 's1', kind: 'passage', title: 'اقرأ النص', text: 'يجري نهر النيل من الجنوب إلى الشمال، ويلتقي النيلان الأبيض والأزرق عند الخرطوم.\nويعتمد كثير من السكان على مياهه في الزراعة.', sort_order: 1 },
  { id: 's2', kind: 'figure', title: 'خريطة المقرن', text: 'mogran', figure_key: 'mogran', sort_order: 2 },
];
export const figures = [
  { figure_key: 'mogran', format: 'svg', display: 'zoomable', title: null, alt_text: 'رسم مبسّط لالتقاء النيلين', caption: 'رسم تجريبي', content_version: 1, content: '<svg viewBox="0 0 300 160" class="card"><path d="M40 150 L150 80 L150 10" fill="none" stroke="#3a7d8c" stroke-width="8"/><path d="M270 150 L150 80" fill="none" stroke="#1d4e89" stroke-width="8"/><text x="165" y="70" font-size="14">الخرطوم</text></svg>' },
  { figure_key: 'triangle', format: 'svg', display: 'inline', title: null, alt_text: 'مثلث', caption: null, content_version: 1, content: '<svg viewBox="0 0 120 80"><polygon points="10,70 110,70 60,10" fill="none" stroke="#333" stroke-width="2"/></svg>' },
];
export const questions = [
  section('1', 'السؤال الأول: اقرأ النص ثم أجب', { stimulus_id: 's1' }),
  ask('1.1', 'mcq', 'أين يلتقي النيلان؟', { access: 'free', options: ['مدني', 'الخرطوم', 'دنقلا', 'كسلا'], key: 'ب', explanation: 'يلتقيان في المقرن بالخرطوم.' }),
  ask('1.2', 'true_false', 'يجري النيل من الشمال إلى الجنوب.', { key: false }),
  ask('1.10', 'multi_select', 'اختر الأنهار التي تصب في النيل.', { options: ['عطبرة', 'الأزرق', 'الفرات'], key: ['أ', 'ب'], marking_method: 'auto_set' }),
  section('2', 'السؤال الثاني: أكمل وصل', { stimulus_id: 's2' }),
  ask('2.1', 'fill_blank', 'عاصمة السودان هي ____ وأطول أنهاره ____.', { key: [['الخرطوم'], ['النيل', 'نهر النيل']] }),
  ask('2.2', 'matching', 'صل كل مدينة بولايتها', { is_container: true, options: ['الجزيرة', 'البحر الأحمر'], marks: 0 }),
  ask('2.2.a', 'matching_item', 'مدني', { key: 'أ' }),
  ask('2.2.b', 'matching_item', 'بورتسودان', { key: 'ب' }),
  ask('2.3', 'ordering', 'رتّب الأحداث من الأقدم.', { options: ['الاستقلال', 'الثورة المهدية', 'مؤتمر الخريجين'], key: ['ب', 'ج', 'أ'] }),
  section('3', 'السؤال الثالث: احسب'),
  ask('3.1', 'numeric', 'مساحة المثلث [[fig:triangle]] إذا كانت قاعدته 10 وارتفاعه 6؟', { key: 30, marking_method: 'auto_numeric' }),
  ask('3.2', 'math_expression', 'حلّل: x² − 9', { key: '(x-3)(x+3)' }),
  ask('3.3', 'matrix_input', 'اكتب مصفوفة الوحدة.', { options: ['2x2'], key: [[1, 0], [0, 1]] }),
  ask('3.4', 'truth_table', 'أكمل جدول الصواب لـ A و B.', { options: ['A', 'B'], key: [1, 0, 0, 0] }),
  ask('3.5', 'table_fill', 'أكمل الجدول بما يناسب:\n| المدينة | الولاية | النهر |\n| --- | --- | --- |\n| ود مدني | | |\n| عطبرة | | |', { marks: 4, key: { 1.1: ['الجزيرة'], 1.2: ['النيل الأزرق'], 2.1: ['نهر النيل'], 2.2: ['عطبرة', 'النيل'] } }),
  section('4', 'السؤال الرابع: اكتب'),
  ask('4.1', 'short_answer', 'علّل: أهمية النيل للزراعة.', { marks: 5, marking_method: 'ai_rubric', model_answer: 'لأنه مصدر مياه دائم في مناطق قليلة الأمطار.', criteria: [{ id: 'c1', text: 'يذكر مصدر المياه الدائم', marks: 3 }, 'يربط ذلك بقلة الأمطار'] }),
  ask('4.2', 'essay', 'اكتب مقالًا قصيرًا عن مدينتك.', { marks: 10, marking_method: 'ai_rubric', model_answer: 'تختلف الإجابات.', criteria: ['وضوح الفكرة', 'سلامة اللغة'] }),
  ask('4.3', 'diacritics', 'شكّل: كتب الطالب الدرس', { marking_method: 'self_mark', key: 'كَتَبَ الطَّالِبُ الدَّرْسَ' }),
  ask('4.4', 'language_analysis', 'كتب الطالبُ الدرسَ. الطالب: ____ والدرس: ____', { marking_method: 'auto_exact', key: [['فاعل', 'فاعل مرفوع'], ['مفعول به']] }),
];
