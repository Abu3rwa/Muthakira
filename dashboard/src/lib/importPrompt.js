const EXAM_COLUMNS_REQUIRED =
  'exam_key, exam_year, session, class_level, subject, language, duration_minutes, total_marks, source, rights_note, status';
const EXAM_COLUMNS_OPTIONAL = 'stream, instructions, rights_status';
const STIMULUS_COLUMNS_REQUIRED = 'exam_key, stimulus_key, kind, text';
const STIMULUS_COLUMNS_OPTIONAL = 'title, sort_order';
const QUESTION_COLUMNS_REQUIRED = 'exam_key, path, type, text, key_status, sort_order';
const QUESTION_COLUMNS_OPTIONAL =
  'stimulus_key, options, key, accepted_alternatives, marks, criteria, model_answer, explanation, topic_tags, normalisation, access, difficulty, practice_eligible, misconceptions, marking_method';

const csvCell = (value) => `"${String(value ?? '').replace(/"/g, '""')}"`;
const csvTable = (headers, rows) =>
  [headers.join(','), ...rows.map((row) => headers.map((header) => csvCell(row[header] ?? '')).join(','))].join('\n');

const EXAMPLE_POINTS_RUBRIC = JSON.stringify({
  version: 1,
  kind: 'points',
  criteria: [
    { id: 'method', text: 'طريقة الجمع صحيحة', marks: 2, required_points: ['جمع عدد صفحتَي اليومين ٦٠ + ٤٥'] },
    {
      id: 'result',
      text: 'النتيجة النهائية صحيحة',
      marks: 3,
      required_points: ['الناتج ١٠٥ صفحة'],
      acceptable_equivalents: ['١٠٥ صفحات', '105'],
    },
  ],
});

const EXAMPLE_WRITING_RUBRIC = JSON.stringify({
  version: 1,
  kind: 'writing',
  criteria: [
    {
      id: 'ideas',
      text: 'أفكار مرتبة وواضحة',
      marks: 2,
      full_credit: 'فكرة رئيسية واضحة مع ترتيب منطقي للجمل.',
      partial_credit: 'فكرة واضحة لكن الترتيب مضطرب أو التكرار كثير.',
      zero_credit: 'لا توجد فكرة مفهومة أو النص خارج الموضوع.',
    },
    {
      id: 'example',
      text: 'مثال واقعي مناسب',
      marks: 2,
      full_credit: 'مثال واقعي محدد يدعم الفكرة مباشرة.',
      partial_credit: 'مثال عام أو ضعيف الصلة بالفكرة.',
      zero_credit: 'لا يوجد مثال.',
    },
    {
      id: 'language',
      text: 'سلامة اللغة والإملاء',
      marks: 2,
      full_credit: 'جمل سليمة نحوياً وإملائياً مع ترقيم مناسب.',
      partial_credit: 'أخطاء قليلة لا تعيق الفهم.',
      zero_credit: 'أخطاء كثيرة تعيق الفهم.',
    },
  ],
});

const EXAMPLE_EXAMS =
  'exam_key,exam_year,session,class_level,stream,subject,language,duration_minutes,total_marks,instructions,source,rights_note,rights_status,status\n' +
  'sample-2026-ar-math,2026,الدور الأول,الصف التاسع,,الرياضيات,ar,90,23,أجب عن جميع الأسئلة واكتب خطوات الحل.,ورقة تجريبية أُنشئت لاستيراد مذكرة,محتوى أصلي من إعداد مذكرة,owner_authored,draft';

const EXAMPLE_STIMULI =
  'exam_key,stimulus_key,kind,title,text,sort_order\n' +
  'sample-2026-ar-math,story-1,passage,قصة سلمى,قرأت سلمى ٦٠ صفحة يوم الأحد و٤٥ صفحة يوم الاثنين.,1';

const EXAMPLE_QUESTIONS = `exam_key,path,type,stimulus_key,text,options,key,marks,criteria,model_answer,key_status,sort_order,access,marking_method
sample-2026-ar-math,1,mcq,story-1,كم صفحة قرأت سلمى في اليومين معاً؟,١٠٥||١١٥||١٣٥||١٥٠,أ,2,,,verified,1,trial,
sample-2026-ar-math,2,true_false,story-1,قرأت سلمى ١٠٥ صفحة في اليومين معاً.,,true,1,,,verified,2,paid,
sample-2026-ar-math,3,numeric,story-1,ما متوسط عدد الصفحات في اليوم؟ اكتب الرقم فقط.,,52.5,2,,,verified,3,paid,
sample-2026-ar-math,4,short_answer,story-1,اشرح كيف حسبت مجموع الصفحات.,,,5,${csvCell(EXAMPLE_POINTS_RUBRIC)},جمعت ٦٠ و٤٥ فحصلت على ١٠٥.,verified,4,paid,self_mark
sample-2026-ar-math,5,matrix_input,,إذا كانت A = [1 2; 3 4] فأوجد 2A (مصفوفة 2×2):,2x2,2||4;;6||8,3,,,verified,5,paid,
sample-2026-ar-math,6,truth_table,,أكمل جدول الحقيقة للعبارة A AND B:,A||B,0||0||0||1,2,,,verified,6,paid,
sample-2026-ar-math,7,fill_blank,story-1,أكمل الفراغات: قرأت سلمى ___ صفحة في اليوم الأول و___ صفحة في اليوم الثاني.,,٦٠||60;;٤٥||45,2,,,verified,7,paid,
sample-2026-ar-math,8,essay,,اكتب فقرة قصيرة تشرح فيها لماذا يفيد تنظيم وقت القراءة اليومي، مع مثال من واقعك.,,,6,${csvCell(EXAMPLE_WRITING_RUBRIC)},تنظيم وقت القراءة اليومي يساعد على إنجاز الصفحات دون تراكم؛ فمثلاً تحديد نصف ساعة بعد المغرب جعلني أنهي ستين صفحة في اليوم بسهولة.,verified,8,paid,ai_rubric`;

const COMMON_TYPES = `- container: حاوية بلا درجة وبلا مفتاح، لها أسئلة فرعية فقط.
- mcq: options مفصولة بـ || (خياران إلى عشرة، بلا تكرار)، وkey حرف واحد من أبجدية الورقة: أ، ب، ج، د، هـ، و، ز، ح، ط، ي (أو A–J في الأوراق الإنجليزية).
- multi_select: key حروف الإجابات الصحيحة مفصولة بـ ||.
- true_false: key هي true أو false.
- fill_blank: اكتب ___ (ثلاث شرطات سفلية أو أكثر) أو ......... (ثلاث نقاط أو أكثر) داخل text في موضع كل فراغ ليظهر حقل إدخال داخل الجملة نفسها؛ عدد العلامات يساوي عدد أجزاء المفتاح. كل فراغ مفصول بـ ;;، والبدائل داخل الفراغ الواحد مفصولة بـ ||.
- table_fill: ضع الجدول المرئي في text كصفوف أنابيب: سطر عناوين ثم صفوف بيانات، أول خلية في كل صف عنوان الصف (ثابت) والبقية خلايا يُكملها الطالب؛ افصل الخلايا بـ | والأسطر بسطر جديد داخل الحقل المقتبس. key على شكل row.column=value بترقيم يبدأ من 1 لأول صف بيانات وأول عمود قابل للتعبئة، والمدخلات مفصولة بـ ;;، والبدائل بـ ||.
- ordering: options مطلوبة، وkey ترتيب حروف الخيارات مفصولاً بـ ||.
- numeric: key رقماً فقط، مثل 52.5.
- math_expression: key تعبيراً نصياً مطابقاً.
- matching: حاوية بخيارات (القائمة الثانية)، وأبناؤها نوعهم matching_item فقط، ومفتاح كل عنصر حرف من خيارات الحاوية.
- diacritics: key النص المشكول كاملاً (تصحيح ذاتي).
- language_analysis: مثل fill_blank في المفتاح، ويحتاج rubric بصيغة JSON في عمود criteria.
- matrix_input: options هي الأبعاد فقط بالشكل rowsxcols مثل 2x2، وkey صفوف المصفوفة مفصولة بـ ;; وكل صف خلاياه مفصولة بـ || (مثل 2||4;;6||8).
- truth_table: options أسماء متغيرات الإدخال مفصولة بـ || (مثل A||B)، وkey بت الخروج لكل صف من جدول الحقيقة مفصولة بـ || بترتيب الصفوف من أعلى (1 صحيح، 0 خطأ؛ لسطرين متغيرين: 0||0||0||1).
- short_answer و essay: بلا مفتاح؛ يحتاجان marks وrubric بصيغة JSON في عمود criteria وmodel_answer. تصحيحهما الافتراضي ai_rubric (تصحيح آلي مدفوع بالذكاء الاصطناعي معياراً بمعيار عند تفعيل الطالب له)؛ اكتب self_mark صراحةً ليصحّح الطالب إجابته بنفسه مقابل النموذج.`;

const COMMON_TYPES_EN = `- container: a heading with no marks and no key; it only holds children.
- mcq: options separated by || (two to ten, unique), key is one letter from the paper alphabet: أ, ب, ج, د, هـ, و, ز, ح, ط, ي (or A–J for English papers).
- multi_select: key is the correct letters separated by ||.
- true_false: key is true or false.
- fill_blank: write ___ (three or more underscores) or ......... (three or more dots) in text at each blank so the app renders an input inside the sentence itself; the number of markers must equal the number of key parts. Blanks are separated by ;; and alternatives inside one blank by ||.
- table_fill: put the visible grid in text as pipe rows: a header line then data rows whose first cell is a static row label and the rest are blanks the student fills; separate cells with | and rows with a newline inside the quoted field. key is row.column=value numbered from 1 at the first data row and first fillable column, entries separated by ;; and alternatives by ||.
- ordering: options are required; key is the correct option letters separated by ||.
- numeric: key is a number, e.g. 52.5.
- math_expression: key is the exact expression text.
- matching: a container with options (the right-hand list); its children must be matching_item rows and each item key is a letter from the container options.
- diacritics: key is the fully voweled text (self-marked).
- language_analysis: key works like fill_blank and a JSON rubric in the criteria column is required.
- matrix_input: options are the dimensions only, as rowsxcols such as 2x2; key is the matrix rows separated by ;; with each row's cells separated by || (e.g. 2||4;;6||8).
- truth_table: options are the input variable names separated by || (e.g. A||B); key is the output bit for each truth-table row, separated by ||, in top-to-bottom row order (1 true, 0 false; for two variables: 0||0||0||1).
- short_answer and essay: no key; they need marks, a JSON rubric in the criteria column and model_answer. Their default marking is ai_rubric (paid automatic AI marking, criterion by criterion, once the student enables it); write self_mark explicitly to let the student mark their own answer against the model answer.`;

