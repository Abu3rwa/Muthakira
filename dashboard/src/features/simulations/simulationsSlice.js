import { createAsyncThunk, createSlice } from '@reduxjs/toolkit';
import { api } from '../../lib/api.js';
import { addListCases, initialListState, patchItem, reject } from '../listState.js';

const formOf = (meta, { html, file } = {}) => {
  const form = new FormData();
  if (meta) form.append('meta', JSON.stringify(meta));
  if (file) form.append('file', file);
  else if (typeof html === 'string' && html.trim()) form.append('html', html);
  return form;
};

export const fetchActivities = createAsyncThunk(
  'simulations/list',
  async (arg = {}, { rejectWithValue }) => {
    try {
      return await api.get('/admin/simulations', arg);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const fetchWebStates = createAsyncThunk(
  'simulations/web',
  async (_arg, { rejectWithValue }) => {
    try {
      return await api.get('/admin/web-activities');
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const setAllWebPreviews = createAsyncThunk(
  'simulations/webBulk',
  async (enabled, { rejectWithValue }) => {
    try {
      return await api.put('/admin/web-activities/bulk', { enabled });
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const fetchSubjectOptions = createAsyncThunk(
  'simulations/subjects',
  async (_arg, { rejectWithValue }) => {
    try {
      return await api.get('/admin/library/subjects', { limit: 200 });
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const fetchActivityHtml = createAsyncThunk(
  'simulations/html',
  async (id, { rejectWithValue }) => {
    try {
      return { id, html: await api.text(`/admin/simulations/${id}/html`) };
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const createActivity = createAsyncThunk(
  'simulations/create',
  async ({ meta, html, file }, { rejectWithValue }) => {
    try {
      return await api.form('/admin/simulations', formOf(meta, { html, file }));
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const updateActivity = createAsyncThunk(
  'simulations/update',
  async ({ id, meta }, { rejectWithValue }) => {
    try {
      return await api.form(`/admin/simulations/${id}`, formOf(meta), { method: 'PUT' });
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const replaceActivityHtml = createAsyncThunk(
  'simulations/replaceHtml',
  async ({ id, html, file }, { rejectWithValue }) => {
    try {
      return await api.form(`/admin/simulations/${id}/html`, formOf(null, { html, file }));
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const setActivityPublished = createAsyncThunk(
  'simulations/publish',
  async ({ id, published }, { rejectWithValue }) => {
    try {
      return await api.post(`/admin/simulations/${id}/${published ? 'publish' : 'unpublish'}`);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const setActivityAccess = createAsyncThunk(
  'simulations/access',
  async ({ id, ...input }, { rejectWithValue }) => {
    try {
      return await api.put(`/admin/simulations/${id}/access`, input);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const restoreActivity = createAsyncThunk(
  'simulations/restore',
  async (id, { rejectWithValue }) => {
    try {
      return await api.post(`/admin/simulations/${id}/restore`);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const deleteActivity = createAsyncThunk(
  'simulations/delete',
  async (id, { rejectWithValue }) => {
    try {
      return await api.delete(`/admin/simulations/${id}`);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const previewActivityImport = createAsyncThunk(
  'simulations/previewImport',
  async (csv, { rejectWithValue }) => {
    try {
      const form = new FormData();
      form.append('csv', csv);
      form.append('dry_run', 'true');
      return await api.form('/admin/simulations/import', form);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const applyActivityImport = createAsyncThunk(
  'simulations/applyImport',
  async (csv, { rejectWithValue }) => {
    try {
      const form = new FormData();
      form.append('csv', csv);
      form.append('dry_run', 'false');
      return await api.form('/admin/simulations/import', form);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

const initialState = {
  ...initialListState({}, 50),
  subjects: [],
  subjectsStatus: 'idle',
  subjectsError: null,
  htmlId: null,
  htmlStatus: 'idle',
  html: '',
  htmlError: null,
  saving: false,
  saveError: null,
  mutatingId: null,
  mutationError: null,
  preview: null,
  previewStatus: 'idle',
  previewError: null,
  applying: false,
  applyError: null,
  lastImport: null,
  web: { enabled: true, items: {}, status: 'idle', error: null, bulkBusy: false },
};

const simulationsSlice = createSlice({
  name: 'simulations',
  initialState,
  reducers: {
    clearHtml(state) {
      state.htmlId = null;
      state.htmlStatus = 'idle';
      state.html = '';
      state.htmlError = null;
    },
    clearSaveError(state) {
      state.saveError = null;
    },
    clearMutationError(state) {
      state.mutationError = null;
    },
    clearImport(state) {
      state.preview = null;
      state.previewStatus = 'idle';
      state.previewError = null;
      state.applyError = null;
      state.lastImport = null;
    },
  },
  extraReducers: (builder) => {
    addListCases(builder, fetchActivities);
    builder
      .addCase(fetchWebStates.pending, (state) => {
        state.web.status = 'loading';
        state.web.error = null;
      })
      .addCase(fetchWebStates.fulfilled, (state, action) => {
        state.web.status = 'ready';
        state.web.enabled = action.payload?.enabled !== false;
        state.web.items = Object.fromEntries(
          (action.payload?.items ?? []).map((item) => [item.activity_id, item]),
        );
      })
      .addCase(fetchWebStates.rejected, (state, action) => {
        state.web.status = 'error';
        state.web.error = action.payload;
      })
      .addCase(setAllWebPreviews.pending, (state) => {
        state.web.bulkBusy = true;
        state.web.error = null;
      })
      .addCase(setAllWebPreviews.fulfilled, (state, action) => {
        state.web.bulkBusy = false;
        state.web.enabled = action.payload?.enabled !== false;
      })
      .addCase(setAllWebPreviews.rejected, (state, action) => {
        state.web.bulkBusy = false;
        state.web.error = action.payload;
      })
      .addCase(fetchSubjectOptions.pending, (state) => {
        state.subjectsStatus = 'loading';
        state.subjectsError = null;
      })
      .addCase(fetchSubjectOptions.fulfilled, (state, action) => {
        state.subjectsStatus = 'ready';
        state.subjects = action.payload?.items ?? [];
      })
      .addCase(fetchSubjectOptions.rejected, (state, action) => {
        state.subjectsStatus = 'error';
        state.subjectsError = action.payload;
      })
      .addCase(fetchActivityHtml.pending, (state, action) => {
        state.htmlId = action.meta.arg;
        state.htmlStatus = 'loading';
        state.html = '';
        state.htmlError = null;
      })
      .addCase(fetchActivityHtml.fulfilled, (state, action) => {
        state.htmlStatus = 'ready';
        state.html = action.payload.html;
      })
      .addCase(fetchActivityHtml.rejected, (state, action) => {
        state.htmlStatus = 'error';
        state.htmlError = action.payload;
      })
      .addCase(createActivity.pending, (state) => {
        state.saving = true;
        state.saveError = null;
      })
      .addCase(createActivity.fulfilled, (state, action) => {
        state.saving = false;
        if (action.payload?.id) {
          state.items = [action.payload, ...state.items];
          state.total += 1;
        }
      })
      .addCase(createActivity.rejected, (state, action) => {
        state.saving = false;
        state.saveError = action.payload;
      })
      .addCase(updateActivity.pending, (state) => {
        state.saving = true;
        state.saveError = null;
      })
      .addCase(updateActivity.fulfilled, (state, action) => {
        state.saving = false;
        if (action.payload?.id) patchItem(state, action.payload.id, action.payload);
      })
      .addCase(updateActivity.rejected, (state, action) => {
        state.saving = false;
        state.saveError = action.payload;
      })
      .addCase(replaceActivityHtml.pending, (state) => {
        state.saving = true;
        state.saveError = null;
      })
      .addCase(replaceActivityHtml.fulfilled, (state, action) => {
        state.saving = false;
        if (action.payload?.id) patchItem(state, action.payload.id, action.payload);
      })
      .addCase(replaceActivityHtml.rejected, (state, action) => {
        state.saving = false;
        state.saveError = action.payload;
      })
      .addCase(setActivityPublished.pending, (state, action) => {
        state.mutatingId = action.meta.arg.id;
        state.mutationError = null;
      })
      .addCase(setActivityPublished.fulfilled, (state, action) => {
        state.mutatingId = null;
        if (action.payload?.id) patchItem(state, action.payload.id, action.payload);
      })
      .addCase(setActivityPublished.rejected, (state, action) => {
        state.mutatingId = null;
        state.mutationError = action.payload;
      })
      .addCase(setActivityAccess.pending, (state) => {
        state.saving = true;
        state.saveError = null;
      })
      .addCase(setActivityAccess.fulfilled, (state, action) => {
        state.saving = false;
        if (action.payload?.id) patchItem(state, action.payload.id, action.payload);
      })
      .addCase(setActivityAccess.rejected, (state, action) => {
        state.saving = false;
        state.saveError = action.payload;
      })
      .addCase(restoreActivity.pending, (state, action) => {
        state.mutatingId = action.meta.arg;
        state.mutationError = null;
      })
      .addCase(restoreActivity.fulfilled, (state, action) => {
        state.mutatingId = null;
        if (action.payload?.id) patchItem(state, action.payload.id, action.payload);
      })
      .addCase(restoreActivity.rejected, (state, action) => {
        state.mutatingId = null;
        state.mutationError = action.payload;
      })
      .addCase(deleteActivity.pending, (state, action) => {
        state.mutatingId = action.meta.arg;
        state.mutationError = null;
      })
      .addCase(deleteActivity.fulfilled, (state, action) => {
        state.mutatingId = null;
        const id = action.payload?.id ?? action.meta.arg;
        state.items = state.items.filter((item) => item.id !== id);
        state.total = Math.max(0, state.total - 1);
        if (state.htmlId === id) {
          state.htmlId = null;
          state.htmlStatus = 'idle';
          state.html = '';
          state.htmlError = null;
        }
      })
      .addCase(deleteActivity.rejected, (state, action) => {
        state.mutatingId = null;
        state.mutationError = action.payload;
      })
      .addCase(previewActivityImport.pending, (state) => {
        state.previewStatus = 'loading';
        state.previewError = null;
        state.preview = null;
      })
      .addCase(previewActivityImport.fulfilled, (state, action) => {
        state.previewStatus = 'ready';
        state.preview = action.payload;
      })
      .addCase(previewActivityImport.rejected, (state, action) => {
        state.previewStatus = 'error';
        state.previewError = action.payload;
      })
      .addCase(applyActivityImport.pending, (state) => {
        state.applying = true;
        state.applyError = null;
      })
      .addCase(applyActivityImport.fulfilled, (state, action) => {
        state.applying = false;
        state.preview = null;
        state.previewStatus = 'idle';
        state.lastImport = action.payload ?? null;
      })
      .addCase(applyActivityImport.rejected, (state, action) => {
        state.applying = false;
        state.applyError = action.payload;
      });
  },
});

export const { clearHtml, clearSaveError, clearMutationError, clearImport } = simulationsSlice.actions;
export default simulationsSlice.reducer;
