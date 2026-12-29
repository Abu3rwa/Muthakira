import fs from 'node:fs';
import { describe, expect, it } from 'vitest';
import {
  LIBRARY_EXERCISES_SAMPLE,
  buildImportPrompt,
  buildLibraryCardsPrompt,
  buildLibraryExercisesPrompt,
  buildLibraryPrompt,
} from './importPrompt.js';

describe('buildImportPrompt', () => {
  it('builds the complete Arabic contract with all three files and the example', () => {
    const prompt = buildImportPrompt('ar');

    expect(prompt).toContain('exams.csv');
    expect(prompt).toContain('stimuli.csv');
    expect(prompt).toContain('questions.csv');
    expect(prompt).toContain('total_marks');
    expect(prompt).toContain('key_status');
    expect(prompt).toContain('نص الورقة');
    expect(prompt).toContain('sample-2026-ar-math');
    expect(prompt).toContain('عدد العلامات يساوي عدد أجزاء المفتاح');
    expect(prompt).toContain('7,fill_blank,story-1');
    expect(prompt).toContain('8,essay');
    expect(prompt).toContain('تصحيحهما الافتراضي ai_rubric');
    expect(prompt).toContain('ورقة من ٢٣ درجة');
    expect(prompt).not.toContain('Paper text:');
  });

  it('builds the English contract when the interface is English', () => {
    const prompt = buildImportPrompt('en');

    expect(prompt).toContain('Paper text:');
    expect(prompt).toContain('sample-2026-ar-math');
    expect(prompt).toContain('the number of markers must equal the number of key parts');
    expect(prompt).toContain('7,fill_blank,story-1');
    expect(prompt).toContain('8,essay');
    expect(prompt).toContain('default marking is ai_rubric');
    expect(prompt).toContain('a 23-mark paper');
    expect(prompt).not.toContain('نص الورقة:');
  });

  it('states the versioned JSON rubric contract in both languages', () => {
    const ar = buildImportPrompt('ar');
    for (const needle of [
      '{"version":1,"kind":"points","criteria":[{"id":"c1","text":"...","marks":2,"required_points":["..."]}]}',
      'required_points',
      'acceptable_equivalents',
      'partial_credit',
      'misconceptions',
      'full_credit',
      'zero_credit',
      'writing للـ essay فقط',
      'وليس «نص::درجة»',
    ]) {
      expect(ar).toContain(needle);
    }
    expect(ar).not.toContain('أفكار مرتبة وواضحة::2');

    const en = buildImportPrompt('en');
    for (const needle of [
      '{"version":1,"kind":"points","criteria":[{"id":"c1","text":"...","marks":2,"required_points":["..."]}]}',
      'required_points',
      'acceptable_equivalents',
      'full_credit',
      'partial_credit',
      'zero_credit',
      'writing for essays only',
      'not "text::marks"',
    ]) {
      expect(en).toContain(needle);
    }
    expect(en).not.toContain('each criterion is "text::marks"');
  });

  it('embeds CSV-quoted JSON rubrics in the example rows that parse back to valid rubrics', () => {
    const prompt = buildImportPrompt('en');
    const rows = prompt.split('\n').filter((line) => line.startsWith('sample-2026-ar-math,'));
    const open = rows.filter((line) => /,(short_answer|essay),/.test(line));
    expect(open).toHaveLength(2);

    for (const [row, kind, total] of [
      [open.find((line) => line.includes(',short_answer,')), 'points', 5],
      [open.find((line) => line.includes(',essay,')), 'writing', 6],
    ]) {
      const match = row.match(/,"(\{.*\})",/);
      expect(match).not.toBeNull();
      const rubric = JSON.parse(match[1].replace(/""/g, '"'));
      expect(rubric.version).toBe(1);
      expect(rubric.kind).toBe(kind);
      expect(rubric.criteria.length).toBeGreaterThan(0);
      const sum = rubric.criteria.reduce((acc, criterion) => acc + criterion.marks, 0);
      expect(sum).toBe(total);
      for (const criterion of rubric.criteria) {
        if (kind === 'writing') {
          expect(criterion.full_credit).toBeTruthy();
          expect(criterion.partial_credit).toBeTruthy();
          expect(criterion.zero_credit).toBeTruthy();
        } else {
          expect(criterion.required_points.length).toBeGreaterThan(0);
        }
      }
    }
  });
});

