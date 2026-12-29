import { api } from '../../core/api.js';
import { storage } from '../../core/storage.js';
import { cacheKey } from '../exams/exams.js';
import { MAX_RECEIPT_BYTES, ReceiptProblem, prepareReceipt } from '../payments/payments.js';

export const MIN_TEXT = 100;
export const COUNTS = [5, 6, 7, 8, 9, 10];

/* ---------------------------------------------------------------- materials */

export const listMaterials = async (options) => (await api.get('/ai/materials', options)).items ?? [];
export const addText = (meta, text) => api.post('/ai/materials/text', { ...meta, text });
export function addFile(meta, { blob, name }) {
  const form = new FormData();
  for (const [key, value] of Object.entries(meta)) form.append(key, value);
  form.append('file', blob, name);
  return api.post('/ai/materials', form);
}

export const isPasted = (material) => !material.original_name || material.original_name === 'pasted-text';
export const materialName = (material) => (isPasted(material) ? material.subject : material.original_name.trim() || material.subject);

/** A profile says `secondary_3`; a material is filed under plain `3`. */
export const gradeOf = (classLevel) => String(classLevel ?? '').match(/^secondary_([123])$/)?.[1] ?? null;

export class MaterialProblem extends Error {
  constructor(textKey) { super(textKey); this.textKey = textKey; }
}

export async function prepareTextFile(file) {
  if (!file?.size) throw new MaterialProblem('errorMaterialFileMissing');
  if (file.size > MAX_RECEIPT_BYTES) throw new MaterialProblem('errorMaterialTooLarge');
  if ((await file.text()).trim().length < MIN_TEXT) throw new MaterialProblem('materialTooShort');
  // Phones often give a .md file no type at all, and the server goes by type.
  const type = /\.md$/i.test(file.name) ? 'text/markdown' : 'text/plain';
  return { blob: new Blob([file], { type }), name: file.name, size: file.size };
}

export async function preparePhoto(file) {
  try {
    const ready = await prepareReceipt(file);
    if (!['image/jpeg', 'image/png'].includes(ready.type)) throw new MaterialProblem('errorMaterialTypeNotAllowed');
    return { blob: ready.blob, name: ready.name, size: ready.size };
  } catch (error) {
    if (!(error instanceof ReceiptProblem)) throw error;
    throw new MaterialProblem({ errorReceiptFileMissing: 'errorMaterialFileMissing', receiptTooLargeLocal: 'errorMaterialTooLarge' }[error.textKey] ?? 'errorMaterialTypeNotAllowed');
  }
}

/* ------------------------------------------------------- making questions */

/** Price and switch of the question maker, straight from the server. */
export const generationOffer = async (options) => (await api.get('/ai/study-capabilities', options)).tools?.generation ?? { enabled: false };

const STATUS = { pending: 'working', running: 'working', succeeded: 'ready', failed: 'failed' };
const fromOperation = (operation) => ({
  id: operation.operation_id, status: STATUS[operation.status] ?? 'unknown', examId: operation.result?.exam_id ?? null, subject: operation.result?.subject ?? null,
  classLevel: operation.result?.class_level ?? null, count: operation.result?.question_count ?? null, charged: operation.credits_charged ?? 0, errorCode: operation.error_code, createdAt: operation.created_at,
});
const fromJob = (job) => ({
  id: job.id, materialId: job.material_id, status: ['review', 'ready', 'failed', 'rejected'].includes(job.status) ? job.status : 'unknown', examId: job.exam_id, subject: job.subject,
  classLevel: job.class_level, count: job.count, charged: job.credits_charged ?? 0, errorCode: job.error_code, createdAt: job.created_at,
});

const runningKey = (materialId) => cacheKey(`generation.${materialId}`);
const remembered = (materialId) => (runningKey(materialId) ? storage.get(runningKey(materialId)) : null);
const byKey = async (key, options) => fromOperation(await api.get(`/ai/operations/by-key/${key}`, { ...options, query: { feature: 'generation' } }));

/**
 * One paid request. Its key is saved before it is sent, so a lost reply is
 * looked up and never paid for twice.
 */
export async function generate(materialId, count) {
  const slot = runningKey(materialId);
  const key = crypto.randomUUID();
  if (slot) storage.set(slot, key);
  try {
    return fromOperation(await api.post('/ai/generations', { materialId, count, operationKey: key }));
  } catch (failure) {
    if (failure.isOffline) {
      const found = await byKey(key).catch(() => null);
      if (found) return found;
    } else if (slot) storage.remove(slot);
    throw failure;
  }
}

/** Work under way is an operation; finished sets are also kept as jobs. */
export async function getGeneration(id, options) {
  try {
    return fromOperation(await api.get(`/ai/operations/${id}`, options));
  } catch (failure) {
    if (failure.status !== 404) throw failure;
    return fromJob(await api.get(`/ai/generations/${id}`, options));
  }
}

const newest = (a, b) => (!a || new Date(b.createdAt) > new Date(a.createdAt) ? b : a);

/** Each material with the latest thing made, or being made, from it. */
export async function loadMaterials({ signal } = {}) {
  const [materials, jobs] = await Promise.all([listMaterials({ signal }), api.get('/ai/generations', { signal })]);
  return Promise.all(materials.map(async (material) => {
    let latest = null;
    for (const job of (jobs.items ?? []).map(fromJob)) if (job.materialId === material.id) latest = newest(latest, job);
    const key = remembered(material.id);
    if (key) {
      const operation = await byKey(key, { signal }).catch((failure) => {
        if (failure.status === 404) storage.remove(runningKey(material.id));
        return null;
      });
      if (operation && operation.status !== 'ready') latest = newest(latest, operation);
      if (operation?.status === 'ready') storage.remove(runningKey(material.id));
    }
    return { material, job: latest };
  }));
}
