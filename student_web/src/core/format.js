import { isolateLtr } from './bidi.js';
import { toArabicIndicDigits, toWesternDigits } from './digits.js';

const KHARTOUM = 'Africa/Khartoum';

/** Numbers, money, marks and Khartoum dates, matching the Flutter `Formatters`. */
export function createFormatters({ locale = 'ar', digits = 'arabic' } = {}) {
  const arabic = locale === 'ar';
  const shape = (text) => (digits === 'arabic' ? toArabicIndicDigits(text).replaceAll(',', '\u066C') : toWesternDigits(text));
  const integer = (value) => shape(new Intl.NumberFormat('en-US', { maximumFractionDigits: 0 }).format(value));
  const decimal = (value, maxFraction = 2) =>
    shape(new Intl.NumberFormat('en-US', { maximumFractionDigits: maxFraction, useGrouping: false }).format(value));
  const parse = (value) => {
    if (value === null || value === undefined || value === '') return null;
    const date = value instanceof Date ? value : new Date(value);
    return Number.isNaN(date.getTime()) ? null : date;
  };
  const dateLocale = arabic ? 'ar-EG-u-nu-latn' : 'en-GB';
  const dated = (value, options) => {
    const date = parse(value);
    return date ? shape(new Intl.DateTimeFormat(dateLocale, { timeZone: KHARTOUM, ...options }).format(date)) : '—';
  };
  const time = (value) => dated(value, { hour: '2-digit', minute: '2-digit', hourCycle: 'h23' });
  const date = (value) => dated(value, { day: 'numeric', month: 'short', year: 'numeric' });
  return {
    locale,
    shape,
    integer,
    decimal,
    marks: (value) => (Number.isInteger(Number(value)) ? integer(Number(value)) : decimal(Number(value))),
    sdg: (amount) => isolateLtr(`${integer(amount)} ${arabic ? 'جنيه' : 'SDG'}`),
    percentage: (value) => `${integer(Math.round(value))}%`,
    textScale: (scale) => `${integer(Math.round(scale * 100))}%`,
    time,
    date,
    dateTime: (value) => (parse(value) ? `${date(value)}${arabic ? '، ' : ', '}${time(value)}` : '—'),
  };
}
