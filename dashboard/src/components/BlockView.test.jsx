import { render, screen, within } from '@testing-library/react';
import { beforeEach, describe, expect, it } from 'vitest';
import BlockView from './BlockView.jsx';
import { english } from '../test/helpers.jsx';

beforeEach(async () => {
  await english();
});

function renderBlocks(blocks) {
  return render(<BlockView blocks={blocks} />);
}

describe('BlockView', () => {
  it('renders canonical rich text runs and headings in order', () => {
    renderBlocks([
      {
        id: 'h1',
        type: 'heading',
        data: {
          level: 3,
          text: { text: 'الخلية', runs: [{ text: 'الخل' }, { text: 'ية', marks: ['strong'] }] },
        },
      },
      { id: 'p1', type: 'text', data: { text: { text: 'H', runs: [{ text: '2' }, { text: 'O', marks: ['subscript'] }] } } },
    ]);

    expect(screen.getByRole('heading', { level: 3 })).toHaveTextContent('الخلية');
    expect(screen.getByText('ية', { selector: '.blockview__run--strong' })).toBeInTheDocument();
    expect(screen.getByText('O', { selector: '.blockview__run--sub' })).toBeInTheDocument();
    expect(document.querySelectorAll('.blockview__item')).toHaveLength(2);
  });

  it('renders callout tones with their label and nested blocks', () => {
    renderBlocks([
      {
        id: 'c1',
        type: 'callout',
        data: {
          tone: 'warning',
          title: { text: 'انتبه' },
          blocks: [{ id: 'c1-t', type: 'text', data: { text: { text: 'لا تلمس الحمض.' } } }],
        },
      },
    ]);

    const callout = document.querySelector('.blockview__callout');
    expect(callout).toHaveClass('blockview__callout--warning');
    expect(screen.getByText('Warning')).toBeInTheDocument();
    expect(screen.getByText('انتبه')).toBeInTheDocument();
    expect(screen.getByText('لا تلمس الحمض.')).toBeInTheDocument();
  });

  it('renders glossary entries with meta, forms and example', () => {
    renderBlocks([
      {
        id: 'g1',
        type: 'glossary',
        data: {
          entries: [
            {
              id: 'g1-e1',
              term: { text: 'الميتوكوندريا' },
              meaning: { text: 'عضو ينتج الطاقة.' },
              part_of_speech: 'اسم',
              root: 'كون',
              forms: [{ value: { text: 'ميتوكوندريون' } }],
              example: { text: 'تحتاج كل خلية إلى طاقة.' },
            },
          ],
        },
      },
    ]);

    expect(screen.getByText('الميتوكوندريا').tagName).toBe('DT');
    expect(screen.getByText('عضو ينتج الطاقة.')).toBeInTheDocument();
    expect(screen.getByText(/Root: كون/)).toBeInTheDocument();
    expect(screen.getByText('ميتوكوندريون')).toHaveClass('blockview__chip');
    expect(screen.getByText('تحتاج كل خلية إلى طاقة.')).toHaveClass('blockview__glossary-example');
  });

  it('labels dialogue turns with their speaker', () => {
    renderBlocks([
      {
        id: 'd1',
        type: 'dialogue',
        data: {
          speakers: [
            { id: 's1', label: { text: 'المعلم' } },
            { id: 's2', label: { text: 'الطالب' } },
          ],
          turns: [
            { id: 't1', speaker_id: 's1', text: { text: 'ما رأيك؟' } },
            { id: 't2', speaker_id: 's2', text: { text: 'فكرة جيدة.' } },
          ],
        },
      },
    ]);

    const turns = document.querySelectorAll('.blockview__turn');
    expect(turns).toHaveLength(2);
    expect(turns[0]).toHaveTextContent('المعلم');
    expect(turns[0]).toHaveTextContent('ما رأيك؟');
    expect(turns[1]).toHaveTextContent('الطالب');
  });

  it('renders footnotes and source links with their destination', () => {
    renderBlocks([
      {
        id: 'f1',
        type: 'footnotes',
        data: { notes: [{ id: 'n1', label: '1', text: { text: 'انظر ص ١٢.' } }] },
      },
      {
        id: 's1',
        type: 'source_link',
        data: {
          label: { text: 'نص الوزارة' },
          description: { text: 'الكتاب المدرسي.' },
          target: { kind: 'source_page', printed_label: 'ص ١٢', pdf_index: 14 },
        },
      },
    ]);

    expect(document.querySelector('.blockview__footnotes-title')).toHaveTextContent('Footnotes');
    expect(screen.getByText('انظر ص ١٢.')).toBeInTheDocument();
    expect(screen.getByText('نص الوزارة')).toBeInTheDocument();
    expect(screen.getByText('ص ١٢')).toHaveClass('blockview__source-target');
  });

  it('renders canonical lists with style markers and nested children', () => {
    renderBlocks([
      {
        id: 'l1',
        type: 'list',
        data: {
          style: 'arabic_alpha',
          items: [
            {
              id: 'i1',
              text: { text: 'أول' },
              children: [
                { id: 'i1-1', text: { text: 'فرعي' } },
                { id: 'i1-2', text: { text: 'فرعي ثان' } },
              ],
            },
            { id: 'i2', text: { text: 'ثان' } },
          ],
        },
      },
    ]);

    const markers = [...document.querySelectorAll('.blockview__list-marker')].map((node) => node.textContent);
    expect(markers).toEqual(['أ.', 'أ.', 'ب.', 'ب.']);
    expect(document.querySelectorAll('[role="listitem"]')).toHaveLength(4);
  });

  it('renders canonical tables with caption, header rows and rich cells', () => {
    renderBlocks([
      {
        id: 't1',
        type: 'table',
        data: {
          caption: { text: 'مقارنة' },
          header_rows: [[{ text: 'الخاصية' }, { text: 'الخلية' }]],
          rows: [{ id: 'r1', cells: [{ text: 'النواة' }, { text: { text: 'موجودة', runs: [{ text: 'موجودة', marks: ['strong'] }] } }] }],
        },
      },
    ]);

    expect(screen.getByText('مقارنة')).toBeInTheDocument();
    expect(screen.getByRole('columnheader', { name: 'الخاصية' })).toBeInTheDocument();
    expect(screen.getByRole('cell', { name: 'موجودة' })).toBeInTheDocument();
    expect(document.querySelector('.blockview__table th')).toBeInTheDocument();
  });

  it('renders layout sides with their relationship label', () => {
    renderBlocks([
      {
        id: 'ly1',
        type: 'layout',
        data: {
          variant: 'comparison',
          relationship_label: 'من اليمين إلى اليسار',
          primary: [{ id: 'ly1-p', type: 'text', data: { text: { text: 'الأول' } } }],
          secondary: [{ id: 'ly1-s', type: 'text', data: { text: { text: 'الثاني' } } }],
        },
      },
    ]);

    expect(screen.getByText('من اليمين إلى اليسار')).toHaveClass('blockview__layout-label');
    expect(document.querySelectorAll('.blockview__layout-side')).toHaveLength(2);
    expect(screen.getByText('الأول')).toBeInTheDocument();
    expect(screen.getByText('الثاني')).toBeInTheDocument();
  });

  it('renders poetry stanzas with paired hemistichs and printed line numbers', () => {
    renderBlocks([
      {
        id: 'po1',
        type: 'poetry',
        data: {
          form: 'classical_arabic',
          title: { text: 'قصيدة' },
          author: 'شاعر',
          meter: 'الطويل',
          rhyme: 'ـار',
          stanzas: [
            {
              id: 'st1',
              lines: [
                { id: 'l1', first: { text: 'الصدر الأول' }, second: { text: 'العجز الأول' }, source_number: '١' },
                { id: 'l2', first: { text: 'الصدر الثاني' }, second: { text: 'العجز الثاني' }, source_number: '٢' },
              ],
            },
            { id: 'st2', lines: [{ id: 'l3', first: { text: 'بيت ثانٍ' } }] },
          ],
        },
      },
    ]);

    expect(screen.getByText('قصيدة')).toHaveClass('blockview__poetry-title');
    expect(screen.getByText(/Meter: الطويل/)).toHaveClass('blockview__poetry-meta');
    expect(document.querySelectorAll('.blockview__stanza')).toHaveLength(2);
    expect(document.querySelectorAll('.blockview__verse--pair')).toHaveLength(2);
    expect(screen.getByText('العجز الأول')).toHaveClass('blockview__hemistich--second');
    expect(screen.getByText('١')).toHaveClass('blockview__line-number');
    const verses = [...document.querySelectorAll('.blockview__verse')].map((node) => node.textContent);
    expect(verses[0]).toContain('الصدر الأول');
    expect(verses[2]).toContain('بيت ثانٍ');
  });

  it('keeps scripture text, attribution and translation distinct', () => {
    renderBlocks([
      {
        id: 'sc1',
        type: 'scripture',
        data: {
          kind: 'quran',
          tradition: 'islamic',
          text: { text: 'إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ' },
          translation: { language: 'en', text: { text: 'We have given you abundance.' }, source_ref_id: 's1' },
          attribution: { surah_number: 108, surah_name: 'الكوثر', ayah_start: 1, ayah_end: 1 },
        },
      },
    ]);

    expect(screen.getByText(/Qur'an/)).toHaveClass('blockview__scripture-label');
    expect(screen.getByText('الكوثر 1')).toHaveClass('blockview__scripture-cite');
    expect(screen.getByText('إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ')).toBeInTheDocument();
    expect(screen.getByText('We have given you abundance.')).toBeInTheDocument();
    expect(screen.getByText('Translation · English')).toBeInTheDocument();
  });

  it('renders annotated text with inline markers and numbered notes', () => {
    renderBlocks([
      {
        id: 'at1',
        type: 'annotated_text',
        data: {
          text: { text: 'العلم نور' },
          presentation: 'inline',
          annotations: [
            { id: 'a1', start: 0, end: 5, category: 'grammar', label: { text: 'مبتدأ' }, explanation: { text: 'اسم مرفوع.' } },
          ],
        },
      },
      {
        id: 'at2',
        type: 'annotated_text',
        data: {
          text: { text: 'العمل عبادة' },
          presentation: 'linked_notes',
          annotations: [
            { id: 'a2', start: 0, end: 5, category: 'grammar', label: { text: 'مبتدأ' }, explanation: { text: 'اسم مرفوع.' } },
          ],
        },
      },
    ]);

    expect(document.querySelectorAll('.blockview__run--annotated')).toHaveLength(1);
    expect(document.querySelector('.blockview__annotation-ref')).toHaveTextContent('1');
    expect(screen.getAllByText('مبتدأ')).toHaveLength(2);
    expect(screen.getAllByText('اسم مرفوع.')).toHaveLength(2);
    expect(document.querySelectorAll('.blockview__annotations-title')).toHaveLength(2);
  });

  it('keeps the legacy quote, list and table shapes readable', () => {
    renderBlocks([
      { id: 'q1', type: 'quote', data: { text: 'اقتباس', attribution: 'ص ٨' } },
      { id: 'l1', type: 'list', data: { ordered: true, items: ['أ', 'ب'] } },
      { id: 't1', type: 'table', data: { headers: ['هـ', 'و'], rows: [['1', '2']] } },
    ]);

    expect(screen.getByText('— ص ٨')).toBeInTheDocument();
    const markers = [...document.querySelectorAll('.blockview__list-marker')].map((node) => node.textContent);
    expect(markers).toEqual(['1.', '2.']);
    expect(screen.getByRole('columnheader', { name: 'هـ' })).toBeInTheDocument();
  });

  it('renders formulas with KaTeX and reports unsupported TeX as a repair note', () => {
    renderBlocks([
      {
        id: 'm1',
        type: 'math',
        data: { tex: 'x^2 + y^2 = z^2', plain_text: 'س تربيع زائد ص تربيع يساوي ع تربيع', display: 'block' },
      },
      {
        id: 'm2',
        type: 'math',
        data: { tex: '\\notarealmacro{', plain_text: 'صيغة غير مدعومة', display: 'block' },
      },
    ]);

    expect(document.querySelectorAll('.katex').length).toBeGreaterThan(0);
    expect(screen.getByText('صيغة غير مدعومة')).toBeInTheDocument();
    expect(document.body.textContent).not.toContain('\\notarealmacro');
  });

  it('renders equation steps with reference labels and explanations', () => {
    renderBlocks([
      {
        id: 'eq',
        type: 'equation_steps',
        data: {
          mode: 'derivation',
          steps: [
            { id: 's1', tex: '2x = 6', plain_text: '٢س يساوي ٦', reference_label: '(١)', explanation: { text: 'نبدأ بالمعادلة.' } },
            { id: 's2', tex: 'x = 3', plain_text: 'س يساوي ٣' },
          ],
        },
      },
    ]);

    expect(document.querySelectorAll('.blockview__equation-steps .katex')).toHaveLength(2);
    expect(screen.getByText('(١)')).toBeInTheDocument();
    expect(screen.getByText('نبدأ بالمعادلة.')).toBeInTheDocument();
  });

  it('renders chemical formulas and reactions with their conditions', () => {
    renderBlocks([
      {
        id: 'cf',
        type: 'chemistry',
        data: {
          mode: 'formula',
          plain_text: 'H2O',
          tokens: [
            { kind: 'atom', symbol: 'H', count: 2 },
            { kind: 'atom', symbol: 'O' },
          ],
        },
      },
      {
        id: 'cr',
        type: 'chemistry',
        data: {
          mode: 'reaction',
          arrow: 'forward',
          plain_text: '2H2 + O2 -> 2H2O',
          conditions_above: { text: 'شرارة' },
          reactants: [
            { coefficient: 2, tokens: [{ kind: 'atom', symbol: 'H', count: 2 }] },
            { tokens: [{ kind: 'atom', symbol: 'O', count: 2 }] },
          ],
          products: [{ coefficient: 2, tokens: [{ kind: 'atom', symbol: 'H', count: 2 }, { kind: 'atom', symbol: 'O' }] }],
        },
      },
    ]);

    const bodies = [...document.querySelectorAll('.blockview__chemistry')];
    expect(bodies[0]).toHaveAttribute('aria-label', 'H2O');
    expect(bodies[0].textContent).toBe('H2O');
    expect(bodies[1].textContent).toContain('2H2 + O2');
    expect(bodies[1].textContent).toContain('→');
    expect(bodies[1].textContent).toContain('2H2O');
    expect(screen.getByText('شرارة')).toBeInTheDocument();
  });

  it('renders a worked example with its problem, steps, result and check', () => {
    renderBlocks([
      {
        id: 'w1',
        type: 'worked_example',
        data: {
          variant: 'proof',
          title: { text: 'برهان الزاوية القائمة' },
          problem: [{ id: 'wp', type: 'text', data: { text: { text: 'أثبت أن مجموع الزوايا ١٨٠.' } } }],
          givens: [{ id: 'wg', type: 'text', data: { text: { text: 'مثلث أ ب ج.' } } }],
          steps: [
            {
              id: 'ws',
              label: { text: 'نرسم مستقيمًا موازيًا.' },
              blocks: [{ id: 'wsb', type: 'text', data: { text: { text: 'نمد الضلع ب ج.' } } }],
            },
          ],
          conclusion: [{ id: 'wc', type: 'text', data: { text: { text: 'إذن المجموع ١٨٠ درجة.' } } }],
          check: [{ id: 'wk', type: 'text', data: { text: { text: 'تحقق بالقياس.' } } }],
        },
      },
    ]);

    expect(screen.getByText('Proof')).toBeInTheDocument();
    expect(screen.getByText('برهان الزاوية القائمة')).toBeInTheDocument();
    expect(screen.getByText('أثبت أن مجموع الزوايا ١٨٠.')).toBeInTheDocument();
    expect(screen.getByText('مثلث أ ب ج.')).toBeInTheDocument();
    expect(screen.getByText('نرسم مستقيمًا موازيًا.')).toBeInTheDocument();
    expect(screen.getByText('نمد الضلع ب ج.')).toBeInTheDocument();
    expect(screen.getByText('إذن المجموع ١٨٠ درجة.')).toBeInTheDocument();
    expect(screen.getByText('تحقق بالقياس.')).toBeInTheDocument();
  });

  it('moves a referenced safety callout inside the procedure exactly once', () => {
    renderBlocks([
      {
        id: 'safety-1',
        type: 'callout',
        data: {
          tone: 'safety',
          title: { text: 'السلامة' },
          blocks: [{ id: 'st', type: 'text', data: { text: { text: 'ارتدِ النظارات الواقية.' } } }],
        },
      },
      {
        id: 'proc',
        type: 'procedure',
        data: {
          title: { text: 'تجربة التبخر' },
          materials: [{ text: 'كأس' }],
          safety_block_ids: ['safety-1'],
          steps: [
            {
              id: 'p1',
              source_number: '١',
              title: { text: 'التحضير' },
              blocks: [{ id: 'pb', type: 'text', data: { text: { text: 'صب الماء.' } } }],
            },
          ],
          observations: [{ id: 'po', type: 'text', data: { text: { text: 'ينخفض المستوى.' } } }],
        },
      },
    ]);

    expect(screen.getAllByText('ارتدِ النظارات الواقية.')).toHaveLength(1);
    const procedure = document.querySelector('.blockview__item--procedure');
    expect(within(procedure).getByText('ارتدِ النظارات الواقية.')).toBeInTheDocument();
    expect(screen.getByText('١')).toBeInTheDocument();
    expect(screen.getByText('صب الماء.')).toBeInTheDocument();
    expect(screen.getByText('ينخفض المستوى.')).toBeInTheDocument();
  });

  it('renders every header row and applies table spans and column alignment', () => {
    renderBlocks([
      {
        id: 't1',
        type: 'table',
        data: {
          kind: 'comparison',
          caption: { text: 'مقارنة' },
          columns: [
            { id: 'c1', label: { text: 'المادة' }, data_kind: 'text' },
            { id: 'c2', label: { text: 'الصف' }, data_kind: 'text' },
            { id: 'c3', label: { text: 'الدرجة' }, data_kind: 'number', align: 'end' },
          ],
          header_rows: [
            [{ text: { text: 'المادة' }, colspan: 2 }, { text: { text: 'الدرجة' } }],
            [{ text: { text: 'اسم' } }, { text: { text: 'الصف' } }, { text: { text: 'النهائية' } }],
          ],
          rows: [
            {
              id: 'r1',
              cells: [
                { text: { text: 'رياضيات' }, rowspan: 2, header: true },
                { text: { text: 'الأول' } },
                { text: { text: '٩٠' } },
              ],
            },
            {
              id: 'r2',
              cells: [{ text: { text: 'الثاني' } }, { text: { text: '٨٥' } }],
            },
          ],
        },
      },
    ]);

    expect(document.querySelectorAll('thead tr')).toHaveLength(2);
    expect(document.querySelector('thead th[colspan="2"]')).toHaveTextContent('المادة');
    expect(document.querySelector('tbody th[rowspan="2"]')).toHaveTextContent('رياضيات');
    expect(screen.getByText('الثاني')).toBeInTheDocument();
    expect(screen.getByText('٩٠').closest('td').style.textAlign).toBe('end');
  });

  it('renders a gallery with captions, purpose and labelled points', () => {
    renderBlocks([
      {
        id: 'g1',
        type: 'gallery',
        data: {
          presentation: 'grid',
          items: [
            {
              asset_id: 'img-a',
              alt: 'خريطة السودان',
              caption: { text: 'الخرطوم على النيلين' },
              credit: 'وزارة التربية',
              purpose: 'photo',
              long_description: { text: 'صورة جوية للعاصمة.' },
              hotspots: [{ id: 'h', label: { text: 'المقرن' }, description: { text: 'ملتقى النيلين' }, x: 0.5, y: 0.5 }],
            },
            { asset_id: 'img-b', alt: 'سد مروي', purpose: 'illustration' },
          ],
        },
      },
    ]);

    expect(document.querySelector('.blockview__gallery--grid')).toBeInTheDocument();
    expect(document.querySelectorAll('.blockview__image')).toHaveLength(2);
    expect(screen.getByText('Photograph')).toBeInTheDocument();
    expect(screen.getByText('الخرطوم على النيلين')).toBeInTheDocument();
    expect(screen.getByText('المقرن')).toBeInTheDocument();
    expect(screen.getByText('ملتقى النيلين', { exact: false })).toBeInTheDocument();
  });

  it('renders diagram nodes and connections as readable text', () => {
    renderBlocks([
      {
        id: 'd1',
        type: 'diagram',
        data: {
          kind: 'cycle',
          representation: 'nodes_edges',
          alt: 'دورة الماء',
          long_description: { text: 'تبدأ بالتبخر.' },
          nodes: [
            { id: 'n1', label: { text: 'الماء' } },
            { id: 'n2', label: { text: 'البخار' } },
          ],
          edges: [{ id: 'e1', from: 'n1', to: 'n2', label: { text: 'تبخّر' }, direction: 'forward' }],
        },
      },
    ]);

    expect(screen.getByText('Cycle')).toBeInTheDocument();
    expect(screen.getByText('الماء')).toBeInTheDocument();
    expect(screen.getByText('الماء → البخار (تبخّر)')).toBeInTheDocument();
    expect(screen.getByText('تبدأ بالتبخر.')).toBeInTheDocument();
  });

  it('renders chart data as a table with the series and description', () => {
    renderBlocks([
      {
        id: 'c1',
        type: 'chart',
        data: {
          kind: 'bar',
          title: { text: 'توزيع السكان' },
          axes: [
            { label: { text: 'الولاية' }, scale: 'linear' },
            { label: { text: 'النسبة' }, unit: '%', scale: 'linear' },
          ],
          series: [
            { id: 's1', label: { text: '2020' }, points: [{ x: 'الخرطوم', y: 30 }, { x: 'كسلا', y: 20 }] },
            { id: 's2', label: { text: '2025' }, points: [{ x: 'الخرطوم', y: 36 }, { x: 'كسلا', y: 18 }] },
          ],
          legend: true,
          data_description: { text: 'ارتفعت نسبة العاصمة.' },
        },
      },
    ]);

    expect(screen.getByText('Bar chart')).toBeInTheDocument();
    expect(screen.getByText('2020 (%)')).toBeInTheDocument();
    expect(screen.getByText('2025 (%)')).toBeInTheDocument();
    expect(screen.getByText('الخرطوم')).toBeInTheDocument();
    expect(screen.getByText('36')).toBeInTheDocument();
    expect(screen.getByText('ارتفعت نسبة العاصمة.')).toBeInTheDocument();
  });

  it('renders a map key, scale, places and description', () => {
    renderBlocks([
      {
        id: 'm1',
        type: 'map',
        data: {
          asset_id: 'map-sudan',
          title: { text: 'السودان 1956' },
          alt: 'خريطة السودان',
          long_description: { text: 'تبين الحدود والمدن.' },
          legend: [{ id: 'l1', label: { text: 'سكة حديد' }, symbol_asset_id: 'sym-rail' }],
          scale: { label: { text: 'المقياس' }, value: 50000, unit: 'مرة' },
          orientation_note: { text: 'الشمال أعلى' },
          hotspots: [{ id: 'p1', label: { text: 'الخرطوم' }, description: { text: 'العاصمة' }, x: 0.4, y: 0.6 }],
        },
      },
    ]);

    expect(screen.getByText('Map')).toBeInTheDocument();
    expect(screen.getByText('سكة حديد')).toBeInTheDocument();
    expect(screen.getByText('50000 مرة')).toBeInTheDocument();
    expect(screen.getByText('الشمال أعلى')).toBeInTheDocument();
    expect(screen.getByText('الخرطوم')).toBeInTheDocument();
    expect(screen.getByText('العاصمة', { exact: false })).toBeInTheDocument();
    expect(screen.getByText('تبين الحدود والمدن.')).toBeInTheDocument();
  });

  it('renders timeline entries in source order with date labels', () => {
    renderBlocks([
      {
        id: 't1',
        type: 'timeline',
        data: {
          presentation: 'vertical',
          entries: [
            { id: 'e1', source_date_label: '1899', title: { text: 'حدث 1' }, era: 'الحديثة', precision: 'approximate' },
            { id: 'e2', source_date_label: '1956', title: { text: 'حدث 2' }, description: { text: 'وصف 2' } },
          ],
        },
      },
    ]);

    const items = [...document.querySelectorAll('.blockview__timeline-item')];
    expect(items).toHaveLength(2);
    expect(items[0]).toHaveTextContent('1899');
    expect(items[1]).toHaveTextContent('1956');
    expect(screen.getByText('حدث 1')).toBeInTheDocument();
    expect(screen.getByText('وصف 2')).toBeInTheDocument();
  });

  it('renders a document with details, pages and its full transcription', () => {
    renderBlocks([
      {
        id: 'doc1',
        type: 'document',
        data: {
          kind: 'letter',
          asset_id: 'doc-letter',
          pages: [{ asset_id: 'page-1', pdf_index: 1, printed_label: 'ص ٣' }],
          metadata: { title: { text: 'خطاب الاستقلال' }, author: 'مجلس السيادة', date_label: '1956', issuer: 'وزارة الخارجية' },
          transcription: [{ id: 't1', type: 'text', data: { text: { text: 'نص الخطاب كاملًا.' } } }],
        },
      },
    ]);

    expect(screen.getByText('Letter')).toBeInTheDocument();
    expect(screen.getByText('خطاب الاستقلال')).toBeInTheDocument();
    expect(screen.getByText('مجلس السيادة')).toBeInTheDocument();
    expect(screen.getByText('ص ٣')).toBeInTheDocument();
    expect(screen.getByText('نص الخطاب كاملًا.')).toBeInTheDocument();
  });

  it('renders an audio block with its duration, transcript, cues and source', () => {
    renderBlocks([
      {
        id: 'a1',
        type: 'audio',
        data: {
          asset_id: 'audio-1',
          title: { text: 'نص صوتي' },
          transcript: { text: 'قال المعلم إن الماء أساس الحياة.' },
          duration_ms: 65000,
          attribution: 'إذاعة السودان',
          cues: [
            { id: 'c1', start_ms: 0, end_ms: 2000, text: { text: 'الفقرة الأولى' } },
            { id: 'c2', start_ms: 2000, end_ms: 4000, text: { text: 'الفقرة الثانية' } },
          ],
        },
      },
    ]);

    expect(screen.getByText('Audio')).toBeInTheDocument();
    expect(screen.getByText('نص صوتي')).toBeInTheDocument();
    expect(screen.getByText('audio-1')).toBeInTheDocument();
    expect(screen.getByText('· 1:05')).toBeInTheDocument();
    expect(screen.getByText('قال المعلم إن الماء أساس الحياة.')).toBeInTheDocument();
    expect(screen.getByText('الفقرة الأولى')).toBeInTheDocument();
    expect(screen.getByText('الفقرة الثانية')).toBeInTheDocument();
    expect(screen.getByText('إذاعة السودان')).toBeInTheDocument();
    expect(document.querySelectorAll('.blockview__figure-list li')).toHaveLength(2);
  });

  it('renders a video block with poster and captions references and its transcript', () => {
    renderBlocks([
      {
        id: 'v1',
        type: 'video',
        data: {
          asset_id: 'video-1',
          poster_asset_id: 'img-poster',
          captions_asset_id: 'captions-1',
          title: { text: 'رحلة الماء' },
          transcript: { text: 'يتبخر الماء ثم يتكاثف.' },
          duration_ms: 63000,
        },
      },
    ]);

    expect(screen.getByText('Video')).toBeInTheDocument();
    expect(screen.getByText('رحلة الماء')).toBeInTheDocument();
    expect(screen.getByText('video-1')).toBeInTheDocument();
    expect(screen.getByText('· 1:03')).toBeInTheDocument();
    expect(screen.getByText('img-poster')).toBeInTheDocument();
    expect(screen.getByText('captions-1')).toBeInTheDocument();
    expect(screen.getByText('يتبخر الماء ثم يتكاثف.')).toBeInTheDocument();
  });

  it('renders an exercise reference with its ungraded task and practice note', () => {
    renderBlocks([
      {
        id: 'ex1',
        type: 'exercise_ref',
        data: {
          exercise_ids: ['ex-1', 'ex-2'],
          group_label: { text: 'تمارين' },
          instructions: { text: 'أجب عن الأسئلة التالية.' },
          display: 'practice_card',
          ungraded_task: {
            prompt: { text: 'اشرح سبب تغير حالة المادة.' },
            stimulus: [
              { id: 'stim-1', type: 'text', data: { text: { text: 'يغلي الماء عند 100 درجة.' } } },
            ],
          },
        },
      },
    ]);

    expect(screen.getByText('تمارين')).toBeInTheDocument();
    expect(screen.getByText('أجب عن الأسئلة التالية.')).toBeInTheDocument();
    expect(screen.getByText('اشرح سبب تغير حالة المادة.')).toBeInTheDocument();
    expect(screen.getByText('يغلي الماء عند 100 درجة.')).toBeInTheDocument();
    expect(screen.getByText(/2 exercises open in this lesson's practice set\./)).toBeInTheDocument();
  });

  it('asks for a subject when a figure block renders without a provider', () => {
    renderBlocks([{ id: 'fig1', type: 'figure', data: { figure_key: 'ruler-markings', display: 'inline' } }]);

    expect(screen.getByText(/Figure "ruler-markings" belongs to a subject\./)).toBeInTheDocument();
  });

  it('keeps figure tokens in a text block on their own line between paragraphs', () => {
    renderBlocks([
      { id: 'p1', type: 'text', data: { text: { text: 'انظر إلى المسطرة أدناه.' } } },
      { id: 'p2', type: 'text', data: { text: { text: 'قبل [[fig:ruler-markings]] بعد.' } } },
    ]);

    expect(screen.getByText('انظر إلى المسطرة أدناه.')).toBeInTheDocument();
    expect(screen.getByText('قبل')).toBeInTheDocument();
    expect(screen.getByText('بعد.')).toBeInTheDocument();
    expect(screen.getByText(/Figure "ruler-markings" belongs to a subject\./)).toBeInTheDocument();
    expect(screen.queryByText(/\[\[fig:/)).not.toBeInTheDocument();
    const figure = screen.getByText(/Figure "ruler-markings" belongs to a subject\./).closest('.figureview');
    expect(figure.closest('p')).toBeNull();
  });
});