const AR_PROMPT = `أنت تساعدني في إعداد ورقة امتحان لمنصة «مذكرة». سألصق في النهاية نص الورقة؛ حوّله إلى ملفات CSV جاهزة للاستيراد، والتزم بالعقد التالي حرفياً.

قواعد الإخراج
- أخرج exams.csv و stimuli.csv و questions.csv، وأضف figures.csv فقط إذا احتاجت الورقة رسماً.
- كل ملف في كتلة كود مستقلة يسبقها اسم الملف.
- ترميز UTF-8، فواصل أسطر LF، وفاصل الحقول فاصلة.
- غلّف أي حقل يحتوي فاصلة أو علامة تنصيص أو سطراً جديداً بعلامتي تنصيص مزدوجة، وضاعف علامة التنصيص الداخلية ("") .
- لا تُدرج أسطراً جديدة داخل الخلية إلا في جدول table_fill أو نص القصيدة/المقطع، وحينها غلّف الحقل كاملاً بعلامتي تنصيص.
- الأرقام العربية أو اللاتينية مقبولة.
- لا تضف أعمدة غير مذكورة، ولا تستخدم أعمدة الصور إطلاقاً.
- لا تكتب شرحاً خارج كتل الملفات؛ سطر واحد قبل الملفات مسموح عند الضرورة فقط.
- حافظ على نص الأسئلة والقطع كما هو دون تلخيص أو تغيير في المعنى، وحافظ على ترقيم الورقة.

1) exams.csv — صف واحد لهذه الورقة
الأعمدة الإلزامية: ${EXAM_COLUMNS_REQUIRED}
الأعمدة الاختيارية: ${EXAM_COLUMNS_OPTIONAL}
- exam_key: معرّف ثابت فريد بالإنجليزية دون مسافات، مثل 2026-04_sec_arabic.
- exam_year: عدد صحيح بين 1900 و2200.
- session: مثل «الدور الأول». class_level: مثل «الشهادة السودانية».
- stream: التخصص أو اتركه فارغاً.
- language: ar أو en فقط.
- duration_minutes: عدد صحيح بين 1 و1440.
- total_marks: مجموع درجات الأسئلة النهائية (غير الحاويات)، وليس مجموع كل الصفوف.
- source: مصدر الورقة الحقيقي. إن لم أعطك مصدراً فاكتب: أُدخلت يدوياً بواسطة المالك.
- rights_note: بيان الحقوق؛ إن لم أعطك بياناً فاكتب: محتوى أُدخل بواسطة المالك.
- rights_status: public_declared أو licensed أو owner_authored أو blocked. استخدم owner_authored مع الملاحظة أعلاه.
- status: draft أو published أو blocked. استخدم draft دائماً ما لم أطلب النشر، فالنشر يتطلب مفاتيح غير مسودة.

2) stimuli.csv — القطع والنصوص المشتركة (اختياري)
الأعمدة الإلزامية: ${STIMULUS_COLUMNS_REQUIRED}
الأعمدة الاختيارية: ${STIMULUS_COLUMNS_OPTIONAL}
- stimulus_key: معرّف قصير فريد داخل الورقة، مثل story-1 أو poem-1.
- kind: passage أو poem أو quran أو table أو figure. في kind=figure يكون text مفتاح الشكل فقط بالشكل [[fig:figure_key]].
- text: النص كاملاً حرفياً دون اختصار أو تعديل. يمكن أن يحوي [[fig:key]] لإدراج رسم.
- sort_order: عدد صحيح 0 أو أكثر.
- إن لم توجد قطعة مشتركة فأخرج الملف بالعناوين فقط.

3) questions.csv — الأسئلة
الأعمدة الإلزامية: ${QUESTION_COLUMNS_REQUIRED}
الأعمدة الاختيارية: ${QUESTION_COLUMNS_OPTIONAL}

- path: ترقيم هرمي بالنقاط، مثل 1 ثم 1.1 ثم 1.1.1. المسار فريد، والأب يجب أن يكون صفاً موجوداً في نفس الملف، وكل مقطع 40 حرفاً أو أقل.
- type: أحد الأنواع التالية:
${COMMON_TYPES}
- marks: درجة السؤال النهائي، نصف درجة على الأقل. الحاويات تُحسب درجاتها من أبنائها تلقائياً، فاترك marks فارغاً لها.
- مجموع marks للأسئلة النهائية يجب أن يساوي total_marks في exams.csv بالضبط.
- criteria: كائن JSON واحد يصف rubric التصحيح (وليس «نص::درجة»)، إلزامي في short_answer وessay وlanguage_analysis وفي أي سؤال تصحيحه ai_rubric أو self_mark. غلّف الخلية بعلامتي تنصيص وضاعف كل علامة تنصيص داخلها.
  - الشكل العام: {"version":1,"kind":"points","criteria":[{"id":"c1","text":"...","marks":2,"required_points":["..."]}]}
  - version يجب أن يكون 1. kind نوعان: points للإجابات القصيرة والتحليل اللغوي، وwriting للـ essay فقط.
  - في points كل معيار يحمل: text وmarks وrequired_points إلزامية (1 إلى 8 نقاط، كل نقطة حتى 300 حرف)، وacceptable_equivalents اختيارية (حتى 8 صيغ مكافئة، كل منها حتى 200 حرف)، وpartial_credit إرشاد اختياري حتى 600 حرف، وmisconceptions اختيارية (حتى 4 أخطاء شائعة).
  - في writing كل معيار يحمل: text وmarks وثلاثة نصوص إرشادية إلزامية full_credit وpartial_credit وzero_credit (كل منها حتى 600 حرف) تصف متى تُمنح الدرجة كاملة أو جزئياً أو صفراً. لا تستخدم required_points في writing.
  - عدد المعايير من 1 إلى 12، ومجموع marks لها يساوي marks السؤال بالضبط، وكل درجة أكبر من صفر وبمضاعفات 0.5.
  - id المعيار اختياري (حروف أو أرقام أو - أو _ حتى 40 حرفاً، فريد داخل السؤال)؛ إن حذفته ولّدت المنصة معرّفاً تلقائياً.
  - text المعيار حتى 1000 حرف. اكتب إرشادات حقيقية تمكّن المصحح الآلي من منح درجة جزئية بعدل؛ لا تتركها فارغة أو عامة.
- model_answer: إلزامي للأسئلة المفتوحة short_answer وessay وlanguage_analysis وعند self_mark.
- key_status: official أو verified أو draft. استخدم verified ما لم أعطك حالة أخرى.
- access: trial أو paid أو free، والافتراضي paid. trial تعني معاينة مجانية تكشف الإجابة قبل الفتح.
- stimulus_key: يجب أن يطابق صفاً في stimuli.csv.
- يمكن وضع [[fig:key]] داخل text أو options أو model_answer أو نص القطعة لعرض رسم من figures.csv؛ وكل مفتاح يجب أن يكون له صف هناك.
- topic_tags: مفاتيح مواضيع موجودة مسبقاً في المنصة، مفصولة بـ ; . اتركها فارغة إن لم أعطك المفاتيح.
- difficulty: عدد صحيح بين 1 و5 (الافتراضي 3).
- practice_eligible: true أو false.
- normalisation: أعلام مفصولة بفواصل، من: strip_tashkeel, unify_alef, strip_tatweel, collapse_spaces, ignore_case, ignore_punctuation, normalise_digits.
- accepted_alternatives: مقبولة فقط في fill_blank وnumeric وmath_expression وtrue_false، ومفصولة بـ ||. في fill_blank متعدد الفراغات ضع البدائل داخل كل فراغ بـ || ولا تستخدم هذا العمود.
- misconceptions: في mcq فقط، تسمية واحدة لكل خيار مفصولة بـ ||.
- marking_method: auto_exact أو auto_numeric أو auto_set أو ai_rubric أو self_mark. اتركه فارغاً ليُستنتج من النوع، وأي تصحيح auto يتطلب key.
- sort_order: عدد صحيح 0 أو أكثر، فريد بين الأسئلة التي لها الأب نفسه؛ رقّمها تسلسلياً.
- الحاويات container وmatching فقط يمكن أن يكون لها أبناء؛ والحاوية يجب أن يكون لها أبناء.
- لا تضع key في الحاويات. ولا تضع options في أنواع لا تقبل الخيارات، إلا أن تحمل بنية مرئية: أبعاد matrix_input أو متغيرات truth_table.
- الأسئلة المفتوحة short_answer وessay وlanguage_analysis: اترك key فارغاً.

4) figures.csv — الرسوم (اختياري، فقط عند الحاجة)
الأعمدة الإلزامية: figure_key, subject, format, content
الأعمدة الاختيارية: class_level, language, title, alt_text, caption, display, targets_json, content_version
- figure_key: معرّف ثابت بالإنجليزية دون مسافات، فريد داخل المادة، مثل climate-map.
- subject: اسم المادة نفسه المستخدم في exams.csv حرفياً.
- format: svg أو html أو interactive.
- content: كود الرسم كاملاً في خلية مقتبسة. في svg وhtml يجب أن يحتوي <svg> واحد على الأقل، وكل <svg> يحتاج viewBox؛ الحد 200 كيلوبايت. interactive صفحة HTML كاملة بحد 1 ميغابايت.
- لا تضع سكربتات أو أنماطاً خارجية أو صوراً خارجية أو روابط شبكة؛ الرسوم الساكنة تُنقّى ويُحذف كل ما ليس عرضاً.
- title وalt_text وcaption: نص وصف قصير إلزامي فعلياً للوصول.
- display: full أو inline أو zoomable (الافتراضي full).
- targets_json: مصفوفة JSON من معرّفات الأسئلة التي يخصها الرسم، أو اتركها فارغة.
- content_version: عدد صحيح يبدأ من 1؛ ارفعه عند تغيير content ليصل الرسم الجديد للطلاب.
- لا تخترع رسماً لموضوع لا تعرف تفاصيله؛ اكتفِ بالنص. ولا تستخدم columns الصور القديمة في questions.csv.

قبل الإخراج تحقق بصمت من:
- مجموع درجات الأسئلة النهائية = total_marks.
- كل path فريد، وكل أب موجود.
- كل sort_order فريد بين الأشقاء.
- كل stimulus_key موجود، وكل key_status غير draft عند status=published.
- كل [[fig:key]] مذكور في النص موجود في figures.csv للـ subject نفسه، وكل الرسم الساكن يحتوي svg بـ viewBox.
- كل rubric صالح: version يساوي 1، وkind مطابق لنوع السؤال، ومجموع درجات المعايير = marks سؤالها، وكل معيار يحمل إرشاداته (required_points في points، أو الأوصاف الثلاثة في writing).

هذا مثال مصغر صحيح بالكامل (ورقة من ٢٣ درجة):
exams.csv
${EXAMPLE_EXAMS}

stimuli.csv
${EXAMPLE_STIMULI}

questions.csv
${EXAMPLE_QUESTIONS}

نص الورقة:
<<< الصق هنا نص ورقة الامتحان كاملاً، مع الدرجة الكلية والمدة والمصدر إن توفر. إن لم تذكر الدرجة الكلية فاحسبها من مجموع الأسئلة. >>>`;

