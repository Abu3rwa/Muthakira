const page = (title, body) => `<!doctype html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>${title}</title>
<style>body{font-family:sans-serif;margin:0;padding:24px;background:#f7f4ed;color:#203e43;text-align:center}button{font:inherit;margin:6px;padding:14px 22px;border-radius:12px;border:1px solid #d8ddd4;background:#fbf9f3}button.ok{background:#eaf0e9;color:#2f7d5b}#score{font-size:20px;margin-top:16px}</style></head><body>${body}</body></html>`;

/** Behaves like the real ones: keeps stars in localStorage and reports answers. */
const quiz = page('عواصم الولايات', `<h1>عواصم الولايات</h1><p>ما عاصمة ولاية كسلا؟</p>
<div><button data-a="1">كسلا</button><button>بورتسودان</button><button>الأبيض</button></div><p id="score"></p><button id="end">إنهاء</button>
<script>var stars=Number(localStorage.getItem('demo.stars')||0),tries=0;function draw(){document.getElementById('score').textContent='النجوم: '+stars}
document.querySelectorAll('div button').forEach(function(b){b.onclick=function(){tries++;var ok=!!b.dataset.a;if(ok){b.className='ok';stars++;localStorage.setItem('demo.stars',stars);draw()}
if(window.BakirActivity)BakirActivity.report({id:'q1',status:ok?'correct':'incorrect',attempts:tries})}});
document.getElementById('end').onclick=function(){BakirActivity.complete()};draw()</script>`);

const make = (id, title, extra = {}) => ({
  id, title, language: 'ar', kind: 'matching', difficulty: 'medium', minutes: 12,
  instructions: 'اقرأ السؤال ثم اختر الإجابة الصحيحة. يمكنك المحاولة أكثر من مرة.',
  objectives: ['التعرّف على عواصم الولايات', 'ربط كل ولاية بموقعها على الخريطة'],
  subject: { id: 'geo', name: 'الجغرافيا' }, access_mode: 'free', price_credits: 0, duration_days: null, preview_available: true, html: quiz, ...extra,
});

export const fakeActivities = () => [
  make('a1', 'عواصم الولايات السودانية', { kind: 'map' }),
  make('a2', 'الثورة المهدية: دروس وألعاب', { subject: { id: 'his', name: 'التاريخ' }, minutes: 60 }),
  make('a3', 'Things Fall Apart: Chapter 1', {
    language: 'en', subject: { id: 'eng', name: 'English Literature' }, instructions: 'Read the story, then play the games.',
    objectives: ['Retell the chapter in your own words'], minutes: 25,
  }),
  make('a4', 'تجربة الكثافة', { kind: 'experiment', subject: null, minutes: 8, difficulty: 'easy' }),
  make('a5', 'خرائط الشهادة: السودان والعالم', { kind: 'map', access_mode: 'paid', price_credits: 15, duration_days: 30, difficulty: 'hard', minutes: 40 }),
];
