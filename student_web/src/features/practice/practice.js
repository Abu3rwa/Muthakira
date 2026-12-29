import { api } from '../../core/api.js';

export const startAttempt = async (examId) => (await api.post('/practice/attempts', { examId })).attempt;