describe('library prompts', () => {
  it('states the structured-lesson contract in both languages', () => {
    const en = buildLibraryPrompt('en');
    for (const needle of [
      'parts_json',
      'content_version: 0 for plain text',
      'subject_family',
      'role "assessment"',
      'bio-1-2',
      'Never invent a lesson',
      'Do not upload a private textbook',
      'Rows missing from the file are never deleted',
    ]) {
      expect(en).toContain(needle);
    }

    const ar = buildLibraryPrompt('ar');
    expect(ar).toContain('parts_json');
    expect(ar).toContain('subject_family');
    expect(ar).toContain('لا ترفع كتاباً دراسياً خاصاً');
  });

  it('states the rich-card contract in both languages', () => {
    const en = buildLibraryCardsPrompt('en');
    for (const needle of [
      'front_blocks_json',
      'source_refs_json',
      'lesson_external_id',
      'study_format',
      'knowledge_kinds',
      'assessment_action',
      'manual_attribution',
      'Never write a raw lesson_id',
      'rich back needs an answer block',
    ]) {
      expect(en).toContain(needle);
    }

    const ar = buildLibraryCardsPrompt('ar');
    expect(ar).toContain('front_blocks_json');
    expect(ar).toContain('source_refs_json');
    expect(ar).toContain('lesson_external_id');
  });

  it('tells library authors how to reference an existing figure, never invent one', () => {
    for (const [prompt, needles] of [
      [
        buildLibraryPrompt('en'),
        ['[[fig:figure_key]]', 'figure: data.figure_key', 'never invent a figure key', 'a [[fig:key]] token for an existing drawing is allowed'],
      ],
      [
        buildLibraryPrompt('ar'),
        ['[[fig:figure_key]]', 'figure: data.figure_key', 'لا تخترع مفتاح رسم', 'يُسمح بتوكن [[fig:key]]'],
      ],
      [
        buildLibraryCardsPrompt('en'),
        ['[[fig:key]] token for a drawing that already exists', 'figure: data.figure_key'],
      ],
      [
        buildLibraryCardsPrompt('ar'),
        ['[[fig:key]] لرسم موجود مسبقاً', 'figure: data.figure_key'],
      ],
      [
        buildLibraryExercisesPrompt('en'),
        ['[[fig:key]] token for a drawing that already exists', 'never invent a key'],
      ],
      [
        buildLibraryExercisesPrompt('ar'),
        ['[[fig:key]] لرسم موجود مسبقاً', 'ولا تخترع مفتاحاً'],
      ],
    ]) {
      for (const needle of needles) expect(prompt).toContain(needle);
    }
  });

  it('states the exercises_json contract in both languages', () => {
    const en = buildLibraryExercisesPrompt('en');
    for (const needle of [
      'library_exercises.csv',
      'class_level, academic_year, subject, language, unit, lesson, external_id, exercises_json',
      'never creates a lesson',
      'authoritative for the lesson',
      'use the literal []',
      'Omit key_status entirely',
      'one ___ (three or more underscores)',
      'fill_blank',
      'the complete set for every lesson you touch',
      'Preview the file first',
    ]) {
      expect(en).toContain(needle);
    }
    expect(en).not.toContain('parts_json: the structured lesson');

    const ar = buildLibraryExercisesPrompt('ar');
    for (const needle of [
      'library_exercises.csv',
      'exercises_json',
      'لا ينشئ درساً',
      'مرجعية للدرس',
      '[] الصريحة',
      'احذف key_status كلياً',
      'fill_blank',
      'النص الذي ألصقه هنا فقط',
    ]) {
      expect(ar).toContain(needle);
    }
  });

  it('embeds an exercise example row that parses back to one exercise of each type', () => {
    for (const [prompt, lessonId] of [
      [buildLibraryExercisesPrompt('en'), 'bio-1-1'],
      [buildLibraryExercisesPrompt('ar'), 'nahw-1-1'],
    ]) {
      const row = prompt.split('\n').find((line) => line.includes(`"${lessonId}"`));
      expect(row).toBeTruthy();
      const match = row.match(/,"(\[.*\])"$/);
      expect(match).not.toBeNull();
      const exercises = JSON.parse(match[1].replace(/""/g, '"'));
      expect(exercises).toHaveLength(5);
      expect(exercises.map((exercise) => exercise.type)).toEqual([
        'mcq',
        'true_false',
        'fill_blank',
        'short_answer',
        'essay',
      ]);
      expect(exercises.every((exercise) => !('key_status' in exercise))).toBe(true);
    }
  });

  it('ships the sample file in sync with the exercises prompt', () => {
    const text = fs.readFileSync(
      `${process.cwd()}/public/samples/library_exercises.csv`,
      'utf8',
    );
    expect(text).toBe(`${LIBRARY_EXERCISES_SAMPLE}\n`);
    expect(text.split('\n')[0]).toBe(
      'class_level,academic_year,subject,language,unit,lesson,external_id,exercises_json',
    );
    const cell = text.trim().split('\n')[1].match(/,"(\[.*\])"$/)[1].replace(/""/g, '"');
    const exercises = JSON.parse(cell);
    expect(exercises.map((exercise) => exercise.type)).toEqual([
      'mcq',
      'true_false',
      'fill_blank',
      'short_answer',
      'essay',
    ]);
    for (const exercise of exercises) {
      expect(exercise.external_id).toBeTruthy();
      expect(exercise.text).toBeTruthy();
    }
  });
});
