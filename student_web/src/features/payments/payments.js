import { api } from '../../core/api.js';
import { storage } from '../../core/storage.js';
import { session } from '../auth/session.js';

export const MAX_RECEIPT_BYTES = 8 * 1024 * 1024;
export const TARGET_RECEIPT_BYTES = 800 * 1024;
const OPEN = ['pending_payment', 'submitted', 'under_review', 'needs_info'];

export const isOpen = (status) => OPEN.includes(status);
export const isWaiting = (status) => status === 'submitted' || status === 'under_review';
export const canSubmit = (status) => ['pending_payment', 'needs_info', 'rejected'].includes(status);
export const canCancel = (status) => status === 'pending_payment';

/** Names come in both languages; an empty one falls back to the other. */
export function localName(name, locale) {
  if (typeof name === 'string') return name.trim();
  const [first, second] = locale === 'ar' ? [name?.ar, name?.en] : [name?.en, name?.ar];
  return (first ?? '').trim() || (second ?? '').trim();
}

const cacheKey = () => {
  const id = session.get().user?.id;
  return id ? `cache.${id}.payments` : null;
};

export const listPackages = async (options) => (await api.get('/packages', options)).items ?? [];
export const createRequest = async (packageId) => (await api.post('/payments/requests', { packageId })).request;
export const getRequest = (id, options) => api.get(`/payments/requests/${id}`, options);
export const cancelRequest = (id) => api.post(`/payments/requests/${id}/cancel`);
export const submitReceipt = (id, { reference, senderName, receiptId }) =>
  api.post(`/payments/requests/${id}/receipt`, { reference, ...(senderName ? { senderName } : {}), ...(receiptId ? { receiptId } : {}) });
export const receiptStatus = (id) => api.get(`/payments/receipts/${id}`);
export const receiptBlob = (id, options) => api.get(`/payments/receipts/${id}/file`, { as: 'blob', timeout: 90_000, ...options });

/** Offline, the student still sees the last known state of each request. */
export async function listRequests(options) {
  const key = cacheKey();
  try {
    const items = (await api.get('/payments/requests', options)).items ?? [];
    if (key) storage.setJson(key, items);
    return items;
  } catch (failure) {
    const saved = key && failure.isOffline ? storage.getJson(key, null) : null;
    if (saved) return saved;
    throw failure;
  }
}

export function uploadReceipt({ blob, name }) {
  const form = new FormData();
  form.append('file', blob, name);
  return api.post('/payments/receipts', form);
}

/* ------------------------------------------------------ preparing a receipt */

export class ReceiptProblem extends Error {
  constructor(textKey) { super(textKey); this.textKey = textKey; }
}

const TYPES = ['image/jpeg', 'image/png', 'image/webp', 'application/pdf'];
const starts = (bytes, ...signature) => signature.every((value, index) => bytes[index] === value);

async function contentTypeOf(file) {
  const declared = file.type === 'image/jpg' ? 'image/jpeg' : file.type;
  if (TYPES.includes(declared)) return declared;
  const bytes = new Uint8Array(await file.slice(0, 12).arrayBuffer());
  if (starts(bytes, 0xff, 0xd8, 0xff)) return 'image/jpeg';
  if (starts(bytes, 0x89, 0x50, 0x4e, 0x47)) return 'image/png';
  if (starts(bytes, 0x25, 0x50, 0x44, 0x46)) return 'application/pdf';
  if (starts(bytes, 0x52, 0x49, 0x46, 0x46) && bytes[8] === 0x57 && bytes[9] === 0x45) return 'image/webp';
  return null;
}

/** Redraws the picture smaller; its shorter side never drops below `bound`. */
async function shrink(file, bound, quality) {
  const image = await createImageBitmap(file);
  const scale = Math.max(1, Math.min(image.width / bound, image.height / bound));
  const canvas = document.createElement('canvas');
  canvas.width = Math.round(image.width / scale);
  canvas.height = Math.round(image.height / scale);
  const context = canvas.getContext('2d');
  // A see-through picture would turn black as a JPEG.
  context.fillStyle = '#fff';
  context.fillRect(0, 0, canvas.width, canvas.height);
  context.drawImage(image, 0, 0, canvas.width, canvas.height);
  image.close?.();
  return new Promise((done, fail) => { canvas.toBlob((blob) => (blob ? done(blob) : fail(new Error('no image'))), 'image/jpeg', quality / 100); });
}

/** Checks a receipt and makes a large photo small enough for a slow network. */
export async function prepareReceipt(file, { compress = shrink } = {}) {
  if (!file?.size) throw new ReceiptProblem('errorReceiptFileMissing');
  const type = await contentTypeOf(file);
  if (!type) throw new ReceiptProblem('receiptTypeInvalidLocal');
  let blob = file.type === type ? file : new Blob([file], { type });
  let name = file.name || 'receipt';
  let compressed = false;
  if (type !== 'application/pdf' && file.size > TARGET_RECEIPT_BYTES) {
    let quality = 85;
    let bound = 1600;
    let best = null;
    for (let attempt = 0; attempt < 6 && (best ?? file).size > TARGET_RECEIPT_BYTES; attempt += 1) {
      try { best = await compress(file, bound, quality); } catch { break; }
      quality = quality > 50 ? quality - 10 : 45;
      bound = Math.round(bound * 0.8);
    }
    if (best && best.size < file.size) {
      blob = best;
      compressed = true;
      name = `${name.replace(/\.[^.]*$/, '') || 'receipt'}.jpg`;
    }
  }
  if (blob.size > MAX_RECEIPT_BYTES) throw new ReceiptProblem('receiptTooLargeLocal');
  return { blob, name, type: compressed ? 'image/jpeg' : type, size: blob.size, compressed };
}

/** Waits while the server reads the uploaded picture; null means it did not finish. */
export async function readUploadedReceipt(id, { isCurrent, interval = 1200, maxPolls = 25 }) {
  for (let attempt = 0; attempt < maxPolls; attempt += 1) {
    await new Promise((done) => { setTimeout(done, interval); });
    if (!isCurrent()) return null;
    const receipt = await receiptStatus(id);
    if (!isCurrent()) return null;
    if (receipt.extraction_status !== 'pending') return receipt;
  }
  return null;
}

export function sizeLabel(bytes, digits = 0) {
  if (bytes >= 1024 * 1024) return `${(bytes / (1024 * 1024)).toFixed(digits)} MB`;
  return bytes >= 1024 ? `${Math.round(bytes / 1024)} KB` : `${bytes} B`;
}
