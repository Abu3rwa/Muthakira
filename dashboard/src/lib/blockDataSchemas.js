/**
 * Authoring metadata for canonical lesson blocks.
 *
 * One entry per canonical type: the starting data for a new block and the flat
 * fields an editor can change directly. Nested structures (stanzas, series,
 * turns) stay JSON so the editor never silently reshapes authored content; the
 * API validator stays authoritative for those payloads. Templates are honest
 * skeletons — a type whose schema needs real source data starts incomplete and
 * the editor names the fields that still need it.
 */

export const BLOCK_FIELD_KINDS = Object.freeze({
  text: 'text',
  textarea: 'textarea',
  number: 'number',
  asset: 'asset',
  select: 'select',
  lines: 'lines',
  json: 'json',
  boolean: 'boolean',
});

const selectField = (key, en, ar, options, extra = {}) => ({
  key,
  kind: 'select',
  en,
  ar,
  options,
  ...extra,
});

export const BLOCK_AUTHORING = Object.freeze({
  text: {
    template: { text: '' },
    fields: [{ key: 'text', kind: 'textarea', en: 'Text', ar: 'النص', required: true }],
  },
  heading: {
    template: { level: 3, text: '' },
    fields: [
      { key: 'text', kind: 'text', en: 'Heading', ar: 'العنوان', required: true },
      { key: 'level', kind: 'number', en: 'Level', ar: 'المستوى' },
    ],
  },
  list: {
    template: {
      style: 'bullet',
      items: [{ id: 'item-1', text: '' }],
    },
    fields: [
      selectField('style', 'Marker', 'العلامة', ['bullet', 'decimal', 'alpha', 'arabic_alpha', 'checklist']),
      { key: 'items', kind: 'json', en: 'Items', ar: 'العناصر', required: true },
    ],
  },
  quote: {
    template: { text: '', presentation: 'quotation' },
    fields: [
      { key: 'text', kind: 'textarea', en: 'Quoted text', ar: 'النص المقتبس', required: true },
      { key: 'attribution', kind: 'json', en: 'Attribution', ar: 'العزو' },
      selectField('presentation', 'Presentation', 'العرض', ['quotation', 'pull_quote']),
    ],
  },
  callout: {
    template: {
      tone: 'note',
      title: '',
      blocks: [{ id: 'callout-text', type: 'text', data: { text: '' } }],
    },
    fields: [
      selectField('tone', 'Tone', 'النبرة', ['note', 'tip', 'remember', 'definition', 'rule', 'warning', 'safety', 'misconception']),
      { key: 'title', kind: 'text', en: 'Title', ar: 'العنوان' },
      { key: 'blocks', kind: 'json', en: 'Nested blocks', ar: 'الكتل الداخلية' },
    ],
  },
  glossary: {
    template: {
      presentation: 'entries',
      entries: [{ id: 'term-1', term: '', meaning: '' }],
    },
    fields: [
      selectField('presentation', 'Presentation', 'العرض', ['entries', 'compact_table']),
      { key: 'entries', kind: 'json', en: 'Entries', ar: 'المداخل', required: true },
    ],
  },
  poetry: {
    template: {
      form: 'classical_arabic',
      title: '',
      stanzas: [{ id: 'stanza-1', lines: [{ id: 'verse-1', first: '', second: '' }] }],
    },
    fields: [
      { key: 'title', kind: 'text', en: 'Title', ar: 'العنوان' },
      { key: 'author', kind: 'text', en: 'Poet', ar: 'الشاعر' },
      { key: 'meter', kind: 'text', en: 'Meter', ar: 'البحر' },
      { key: 'rhyme', kind: 'text', en: 'Rhyme', ar: 'القافية' },
      selectField('form', 'Form', 'الشكل', ['classical_arabic', 'free_verse', 'general']),
      { key: 'stanzas', kind: 'json', en: 'Stanzas', ar: 'المقاطع', required: true },
      { key: 'source_ref_ids', kind: 'lines', en: 'Source reference ids', ar: 'معرّفات المراجع' },
    ],
  },
  scripture: {
    template: {
      kind: 'quran',
      tradition: 'islamic',
      text: '',
      attribution: { surah_number: 1, surah_name: '', ayah_start: 1, ayah_end: 1 },
    },
    fields: [
      selectField('kind', 'Kind', 'النوع', ['quran', 'hadith', 'biblical_passage', 'prayer', 'other_passage']),
      selectField('tradition', 'Tradition', 'التقليد', ['islamic', 'christian', 'other']),
      { key: 'text', kind: 'textarea', en: 'Text', ar: 'النص', required: true },
      { key: 'translation', kind: 'json', en: 'Translation', ar: 'الترجمة' },
      { key: 'attribution', kind: 'json', en: 'Citation', ar: 'الإسناد', required: true },
      { key: 'commentary_ref_ids', kind: 'lines', en: 'Commentary reference ids', ar: 'معرّفات التعليقات' },
      { key: 'audio_asset_id', kind: 'asset', en: 'Audio asset id', ar: 'معرّف الملف الصوتي' },
    ],
  },
  dialogue: {
    template: {
      speakers: [{ id: 'speaker-1', label: '' }],
      turns: [{ id: 'turn-1', speaker_id: 'speaker-1', text: '' }],
    },
    fields: [
      { key: 'speakers', kind: 'json', en: 'Speakers', ar: 'المتحاورون', required: true },
      { key: 'turns', kind: 'json', en: 'Turns', ar: 'المداخلات', required: true },
      { key: 'audio_asset_id', kind: 'asset', en: 'Audio asset id', ar: 'معرّف الملف الصوتي' },
    ],
  },
  annotated_text: {
    template: { text: '', presentation: 'inline', annotations: [] },
    fields: [
      { key: 'text', kind: 'textarea', en: 'Text', ar: 'النص', required: true },
      selectField('presentation', 'Presentation', 'العرض', ['inline', 'linked_notes']),
      { key: 'annotations', kind: 'json', en: 'Annotations', ar: 'التعليقات' },
    ],
  },
  footnotes: {
    template: { notes: [{ id: 'note-1', label: '*', text: '' }] },
    fields: [{ key: 'notes', kind: 'json', en: 'Notes', ar: 'الحواشي', required: true }],
  },
  math: {
    template: { tex: '', plain_text: '', display: 'block', label: '' },
    fields: [
      { key: 'tex', kind: 'text', en: 'TeX source', ar: 'صيغة TeX', required: true },
      { key: 'plain_text', kind: 'text', en: 'Plain reading', ar: 'القراءة النصية', required: true },
      { key: 'label', kind: 'text', en: 'Label', ar: 'التسمية' },
      selectField('display', 'Display', 'العرض', ['inline', 'block']),
    ],
  },
  equation_steps: {
    template: {
      mode: 'derivation',
      steps: [{ id: 'eq-step-1', tex: '', plain_text: '', explanation: '', reference_label: '' }],
    },
    fields: [
      selectField('mode', 'Mode', 'النمط', ['derivation', 'system', 'aligned']),
      { key: 'steps', kind: 'json', en: 'Steps', ar: 'الخطوات', required: true },
    ],
  },
  chemistry: {
    template: {
      mode: 'formula',
      plain_text: '',
      tokens: [{ kind: 'atom', symbol: 'H', count: 2 }],
    },
    fields: [
      selectField('mode', 'Mode', 'النمط', ['formula', 'reaction']),
      { key: 'plain_text', kind: 'text', en: 'Plain reading', ar: 'القراءة النصية', required: true },
      { key: 'tokens', kind: 'json', en: 'Formula tokens', ar: 'رموز الصيغة' },
      { key: 'source_figure_asset_id', kind: 'asset', en: 'Source figure id', ar: 'معرّف الشكل المصدر' },
    ],
  },
  worked_example: {
    template: {
      variant: 'solution',
      problem: [{ id: 'worked-problem', type: 'text', data: { text: '' } }],
      steps: [{ id: 'worked-step-1', blocks: [] }],
      conclusion: [{ id: 'worked-conclusion', type: 'text', data: { text: '' } }],
    },
    fields: [
      { key: 'title', kind: 'text', en: 'Title', ar: 'العنوان' },
      selectField('variant', 'Variant', 'الصيغة', ['solution', 'proof', 'case']),
      { key: 'problem', kind: 'json', en: 'Problem', ar: 'المسألة', required: true },
      { key: 'givens', kind: 'json', en: 'Given facts', ar: 'المعطيات' },
      { key: 'steps', kind: 'json', en: 'Steps', ar: 'الخطوات', required: true },
      { key: 'conclusion', kind: 'json', en: 'Result', ar: 'النتيجة', required: true },
      { key: 'check', kind: 'json', en: 'Check', ar: 'التحقق' },
    ],
  },
  procedure: {
    template: {
      title: '',
      materials: [''],
      steps: [{ id: 'procedure-step-1', blocks: [] }],
    },
    fields: [
      { key: 'title', kind: 'text', en: 'Title', ar: 'العنوان' },
      { key: 'materials', kind: 'lines', en: 'Materials', ar: 'الأدوات' },
      { key: 'safety_block_ids', kind: 'lines', en: 'Safety callout ids', ar: 'معرّفات تنبيهات السلامة' },
      { key: 'steps', kind: 'json', en: 'Steps', ar: 'الخطوات', required: true },
      { key: 'observations', kind: 'json', en: 'Observations', ar: 'المشاهدات' },
      { key: 'conclusion', kind: 'json', en: 'Conclusion', ar: 'الخاتمة' },
    ],
  },
  table: {
    template: {
      kind: 'general',
      caption: '',
      columns: [
        { id: 'col-1', label: 'Column 1', data_kind: 'text' },
        { id: 'col-2', label: 'Column 2', data_kind: 'text' },
      ],
      header_rows: [[{ text: 'Column 1' }, { text: 'Column 2' }]],
      rows: [{ id: 'row-1', cells: [{ text: '' }, { text: '' }] }],
    },
    fields: [
      selectField('kind', 'Kind', 'النوع', ['general', 'comparison', 'vocabulary', 'parsing', 'paradigm', 'data', 'financial', 'rubric']),
      { key: 'caption', kind: 'text', en: 'Caption', ar: 'التسمية' },
      { key: 'columns', kind: 'json', en: 'Columns', ar: 'الأعمدة', required: true },
      { key: 'header_rows', kind: 'json', en: 'Header rows', ar: 'صفوف الترويسة', required: true },
      { key: 'rows', kind: 'json', en: 'Rows', ar: 'الصفوف' },
      { key: 'notes', kind: 'json', en: 'Notes', ar: 'الملاحظات' },
    ],
  },
  image: {
    template: { asset_id: '', alt: '', purpose: 'figure', hotspots: [] },
    fields: [
      { key: 'asset_id', kind: 'asset', en: 'Asset id', ar: 'معرّف الملف', required: true },
      { key: 'alt', kind: 'text', en: 'Alt text', ar: 'النص البديل', required: true },
      { key: 'purpose', kind: 'select', en: 'Purpose', ar: 'الغرض', options: ['photo', 'illustration', 'figure', 'facsimile'] },
      { key: 'caption', kind: 'text', en: 'Caption', ar: 'التسمية' },
      { key: 'credit', kind: 'text', en: 'Credit', ar: 'المصدر' },
      { key: 'long_description', kind: 'textarea', en: 'Detailed description', ar: 'الوصف التفصيلي' },
      { key: 'hotspots', kind: 'json', en: 'Labelled points', ar: 'النقاط الموسومة' },
    ],
  },
  gallery: {
    template: {
      presentation: 'grid',
      items: [{ asset_id: '', alt: '', purpose: 'photo' }],
    },
    fields: [
      selectField('presentation', 'Presentation', 'العرض', ['stack', 'grid']),
      { key: 'items', kind: 'json', en: 'Items', ar: 'العناصر', required: true },
    ],
  },
  figure: {
    template: { figure_key: '', display: 'full' },
    fields: [
      { key: 'figure_key', kind: 'text', en: 'Figure key', ar: 'مفتاح الشكل', required: true },
      selectField('display', 'Display', 'العرض', ['full', 'inline', 'zoomable']),
    ],
  },
  diagram: {
    template: {
      kind: 'flow',
      representation: 'nodes_edges',
      alt: '',
      long_description: '',
      nodes: [
        { id: 'node-1', label: '' },
        { id: 'node-2', label: '' },
      ],
      edges: [{ id: 'edge-1', from: 'node-1', to: 'node-2', direction: 'forward', connector: 'arrow' }],
    },
    fields: [
      selectField('kind', 'Kind', 'النوع', ['flow', 'cycle', 'hierarchy', 'network', 'specialist_figure']),
      selectField('representation', 'Representation', 'التمثيل', ['nodes_edges', 'asset']),
      { key: 'asset_id', kind: 'asset', en: 'Asset id', ar: 'معرّف الملف' },
      { key: 'alt', kind: 'text', en: 'Alt text', ar: 'النص البديل', required: true },
      { key: 'long_description', kind: 'textarea', en: 'Detailed description', ar: 'الوصف التفصيلي', required: true },
      { key: 'caption', kind: 'text', en: 'Caption', ar: 'التسمية' },
      { key: 'nodes', kind: 'json', en: 'Nodes', ar: 'العقد' },
      { key: 'edges', kind: 'json', en: 'Connections', ar: 'الوصلات' },
    ],
  },
  chart: {
    template: {
      kind: 'bar',
      series: [{ id: 'series-1', label: '', points: [] }],
      data_description: '',
    },
    fields: [
      selectField('kind', 'Kind', 'النوع', ['bar', 'line', 'scatter', 'area', 'pie']),
      { key: 'title', kind: 'text', en: 'Title', ar: 'العنوان' },
      { key: 'axes', kind: 'json', en: 'Axes', ar: 'المحاور' },
      { key: 'series', kind: 'json', en: 'Series', ar: 'السلاسل', required: true },
      { key: 'legend', kind: 'boolean', en: 'Show legend', ar: 'إظهار المفتاح' },
      { key: 'data_description', kind: 'textarea', en: 'Data description', ar: 'وصف البيانات', required: true },
      { key: 'source_ref_ids', kind: 'lines', en: 'Source reference ids', ar: 'معرّفات المراجع' },
    ],
  },
  map: {
    template: {
      asset_id: '',
      title: '',
      alt: '',
      long_description: '',
      legend: [{ id: 'legend-1', label: '' }],
      hotspots: [],
    },
    fields: [
      { key: 'asset_id', kind: 'asset', en: 'Asset id', ar: 'معرّف الملف', required: true },
      { key: 'title', kind: 'text', en: 'Title', ar: 'العنوان' },
      { key: 'alt', kind: 'text', en: 'Alt text', ar: 'النص البديل', required: true },
      { key: 'long_description', kind: 'textarea', en: 'Detailed description', ar: 'الوصف التفصيلي' },
      { key: 'legend', kind: 'json', en: 'Key', ar: 'المفتاح', required: true },
      { key: 'hotspots', kind: 'json', en: 'Places', ar: 'الأماكن' },
      { key: 'scale', kind: 'json', en: 'Scale', ar: 'المقياس' },
      { key: 'orientation_note', kind: 'text', en: 'Orientation note', ar: 'ملاحظة الاتجاه' },
      { key: 'source_ref_ids', kind: 'lines', en: 'Source reference ids', ar: 'معرّفات المراجع' },
    ],
  },
  timeline: {
    template: {
      presentation: 'vertical',
      entries: [{ id: 'event-1', source_date_label: '', title: '', description: '' }],
    },
    fields: [
      selectField('presentation', 'Presentation', 'العرض', ['vertical', 'horizontal']),
      { key: 'entries', kind: 'json', en: 'Entries', ar: 'الأحداث', required: true },
    ],
  },
  audio: {
    template: {
      asset_id: '',
      transcript: '',
      duration_ms: 0,
    },
    fields: [
      { key: 'title', kind: 'text', en: 'Title', ar: 'العنوان' },
      { key: 'asset_id', kind: 'asset', en: 'Audio asset id', ar: 'معرّف الملف الصوتي', required: true },
      { key: 'transcript', kind: 'textarea', en: 'Transcript', ar: 'النص المكتوب', required: true },
      { key: 'duration_ms', kind: 'number', en: 'Duration (ms)', ar: 'المدة (مللي ثانية)', required: true },
      selectField('language', 'Language', 'اللغة', ['ar', 'en']),
      { key: 'attribution', kind: 'text', en: 'Source', ar: 'المصدر' },
      { key: 'cues', kind: 'json', en: 'Timed cues', ar: 'المقاطع المؤقتة' },
    ],
  },
  video: {
    template: {
      asset_id: '',
      poster_asset_id: '',
      captions_asset_id: '',
      transcript: '',
      duration_ms: 0,
    },
    fields: [
      { key: 'title', kind: 'text', en: 'Title', ar: 'العنوان' },
      { key: 'asset_id', kind: 'asset', en: 'Video asset id', ar: 'معرّف ملف الفيديو', required: true },
      { key: 'poster_asset_id', kind: 'asset', en: 'Poster asset id', ar: 'معرّف صورة الغلاف', required: true },
      { key: 'captions_asset_id', kind: 'asset', en: 'Captions asset id', ar: 'معرّف ملف الترجمة', required: true },
      { key: 'transcript', kind: 'textarea', en: 'Transcript', ar: 'النص المكتوب', required: true },
      { key: 'duration_ms', kind: 'number', en: 'Duration (ms)', ar: 'المدة (مللي ثانية)', required: true },
      selectField('language', 'Language', 'اللغة', ['ar', 'en']),
      { key: 'attribution', kind: 'text', en: 'Source', ar: 'المصدر' },
    ],
  },
  code: {
    template: { kind: 'program', code: '', language: '', label: '' },
    fields: [
      selectField('kind', 'Kind', 'النوع', ['program', 'pseudocode', 'terminal_output'], { required: true }),
      { key: 'language', kind: 'text', en: 'Language', ar: 'اللغة' },
      { key: 'label', kind: 'text', en: 'Label', ar: 'التسمية' },
      { key: 'code', kind: 'textarea', en: 'Code', ar: 'الشيفرة', required: true },
    ],
  },
  document: {
    template: {
      kind: 'letter',
      asset_id: '',
      metadata: {},
      transcription: [{ id: 'document-text', type: 'text', data: { text: '' } }],
    },
    fields: [
      selectField('kind', 'Kind', 'النوع', ['letter', 'form', 'primary_source', 'pdf_excerpt', 'technical_document', 'other']),
      { key: 'asset_id', kind: 'asset', en: 'Facsimile asset id', ar: 'معرّف الأصل' },
      { key: 'metadata', kind: 'json', en: 'Metadata', ar: 'البيانات الوصفية' },
      { key: 'pages', kind: 'json', en: 'Pages', ar: 'الصفحات' },
      { key: 'transcription', kind: 'json', en: 'Transcription', ar: 'النص المنقول', required: true },
    ],
  },
  source_link: {
    template: { label: '', target: { kind: 'external', url: '', domain: '' } },
    fields: [
      { key: 'label', kind: 'text', en: 'Label', ar: 'التسمية', required: true },
      { key: 'target', kind: 'json', en: 'Target', ar: 'الهدف', required: true },
      { key: 'description', kind: 'json', en: 'Description', ar: 'الوصف' },
    ],
  },
  exercise_ref: {
    template: { exercise_ids: [], display: 'practice_card' },
    fields: [
      { key: 'group_label', kind: 'text', en: 'Group label', ar: 'تسمية المجموعة' },
      { key: 'instructions', kind: 'json', en: 'Instructions', ar: 'التعليمات' },
      selectField('display', 'Display', 'العرض', ['inline', 'practice_card']),
      { key: 'exercise_ids', kind: 'lines', en: 'Exercise ids', ar: 'معرّفات التدريبات' },
      { key: 'ungraded_task', kind: 'json', en: 'Ungraded task', ar: 'مهمة غير مصححة' },
    ],
  },
  layout: {
    template: {
      variant: 'paired',
      primary: [{ id: 'layout-primary', type: 'text', data: { text: '' } }],
      secondary: [{ id: 'layout-secondary', type: 'text', data: { text: '' } }],
    },
    fields: [
      selectField('variant', 'Variant', 'الصيغة', ['paired', 'figure_commentary', 'comparison', 'source_analysis']),
      { key: 'relationship_label', kind: 'json', en: 'Relationship label', ar: 'تسمية العلاقة' },
      { key: 'primary', kind: 'json', en: 'Primary side', ar: 'الجانب الأول', required: true },
      { key: 'secondary', kind: 'json', en: 'Secondary side', ar: 'الجانب الثاني', required: true },
    ],
  },
});

export function blockTemplate(type) {
  const entry = BLOCK_AUTHORING[type];
  return entry ? JSON.parse(JSON.stringify(entry.template)) : {};
}

export function blockFields(type) {
  return BLOCK_AUTHORING[type]?.fields ?? [];
}

export function fieldLabel(field, language) {
  return field?.[language] ?? field?.en ?? field?.key ?? '';
}

export function isBlankField(field, value) {
  if (field.kind === 'boolean') return false;
  if (field.kind === 'lines' || field.kind === 'json') {
    if (Array.isArray(value)) return value.length === 0;
    if (value && typeof value === 'object') return Object.keys(value).length === 0;
    return true;
  }
  if (field.kind === 'number') return !(typeof value === 'number' && Number.isFinite(value));
  return !String(value ?? '').trim();
}
