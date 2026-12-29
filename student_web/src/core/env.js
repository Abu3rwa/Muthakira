/** Build-time configuration, the web twin of the Flutter app's `Env`. */
export const env = {
  apiBase: (import.meta.env.VITE_API_BASE ?? '/api/v1').replace(/\/+$/, ''),
  fakeApi: import.meta.env.VITE_FAKE_API === '1',
  appVersion: import.meta.env.VITE_APP_VERSION ?? '1.0.0',
};

export const appInfo = {
  supportPhone: import.meta.env.VITE_SUPPORT_PHONE ?? '+249900000000',
  supportWhatsApp: import.meta.env.VITE_SUPPORT_WHATSAPP ?? '249900000000',
  privacyUrl: 'https://mothakira.sd/privacy',
};