const EN_PROMPT = `You are helping me prepare an exam paper for the Mothakira platform. I will paste the paper text at the end; convert it into import-ready CSV files and follow this contract exactly.

Output rules
- Output exams.csv, stimuli.csv and questions.csv, and add figures.csv only when the paper needs a drawing.
- Each file goes in its own code block preceded by its file name.
- UTF-8, LF line endings, comma-separated fields.
- Quote any field that contains a comma, a double quote or a newline, and double any inner quote ("").
- Never put a newline inside a cell, except for a table_fill grid or poem/passage text; in those cases quote the whole field.
- Arabic or Latin digits are both accepted.
- Do not add columns beyond those listed, and never use image columns.
- Write no prose outside the file blocks; one line before the files is allowed only if truly needed.
- Keep question and passage wording verbatim, do not summarise or change meaning, and keep the paper numbering.

1) exams.csv — one row for this paper
Required columns: ${EXAM_COLUMNS_REQUIRED}
Optional columns: ${EXAM_COLUMNS_OPTIONAL}
- exam_key: a stable unique ASCII identifier without spaces, e.g. 2026-04_sec_arabic.
- exam_year: whole number between 1900 and 2200.
- session: e.g. "First session". class_level: e.g. "Secondary Certificate".
- stream: the stream, or leave it empty.
- language: ar or en only.
- duration_minutes: whole number between 1 and 1440.
- total_marks: the sum of the leaf questions (not containers), not the sum of every row.
- source: the real source. If I give none, write: Entered manually by the owner.
- rights_note: the rights statement; if I give none, write: Content entered by the owner.
- rights_status: public_declared, licensed, owner_authored or blocked. Use owner_authored with the note above.
- status: draft, published or blocked. Always use draft unless I ask to publish, because publishing requires non-draft keys.

2) stimuli.csv — shared passages (optional)
Required columns: ${STIMULUS_COLUMNS_REQUIRED}
Optional columns: ${STIMULUS_COLUMNS_OPTIONAL}
- stimulus_key: a short identifier unique inside the paper, e.g. story-1 or poem-1.
- kind: passage, poem, quran, table or figure. For kind=figure, text is the figure key only, as [[fig:figure_key]].
- text: the full text verbatim, never shortened or edited. It may contain [[fig:key]] to place a drawing.
- sort_order: whole number, 0 or more.
- If there is no shared passage, output the header row only.

3) questions.csv — the questions
Required columns: ${QUESTION_COLUMNS_REQUIRED}
Optional columns: ${QUESTION_COLUMNS_OPTIONAL}

- path: dotted hierarchy, e.g. 1, then 1.1, then 1.1.1. Each path is unique, every parent must be a row in the same file, and each segment is at most 40 characters.
- type: one of the following:
${COMMON_TYPES_EN}
- marks: the leaf question marks, at least 0.5. Container marks are derived from their children, so leave marks empty for containers.
- The marks of all leaf questions must equal total_marks in exams.csv exactly.
- criteria: one JSON object describing the marking rubric (not "text::marks"), required for short_answer, essay and language_analysis, and for any question marked ai_rubric or self_mark. Quote the cell and double every inner quote.
  - General shape: {"version":1,"kind":"points","criteria":[{"id":"c1","text":"...","marks":2,"required_points":["..."]}]}
  - version must be 1. kind is one of two: points for short answers and language analysis, writing for essays only.
  - In points, each criterion carries: text, marks and required_points (required, 1 to 8 points, each up to 300 characters), plus optional acceptable_equivalents (up to 8 equivalent wordings, each up to 200 characters), optional partial_credit guidance (up to 600 characters) and optional misconceptions (up to 4 common wrong ideas).
  - In writing, each criterion carries: text, marks and three required guidance strings full_credit, partial_credit and zero_credit (each up to 600 characters) describing when to award full, partial or zero marks. Never use required_points in writing.
  - 1 to 12 criteria, their marks must sum to the question marks exactly, and every mark is greater than zero in 0.5 steps.
  - The criterion id is optional (letters, digits, - or _, up to 40 characters, unique inside the question); omit it and the platform assigns one.
  - Criterion text is up to 1000 characters. Write real guidance that lets the automatic grader award partial credit fairly; never leave it empty or generic.
- model_answer: required for open questions (short_answer, essay, language_analysis) and for self_mark.
- key_status: official, verified or draft. Use verified unless I give another status.
- access: trial, paid or free; the default is paid. trial is a free preview that reveals its answer before unlock.
- stimulus_key: must match a row in stimuli.csv.
- [[fig:key]] may appear in text, options, model_answer or a passage to place a drawing from figures.csv; every key must have a row there.
- topic_tags: keys of topics that already exist in the platform, separated by ; . Leave empty if I give no keys.
- difficulty: whole number between 1 and 5 (default 3).
- practice_eligible: true or false.
- normalisation: comma-separated flags from strip_tashkeel, unify_alef, strip_tatweel, collapse_spaces, ignore_case, ignore_punctuation, normalise_digits.
- accepted_alternatives: allowed only for fill_blank, numeric, math_expression and true_false, separated by ||. For a fill_blank with several blanks put the alternatives inside each blank with || and do not use this column.
- misconceptions: mcq only, one label per option separated by ||.
- marking_method: auto_exact, auto_numeric, auto_set, ai_rubric or self_mark. Leave it empty to derive it from the type; any auto marking needs a key.
- sort_order: whole number, 0 or more, unique among questions with the same parent; number them sequentially.
- Only container and matching may have children, and a container must have children.
- Never put a key on a container, and never put options on a type that does not take them, except when options carry visible structure: matrix_input dimensions or truth_table input variables.
- For short_answer, essay and language_analysis leave key empty.

4) figures.csv — drawings (optional, only when needed)
Required columns: figure_key, subject, format, content
Optional columns: class_level, language, title, alt_text, caption, display, targets_json, content_version
- figure_key: a stable ASCII id without spaces, unique inside the subject, e.g. climate-map.
- subject: exactly the subject name used in exams.csv.
- format: svg, html or interactive.
- content: the full drawing markup in one quoted cell. For svg and html it must contain at least one <svg>, and every <svg> needs a viewBox; the limit is 200 KB. interactive is a complete HTML document, limit 1 MB.
- No scripts, external styles, external images or network URLs in static figures: they are sanitised and anything that is not presentation is removed.
- title, alt_text and caption: required in practice for access.
- display: full, inline or zoomable (default full).
- targets_json: a JSON array of question ids the drawing belongs to, or leave it empty.
- content_version: a whole number starting at 1; raise it when content changes so students receive the new drawing.
- Never invent a drawing for a topic whose details you do not know; use text instead. Never use the old image columns in questions.csv.

Before output, silently check:
- Leaf marks add up to total_marks.
- Every path is unique and every parent exists.
- Every sort_order is unique among siblings.
- Every stimulus_key exists, and no key_status is draft when status is published.
- Every [[fig:key]] in the text exists in figures.csv for the same subject, and every static drawing contains an svg with a viewBox.
- Every rubric is valid: version is 1, kind matches the question type, criterion marks sum to the question marks, and every criterion carries its guidance (required_points for points, or the three band descriptions for writing).

A small, fully valid example (a 23-mark paper):
exams.csv
${EXAMPLE_EXAMS}

stimuli.csv
${EXAMPLE_STIMULI}

questions.csv
${EXAMPLE_QUESTIONS}

Paper text:
<<< Paste the full exam paper here, with the total marks, duration and source if available. If the total marks are missing, compute them from the questions. >>>`;

const LIBRARY_COLUMNS_REQUIRED = 'class_level, academic_year, subject, language, unit, lesson';
const LIBRARY_COLUMNS_CONTENT = 'content (plain text) or parts_json (structured parts), at least one';
const LIBRARY_COLUMNS_OPTIONAL =
  'stream, unit_order, lesson_order, external_id, topic_keys, generation, subject_family, content_version';

const LIBRARY_EXAMPLE_HEADERS = [
  'class_level',
  'academic_year',
  'stream',
  'subject',
  'language',
  'subject_family',
  'unit',
  'unit_order',
  'lesson',
  'lesson_order',
  'content',
  'external_id',
  'topic_keys',
  'generation',
  'content_version',
  'parts_json',
];

const EXAMPLE_LIBRARY_PARTS = JSON.stringify([
  {
    id: 'objectives',
    role: 'objectives',
    heading: 'Learning objectives',
    kinds: ['process'],
    blocks: [
      {
        id: 'objectives-list',
        type: 'list',
        data: { ordered: false, items: ['Describe the stages of mitosis.', 'Explain why chromosomes are copied before division.'] },
      },
    ],
  },
  {
    id: 'explanation',
    role: 'explanation',
    heading: 'How mitosis works',
    page_start: 24,
    page_end: 25,
    blocks: [
      {
        id: 'explanation-text',
        type: 'text',
        data: { text: 'Mitosis is the division of one cell into two identical cells. The chromosomes are copied first, then pulled apart.' },
      },
    ],
  },
  {
    id: 'practice',
    role: 'assessment',
    heading: 'Check yourself',
    blocks: [
      {
        id: 'practice-question',
        type: 'text',
        data: { text: 'A cell with 12 chromosomes divides by mitosis. How many chromosomes does each new cell have?' },
      },
    ],
  },
]);

const EXAMPLE_LIBRARY = csvTable(LIBRARY_EXAMPLE_HEADERS, [
  {
    class_level: '1',
    academic_year: '2025/2026',
    subject: 'Biology',
    language: 'en',
    subject_family: 'biology',
    unit: 'Cell Biology',
    unit_order: '1',
    lesson: 'The Cell',
    lesson_order: '1',
    content:
      'The cell is the smallest unit of life.\n\nPlant and animal cells share a membrane, cytoplasm and genetic material.',
    external_id: 'bio-1-1',
    topic_keys: 'cell;organelle',
    generation: 'allow',
    content_version: '0',
  },
  {
    class_level: '1',
    academic_year: '2025/2026',
    subject: 'Biology',
    language: 'en',
    subject_family: 'biology',
    unit: 'Cell Biology',
    unit_order: '1',
    lesson: 'Mitosis',
    lesson_order: '2',
    content: '',
    external_id: 'bio-1-2',
    topic_keys: 'mitosis;chromosome',
    generation: 'allow',
    content_version: '1',
    parts_json: EXAMPLE_LIBRARY_PARTS,
  },
]);

const EXAMPLE_LIBRARY_AR_PARTS = JSON.stringify([
  {
    id: 'objectives',
    role: 'objectives',
    heading: 'أهداف الدرس',
    kinds: ['process'],
    blocks: [
      {
        id: 'objectives-list',
        type: 'list',
        data: { ordered: false, items: ['أن يصف الطالب مراحل الانقسام المتساوي.', 'أن يفسر أهمية تضاعف الكروموسومات قبل الانقسام.'] },
      },
    ],
  },
  {
    id: 'explanation',
    role: 'explanation',
    heading: 'الشرح',
    page_start: 30,
    page_end: 30,
    blocks: [
      {
        id: 'explanation-text',
        type: 'text',
        data: { text: 'الانقسامُ المتساوي عمليةٌ تنتجُ عنها خليتانِ متطابقتانِ، تُنسَخُ فيه الكروموسوماتُ أولاً ثم تُسحَبُ إلى طرفَي الخلية.' },
      },
      {
        id: 'explanation-quote',
        type: 'quote',
        data: {
          text: 'تحافظُ الكروموسوماتُ على العددِ الثابتِ في خلايا الكائنِ الحي.',
          attribution: 'كتاب الأحياء، الصف الأول الثانوي، ص ٣٠',
        },
      },
    ],
  },
]);

