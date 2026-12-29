export const CAPABILITIES = {
  owner: [
    'payments.read',
    'payments.review',
    'users.read',
    'users.write',
    'credits.write',
    'exams.read',
    'exams.write',
    'exams.import',
    'exams.block',
    'exams.delete',
    'exams.config',
    'library.read',
    'library.write',
    'library.delete',
    'topics.read',
    'topics.write',
    'packages.read',
    'packages.write',
    'settings.read',
    'settings.write',
    'audit.read',
    'reports.read',
    'reports.write',
    'ai.read',
    'ai.write',
    'teachers.read',
    'teachers.manage',
    'reviews.read',
    'reviews.review',
    'reviews.manage',
  ],
  payment_reviewer: ['payments.read', 'payments.review'],
  content_editor: [
    'exams.read',
    'exams.write',
    'exams.import',
    'library.read',
    'library.write',
    'topics.read',
    'topics.write',
    'audit.read',
    'reports.read',
    'reports.write',
    'ai.read',
    'reviews.read',
  ],
  // Teachers only see the review queue. Everything else in the dashboard is
  // closed to them by both the API roles and these capabilities.
  teacher: ['reviews.review'],
};

export const can = (role, capability) => (CAPABILITIES[role] ?? []).includes(capability);

export const landingFor = (role) => {
  if (role === 'teacher') return '/reviews';
  return can(role, 'payments.read') ? '/payments' : '/exams';
};

export const NAV_ITEMS = [
  { to: '/payments', capability: 'payments.read', icon: 'wallet', key: 'nav.payments' },
  { to: '/users', capability: 'users.read', icon: 'users', key: 'nav.users' },
  { to: '/teachers', capability: 'reviews.manage', icon: 'users', key: 'nav.teachers' },
  { to: '/exams', capability: 'exams.read', icon: 'paper', key: 'nav.exams' },
  { to: '/exams/import', capability: 'exams.import', icon: 'upload', key: 'nav.import' },
  { to: '/library', capability: 'library.read', icon: 'paper', key: 'nav.library' },
  { to: '/activities', capability: 'library.read', icon: 'map', key: 'nav.activities' },
  { to: '/reviews', capability: 'reviews.review', icon: 'eye', key: 'nav.reviews' },
  { to: '/reports', capability: 'reports.read', icon: 'flag', key: 'nav.reports' },
  { to: '/ai', capability: 'ai.read', icon: 'spark', key: 'nav.ai' },
  { to: '/topics', capability: 'topics.read', icon: 'tag', key: 'nav.topics' },
  { to: '/packages', capability: 'packages.read', icon: 'box', key: 'nav.packages' },
  { to: '/settings', capability: 'settings.read', icon: 'sliders', key: 'nav.settings' },
  { to: '/audit', capability: 'audit.read', icon: 'history', key: 'nav.audit' },
];
