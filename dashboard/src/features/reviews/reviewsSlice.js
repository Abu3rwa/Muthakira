import { createAsyncThunk, createSlice } from '@reduxjs/toolkit';
import { api } from '../../lib/api.js';
import { reject } from '../listState.js';

const thunk = (name, fn) =>
  createAsyncThunk(`reviews/${name}`, async (arg, { rejectWithValue }) => {
    try {
      return await fn(arg);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  });

export const fetchMyAssignments = thunk('assignments', () => api.get('/reviews/assignments'));

export const fetchAssignmentItems = thunk('items', ({ id, status = '', skip = 0, limit = 20 }) =>
  api.get(`/reviews/assignments/${id}/items`, { status: status || undefined, skip, limit }),
);

export const fetchScopeSummary = thunk('summary', ({ scopeType, scopeId }) =>
  api.get('/admin/reviews/summary', { scopeType, scopeId }),
);

export const assignReview = thunk('assign', ({ teacherId, scopes }) =>
  api.post('/admin/reviews/assignments', { teacherId, scopes }),
);

export const revokeReviewAssignment = thunk('revoke', (id) => api.delete(`/admin/reviews/assignments/${id}`));

export const decideTarget = thunk('decide', ({ type, id, ...body }) =>
  api.post(`/reviews/targets/${type}/${id}/decision`, body),
);

export const scopeKey = (scopeType, scopeId) => `${scopeType}:${scopeId}`;

const emptyQueue = {
  status: 'idle',
  assignmentId: null,
  assignment: null,
  scope: null,
  counts: null,
  items: [],
  total: 0,
  limit: 20,
  skip: 0,
  filter: '',
  error: null,
};

const reviewsSlice = createSlice({
  name: 'reviews',
  initialState: {
    assignments: { status: 'idle', items: [], error: null },
    queue: { ...emptyQueue },
    summaries: {},
    deciding: null,
    decisionError: null,
    saving: false,
  },
  reducers: {
    clearQueue(state) {
      state.queue = { ...emptyQueue };
    },
    // Optimistic decision: the card flips immediately and rolls back on failure.
    localDecision(state, action) {
      const { id, decision } = action.payload;
      const index = state.queue.items.findIndex((item) => item.id === id);
      if (index >= 0) state.queue.items[index] = { ...state.queue.items[index], decision };
    },
    localAssignmentRevoked(state, action) {
      const index = state.assignments.items.findIndex((item) => item.id === action.payload);
      if (index >= 0) state.assignments.items[index] = { ...state.assignments.items[index], active: false };
    },
  },
  extraReducers: (builder) => {
    builder
      .addCase(fetchMyAssignments.pending, (state) => {
        state.assignments.status = 'loading';
        state.assignments.error = null;
      })
      .addCase(fetchMyAssignments.fulfilled, (state, action) => {
        state.assignments.status = 'ready';
        state.assignments.items = action.payload.items ?? [];
      })
      .addCase(fetchMyAssignments.rejected, (state, action) => {
        state.assignments.status = 'error';
        state.assignments.error = action.payload;
      })

      .addCase(fetchAssignmentItems.pending, (state, action) => {
        const { id, status = '', skip = 0 } = action.meta.arg;
        state.queue.status = state.queue.assignmentId === id && state.queue.items.length ? 'refreshing' : 'loading';
        state.queue.assignmentId = id;
        state.queue.filter = status;
        state.queue.skip = skip;
        state.queue.error = null;
      })
      .addCase(fetchAssignmentItems.fulfilled, (state, action) => {
        const { assignment, scope, counts, items, total, limit, skip } = action.payload;
        state.queue.status = 'ready';
        state.queue.assignment = assignment ?? null;
        state.queue.scope = scope ?? null;
        state.queue.counts = counts ?? null;
        state.queue.items = items ?? [];
        state.queue.total = total ?? items.length;
        state.queue.limit = limit ?? 20;
        state.queue.skip = skip ?? 0;
      })
      .addCase(fetchAssignmentItems.rejected, (state, action) => {
        state.queue.status = 'error';
        state.queue.error = action.payload;
      })

      .addCase(fetchScopeSummary.pending, (state, action) => {
        const key = scopeKey(action.meta.arg.scopeType, action.meta.arg.scopeId);
        state.summaries[key] = { ...(state.summaries[key] ?? { data: null }), status: 'loading', error: null };
      })
      .addCase(fetchScopeSummary.fulfilled, (state, action) => {
        const key = scopeKey(action.meta.arg.scopeType, action.meta.arg.scopeId);
        state.summaries[key] = { status: 'ready', data: action.payload, error: null };
      })
      .addCase(fetchScopeSummary.rejected, (state, action) => {
        const key = scopeKey(action.meta.arg.scopeType, action.meta.arg.scopeId);
        state.summaries[key] = { ...(state.summaries[key] ?? { data: null }), status: 'error', error: action.payload };
      })

      .addCase(assignReview.pending, (state) => {
        state.saving = true;
        state.decisionError = null;
      })
      .addCase(assignReview.fulfilled, (state) => {
        state.saving = false;
      })
      .addCase(assignReview.rejected, (state, action) => {
        state.saving = false;
        state.decisionError = action.payload;
      })

      .addCase(revokeReviewAssignment.pending, (state) => {
        state.saving = true;
        state.decisionError = null;
      })
      .addCase(revokeReviewAssignment.fulfilled, (state) => {
        state.saving = false;
      })
      .addCase(revokeReviewAssignment.rejected, (state, action) => {
        state.saving = false;
        state.decisionError = action.payload;
      })

      .addCase(decideTarget.pending, (state, action) => {
        state.deciding = action.meta.arg.id;
        state.decisionError = null;
      })
      .addCase(decideTarget.fulfilled, (state, action) => {
        state.deciding = null;
        const decision = action.payload?.decision;
        if (decision) {
          const index = state.queue.items.findIndex((item) => item.id === decision.target_id);
          if (index >= 0) state.queue.items[index] = { ...state.queue.items[index], decision };
        }
      })
      .addCase(decideTarget.rejected, (state, action) => {
        state.deciding = null;
        state.decisionError = action.payload;
      });
  },
});

export const { clearQueue, localDecision, localAssignmentRevoked } = reviewsSlice.actions;
export default reviewsSlice.reducer;