const EXAMPLE_LIBRARY_AR = csvTable(LIBRARY_EXAMPLE_HEADERS, [
  {
    class_level: '1',
    academic_year: '2025/2026',
    subject: 'الأحياء',
    language: 'ar',
    subject_family: 'biology',
    unit: 'الخلية',
    unit_order: '1',
    lesson: 'الخلية',
    lesson_order: '1',
    content:
      'الخلية هي أصغر وحدة بنائية في جسم الكائن الحي.\n\nتشترك الخلية النباتية والحيوانية في الغشاء البلازمي والسيتوبلازم والمادة الوراثية.',
    external_id: 'bio-ar-1-1',
    topic_keys: 'cell;organelle',
    generation: 'deny',
    content_version: '0',
  },
  {
    class_level: '1',
    academic_year: '2025/2026',
    subject: 'الأحياء',
    language: 'ar',
    subject_family: 'biology',
    unit: 'الخلية',
    unit_order: '1',
    lesson: 'الانقسام المتساوي',
    lesson_order: '2',
    content: '',
    external_id: 'bio-ar-1-2',
    topic_keys: 'mitosis;chromosome',
    generation: 'allow',
    content_version: '1',
    parts_json: EXAMPLE_LIBRARY_AR_PARTS,
  },
]);

const LIBRARY_CARD_COLUMNS_REQUIRED = 'front and back (plain text), or front_blocks_json and back_blocks_json (rich)';
const LIBRARY_CARD_COLUMNS_OPTIONAL =
  'unit, lesson, lesson_external_id, hint, tags, card_order, external_id, content_version, hint_blocks_json, source_refs_json, study_format, knowledge_kinds, assessment_action';

const LIBRARY_CARD_EXAMPLE_HEADERS = [
  'front',
  'back',
  'unit',
  'lesson',
  'lesson_external_id',
  'hint',
  'tags',
  'card_order',
  'external_id',
  'content_version',
  'front_blocks_json',
  'hint_blocks_json',
  'back_blocks_json',
  'source_refs_json',
  'study_format',
  'knowledge_kinds',
  'assessment_action',
];

const EXAMPLE_LIBRARY_CARDS_EN = csvTable(LIBRARY_CARD_EXAMPLE_HEADERS, [
  {
    front: 'What is the smallest unit of life?',
    back: 'The cell',
    tags: 'cells;basics',
    card_order: '1',
    external_id: 'card-plain-1',
  },
  {
    lesson_external_id: 'bio-1-2',
    tags: 'mitosis;magnification',
    card_order: '2',
    external_id: 'card-magnification-1',
    content_version: '1',
    front_blocks_json: JSON.stringify([
      {
        id: 'prompt-1',
        type: 'text',
        role: 'prompt',
        data: { text: 'A microscope image is 20 mm wide and the cell is 0.02 mm wide. Calculate the magnification.' },
      },
      {
        id: 'values-1',
        type: 'table',
        role: 'stimulus',
        data: { headers: ['Image width', 'Actual width'], rows: [['20 mm', '0.02 mm']] },
      },
    ]),
    hint_blocks_json: JSON.stringify([
      { id: 'hint-1', type: 'text', role: 'hint', data: { text: 'Magnification = image size ÷ actual size.' } },
    ]),
    back_blocks_json: JSON.stringify([
      { id: 'answer-1', type: 'math', role: 'answer', data: { tex: 'M = \\frac{20}{0.02} = 1000', plain_text: 'M = 20 / 0.02 = 1000' } },
      { id: 'step-1', type: 'text', role: 'worked_step', data: { text: 'Divide the image width by the actual width.' } },
    ]),
    source_refs_json: JSON.stringify([
      {
        id: 'ref-1',
        origin: 'admin_library',
        lesson_external_id: 'bio-1-2',
        part_id: 'explanation',
        relation: 'quotation',
        quote: 'Mitosis is the division of one cell into two identical cells.',
      },
    ]),
    study_format: 'recall',
    knowledge_kinds: 'formula;application',
    assessment_action: 'calculate',
  },
  {
    lesson_external_id: 'bio-1-2',
    tags: 'mitosis;cloze',
    card_order: '3',
    external_id: 'card-cloze-1',
    content_version: '1',
    front_blocks_json: JSON.stringify([
      { id: 'prompt-2', type: 'text', role: 'prompt', data: { text: 'The chromosomes are ___ first, then pulled apart.' } },
    ]),
    hint_blocks_json: JSON.stringify([
      { id: 'hint-2', type: 'text', role: 'hint', data: { text: 'It happens before division starts.' } },
    ]),
    back_blocks_json: JSON.stringify([
      { id: 'answer-2', type: 'text', role: 'answer', data: { text: 'copied' } },
    ]),
    source_refs_json: '[]',
    study_format: 'cloze',
    knowledge_kinds: 'sequence',
    assessment_action: 'state',
  },
]);

const EXAMPLE_LIBRARY_CARDS_AR = csvTable(LIBRARY_CARD_EXAMPLE_HEADERS, [
  {
    front: 'ما أصغر وحدة بنائية في الكائن الحي؟',
    back: 'الخلية',
    tags: 'cell;basics',
    card_order: '1',
    external_id: 'card-1',
  },
  {
    lesson_external_id: 'bio-ar-1-2',
    tags: 'mitosis;cloze',
    card_order: '2',
    external_id: 'card-2',
    content_version: '1',
    front_blocks_json: JSON.stringify([
      { id: 'prompt-1', type: 'text', role: 'prompt', data: { text: 'تُنسَخُ ___ أولاً ثم تُسحَبُ إلى طرفَي الخلية.' } },
    ]),
    hint_blocks_json: JSON.stringify([
      { id: 'hint-1', type: 'text', role: 'hint', data: { text: 'تُنسَخُ قبل أن يبدأ الانقسام.' } },
    ]),
    back_blocks_json: JSON.stringify([
      { id: 'answer-1', type: 'text', role: 'answer', data: { text: 'الكروموسومات' } },
    ]),
    source_refs_json: '[]',
    study_format: 'cloze',
    knowledge_kinds: 'sequence',
    assessment_action: 'state',
  },
  {
    lesson_external_id: 'bio-ar-1-2',
    tags: 'mitosis;evidence',
    card_order: '3',
    external_id: 'card-3',
    content_version: '1',
    front_blocks_json: JSON.stringify([
      { id: 'prompt-2', type: 'text', role: 'prompt', data: { text: 'لماذا تحافظ الخلايا الناتجة على العدد نفسه من الكروموسومات؟' } },
    ]),
    back_blocks_json: JSON.stringify([
      { id: 'answer-2', type: 'text', role: 'answer', data: { text: 'لأن الكروموسومات تُنسَخُ قبل الانقسام ثم يُوزَّعُ منها عددٌ متساوٍ على الخليتين.' } },
      {
        id: 'evidence-2',
        type: 'quote',
        role: 'evidence',
        data: { text: 'تحافظُ الكروموسوماتُ على العددِ الثابتِ في خلايا الكائنِ الحي.', attribution: 'كتاب الأحياء، الصف الأول الثانوي، ص ٣٠' },
      },
    ]),
    source_refs_json: JSON.stringify([
      {
        id: 'ref-1',
        origin: 'admin_library',
        lesson_external_id: 'bio-ar-1-2',
        part_id: 'explanation',
        relation: 'evidence',
        quote: 'تحافظُ الكروموسوماتُ على العددِ الثابتِ في خلايا الكائنِ الحي.',
        page_start: 30,
        page_end: 30,
      },
    ]),
    study_format: 'recall',
    knowledge_kinds: 'process;evidence',
    assessment_action: 'explain',
  },
]);

const LESSON_ROLE_IDS =
  'objectives, prerequisite_review, introduction, source_material, terminology, explanation, reasoning, example, procedure, investigation, activity, summary, assessment, answer_feedback, reflection_extension, reference, unclassified';

const KNOWLEDGE_KIND_IDS =
  'definition, fact, concept, vocabulary, notation, measurement_unit, property, classification, structure, component, function, structure_function, process, cycle, sequence, mechanism, cause_effect, comparison, principle, rule, law, formula, theorem, proof, derivation, condition, exception, evidence, argument, interpretation, application, misconception, worked_solution, procedure, observation, data, conclusion, safety, quran_verse, hadith, verse_meaning, exegesis, revelation_context, hadith_narrator, tajweed_rule, belief, religious_ruling, religious_evidence, biography, guidance, reading_text, poetry, prose, author_background, text_context, theme, literary_device, grammar_rule, morphology, parsing, spelling, prosody, writing_model, chemical_equation, reaction, reaction_condition, preparation_method, identification_test, periodic_trend, historical_event, historical_figure, date, treaty, historical_document';

const SUBJECT_FAMILY_IDS =
  'general, islamic_education, arabic, english, mathematics, physics, chemistry, biology, history, geography, computer_studies, engineering_sciences, commercial_studies, family_sciences, agricultural_sciences, christian_education';

const BLOCK_CONTRACT_EN = `Blocks (used by lesson parts and card faces)
Every block is {"id","type","role","data"}. The id uses letters, digits, dot, dash, underscore or colon and is unique inside one lesson or one card. Never put HTML, scripts or styles in any text.
- A drawing is placed with a [[fig:figure_key]] token inside any text, or with its own figure block. Only use a key I gave you for a figure that already exists in this subject; never invent a figure key. A token is not HTML.
- text: data.text is a string, or an object {"text":"...","runs":[{"text":"...","style":"strong|em|math","tex":"..."}]} whose runs join back to exactly the same text.
- quote: data.text plus optional data.attribution.
- math: data.tex (LaTeX, required) plus optional data.plain_text with the same formula in plain characters.
- list: data.ordered (true or false) and data.items (1 to 50 strings).
- table: data.headers (1 to 12 cells), data.rows (1 to 50 rows, each row has exactly the header count), optional data.caption. Every cell is a string.
- image: data.asset_id, data.alt and optional data.caption. Use only an asset_id that already exists in the platform; never invent one and never include an image that is not supplied.
- figure: data.figure_key names a drawing that already exists in this subject's figures, plus optional data.display (full, inline or zoomable).
- code: data.code, optional data.language and data.label.`;

