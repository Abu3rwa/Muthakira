/// The canonical content taxonomy, mirrored from the API catalog.
///
/// Ids are the storage contract; labels are display data. A card written by a
/// newer server may carry an id this build does not know, so lookups fall back
/// to the raw id instead of dropping the value.
library;

class TaxonomyEntry {
  const TaxonomyEntry({required this.id, required this.en, required this.ar});

  final String id;
  final String en;
  final String ar;

  String label({required bool arabic}) => arabic ? ar : en;
}

String taxonomyLabel(
  List<TaxonomyEntry> entries,
  String id, {
  required bool arabic,
}) {
  for (final TaxonomyEntry entry in entries) {
    if (entry.id == id) return entry.label(arabic: arabic);
  }
  return id;
}

const List<TaxonomyEntry> subjectFamilies = <TaxonomyEntry>[
  TaxonomyEntry(id: 'general', en: 'General', ar: 'عام'),
  TaxonomyEntry(
    id: 'islamic_education',
    en: 'Islamic education',
    ar: 'التربية الإسلامية',
  ),
  TaxonomyEntry(id: 'arabic', en: 'Arabic', ar: 'اللغة العربية'),
  TaxonomyEntry(id: 'english', en: 'English', ar: 'اللغة الإنجليزية'),
  TaxonomyEntry(id: 'mathematics', en: 'Mathematics', ar: 'الرياضيات'),
  TaxonomyEntry(id: 'physics', en: 'Physics', ar: 'الفيزياء'),
  TaxonomyEntry(id: 'chemistry', en: 'Chemistry', ar: 'الكيمياء'),
  TaxonomyEntry(id: 'biology', en: 'Biology', ar: 'الأحياء'),
  TaxonomyEntry(id: 'history', en: 'History', ar: 'التاريخ'),
  TaxonomyEntry(id: 'geography', en: 'Geography', ar: 'الجغرافيا'),
  TaxonomyEntry(
    id: 'computer_studies',
    en: 'Computer studies',
    ar: 'علوم الحاسوب',
  ),
  TaxonomyEntry(
    id: 'engineering_sciences',
    en: 'Engineering sciences',
    ar: 'العلوم الهندسية',
  ),
  TaxonomyEntry(
    id: 'commercial_studies',
    en: 'Commercial studies',
    ar: 'الدراسات التجارية',
  ),
  TaxonomyEntry(
    id: 'family_sciences',
    en: 'Family sciences',
    ar: 'علوم الأسرة',
  ),
  TaxonomyEntry(
    id: 'agricultural_sciences',
    en: 'Agricultural sciences',
    ar: 'العلوم الزراعية',
  ),
  TaxonomyEntry(
    id: 'christian_education',
    en: 'Christian education',
    ar: 'التربية المسيحية',
  ),
];

const List<TaxonomyEntry> lessonRoles = <TaxonomyEntry>[
  TaxonomyEntry(id: 'objectives', en: 'Learning objectives', ar: 'أهداف الدرس'),
  TaxonomyEntry(
    id: 'prerequisite_review',
    en: 'Prerequisite review',
    ar: 'مراجعة سابقة',
  ),
  TaxonomyEntry(id: 'introduction', en: 'Introduction', ar: 'تمهيد'),
  TaxonomyEntry(
    id: 'source_material',
    en: 'Original source material',
    ar: 'المادة الأصلية',
  ),
  TaxonomyEntry(
    id: 'terminology',
    en: 'Terms and meanings',
    ar: 'المصطلحات والمعاني',
  ),
  TaxonomyEntry(id: 'explanation', en: 'Explanation', ar: 'الشرح'),
  TaxonomyEntry(
    id: 'reasoning',
    en: 'Reasoning and evidence',
    ar: 'الاستدلال والتعليل',
  ),
  TaxonomyEntry(
    id: 'example',
    en: 'Example / demonstration',
    ar: 'مثال / عرض توضيحي',
  ),
  TaxonomyEntry(id: 'procedure', en: 'Procedure', ar: 'خطوات وإجراءات'),
  TaxonomyEntry(
    id: 'investigation',
    en: 'Investigation / experiment',
    ar: 'استقصاء / تجربة',
  ),
  TaxonomyEntry(id: 'activity', en: 'Learning activity', ar: 'نشاط'),
  TaxonomyEntry(id: 'summary', en: 'Summary', ar: 'خلاصة'),
  TaxonomyEntry(
    id: 'assessment',
    en: 'Exercise / assessment',
    ar: 'تدريب / تقويم',
  ),
  TaxonomyEntry(
    id: 'answer_feedback',
    en: 'Answer and explanation',
    ar: 'إجابة وتعليل',
  ),
  TaxonomyEntry(
    id: 'reflection_extension',
    en: 'Reflection / extension',
    ar: 'تأمل / إثراء',
  ),
  TaxonomyEntry(
    id: 'reference',
    en: 'Reference / support',
    ar: 'مرجع / مادة مساندة',
  ),
  TaxonomyEntry(
    id: 'unclassified',
    en: 'Unclassified content',
    ar: 'محتوى غير مصنف',
  ),
];

