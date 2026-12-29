import { createAsyncThunk, createSlice } from '@reduxjs/toolkit';
import { api } from '../../lib/api.js';
import { addListCases, initialDetailState, initialListState, mergeQuery, patchItem, reject } from '../listState.js';

export const fetchExams = createAsyncThunk('exams/list', async (arg = {}, { getState, rejectWithValue }) => {
  try {
    return await api.get('/admin/exams', mergeQuery(getState().exams, arg));
  } catch (error) {
    return rejectWithValue(reject(error));
  }
});

export const fetchExam = createAsyncThunk('exams/detail', async (id, { rejectWithValue }) => {
  try {
    return await api.get(`/admin/exams/${id}`);
  } catch (error) {
    return rejectWithValue(reject(error));
  }
});

export const dryRunImport = createAsyncThunk('exams/dryRun', async (files, { rejectWithValue }) => {
  try {
    const result = await api.post('/admin/exams/import', { ...files, dryRun: true });
    return {
      ok: true,
      errors: [],
      warnings: result.warnings ?? [],
      exams: result.exams ?? [],
      figures: result.figures ?? [],
    };
  } catch (error) {
    if (error.code === 'EXAM_IMPORT_INVALID') {
      return {
        ok: false,
        errors: error.details?.errors ?? [],
        warnings: error.details?.warnings ?? [],
        exams: [],
        figures: [],
      };
    }
    return rejectWithValue(reject(error));
  }
});

export const applyImport = createAsyncThunk('exams/apply', async (files, { rejectWithValue }) => {
  try {
    const result = await api.post('/admin/exams/import', { ...files, dryRun: false });
    return {
      ok: true,
      errors: [],
      warnings: result.warnings ?? [],
      exams: result.exams ?? [],
      figures: result.figures ?? [],
    };
  } catch (error) {
    if (error.code === 'EXAM_IMPORT_INVALID') {
      return { ok: false, errors: error.details?.errors ?? [], warnings: error.details?.warnings ?? [], exams: [], figures: [] };
    }
    return rejectWithValue(reject(error));
  }
});

const mutation = (name, fn) =>
  createAsyncThunk(`exams/${name}`, async ({ id, ...body }, { rejectWithValue }) => {
    try {
      return await fn(id, body);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  });

export const publishExam = mutation('publish', (id) => api.post(`/admin/exams/${id}/publish`));
export const unpublishExam = mutation('unpublish', (id) => api.post(`/admin/exams/${id}/unpublish`));
export const blockExam = mutation('block', (id, body) => api.post(`/admin/exams/${id}/block`, body));
export const unblockExam = mutation('unblock', (id) => api.post(`/admin/exams/${id}/unblock`));
export const archiveExam = mutation('archive', (id) => api.post(`/admin/exams/${id}/archive`));
export const unarchiveExam = mutation('unarchive', (id) => api.post(`/admin/exams/${id}/unarchive`));
export const configExam = mutation('config', (id, body) => api.patch(`/admin/exams/${id}/config`, body));

export const deleteExam = createAsyncThunk('exams/delete', async (id, { rejectWithValue }) => {
  try {
    return await api.delete(`/admin/exams/${id}`);
  } catch (error) {
    return rejectWithValue(reject(error));
  }
});

export const updateQuestion = createAsyncThunk(
  'exams/updateQuestion',
  async ({ id, questionId, ...body }, { rejectWithValue }) => {
    try {
      return await api.patch(`/admin/exams/${id}/questions/${questionId}`, body);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

const emptyImport = {
  phase: 'idle',
  ok: null,
  errors: [],
  warnings: [],
  exams: [],
  figures: [],
  error: null,
};

const examsSlice = createSlice({
  name: 'exams',
  initialState: {
    ...initialListState({ status: '', language: '', subject: '', class_level: '', exam_year: '', session: '' }, 20),
    detail: { ...initialDetailState(), saving: false },
    import: emptyImport,
  },
  reducers: {
    resetImport(state) {
      state.import = { ...emptyImport };
    },
    resetExams(state) {
      state.status = 'idle';
      state.items = [];
      state.total = 0;
      state.skip = 0;
      state.error = null;
    },
  },
  extraReducers: (builder) => {
    addListCases(builder, fetchExams);
    builder
      .addCase(fetchExam.pending, (state, action) => {
        state.detail.status = 'loading';
        state.detail.currentId = action.meta.arg;
        state.detail.error = null;
      })
      .addCase(fetchExam.fulfilled, (state, action) => {
        state.detail.status = 'ready';
        state.detail.byId[action.payload.id] = action.payload;
        state.detail.currentId = action.payload.id;
      })
      .addCase(fetchExam.rejected, (state, action) => {
        state.detail.status = 'error';
        state.detail.error = action.payload;
      });

    builder
      .addCase(updateQuestion.pending, (state) => {
        state.detail.saving = true;
        state.detail.error = null;
      })
      .addCase(updateQuestion.fulfilled, (state, action) => {
        state.detail.saving = false;
        const examId = action.meta.arg.id;
        const exam = state.detail.byId[examId];
        if (exam) {
          exam.questions = (exam.questions ?? []).map((question) =>
            question.id === action.payload.question.id ? action.payload.question : question,
          );
          exam.total_marks = action.payload.total_marks;
        }
        patchItem(state, examId, { total_marks: action.payload.total_marks });
      })
      .addCase(updateQuestion.rejected, (state, action) => {
        state.detail.saving = false;
        state.detail.error = action.payload;
      });

    for (const [thunk, phase] of [
      [dryRunImport, 'checking'],
      [applyImport, 'applying'],
    ]) {
      builder
        .addCase(thunk.pending, (state) => {
          state.import = { ...emptyImport, phase };
        })
        .addCase(thunk.fulfilled, (state, action) => {
          state.import = {
            phase: phase === 'checking' ? 'checked' : 'applied',
            ok: action.payload.ok,
            errors: action.payload.errors,
            warnings: action.payload.warnings,
            exams: action.payload.exams,
            figures: action.payload.figures ?? [],
            error: null,
          };
        })
        .addCase(thunk.rejected, (state, action) => {
          state.import = { ...emptyImport, phase: 'failed', error: action.payload };
        });
    }

    builder
      .addCase(deleteExam.pending, (state) => {
        state.detail.saving = true;
        state.detail.error = null;
      })
      .addCase(deleteExam.fulfilled, (state, action) => {
        state.detail.saving = false;
        delete state.detail.byId[action.payload.id];
        if (state.detail.currentId === action.payload.id) state.detail.currentId = null;
        const remaining = state.items.filter((item) => item.id !== action.payload.id);
        if (remaining.length !== state.items.length) state.total = Math.max(0, state.total - 1);
        state.items = remaining;
      })
      .addCase(deleteExam.rejected, (state, action) => {
        state.detail.saving = false;
        state.detail.error = action.payload;
      });

    for (const thunk of [publishExam, unpublishExam, blockExam, unblockExam, archiveExam, unarchiveExam, configExam]) {
      builder
        .addCase(thunk.pending, (state) => {
          state.detail.saving = true;
        })
        .addCase(thunk.fulfilled, (state, action) => {
          state.detail.saving = false;
          state.detail.byId[action.payload.id] = { ...state.detail.byId[action.payload.id], ...action.payload };
          patchItem(state, action.payload.id, action.payload);
        })
        .addCase(thunk.rejected, (state, action) => {
          state.detail.saving = false;
          state.detail.error = action.payload;
        });
    }
  },
});

export const { resetImport, resetExams } = examsSlice.actions;
export default examsSlice.reducer;