const BLOCK_CONTRACT_AR = `الكتل (تستخدمها أجزاء الدرس وأوجه البطاقة)
كل كتلة {"id","type","role","data"}. المعرّف من الحروف أو الأرقام أو النقطة أو الشرطة أو الشرطة السفلية أو النقطتين الرأسيتين، وفريد داخل الدرس أو البطاقة. لا تضع HTML أو سكربتات أو أنماطاً في أي نص.
- يُدرج الرسم بتوكن [[fig:figure_key]] داخل أي نص، أو بكتلة figure خاصة به. استخدم فقط مفتاحاً أعطيتك إياه لرسم موجود مسبقاً في المادة؛ لا تخترع مفتاح رسم. والتوكن ليس HTML.
- text: data.text نصٌّ، أو كائن {"text":"...","runs":[{"text":"...","style":"strong|em|math","tex":"..."}]} مجموع نصوصه يطابق النص نفسه تماماً.
- quote: data.text مع data.attribution الاختياري.
- math: data.tex صيغة LaTeX إلزامية، مع data.plain_text الاختياري بالصيغة نفسها بحروف عادية.
- list: data.ordered (true أو false) وdata.items من عنصر واحد إلى 50 عنصراً.
- table: data.headers من خلية إلى 12 خلية، وdata.rows من صف إلى 50 صفاً بعدد خلايا مطابق للعناوين، وdata.caption اختياري. كل خلية نص.
- image: data.asset_id وdata.alt وdata.caption اختياري. استخدم asset_id موجوداً فعلاً في المنصة؛ لا تخترع معرّفاً ولا تُدرج صورة غير مقدَّمة.
- figure: data.figure_key اسم رسم موجود مسبقاً في رسوم المادة، مع data.display الاختياري (full أو inline أو zoomable).
- code: data.code مع data.language وdata.label الاختياريين.`;

const LIBRARY_AR_PROMPT = `أنت تساعدني في إعداد مكتبة مواد المنهج لمنصة «مذكرة». سألصق في النهاية نصوص المنهج؛ حوّلها إلى ملف subjects.csv واحد جاهز للاستيراد، والتزم بالعقد التالي حرفياً.

قواعد الإخراج
- أخرج subjects.csv فقط في كتلة كود واحدة يسبقها اسم الملف.
- ترميز UTF-8، فواصل أسطر LF، وفاصل الحقول فاصلة.
- غلّف أي حقل يحتوي فاصلة أو علامة تنصيص أو سطراً جديداً بعلامتي تنصيص مزدوجة، وضاعف علامة التنصيص الداخلية ("") . أعمدة JSON تُغلَّف دائماً وتُضاعف كل علامة تنصيص داخلها.
- صف واحد لكل درس. لا تدمج درسين في صف ولا تقسم درساً على عدة صفوف.
- حافظ على نص الدرس كما هو دون تلخيص أو إعادة صياغة، واذكر أرقام الصفحات الحقيقية فقط.
- لا تخترع مادة أو فقرة أو مصدراً غير موجود في النص الذي أعطيتك.
- لا تضف أعمدة غير مذكورة.
- لا ترفع كتاباً دراسياً خاصاً إلى خدمة خارجية؛ اعمل من النص الذي ألصقه هنا فقط.

الأعمدة
الإلزامية: ${LIBRARY_COLUMNS_REQUIRED}
المحتوى (أحدهما): ${LIBRARY_COLUMNS_CONTENT}
الاختيارية: ${LIBRARY_COLUMNS_OPTIONAL}
- class_level: واحد من 1 أو 2 أو 3 فقط (الأول إلى الثالث الثانوي). أي قيمة أخرى تُرفض.
- academic_year: العام الدراسي مثل 2025/2026، وفي حدود 20 حرفاً.
- subject: اسم المادة بلغة صفوفها، مثل الأحياء أو Biology. المادة نفسها تعني نفس class_level وacademic_year وsubject وlanguage.
- language: ar أو en فقط، بلغة نص تلك المادة.
- stream: التخصص الاختياري مثل Science، واتركه فارغاً إن كانت المادة مشتركة.
- subject_family: عائلة المادة، إحدى: ${SUBJECT_FAMILY_IDS}. القيمة نفسها في كل صفوف المادة.
- unit: اسم الوحدة أو الفصل.
- unit_order: عدد صحيح 0 أو أكثر لترتيب الوحدات. رقّمها 1 ثم 2 ثم 3… وأعطِ كل صفوف الوحدة الرقم نفسه.
- lesson: عنوان الدرس.
- lesson_order: عدد صحيح 0 أو أكثر لترتيب الدروس داخل الوحدة.
- content: نص الدرس كاملاً كنص عادي، بحد أقصى 100000 حرف. افصل الفقرات بسطر فارغ واحد. بلا HTML ولا Markdown ولا صور؛ ويُسمح بتوكن [[fig:key]] لرسم موجود مسبقاً.
- parts_json: الدروس المنظمة، مصفوفة JSON للأجزاء. إن أرسلته فاترك content فارغاً واجعل content_version = 1، فتُشتق النسخة النصية تلقائياً. إن أرسلت contentوparts_json معاً فيجب أن يتطابقا، وإلا رُفض الاستيراد. الحد الأقصى 200 جزء.
- content_version: 0 للنص العادي أو 1 للأجزاء المنظمة. لا ترسل 1 بلا parts_json ولا 0 مع parts_json.
- external_id: معرّف ثابت بالإنجليزية فريد داخل المادة، مثل bio-1-1. اختياري لكن زوّده دائماً: إعادة الاستيراد به تحدّث الدرس نفسه، وأي تغيير في المحتوى يرفع رقم النسخة ليصل النص الجديد للطلاب. وبدونه يُطابق الدرس بالوحدة والعنوان.
- topic_keys: مفاتيح مواضيع مفصولة بفاصلة منقوطة، كل مفتاح من 2 إلى 80 حرفاً من الحروف أو الأرقام أو النقطة أو الشرطة أو الشرطة السفلية، وبحد أقصى 30 مفتاحاً. اتركه فارغاً عند عدم التأكد.
- generation: allow أو deny (الافتراضي deny). allow يسمح لتطبيق الطالب بتوليد بطاقات وأسئلة تدريب من الدرس نفسه؛ deny يبقيه للقراءة فقط.

الجزء المنظم (عنصر في parts_json)
{"id":"...", "role":"explanation", "heading":"...", "kinds":["..."], "page_start":24, "page_end":25, "blocks":[...]}
- id: معرّف ثابت فريد داخل الدرس.
- role: أحد: ${LESSON_ROLE_IDS}. التمارين والأسئلة والإجابات توضع في role "assessment" أو "answer_feedback"، والمنصة تستبعد أجزاء التقويم من التوليد التلقائي الافتراضي.
- kinds: أنواع معرفة اختيارية من القائمة أدناه، بحد أقصى 8.
- heading: عنوان الجزء، اختياري، بحد أقصى 300 حرف.
- page_start وpage_end: صفحات حقيقية من المصدر فقط، وإلا احذفهما.
- blocks: من 1 إلى 20 كتلة في كل جزء، ونص الدرس كله بحد أقصى 100000 حرف.

${BLOCK_CONTRACT_AR}

أنواع المعرفة المتاحة لـ kinds وknowledge_kinds:
${KNOWLEDGE_KIND_IDS}

إعادة الاستيراد والتحديث
- أعمدة غائبة (subject_family أو topic_keys أو generation أو الترتيب) تحافظ على القيم المخزنة، والخلية الفارغة في عمود موجود تعني المسح الصريح.
- تعديل content لدرس منظّم مرفوض؛ أرسل parts_json المعدل بدلاً منه. التحويل من المنظم إلى النص العادي يتم من المحرر بقصد صريح.
- الصفوف غير الموجودة في الملف لا تُحذف.
- استعرض الملف أولاً، ثم طبّق بمفتاح المعاينة؛ أي تعديل على الملف يُبطل المفتاح.

قبل الإخراج تحقق بصمت من:
- كل صف يحتوي class_level وacademic_year وsubject وlanguage وunit وlesson، ومحتوى واحداً على الأقل.
- class_level أحد 1 أو 2 أو 3، وlanguage أحد ar أو en.
- لا يتكرر عنوان درس داخل الوحدة نفسها، ولا يتكرر external_id داخل المادة.
- في كل درس منظّم: content_version = 1، وكل جزء له id وrole معروفان، وblock id فريد داخل الدرس، وcontent فارغ أو مطابق للنسخة المشتقة.
- أرقام الصفحات من المصدر فقط، والاقتباسات منقولة حرفياً مع نسبتها.

مثال مصغر صحيح بالكامل (درس نصي ودرس منظم من مادة واحدة):
subjects.csv
${EXAMPLE_LIBRARY_AR}

نصوص المنهج:
<<< الصق هنا نصوص المنهج أو الدروس. اذكر الصف والعام الدراسي واللغة إن لم تكون واضحة في النص. >>>`;

const LIBRARY_EN_PROMPT = `You are helping me prepare the school Subjects library for the Mothakira platform. I will paste the curriculum text at the end; convert it into one import-ready subjects.csv and follow this contract exactly.

Output rules
- Output only subjects.csv in a single code block preceded by its file name.
- UTF-8, LF line endings, comma-separated fields.
- Quote any field containing a comma, a double quote or a newline, and double inner quotes (""). Always quote JSON columns and double every inner quote.
- One row per lesson. Never merge two lessons into one row and never split one lesson across rows.
- Keep the lesson text verbatim; do not summarise or reword it, and use only page numbers that appear in the source.
- Never invent a lesson, paragraph or source that is not in the text I gave you.
- Do not add columns beyond those listed.
- Do not upload a private textbook to a third-party service; work only from the text I paste here.

Columns
Required: ${LIBRARY_COLUMNS_REQUIRED}
Content (one of): ${LIBRARY_COLUMNS_CONTENT}
Optional: ${LIBRARY_COLUMNS_OPTIONAL}
- class_level: exactly 1, 2 or 3 (Secondary 1 to 3). Anything else is rejected.
- academic_year: the school year, e.g. 2025/2026, at most 20 characters.
- subject: the subject name in the rows' language, e.g. Biology or الأحياء. The same subject means the same class_level, academic_year, subject and language.
- language: ar or en only, the language of that subject's text.
- stream: optional specialisation such as Science; leave empty when the subject is common.
- subject_family: one of ${SUBJECT_FAMILY_IDS}. Use the same value on every row of one subject.
- unit: the unit or chapter name.
- unit_order: whole number 0 or more, the order units appear in. Number them 1, 2, 3… and give every row of one unit the same number.
- lesson: the lesson title.
- lesson_order: whole number 0 or more, the order lessons appear inside the unit.
- content: the full lesson text as plain text, at most 100,000 characters. Separate paragraphs with one blank line. No HTML, Markdown or images; a [[fig:key]] token for an existing drawing is allowed.
- parts_json: the structured lesson, as a JSON array of parts. When you send it, leave content empty and set content_version = 1; the platform derives the plain projection. If content and parts_json are both non-empty they must match, otherwise the import is rejected. At most 200 parts.
- content_version: 0 for plain text, 1 for structured parts. Never send 1 without parts_json, and never 0 with parts_json.
- external_id: a stable ASCII id unique inside the subject, e.g. bio-1-1. Optional, but always supply it: re-importing the same external_id updates that lesson, and any content change bumps its revision so students receive the new text. Without it a lesson is matched by unit and title.
- topic_keys: topic keys separated by semicolons, each 2 to 80 characters of letters, digits, dot, dash or underscore, at most 30 keys. Leave empty when unsure.
- generation: allow or deny (default deny). allow lets the student app generate grounded flashcards and practice from that lesson; deny keeps it read-only.

A structured part (one element of parts_json)
{"id":"...", "role":"explanation", "heading":"...", "kinds":["..."], "page_start":24, "page_end":25, "blocks":[...]}
- id: a stable id unique inside the lesson.
- role: one of ${LESSON_ROLE_IDS}. Exercises and answers belong in role "assessment" or "answer_feedback"; the platform keeps assessment parts out of default AI generation.
- kinds: optional knowledge kinds from the list below, at most 8.
- heading: optional part heading, at most 300 characters.
- page_start and page_end: real pages from the source only; omit them otherwise.
- blocks: 1 to 20 blocks per part, and the whole lesson text at most 100,000 characters.

${BLOCK_CONTRACT_EN}

Knowledge kinds for kinds and knowledge_kinds:
${KNOWLEDGE_KIND_IDS}

Re-import and update rules
- Omitted columns (subject_family, topic_keys, generation, order) keep the stored values; an empty cell in a column that is present is an explicit clear.
- Changing content of a structured lesson is rejected: send the edited parts_json instead. Converting structured back to plain text is an explicit editor action.
- Rows missing from the file are never deleted.
- Preview the file first, then apply with the preview token; any edit to the file invalidates the token.

Before output, silently check:
- Every row has class_level, academic_year, subject, language, unit and lesson, plus content or parts_json.
- class_level is 1, 2 or 3 and language is ar or en.
- No lesson title repeats inside the same unit, and no external_id repeats inside the subject.
- In every structured lesson: content_version is 1, each part has a known id and role, block ids are unique inside the lesson, and content is empty or matches the derived text.
- Page numbers come from the source only, and quotations are verbatim with their attribution.

A small, fully valid example (one plain lesson and one structured lesson of one subject):
subjects.csv
${EXAMPLE_LIBRARY}

Curriculum text:
<<< Paste the curriculum or lesson texts here. Include the class level, academic year and language if the text does not make them clear. >>>`;

