/** Class and stream as the student reads them. A profile keeps `secondary_3`, a subject only `3`. */
const CLASSES = { secondary_1: 'secondary1', secondary_2: 'secondary2', secondary_3: 'secondary3', 1: 'secondary1', 2: 'secondary2', 3: 'secondary3' };
export const classLabel = (t, value) => (CLASSES[value] ? t(CLASSES[value]) : value || null);
export const streamLabel = (t, value) => ({ science: t('streamScience'), literary: t('streamLiterary') })[value] ?? (value || null);
