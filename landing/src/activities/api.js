const baseUrl = (import.meta.env?.VITE_API_BASE || (import.meta.env?.DEV ? '/api/v1' : 'https://muthakira-server.onrender.com/api/v1')).replace(/\/$/, '');

export class ActivityError extends Error {
  constructor(code, status = 0) {
    super(code);
    this.code = code;
    this.status = status;
  }
}

export async function activityRequest(path, { body, token, signal, keepalive = false } = {}) {
  const controller = new AbortController();
  const cancel = () => controller.abort();
  if (signal?.aborted) cancel();
  signal?.addEventListener('abort', cancel, { once: true });
  const timeout = setTimeout(cancel, 20000);
  try {
    const response = await fetch(`${baseUrl}/public/activities${path}`, {
      method: body === undefined ? 'GET' : 'POST',
      credentials: 'omit',
      cache: 'no-store',
      signal: controller.signal,
      keepalive,
      headers: {
        Accept: 'application/json',
        ...(body !== undefined ? { 'Content-Type': 'application/json' } : {}),
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
      },
      ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
    });
    let data;
    try {
      data = await response.json();
    } catch {
      throw new ActivityError('WEB_ACTIVITY_RESPONSE_INVALID', response.status);
    }
    if (!response.ok) throw new ActivityError(data.error?.code || 'WEB_ACTIVITY_REQUEST_FAILED', response.status);
    return data;
  } catch (error) {
    if (error instanceof ActivityError) throw error;
    throw new ActivityError(controller.signal.aborted ? 'WEB_ACTIVITY_TIMEOUT' : 'WEB_ACTIVITY_NETWORK');
  } finally {
    clearTimeout(timeout);
    signal?.removeEventListener('abort', cancel);
  }
}

const messages = {
  WEB_ACTIVITIES_DISABLED: 'الأنشطة عبر الموقع متوقفة حاليًا. يمكنك متابعتها داخل تطبيق باكر.',
  WEB_ACTIVITY_TRIAL_USED: 'لقد استُخدمت التجربة المتاحة لهذا المتصفح. حمّل التطبيق وأنشئ حسابًا للمتابعة.',
  WEB_ACTIVITY_TRIAL_EXPIRED: 'انتهت مدة التجربة. يمكنك متابعة الأنشطة داخل التطبيق.',
  WEB_ACTIVITY_NOT_AVAILABLE: 'لم تعد تجربة هذا النشاط متاحة عبر الموقع. يمكنك اختيار نشاط آخر قبل بدء تجربتك.',
  WEB_ACTIVITY_VISITOR_REQUIRED: 'تعذّر التحقق من هذا المتصفح. تأكد من السماح بحفظ بيانات الموقع.',
  WEB_ACTIVITY_PLAY_MISMATCH: 'تجربتك مرتبطة بجلسة أخرى. لا يمكن تشغيل أكثر من نشاط.',
  WEB_ACTIVITY_STORAGE: 'يلزم متصفح حديث يسمح بحفظ بيانات الموقع لتشغيل التجربة. يمكنك تصفح الأنشطة أو تحميل التطبيق.',
  WEB_ACTIVITY_TIMEOUT: 'استغرق الاتصال وقتًا أطول من المتوقع. تحقق من اتصالك ثم أعد المحاولة.',
  WEB_ACTIVITY_NETWORK: 'تعذّر الاتصال بالخادم. تحقق من اتصالك ثم أعد المحاولة.',
  WEB_ACTIVITY_RESPONSE_INVALID: 'تعذّر قراءة استجابة الخادم. أعد المحاولة بعد قليل.',
  RATE_LIMITED: 'طلبات كثيرة خلال وقت قصير. انتظر قليلًا ثم أعد المحاولة.',
};

export function activityErrorText(error) {
  return messages[error?.code] || 'تعذّر إتمام الطلب. أعد المحاولة بعد قليل.';
}