const LIBRARY_CARDS_EN_PROMPT = `You are helping me prepare school flashcards for the Mothakira platform. I will paste lesson text at the end; convert it into one import-ready cards.csv for the subject selected on the import screen, and follow this contract exactly.

Output rules
- Output only cards.csv in a single code block preceded by its file name.
- UTF-8, LF line endings, comma-separated fields.
- Quote any field containing a comma, a double quote or a newline, and double inner quotes (""). Always quote JSON columns and double every inner quote.
- One row per flashcard. Keep the wording faithful to the supplied text; never invent facts, quotes or page numbers.
- Do not upload a private textbook to a third-party service; work only from the text I paste here.
- Do not add columns beyond those listed.

Columns
Required content: ${LIBRARY_CARD_COLUMNS_REQUIRED}
Optional: ${LIBRARY_CARD_COLUMNS_OPTIONAL}
- front and back: the plain question and answer. front at most 300 characters, back at most 5000. A [[fig:key]] token for a drawing that already exists in this subject may appear in either face.
- front_blocks_json, hint_blocks_json, back_blocks_json: the rich card faces as JSON arrays of blocks. When you send a block column, also send content_version = 1 and a stable external_id. An empty cell means "not supplied"; the literal [] clears that face.
- lesson_external_id: attach the card to a lesson by its stable external_id in this subject. unit and lesson (both, or neither for a subject-wide card) are accepted instead, but never combine them with lesson_external_id. Never use a database id.
- hint: plain hint at most 300 characters. Omitting the column keeps the stored hint; an empty cell clears it.
- tags: tags separated by semicolons, each at most 100 characters, at most 30.
- card_order: whole number 0 or more for display order.
- external_id: a stable ASCII id unique inside the subject, e.g. card-1. Always supply it for rich cards and for every card you want to re-import in place. Without it a plain card is matched by lesson and front text.
- content_version: 0 or empty for a plain card, 1 for a rich card.
- study_format: recall, cloze, comparison or sequence (default recall).
- knowledge_kinds: semicolon-separated kinds from the list below, at most 8.
- assessment_action: one of define, state, explain, compare, infer, calculate, prove, identify, analyse, cite, sequence.
- If front and front_blocks_json are both supplied they must agree, and the same for back and hint; otherwise the import is rejected.

Card faces and roles
- Front roles: prompt (required), stimulus, instruction. Every rich front needs a prompt or instruction block.
- Hint role: hint.
- Back roles: answer (required), explanation, evidence, worked_step. Every rich back needs an answer block.
- Limits: front 12 blocks / 1200 characters, hint 4 / 600, back 20 / 5000.
- The same block id may not repeat on one card.

source_refs_json
A JSON array of at most 10 references. Each reference is {"id","origin","lesson_external_id","part_id","block_ids","quote","page_start","page_end","relation"}.
- origin: admin_library (this subject's library), private_material (materials uploaded for this subject) or manual_attribution (a quote from a printed source).
- An admin_library reference must name lesson_external_id and optionally part_id and block_ids. Never write a raw lesson_id.
- manual_attribution needs a verbatim quote.
- quotation, explanation, application or evidence for relation; pages only when they appear in the source.
- Use [] when the card has no reference; leave the cell empty to keep stored references on re-import.

${BLOCK_CONTRACT_EN}

Knowledge kinds for knowledge_kinds:
${KNOWLEDGE_KIND_IDS}

Re-import and update rules
- Rich card rows must carry external_id; re-importing updates that card in place and never creates a new one.
- Omitted rich columns preserve the stored blocks. An old-format row may only replace a rich card if its text exactly matches the current projection; otherwise it is rejected and the card must be edited in the editor.
- Marking a rich card as plain is an explicit editor action, never an omitted column.
- Rows missing from the file are never deleted.

Before output, silently check:
- Every row has front and back, or the matching block columns.
- unit and lesson are both filled or both empty, and lesson_external_id is used alone.
- No external_id repeats inside the file; no front repeats for the same lesson.
- Every block id is unique per card, every rich front has a prompt block and every rich back has an answer block.
- Every reference resolves to a lesson that exists in this subject, and every quote is verbatim.

A small, fully valid example (one plain card, one calculation card and one cloze card):
cards.csv
${EXAMPLE_LIBRARY_CARDS_EN}

Lesson text:
<<< Paste the lesson text here. >>>`;

const LIBRARY_CARDS_AR_PROMPT = `أنت تساعدني في إعداد بطاقات مراجعة للمنصة «مذكرة». سألصق في النهاية نص الدروس؛ حوّله إلى ملف cards.csv واحد جاهز للاستيراد للمادة المختارة في شاشة الاستيراد، والتزم بالعقد التالي حرفياً.

قواعد الإخراج
- أخرج cards.csv فقط في كتلة كود واحدة يسبقها اسم الملف.
- ترميز UTF-8، فواصل أسطر LF، وفاصل الحقول فاصلة.
- غلّف أي حقل يحتوي فاصلة أو علامة تنصيص أو سطراً جديداً بعلامتي تنصيص مزدوجة، وضاعف علامة التنصيص الداخلية ("") . أعمدة JSON تُغلَّف دائماً وتُضاعف كل علامة تنصيص داخلها.
- صف واحد لكل بطاقة. اجعل الصياغة وفية للنص المقدَّم؛ لا تخترع حقائق أو اقتباسات أو أرقام صفحات.
- لا ترفع كتاباً دراسياً خاصاً إلى خدمة خارجية؛ اعمل من النص الذي ألصقه هنا فقط.
- لا تضف أعمدة غير مذكورة.

الأعمدة
المحتوى الإلزامي: ${LIBRARY_CARD_COLUMNS_REQUIRED}
الاختيارية: ${LIBRARY_CARD_COLUMNS_OPTIONAL}
- front وback: السؤال والإجابة كنص عادي. front بحد أقصى 300 حرف، وback بحد أقصى 5000. ويجوز في أي وجه توكن [[fig:key]] لرسم موجود مسبقاً في المادة.
- front_blocks_json وhint_blocks_json وback_blocks_json: أوجه البطاقة المنظمة كمصفوفة JSON من الكتل. عند إرسال أي عمود كتل أرسل معه content_version = 1 وexternal_id ثابتاً. الخلية الفارغة تعني «غير مقدَّم»، و[] الصريحة تمسح ذلك الوجه.
- lesson_external_id: لربط البطاقة بدرس عبر معرّفه الثابت في المادة. ويُقبل بدلاً منه unit وlesson معاً أو تركهما معاً لبطاقة تشمل المادة كلها، ولا تجمع بينهما وبين lesson_external_id. لا تستخدم معرّف قاعدة البيانات.
- hint: تلميح نصي بحد أقصى 300 حرف. غياب العمود يحافظ على التلميح المخزن، والخلية الفارغة في عمود موجود تمسحه.
- tags: وسوم مفصولة بفاصلة منقوطة، كل وسم بحد أقصى 100 حرف، وبحد أقصى 30 وسماً.
- card_order: عدد صحيح 0 أو أكثر لترتيب العرض.
- external_id: معرّف ثابت بالإنجليزية فريد داخل المادة، مثل card-1. زوّده دائماً للبطاقات المنظمة ولكل بطاقة تريد تحديثها في مكانها. وبدونه تُطابق البطاقة النصية بالدرس ونص front.
- content_version: 0 أو فارغ للبطاقة النصية، و1 للبطاقة المنظمة.
- study_format: recall أو cloze أو comparison أو sequence (الافتراضي recall).
- knowledge_kinds: أنواع معرفة مفصولة بفاصلة منقوطة من القائمة أدناه، بحد أقصى 8.
- assessment_action: أحد define, state, explain, compare, infer, calculate, prove, identify, analyse, cite, sequence.
- إذا أرسلت front مع front_blocks_json فيجب أن يتطابقا، وكذلك back وhint، وإلا رُفض الاستيراد.

أوجه البطاقة والأدوار
- الوجه الأمامي: prompt (إلزامي) وstimulus وinstruction. كل وجه أمامي منظم يحتاج كتلة prompt أو instruction.
- التلميح: hint.
- الوجه الخلفي: answer (إلزامي) وexplanation وevidence وworked_step. كل وجه خلفي منظم يحتاج كتلة answer.
- الحدود: الأمامي 12 كتلة / 1200 حرف، والتلميح 4 / 600، والخلفي 20 / 5000.
- لا يتكرر معرّف الكتلة نفسه داخل البطاقة الواحدة.

source_refs_json
مصفوفة JSON بحد أقصى 10 مراجع. كل مرجع {"id","origin","lesson_external_id","part_id","block_ids","quote","page_start","page_end","relation"}.
- origin: admin_library (مكتبة المادة)، أو private_material (مادة خاصة بالمادة)، أو manual_attribution (اقتباس من مصدر مطبوع).
- مرجع admin_library يذكر lesson_external_id، ومعها part_id وblock_ids عند الحاجة. لا تكتب lesson_id خاماً.
- manual_attribution يحتاج اقتباساً حرفياً.
- relation أحد quotation أو explanation أو application أو evidence؛ والصفحات فقط إذا وردت في المصدر.
- استخدم [] عند عدم وجود مرجع، واترك الخلية فارغة للحفاظ على المراجع المخزنة عند إعادة الاستيراد.

${BLOCK_CONTRACT_AR}

أنواع المعرفة المتاحة لـ knowledge_kinds:
${KNOWLEDGE_KIND_IDS}

إعادة الاستيراد والتحديث
- صفوف البطاقات المنظمة تحتاج external_id؛ وإعادة الاستيراد تحدّث البطاقة نفسها ولا تنشئ نسخة جديدة.
- أعمدة الكتل الغائبة تحافظ على الكتل المخزنة. والصف القديم لا يستبدل بطاقة منظمة إلا إذا طابق نصه النسخة الحالية تماماً، وإلا رُفض ويجب تعديل البطاقة من المحرر.
- تحويل البطاقة المنظمة إلى نص عادي إجراء صريح من المحرر، وليس عموداً غائباً.
- الصفوف غير الموجودة في الملف لا تُحذف.

قبل الإخراج تحقق بصمت من:
- كل صف يحتوي front وback أو أعمدة الكتل المقابلة.
- unit وlesson مملوءان معاً أو فارغان معاً، وlesson_external_id مستقل.
- لا يتكرر external_id داخل الملف، ولا يتكرر front في الدرس نفسه.
- كل معرّف كتلة فريد داخل البطاقة، وكل وجه أمامي منظم فيه prompt، وكل وجه خلفي منظم فيه answer.
- كل مرجع يحيل إلى درس موجود في المادة، وكل اقتباس منقول حرفياً.

مثال مصغر صحيح بالكامل (بطاقة نصية وبطاقة فراغ وبطاقة دليل):
cards.csv
${EXAMPLE_LIBRARY_CARDS_AR}

نصوص الدروس:
<<< الصق هنا نص الدرس أو الدروس. >>>`;