const List<TaxonomyEntry> knowledgeKinds = <TaxonomyEntry>[
  TaxonomyEntry(id: 'definition', en: 'Definition', ar: 'تعريف'),
  TaxonomyEntry(id: 'fact', en: 'Fact', ar: 'حقيقة'),
  TaxonomyEntry(id: 'concept', en: 'Concept', ar: 'مفهوم'),
  TaxonomyEntry(id: 'vocabulary', en: 'Vocabulary', ar: 'مفردة'),
  TaxonomyEntry(id: 'notation', en: 'Notation', ar: 'رمز'),
  TaxonomyEntry(
    id: 'measurement_unit',
    en: 'Measurement unit',
    ar: 'وحدة قياس',
  ),
  TaxonomyEntry(id: 'property', en: 'Property', ar: 'خاصية'),
  TaxonomyEntry(id: 'classification', en: 'Classification', ar: 'تصنيف'),
  TaxonomyEntry(id: 'structure', en: 'Structure', ar: 'تركيب'),
  TaxonomyEntry(id: 'component', en: 'Component', ar: 'عنصر'),
  TaxonomyEntry(id: 'function', en: 'Function', ar: 'وظيفة'),
  TaxonomyEntry(
    id: 'structure_function',
    en: 'Structure and function',
    ar: 'تركيب ووظيفة',
  ),
  TaxonomyEntry(id: 'process', en: 'Process', ar: 'عملية'),
  TaxonomyEntry(id: 'cycle', en: 'Cycle', ar: 'دورة'),
  TaxonomyEntry(id: 'sequence', en: 'Sequence', ar: 'تسلسل'),
  TaxonomyEntry(id: 'mechanism', en: 'Mechanism', ar: 'آلية'),
  TaxonomyEntry(id: 'cause_effect', en: 'Cause and effect', ar: 'سبب ونتيجة'),
  TaxonomyEntry(id: 'comparison', en: 'Comparison', ar: 'مقارنة'),
  TaxonomyEntry(id: 'principle', en: 'Principle', ar: 'مبدأ'),
  TaxonomyEntry(id: 'rule', en: 'Rule', ar: 'قاعدة'),
  TaxonomyEntry(id: 'law', en: 'Law', ar: 'قانون'),
  TaxonomyEntry(id: 'formula', en: 'Formula', ar: 'قانون رياضي / صيغة'),
  TaxonomyEntry(id: 'theorem', en: 'Theorem', ar: 'نظرية'),
  TaxonomyEntry(id: 'proof', en: 'Proof', ar: 'برهان'),
  TaxonomyEntry(id: 'derivation', en: 'Derivation', ar: 'اشتقاق'),
  TaxonomyEntry(id: 'condition', en: 'Condition', ar: 'شرط'),
  TaxonomyEntry(id: 'exception', en: 'Exception', ar: 'استثناء'),
  TaxonomyEntry(id: 'evidence', en: 'Evidence', ar: 'دليل'),
  TaxonomyEntry(id: 'argument', en: 'Argument', ar: 'حجة'),
  TaxonomyEntry(id: 'interpretation', en: 'Interpretation', ar: 'تفسير'),
  TaxonomyEntry(id: 'application', en: 'Application', ar: 'تطبيق'),
  TaxonomyEntry(id: 'misconception', en: 'Common mistake', ar: 'خطأ شائع'),
  TaxonomyEntry(id: 'worked_solution', en: 'Worked solution', ar: 'حل نموذجي'),
  TaxonomyEntry(id: 'procedure', en: 'Procedure', ar: 'إجراء'),
  TaxonomyEntry(id: 'observation', en: 'Observation', ar: 'مشاهدة'),
  TaxonomyEntry(id: 'data', en: 'Data', ar: 'بيانات'),
  TaxonomyEntry(id: 'conclusion', en: 'Conclusion', ar: 'استنتاج'),
  TaxonomyEntry(id: 'safety', en: 'Safety', ar: 'سلامة'),
  TaxonomyEntry(id: 'quran_verse', en: 'Qur’anic verse', ar: 'آية قرآنية'),
  TaxonomyEntry(id: 'hadith', en: 'Hadith', ar: 'حديث شريف'),
  TaxonomyEntry(id: 'verse_meaning', en: 'Verse meaning', ar: 'معنى الآية'),
  TaxonomyEntry(id: 'exegesis', en: 'Exegesis', ar: 'تفسير'),
  TaxonomyEntry(
    id: 'revelation_context',
    en: 'Revelation context',
    ar: 'سبب النزول',
  ),
  TaxonomyEntry(
    id: 'hadith_narrator',
    en: 'Hadith narrator',
    ar: 'راوي الحديث',
  ),
  TaxonomyEntry(id: 'tajweed_rule', en: 'Tajweed rule', ar: 'حكم تجويدي'),
  TaxonomyEntry(id: 'belief', en: 'Belief', ar: 'عقيدة'),
  TaxonomyEntry(id: 'religious_ruling', en: 'Religious ruling', ar: 'حكم شرعي'),
  TaxonomyEntry(
    id: 'religious_evidence',
    en: 'Religious evidence',
    ar: 'دليل شرعي',
  ),
  TaxonomyEntry(id: 'biography', en: 'Biography', ar: 'سيرة'),
  TaxonomyEntry(
    id: 'guidance',
    en: 'Guidance and lessons',
    ar: 'هدايات وأحكام',
  ),
  TaxonomyEntry(id: 'reading_text', en: 'Reading text', ar: 'نص قراءة'),
  TaxonomyEntry(id: 'poetry', en: 'Poetry', ar: 'شعر'),
  TaxonomyEntry(id: 'prose', en: 'Prose', ar: 'نثر'),
  TaxonomyEntry(
    id: 'author_background',
    en: 'Author background',
    ar: 'تعريف بالشاعر / الكاتب',
  ),
  TaxonomyEntry(id: 'text_context', en: 'Text context', ar: 'مناسبة النص'),
  TaxonomyEntry(id: 'theme', en: 'Theme / idea', ar: 'فكرة / مضمون'),
  TaxonomyEntry(
    id: 'literary_device',
    en: 'Literary device',
    ar: 'صورة بلاغية',
  ),
  TaxonomyEntry(id: 'grammar_rule', en: 'Grammar rule', ar: 'قاعدة نحوية'),
  TaxonomyEntry(id: 'morphology', en: 'Morphology', ar: 'صرف'),
  TaxonomyEntry(id: 'parsing', en: 'Parsing', ar: 'إعراب'),
  TaxonomyEntry(id: 'spelling', en: 'Spelling', ar: 'إملاء'),
  TaxonomyEntry(id: 'prosody', en: 'Prosody', ar: 'عروض'),
  TaxonomyEntry(id: 'writing_model', en: 'Writing model', ar: 'نموذج كتابة'),
  TaxonomyEntry(
    id: 'chemical_equation',
    en: 'Chemical equation',
    ar: 'معادلة كيميائية',
  ),
  TaxonomyEntry(id: 'reaction', en: 'Reaction', ar: 'تفاعل'),
  TaxonomyEntry(
    id: 'reaction_condition',
    en: 'Reaction condition',
    ar: 'شرط التفاعل',
  ),
  TaxonomyEntry(
    id: 'preparation_method',
    en: 'Preparation method',
    ar: 'طريقة تحضير',
  ),
  TaxonomyEntry(
    id: 'identification_test',
    en: 'Identification test',
    ar: 'اختبار تعرف',
  ),
  TaxonomyEntry(id: 'periodic_trend', en: 'Periodic trend', ar: 'اتجاه دوري'),
  TaxonomyEntry(
    id: 'historical_event',
    en: 'Historical event',
    ar: 'حدث تاريخي',
  ),
  TaxonomyEntry(
    id: 'historical_figure',
    en: 'Historical figure',
    ar: 'شخصية تاريخية',
  ),
  TaxonomyEntry(id: 'date', en: 'Date', ar: 'تاريخ'),
  TaxonomyEntry(id: 'treaty', en: 'Treaty / agreement', ar: 'معاهدة / اتفاق'),
  TaxonomyEntry(
    id: 'historical_document',
    en: 'Historical document',
    ar: 'وثيقة تاريخية',
  ),
];

