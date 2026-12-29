const ARABIC_DIGITS = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

export function toArabicDigits(value) {
  return String(value).replace(/[0-9]/g, (digit) => ARABIC_DIGITS[Number(digit)]);
}

export function pad2(value) {
  return String(value).padStart(2, '0');
}

export function formatSdg(value) {
  const grouped = String(Math.round(value)).replace(/\B(?=(\d{3})+(?!\d))/g, '٬');
  return `${toArabicDigits(grouped)} ج.س`;
}

export function formatClock(totalSeconds) {
  const seconds = Math.max(0, Math.floor(totalSeconds));
  const hours = Math.floor(seconds / 3600);
  const minutes = Math.floor((seconds % 3600) / 60);
  const rest = seconds % 60;
  return toArabicDigits(`${pad2(hours)}:${pad2(minutes)}:${pad2(rest)}`);
}