export function buildLibraryPrompt(language) {
  return language === 'ar' ? LIBRARY_AR_PROMPT : LIBRARY_EN_PROMPT;
}

const LIBRARY_EXERCISE_COLUMNS =
  'class_level, academic_year, subject, language, unit, lesson, external_id, exercises_json';

const EXAMPLES_HEADERS = [
  'class_level',
  'academic_year',
  'subject',
  'language',
  'unit',
  'lesson',
  'external_id',
  'exercises_json',
];

// The shipped sample (public/samples/library_exercises.csv) is built from this
// exact array, so the prompt example, the sample file and the parser agree.
const EXAMPLE_EXERCISES_EN = [
  {
    external_id: 'bio-1-1-ex-1',
    type: 'mcq',
    text: 'Which part of the cell controls what enters and leaves it?',
    options: ['The nucleus', 'The cell membrane', 'The cytoplasm', 'The chloroplast'],
    key: 'B',
    marks: 1,
    explanation: 'The cell membrane is the thin covering around the cell.',
  },
  {
    external_id: 'bio-1-1-ex-2',
    type: 'true_false',
    text: 'Plant cells have a cell wall.',
    key: true,
    marks: 1,
  },
  {
    external_id: 'bio-1-1-ex-3',
    type: 'fill_blank',
    text: 'The ___ is the smallest unit of life, and the ___ controls the cell.',
    key: ['cell', 'nucleus'],
    accepted_alternatives: [['cell'], ['nucleus', 'cell nucleus']],
    marks: 2,
  },
  {
    external_id: 'bio-1-1-ex-4',
    type: 'short_answer',
    text: 'Explain why the cell membrane is important for a cell.',
    model_answer:
      'It controls what enters and leaves the cell, keeping useful substances in and harmful ones out.',
    marks: 3,
    criteria: [
      {
        text: 'States that the membrane controls what enters and leaves the cell.',
        marks: 2,
        required_points: ['controls what enters and leaves the cell'],
      },
      {
        text: 'Gives a reason why that control matters.',
        marks: 1,
        required_points: ['keeps useful substances in or harmful substances out'],
        partial_credit: 'Mentions protection without explaining how.',
      },
    ],
  },
  {
    external_id: 'bio-1-1-ex-5',
    type: 'essay',
    text: 'Describe two differences between plant and animal cells, and explain how each difference helps the plant.',
    model_answer:
      'Plant cells have a cell wall, which supports the cell, and chloroplasts, which make food by photosynthesis. Animal cells have neither.',
    marks: 4,
    criteria: [
      {
        text: 'Names two correct differences between plant and animal cells.',
        marks: 2,
        full_credit: 'Two clear, correct differences such as the cell wall and chloroplasts.',
        partial_credit: 'One correct difference, or two vague ones.',
        zero_credit: 'No correct difference.',
      },
      {
        text: 'Explains how the cell wall helps the plant.',
        marks: 1,
        full_credit: 'Links the wall to support and keeping the cell shape.',
        partial_credit: 'Mentions support without linking it to the wall.',
        zero_credit: 'No explanation.',
      },
      {
        text: 'Explains how chloroplasts help the plant.',
        marks: 1,
        full_credit: 'Links chloroplasts to making food by photosynthesis.',
        partial_credit: 'Mentions green colour or food without photosynthesis.',
        zero_credit: 'No explanation.',
      },
    ],
  },
];

const EXAMPLE_EXERCISES_AR = [
  {
    external_id: 'nahw-1-1-ex-1',
    type: 'mcq',
    text: 'ما نوع كلمة «الطالبُ» في جملة «الطالبُ مجتهدٌ»؟',
    options: ['مبتدأ', 'خبر', 'فعل', 'حرف'],
    key: 'أ',
    marks: 1,
    explanation: 'الطالبُ مبتدأ مرفوع في أول الجملة الاسمية.',
  },
  {
    external_id: 'nahw-1-1-ex-2',
    type: 'true_false',
    text: 'الخبر يتبع المبتدأ في الرفع.',
    key: true,
    marks: 1,
  },
  {
    external_id: 'nahw-1-1-ex-3',
    type: 'fill_blank',
    text: '___ مرفوع، و___ مرفوع.',
    key: ['المبتدأ', 'الخبر'],
    marks: 2,
  },
  {
    external_id: 'nahw-1-1-ex-4',
    type: 'short_answer',
    text: 'أعرب كلمة «مجتهدٌ» في جملة «الطالبُ مجتهدٌ».',
    model_answer: 'خبر مرفوع وعلامة رفعه الضمة الظاهرة على آخره.',
    marks: 3,
    criteria: [
      {
        text: 'يذكر نوع الكلمة في الجملة.',
        marks: 1,
        required_points: ['خبر'],
      },
      {
        text: 'يذكر الإعراب وعلامته.',
        marks: 2,
        required_points: ['مرفوع', 'علامة رفعه الضمة'],
        partial_credit: 'يذكر الرفع دون العلامة.',
      },
    ],
  },
  {
    external_id: 'nahw-1-1-ex-5',
    type: 'essay',
    text: 'اكتب ثلاث جمل اسمية، وحدّد المبتدأ والخبر في كل جملة.',
    model_answer:
      'الجمل الثلاث مبتدؤها مرفوع وخبرها مرفوع، مثل: الطالبُ مجتهدٌ، والمدرسةُ قريبةٌ، والكتابُ مفيدٌ.',
    marks: 4,
    criteria: [
      {
        text: 'كتب ثلاث جمل اسمية صحيحة.',
        marks: 2,
        full_credit: 'ثلاث جمل اسمية مكتملة بلا أخطاء نحوية.',
        partial_credit: 'جملة أو جملتان صحيحتان.',
        zero_credit: 'لا توجد جملة اسمية صحيحة.',
      },
      {
        text: 'حدّد المبتدأ في كل جملة.',
        marks: 1,
        full_credit: 'حدّد المبتدأ في الجمل الثلاث.',
        partial_credit: 'حدّده في بعض الجمل فقط.',
        zero_credit: 'لم يحدّده.',
      },
      {
        text: 'حدّد الخبر في كل جملة.',
        marks: 1,
        full_credit: 'حدّد الخبر في الجمل الثلاث.',
        partial_credit: 'حدّده في بعض الجمل فقط.',
        zero_credit: 'لم يحدّده.',
      },
    ],
  },
];

const EXAMPLE_LIBRARY_EXERCISES_EN = csvTable(EXAMPLES_HEADERS, [
  {
    class_level: '1',
    academic_year: '2025/2026',
    subject: 'Biology',
    language: 'en',
    unit: 'Cell Biology',
    lesson: 'The Cell',
    external_id: 'bio-1-1',
    exercises_json: JSON.stringify(EXAMPLE_EXERCISES_EN),
  },
]);

const EXAMPLE_LIBRARY_EXERCISES_AR = csvTable(EXAMPLES_HEADERS, [
  {
    class_level: '1',
    academic_year: '2025/2026',
    subject: 'اللغة العربية',
    language: 'ar',
    unit: 'قواعد النحو',
    lesson: 'المبتدأ والخبر',
    external_id: 'nahw-1-1',
    exercises_json: JSON.stringify(EXAMPLE_EXERCISES_AR),
  },
]);

const EXERCISE_TYPES_CONTRACT_EN = `- mcq: exactly 4 unique options, and key is one letter from A to D (أ to د for Arabic options). marks defaults to 1.
- true_false: key is the JSON boolean true or false. marks defaults to 1.
- fill_blank: put one ___ (three or more underscores) in text per blank, in order. key is the list of expected answers (a single string is accepted for one blank). accepted_alternatives is optional: a list of strings for one blank, or a list of lists with one list per blank.
- short_answer: model_answer is required, plus 2 to 4 criteria. Each criterion carries text and marks, and may carry required_points (list of strings), acceptable_equivalents, partial_credit and misconceptions.
- essay: model_answer is required, plus 2 to 4 criteria. Each criterion carries text, marks and the three band descriptions full_credit, partial_credit and zero_credit.`;

const EXERCISE_TYPES_CONTRACT_AR = `- mcq: أربعة خيارات فريدة بالضبط، وkey حرف واحد من A إلى D (أ إلى د في الخيارات العربية). marks الافتراضية 1.
- true_false: key هي قيمة JSON المنطقية true أو false. marks الافتراضية 1.
- fill_blank: ضع لكل فراغ ___ (ثلاث شرطات سفلية أو أكثر) في text بالترتيب نفسه. key قائمة الإجابات المتوقعة (ويُقبل نص واحد لفراغ واحد). accepted_alternatives اختيارية: قائمة نصوص لفراغ واحد، أو قائمة قوائم بعدد الفراغات.
- short_answer: model_answer إلزامي، مع 2 إلى 4 معايير. كل معيار يحمل text وmarks، ويمكن أن يحمل required_points (قائمة نصوص) وacceptable_equivalents وpartial_credit وmisconceptions.
- essay: model_answer إلزامي، مع 2 إلى 4 معايير. كل معيار يحمل text وmarks والأوصاف الثلاثة full_credit وpartial_credit وzero_credit.`;

