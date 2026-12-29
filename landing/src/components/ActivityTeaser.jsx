import { useEffect, useState } from 'react';
import { content } from '../content/ar';
import { SectionHeading } from './ui/SectionHeading';
import { Reveal } from './ui/Reveal';
import { Button } from './ui/Button';
import { Icon } from './ui/Icon';
import { activityRequest } from '../activities/api';

export function ActivityTeaser() {
  const [state, setState] = useState('loading');
  useEffect(() => {
    const controller = new AbortController();
    activityRequest('/capabilities', { signal: controller.signal })
      .then((result) => { if (!controller.signal.aborted) setState(result.enabled ? 'enabled' : 'disabled'); })
      .catch(() => { if (!controller.signal.aborted) setState('error'); });
    return () => controller.abort();
  }, []);

  return (
    <section className="section" id="activity" aria-labelledby="activity-title">
      <div className="container">
        <SectionHeading id="activity-title" title={content.activity.title} subtitle={content.activity.subtitle} />
        <Reveal>
          <div className="card" style={{ maxWidth: 720, marginInline: 'auto', padding: 'clamp(22px, 4vw, 36px)', textAlign: 'center' }}>
            <Icon name="activity" size={44} style={{ color: 'var(--primary)' }} />
            <h3 style={{ marginBlock: '12px 10px' }}>اختر نشاطًا وجرّبه بنفسك</h3>
            <p style={{ color: 'var(--text-muted)', marginBlockEnd: 20 }}>تجربة واحدة دون حساب لجميع الأنشطة عبر الموقع. بعدها حمّل التطبيق وأنشئ حسابًا للمتابعة، حتى للأنشطة المجانية.</p>
            {state === 'enabled' ? <Button href="/activities">تصفح الأنشطة<Icon name="arrow" size={18} /></Button>
              : <><Button variant="ghost" disabled>{state === 'loading' ? 'جارٍ التحقق من إتاحة التجربة…' : 'التجربة عبر الموقع غير متاحة حاليًا'}</Button><p style={{ marginBlockStart: 12, fontSize: '.85rem', color: 'var(--text-muted)' }}>{state === 'error' ? 'تعذّر التحقق من الاتصال. ' : ''}<a href={content.download.apkUrl} style={{ textDecoration: 'underline' }}>تابع الأنشطة في تطبيق باكر</a></p></>}
          </div>
        </Reveal>
      </div>
    </section>
  );
}