const List<TaxonomyEntry> blockTypes = <TaxonomyEntry>[
  TaxonomyEntry(id: 'text', en: 'Text', ar: 'نص'),
  TaxonomyEntry(id: 'quote', en: 'Quotation', ar: 'اقتباس'),
  TaxonomyEntry(id: 'math', en: 'Formula', ar: 'صيغة رياضية'),
  TaxonomyEntry(id: 'list', en: 'List', ar: 'قائمة'),
  TaxonomyEntry(id: 'table', en: 'Table', ar: 'جدول'),
  TaxonomyEntry(id: 'image', en: 'Image', ar: 'صورة'),
  TaxonomyEntry(id: 'code', en: 'Code', ar: 'شيفرة'),
];

const List<TaxonomyEntry> studyFormats = <TaxonomyEntry>[
  TaxonomyEntry(id: 'recall', en: 'Recall', ar: 'استرجاع'),
  TaxonomyEntry(id: 'cloze', en: 'Cloze', ar: 'ملء فراغ'),
  TaxonomyEntry(id: 'comparison', en: 'Comparison', ar: 'مقارنة'),
  TaxonomyEntry(id: 'sequence', en: 'Sequence', ar: 'ترتيب'),
];

const List<TaxonomyEntry> assessmentActions = <TaxonomyEntry>[
  TaxonomyEntry(id: 'define', en: 'Define', ar: 'عرّف'),
  TaxonomyEntry(id: 'state', en: 'State', ar: 'اذكر / عدّد'),
  TaxonomyEntry(id: 'explain', en: 'Explain', ar: 'فسّر / علّل'),
  TaxonomyEntry(id: 'compare', en: 'Compare', ar: 'قارن / ميّز'),
  TaxonomyEntry(id: 'infer', en: 'Infer', ar: 'استنتج'),
  TaxonomyEntry(id: 'calculate', en: 'Calculate', ar: 'احسب / أوجد'),
  TaxonomyEntry(id: 'prove', en: 'Prove', ar: 'أثبت'),
  TaxonomyEntry(id: 'identify', en: 'Identify', ar: 'حدّد / سمِّ'),
  TaxonomyEntry(id: 'analyse', en: 'Analyse', ar: 'أعرب / حلّل'),
  TaxonomyEntry(id: 'cite', en: 'Cite evidence', ar: 'استشهد / استدل'),
  TaxonomyEntry(id: 'sequence', en: 'Sequence', ar: 'رتّب'),
];

const List<TaxonomyEntry> sourceOrigins = <TaxonomyEntry>[
  TaxonomyEntry(
    id: 'admin_library',
    en: 'Platform library',
    ar: 'مكتبة المنصة',
  ),
  TaxonomyEntry(
    id: 'private_material',
    en: 'Private material',
    ar: 'مادة خاصة',
  ),
  TaxonomyEntry(
    id: 'manual_attribution',
    en: 'Manual attribution',
    ar: 'إسناد يدوي',
  ),
];

const List<TaxonomyEntry> sourceRelations = <TaxonomyEntry>[
  TaxonomyEntry(id: 'quotation', en: 'Quotation', ar: 'اقتباس'),
  TaxonomyEntry(id: 'explanation', en: 'Explanation support', ar: 'سند تعليل'),
  TaxonomyEntry(id: 'application', en: 'Application', ar: 'تطبيق'),
  TaxonomyEntry(id: 'evidence', en: 'Evidence', ar: 'دليل'),
];
