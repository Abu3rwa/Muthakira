import { describe, expect, it } from 'vitest';
import {
  blankBlock,
  blankExerciseType,
  blockPlainText,
  blocksPlainText,
  buildPreset,
  canonicalBlockIssues,
  cardSummary,
  draftIssues,
  exerciseDraftBody,
  exerciseDraftIssues,
  legacyFaces,
  newExerciseDraft,
  pruneRef,
  truncate,
} from './libraryContent.js';

describe('libraryContent', () => {
  it('does not block a legacy lesson block before publication converts it', () => {
    expect(canonicalBlockIssues({ id: 'b1', type: 'table', data: { headers: ['أ'], rows: [['1']] } })).toEqual([]);
    expect(canonicalBlockIssues({ id: 'b2', type: 'math', data: { tex: 'x^2' } })).toEqual([]);
    expect(canonicalBlockIssues({ id: 'b3', type: 'code', data: { code: 'x = 1' } })).toEqual([]);
    expect(
      canonicalBlockIssues({ id: 'b4', type: 'table', data: { kind: 'general', columns: [], header_rows: [] } }),
    ).toHaveLength(2);
  });

  it('projects each block type to the text a student reads', () => {
    expect(blockPlainText({ type: 'text', data: { text: 'نص' } })).toBe('نص');
    expect(blockPlainText({ type: 'quote', data: { text: { text: 'اقتباس' }, attribution: 'ص ٨' } })).toBe(
      'اقتباس\n— ص ٨',
    );
    expect(blockPlainText({ type: 'math', data: { tex: 'x^2', plain_text: 'س تربيع' } })).toBe('س تربيع');
    expect(blockPlainText({ type: 'list', data: { ordered: true, items: ['أ', 'ب'] } })).toBe('1. أ\n2. ب');
    expect(
      blockPlainText({ type: 'table', data: { headers: ['أ', 'ب'], rows: [['1', '2']] } }),
    ).toBe('أ | ب\n1 | 2');
    expect(blocksPlainText([{ type: 'text', data: { text: 'أ' } }, { type: 'text', data: { text: 'ب' } }])).toBe(
      'أ\n\nب',
    );
  });

  it('projects canonical v2 blocks to readable plain text', () => {
    expect(blockPlainText({ type: 'heading', data: { text: { text: 'الفصل الأول' } } })).toBe('الفصل الأول');
    expect(
      blockPlainText({
        type: 'quote',
        data: { text: { text: 'العلم نور' }, attribution: { author: 'ابن خلدون', work: 'المقدمة' } },
      }),
    ).toBe('العلم نور\n— ابن خلدون · المقدمة');
    expect(
      blockPlainText({
        type: 'list',
        data: {
          style: 'decimal',
          items: [
            { id: 'a', text: { text: 'أول' }, children: [{ id: 'a1', text: { text: 'فرعي' } }] },
            { id: 'b', text: { text: 'ثان' } },
          ],
        },
      }),
    ).toBe('1. أول\n  1. فرعي\n2. ثان');
    expect(
      blockPlainText({
        type: 'table',
        data: {
          header_rows: [[{ text: 'الخاصية' }, { text: 'القيمة' }]],
          rows: [{ cells: [{ text: 'الكتلة' }, { text: 'ثابتة' }] }],
        },
      }),
    ).toBe('الخاصية | القيمة\nالكتلة | ثابتة');
    expect(
      blockPlainText({
        type: 'callout',
        data: {
          tone: 'warning',
          title: { text: 'تنبيه' },
          blocks: [{ type: 'text', data: { text: { text: 'اقرأ السؤال أولًا.' } } }],
        },
      }),
    ).toBe('تنبيه\nاقرأ السؤال أولًا.');
    expect(
      blockPlainText({
        type: 'glossary',
        data: { entries: [{ term: { text: 'الخلية' }, meaning: { text: 'وحدة الحياة.' } }] },
      }),
    ).toBe('الخلية: وحدة الحياة.');
    expect(
      blockPlainText({
        type: 'dialogue',
        data: {
          speakers: [{ id: 's1', label: { text: 'المعلم' } }],
          turns: [{ id: 't1', speaker_id: 's1', text: { text: 'ابدأ.' } }],
        },
      }),
    ).toBe('المعلم: ابدأ.');
    expect(
      blockPlainText({ type: 'footnotes', data: { notes: [{ id: 'n1', label: 1, text: { text: 'هامش.' } }] } }),
    ).toBe('1 هامش.');
    expect(
      blockPlainText({
        type: 'source_link',
        data: { label: { text: 'الكتاب' }, description: { text: 'ص ٤.' } },
      }),
    ).toBe('الكتاب\nص ٤.');
    expect(
      blockPlainText({
        type: 'layout',
        data: {
          relationship_label: 'مقابل',
          primary: [{ type: 'text', data: { text: { text: 'أ' } } }],
          secondary: [{ type: 'text', data: { text: { text: 'ب' } } }],
        },
      }),
    ).toBe('أ\n\nمقابل\n\nب');
    expect(
      blockPlainText({
        type: 'poetry',
        data: {
          title: { text: 'قصيدة' },
          author: 'شاعر',
          meter: 'الطويل',
          stanzas: [
            { lines: [{ first: { text: 'صدر' }, second: { text: 'عجز' } }] },
            { lines: [{ first: { text: 'بيت' } }] },
          ],
        },
      }),
    ).toBe('قصيدة — شاعر — الطويل\n\nصدر — عجز\n\nبيت');
    expect(
      blockPlainText({
        type: 'scripture',
        data: {
          kind: 'quran',
          text: { text: 'إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ' },
          translation: { language: 'en', text: { text: 'We have given you abundance.' } },
          attribution: { surah_name: 'الكوثر', ayah_start: 1, ayah_end: 1 },
        },
      }),
    ).toBe('إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ\nWe have given you abundance.\nالكوثر 1');
    expect(
      blockPlainText({
        type: 'annotated_text',
        data: {
          text: { text: 'العلم نور' },
          annotations: [{ label: { text: 'مبتدأ' }, explanation: { text: 'اسم مرفوع.' } }],
        },
      }),
    ).toBe('العلم نور\n\nمبتدأ: اسم مرفوع.');
    expect(
      blockPlainText({
        type: 'equation_steps',
        data: {
          steps: [
            { tex: '2x = 6', plain_text: '٢س يساوي ٦', reference_label: '(١)', explanation: { text: 'نبدأ بالمعادلة.' } },
          ],
        },
      }),
    ).toBe('(١) — ٢س يساوي ٦ — نبدأ بالمعادلة.');
    expect(
      blockPlainText({
        type: 'chemistry',
        data: { plain_text: '2H2 + O2 -> 2H2O', conditions_above: { text: 'شرارة' } },
      }),
    ).toBe('2H2 + O2 -> 2H2O شرارة');
    expect(
      blockPlainText({
        type: 'worked_example',
        data: {
          variant: 'solution',
          title: { text: 'حل المعادلة' },
          problem: [{ type: 'text', data: { text: { text: 'أوجد س.' } } }],
          steps: [{ label: { text: 'نقسم على ٢.' }, blocks: [{ type: 'text', data: { text: { text: '٢س = ٦' } } }] }],
          conclusion: [{ type: 'text', data: { text: { text: 'س = ٣' } } }],
          check: [{ type: 'text', data: { text: { text: '٢ × ٣ = ٦' } } }],
        },
      }),
    ).toBe('حل المعادلة\n\nأوجد س.\n\nنقسم على ٢.: ٢س = ٦\n\nس = ٣\n\n٢ × ٣ = ٦');
    expect(
      blockPlainText({
        type: 'procedure',
        data: {
          title: { text: 'تجربة' },
          materials: [{ text: 'ماء' }, { text: 'كأس' }],
          steps: [
            { source_number: '١', title: { text: 'التحضير' }, blocks: [{ type: 'text', data: { text: { text: 'صب الماء.' } } }] },
          ],
          observations: [{ type: 'text', data: { text: { text: 'انخفض المستوى.' } } }],
        },
      }),
    ).toBe('تجربة\n\nماء\nكأس\n\n١. التحضير صب الماء.\n\nانخفض المستوى.');
  });

  it('summarises rich and plain cards without dumping whole tables or verses', () => {
    const rich = cardSummary({
      content_version: 1,
      front_blocks: [
        { type: 'text', role: 'prompt', data: { text: 'ما هو الانقسام؟' } },
        { type: 'table', role: 'stimulus', data: { headers: ['أ', 'ب'], rows: [['1', '2']] } },
      ],
      back_blocks: [{ type: 'text', role: 'answer', data: { text: 'عملية حيوية' } }],
      hint_blocks: [],
      study_format: 'recall',
    });
    expect(rich.prompt).toBe('ما هو الانقسام؟ أ | ب 1 | 2');
    expect(rich.kinds).toEqual(['text', 'table']);
    expect(rich.rich).toBe(true);

    const plain = cardSummary({ content_version: 0, front: 'سؤال', back: 'جواب', study_format: 'cloze' });
    expect(plain).toMatchObject({ prompt: 'سؤال', answer: 'جواب', kinds: [], rich: false, format: 'cloze' });
    expect(truncate('ا'.repeat(50), 10)).toHaveLength(10);
  });

  it('flags a card without a prompt, an answer role, or a usable image', () => {
    const empty = {
      front_blocks: [blankBlock('text', { face: 'front' })],
      hint_blocks: [],
      back_blocks: [blankBlock('text', { face: 'back' })],
      source_refs: [],
    };
    expect(draftIssues(empty).map((issue) => issue.key)).toEqual(
      expect.arrayContaining(['emptyText', 'frontPrompt']),
    );

    const filled = {
      ...empty,
      front_blocks: [{ id: 'f', type: 'text', role: 'prompt', data: { text: 'سؤال' } }],
      back_blocks: [{ id: 'b', type: 'text', role: 'answer', data: { text: 'جواب' } }],
    };
    expect(draftIssues(filled)).toEqual([]);

    const image = {
      ...filled,
      front_blocks: [{ id: 'i', type: 'image', role: 'stimulus', data: { asset_id: '', alt: '' } }],
    };
    expect(draftIssues(image).map((issue) => issue.key)).toEqual(
      expect.arrayContaining(['imageAsset', 'imageAlt', 'frontPrompt']),
    );
  });

  it('builds presets with editable blocks and the right format', () => {
    const comparison = buildPreset('comparison', 'ar');
    expect(comparison.study_format).toBe('comparison');
    expect(comparison.front_blocks[1].type).toBe('table');
    expect(comparison.front_blocks[1].data.headers).toHaveLength(3);
    const cloze = buildPreset('cloze', 'en');
    expect(cloze.study_format).toBe('cloze');
    expect(cloze.back_blocks[0].role).toBe('answer');
  });

  it('turns a legacy plain card into editable faces and keeps reference origins honest', () => {
    const faces = legacyFaces({ front: 'سؤال', back: 'جواب', hint: 'تلميح' });
    expect(faces.front_blocks[0]).toMatchObject({ type: 'text', role: 'prompt' });
    expect(faces.hint_blocks).toHaveLength(1);

    expect(pruneRef({ id: 'r1', lesson_id: 'l1', part_id: 'part-1', quote: '  ' })).toMatchObject({
      origin: 'admin_library',
      lesson_id: 'l1',
      part_id: 'part-1',
    });
    expect(pruneRef({ id: 'r2', quote: 'نص' })).toEqual({
      id: 'r2',
      origin: 'manual_attribution',
      quote: 'نص',
    });
  });

  it('builds the exact exercise body for every type and clears stale keys on a type switch', () => {
    const mcq = {
      ...newExerciseDraft(),
      type: 'mcq',
      text: '  Which part controls entry?  ',
      options: ['The nucleus', 'The membrane', 'Cytoplasm', 'Wall'],
      keyIndex: 1,
      marks: '2',
    };
    expect(exerciseDraftIssues(mcq)).toEqual([]);
    expect(exerciseDraftBody(mcq)).toMatchObject({
      type: 'mcq',
      text: 'Which part controls entry?',
      options: ['The nucleus', 'The membrane', 'Cytoplasm', 'Wall'],
      key: 'B',
      marks: 2,
      criteria: [],
      model_answer: null,
      accepted_alternatives: [],
    });

    expect(exerciseDraftBody({ ...mcq, type: 'true_false', booleanKey: false })).toMatchObject({
      type: 'true_false',
      key: false,
      options: [],
    });
    expect(blankExerciseType()).toMatchObject({ keyIndex: 0, booleanKey: true });
    expect(blankExerciseType().options).toHaveLength(4);

    const fill = {
      ...newExerciseDraft(),
      type: 'fill_blank',
      text: 'The ___ stores water, the ___ makes food.',
      marks: '2',
      blanks: [
        { value: 'vacuole', alternatives: 'vacuole||central vacuole' },
        { value: 'chloroplast', alternatives: '' },
      ],
    };
    expect(exerciseDraftIssues(fill)).toEqual([]);
    expect(exerciseDraftBody(fill)).toMatchObject({
      key: ['vacuole', 'chloroplast'],
      accepted_alternatives: [['vacuole', 'central vacuole'], []],
    });

    const essay = {
      ...newExerciseDraft(),
      type: 'essay',
      text: 'Explain two differences.',
      marks: '4',
      model_answer: 'The wall supports the cell.',
      criteria: [
        {
          text: 'Two differences',
          marks: '2',
          points: '',
          equivalents: '',
          partial: 'One difference',
          full: 'Two differences',
          zero: 'None',
        },
        {
          text: 'Explanation',
          marks: '2',
          points: '',
          equivalents: '',
          partial: 'Vague',
          full: 'Clear',
          zero: 'Missing',
        },
      ],
    };
    expect(exerciseDraftIssues(essay)).toEqual([]);
    const essayBody = exerciseDraftBody(essay);
    expect(essayBody.criteria.map((criterion) => criterion.marks)).toEqual([2, 2]);
    expect(essayBody.criteria[0]).toMatchObject({
      text: 'Two differences',
      full_credit: 'Two differences',
      partial_credit: 'One difference',
      zero_credit: 'None',
    });
    expect(essayBody.criteria[0].required_points).toBeUndefined();
  });

  it('flags exercises that the server would reject before saving', () => {
    const empty = newExerciseDraft();
    expect(exerciseDraftIssues(empty)).toEqual(expect.arrayContaining(['exerciseText', 'exerciseOptions']));

    const duplicate = {
      ...newExerciseDraft(),
      text: 'Pick one',
      options: ['A', 'A', 'B', 'C'],
      marks: '1',
    };
    expect(exerciseDraftIssues(duplicate)).toContain('exerciseOptionsUnique');

    const partialFill = {
      ...newExerciseDraft(),
      type: 'fill_blank',
      text: 'The ___ is small.',
      marks: '1',
      blanks: [
        { value: 'cell', alternatives: '' },
        { value: '', alternatives: '' },
      ],
    };
    expect(exerciseDraftIssues(partialFill)).toEqual(
      expect.arrayContaining(['exerciseBlankKey', 'exerciseBlankMarkers']),
    );

    const mismatched = {
      ...newExerciseDraft(),
      type: 'short_answer',
      text: 'Why?',
      marks: '3',
      model_answer: 'Because.',
      criteria: [
        { text: 'Point', marks: '1', points: 'one', equivalents: '', partial: '', full: '', zero: '' },
        { text: 'Point two', marks: '1', points: 'two', equivalents: '', partial: '', full: '', zero: '' },
      ],
    };
    expect(exerciseDraftIssues(mismatched)).toContain('exerciseCriteriaSum');
  });

  it('loads a stored exercise back into the editor without losing its key', () => {
    const stored = {
      type: 'fill_blank',
      text: 'Water is ___ at room temperature.',
      key: ['liquid'],
      accepted_alternatives: [['liquid', 'fluid']],
      marks: 1,
      key_status: 'verified',
      part_id: 'part-2',
      external_id: 'ex-3',
    };
    const draft = newExerciseDraft(stored);
    expect(draft.key_status).toBe('verified');
    expect(draft.part_id).toBe('part-2');
    expect(draft.blanks[0]).toEqual({ value: 'liquid', alternatives: 'liquid||fluid' });
    expect(exerciseDraftBody(draft)).toMatchObject({
      key: ['liquid'],
      accepted_alternatives: [['liquid', 'fluid']],
      key_status: 'verified',
      part_id: 'part-2',
      external_id: 'ex-3',
    });
  });
});