const LIBRARY_EXERCISES_EN_PROMPT = `You are helping me add the textbook exercises («التدريبات») of one lesson to the Mothakira school library. I will paste the lesson text and its exercises at the end; convert them into one import-ready library_exercises.csv and follow this contract exactly.

Output rules
- Output only library_exercises.csv in a single code block preceded by its file name.
- UTF-8, LF line endings, comma-separated fields.
- Quote any field containing a comma, a double quote or a newline, and double inner quotes (""). Always quote exercises_json and double every inner quote.
- One row per lesson. exercises_json is one JSON array holding that lesson's whole exercise set.
- Keep the exercise wording and numbering verbatim from the textbook; never summarise, reword, invent an exercise or invent an answer.
- When the textbook print does not give the answer, leave that exercise out instead of guessing, and say which ones you skipped in one short line after the file.
- Do not upload a private textbook to a third-party service; work only from the text I paste here.
- Do not add columns beyond those listed.

Columns
Required: ${LIBRARY_EXERCISE_COLUMNS}
- class_level: exactly 1, 2 or 3.
- academic_year, subject, language and unit must match the lesson as it already exists in the subject library.
- lesson: the lesson title as stored.
- external_id: the lesson's stable id (for example bio-1-1). Always supply it: it is how the row finds its lesson. A row that matches no lesson is rejected, because an exercises row never creates a lesson.
- exercises_json: the JSON array described below. Leave the cell empty to keep the stored exercises untouched, and use the literal [] to delete every exercise of that lesson.

Updating a lesson's exercises without touching its text
- This file updates exercises only. Never add content or parts_json columns: the lesson text stays exactly as it is.
- The array is authoritative for the lesson: exercises you leave out are deleted, so always send the complete set for every lesson you touch.
- An exercise with an external_id updates that exercise in place; one without it is matched by its order among the lesson's other id-less exercises.
- Rows missing from the file are never deleted.
- Preview the file first, then apply with the preview token; any edit to the file invalidates the token.

Each object inside exercises_json
1. external_id: a stable ASCII id unique inside the lesson, under 160 characters. Always supply it so a re-import updates the same exercise.
2. type: one of mcq, true_false, fill_blank, short_answer, essay.
3. text: the question as printed, at most 10,000 characters.
4. stimulus_text: optional shared passage or instruction shown above the question, at most 20,000 characters.
5. marks: 0.5 to 100 in 0.5 steps.
6. key, options, accepted_alternatives, criteria and model_answer depend on the type:
${EXERCISE_TYPES_CONTRACT_EN}
7. explanation: optional short answer explanation shown after marking, at most 5,000 characters.
8. part_id: optional; only when the lesson is structured and the exercise belongs to a part whose id you were given. Omit it otherwise.
9. Omit key_status entirely. New exercises are stored as draft so the owner can review every key before students see it; an explicit key_status would overwrite that review state.

Rules and limits
- A [[fig:key]] token for a drawing that already exists in this subject may appear in text, stimulus_text, model_answer or explanation; never invent a key.
- A rubric has 2 to 4 criteria, and its marks must add up to the exercise marks exactly.
- Criterion text is at most 1,000 characters; each band description at most 600.
- fill_blank allows at most 10 blanks and at most 20 accepted alternatives per blank.
- Never put options, a key, criteria or a model answer on a type that does not take them.
- Object keys are exactly the names above: external_id, type, text, stimulus_text, options, key, accepted_alternatives, marks, criteria, model_answer, explanation, part_id. No other keys.

Before output, silently check:
- Every row identifies an existing lesson and its exercises_json is valid JSON.
- Exercise external_id values are unique inside the row.
- Every mcq has exactly 4 options and a key letter A–D; every true_false key is true or false.
- Every fill_blank has one ___ per key entry, and every open question has a model answer and a rubric summing to its marks.
- The array is complete for the lesson, including exercises that did not change.

A small, fully valid example (one exercises-only row for the lesson bio-1-1):
library_exercises.csv
${EXAMPLE_LIBRARY_EXERCISES_EN}

Lesson text and exercises:
<<< Paste the lesson text and the textbook exercises here, with their answers if the book provides them. Mention the lesson's external_id or its subject, unit and title. >>>`;

const LIBRARY_EXERCISES_AR_PROMPT = `أنت تساعدني في إضافة تدريبات الكتاب المقرر لدرس واحد إلى مكتبة المواد في منصة «مذكرة». سألصق في النهاية نص الدرس وتدريباته؛ حوّلها إلى ملف library_exercises.csv واحد جاهز للاستيراد، والتزم بالعقد التالي حرفياً.

قواعد الإخراج
- أخرج library_exercises.csv فقط في كتلة كود واحدة يسبقها اسم الملف.
- ترميز UTF-8، فواصل أسطر LF، وفاصل الحقول فاصلة.
- غلّف أي حقل يحتوي فاصلة أو علامة تنصيص أو سطراً جديداً بعلامتي تنصيص مزدوجة، وضاعف علامة التنصيص الداخلية (""). عمود exercises_json يُغلَّف دائماً وتُضاعف كل علامة تنصيص داخله.
- صف واحد لكل درس، وexercises_json مصفوفة JSON واحدة تحمل مجموعة تدريبات ذلك الدرس كاملة.
- حافظ على نص التدريبات وترقيمها كما في الكتاب دون تلخيص أو إعادة صياغة، ولا تخترع تدريباً ولا إجابة.
- إذا لم يعطِ الكتاب الإجابة فاترك ذلك التدريب خارج الملف بدل التخمين، واذكر في سطر واحد بعد الملف ما تركته.
- لا ترفع كتاباً دراسياً خاصاً إلى خدمة خارجية؛ اعمل من النص الذي ألصقه هنا فقط.
- لا تضف أعمدة غير مذكورة.

الأعمدة
الإلزامية: ${LIBRARY_EXERCISE_COLUMNS}
- class_level: واحد من 1 أو 2 أو 3 فقط.
- academic_year وsubject وlanguage وunit يجب أن تطابق الدرس كما هو مخزَّن في مكتبة المادة.
- lesson: عنوان الدرس كما هو مخزَّن.
- external_id: معرّف الدرس الثابت (مثل bio-1-1). زوّده دائماً، فهو الطريق الذي يجد به الصف درسه. والصف الذي لا يطابق درساً موجوداً يُرفض، لأن صف التدريبات لا ينشئ درساً.
- exercises_json: المصفوفة الموصوفة أدناه. الخلية الفارغة تحافظ على التدريبات المخزنة، و[] الصريحة تحذف كل تدريبات الدرس.

تحديث تدريبات الدرس دون المساس بنصه
- هذا الملف يحدّث التدريبات فقط. لا تضف عمودي content أو parts_json أبداً: نص الدرس يبقى كما هو تماماً.
- المصفوفة مرجعية للدرس: أي تدريب تغفله يُحذف، فأرسل المجموعة كاملة لكل درس تلمسه.
- التدريب الذي يحمل external_id يُحدَّث في مكانه، والذي بلا معرّف يُطابق بترتيبه بين التدريبات بلا معرّف في الدرس نفسه.
- الصفوف غير الموجودة في الملف لا تُحذف.
- استعرض الملف أولاً ثم طبّق بمفتاح المعاينة؛ أي تعديل على الملف يُبطل المفتاح.

كل كائن داخل exercises_json
1. external_id: معرّف ثابت بالإنجليزية فريد داخل الدرس، أقل من 160 حرفاً. زوّده دائماً لتُحدَّث إعادة الاستيراد التدريب نفسه.
2. type: أحد mcq أو true_false أو fill_blank أو short_answer أو essay.
3. text: نص السؤال كما هو مطبوع، بحد أقصى 10000 حرف.
4. stimulus_text: مقطع أو تعليمات مشتركة تظهر أعلى السؤال، اختياري، بحد أقصى 20000 حرف.
5. marks: من 0.5 إلى 100 بمضاعفات 0.5.
6. key وoptions وaccepted_alternatives وcriteria وmodel_answer حسب النوع:
${EXERCISE_TYPES_CONTRACT_AR}
7. explanation: شرح مختصر يظهر بعد التصحيح، اختياري، بحد أقصى 5000 حرف.
8. part_id: اختياري، وفقط إذا كان الدرس منظماً والتدريب يخص جزءاً أعطيتك معرّفه؛ وإلا احذفه.
9. احذف key_status كلياً. التدريبات الجديدة تُخزَّن مسودة ليراجع المالك كل مفتاح قبل أن يراه الطلاب؛ وأي قيمة صريحة ستمحو حالة المراجعة هذه.

القواعد والحدود
- يجوز في text وstimulus_text وmodel_answer وexplanation توكن [[fig:key]] لرسم موجود مسبقاً في المادة؛ ولا تخترع مفتاحاً.
- للمعايير من 2 إلى 4 معايير، ومجموع marks لها يساوي marks التدريب بالضبط.
- نص المعيار بحد أقصى 1000 حرف، وكل وصف باند بحد أقصى 600 حرف.
- fill_blank بحد أقصى 10 فراغات، و20 بديلاً لكل فراغ.
- لا تضع options أو key أو criteria أو model_answer في نوع لا يقبلها.
- أسماء المفاتيح هي المذكورة أعلاه بالضبط: external_id, type, text, stimulus_text, options, key, accepted_alternatives, marks, criteria, model_answer, explanation, part_id. ولا مفاتيح أخرى.

قبل الإخراج تحقق بصمت من:
- كل صف يشير إلى درس موجود وexercises_json فيه JSON صالح.
- معرّفات التدريبات فريدة داخل الصف.
- كل mcq فيه 4 خيارات بالضبط ومفتاح بحرف من A إلى D، وكل true_false مفتاحه true أو false.
- كل fill_blank فيه ___ بعدد أجزاء المفتاح، وكل سؤال مفتوح له إجابة نموذجية ومعايير مجموعها يساوي درجته.
- المصفوفة كاملة للدرس، بما فيها التدريبات التي لم تتغير.

مثال مصغر صحيح بالكامل (صف تدريبات فقط لدرس «المبتدأ والخبر»):
library_exercises.csv
${EXAMPLE_LIBRARY_EXERCISES_AR}

نص الدرس وتدريباته:
<<< الصق هنا نص الدرس وتدريبات الكتاب مع إجاباتها إن وردت. اذكر معرّف الدرس أو المادة والوحدة والعنوان. >>>`;

export function buildLibraryExercisesPrompt(language) {
  return language === 'ar' ? LIBRARY_EXERCISES_AR_PROMPT : LIBRARY_EXERCISES_EN_PROMPT;
}

export const LIBRARY_EXERCISES_SAMPLE = EXAMPLE_LIBRARY_EXERCISES_EN;

export function buildLibraryCardsPrompt(language) {
  return language === 'ar' ? LIBRARY_CARDS_AR_PROMPT : LIBRARY_CARDS_EN_PROMPT;
}

export function buildImportPrompt(language) {
  return language === 'en' ? EN_PROMPT : AR_PROMPT;
}

export async function copyText(text) {
  try {
    if (navigator.clipboard?.writeText) {
      await navigator.clipboard.writeText(text);
      return true;
    }
  } catch {
    /* fall through to the selection-based copy */
  }
  const area = document.createElement('textarea');
  area.value = text;
  area.setAttribute('readonly', '');
  area.style.position = 'fixed';
  area.style.top = '-1000px';
  document.body.appendChild(area);
  area.select();
  try {
    return document.execCommand('copy');
  } catch {
    return false;
  } finally {
    document.body.removeChild(area);
  }
}
