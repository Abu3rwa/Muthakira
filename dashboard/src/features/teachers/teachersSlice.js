import { createAsyncThunk, createSlice } from '@reduxjs/toolkit';
import { api } from '../../lib/api.js';
import { reject } from '../listState.js';

const thunk = (name, fn) =>
  createAsyncThunk(`teachers/${name}`, async (arg, { rejectWithValue }) => {
    try {
      return await fn(arg);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  });

export const fetchTeachers = thunk('list', () => api.get('/admin/teachers'));
export const fetchInvitations = thunk('invitations', () => api.get('/admin/teachers/invitations', { limit: 100 }));
export const inviteTeacher = thunk('invite', (body) => api.post('/admin/teachers/invitations', body));
export const resendInvitation = thunk('resend', (id) => api.post(`/admin/teachers/invitations/${id}/resend`));
export const revokeInvitation = thunk('revoke', (id) => api.post(`/admin/teachers/invitations/${id}/revoke`));
export const updateTeacher = thunk('update', ({ id, ...body }) => api.patch(`/admin/teachers/${id}`, body));

const emptyInvite = { status: 'idle', error: null, result: null };

const teachersSlice = createSlice({
  name: 'teachers',
  initialState: {
    list: { status: 'idle', items: [], pendingInvitations: 0, error: null },
    invitations: { status: 'idle', items: [], error: null },
    invite: emptyInvite,
    savingId: null,
    actionError: null,
  },
  reducers: {
    resetInvite(state) {
      state.invite = { ...emptyInvite };
    },
  },
  extraReducers: (builder) => {
    builder
      .addCase(fetchTeachers.pending, (state) => {
        state.list.status = 'loading';
        state.list.error = null;
      })
      .addCase(fetchTeachers.fulfilled, (state, action) => {
        state.list.status = 'ready';
        state.list.items = action.payload.items ?? [];
        state.list.pendingInvitations = action.payload.pending_invitations ?? 0;
      })
      .addCase(fetchTeachers.rejected, (state, action) => {
        state.list.status = 'error';
        state.list.error = action.payload;
      })

      .addCase(fetchInvitations.pending, (state) => {
        state.invitations.status = 'loading';
        state.invitations.error = null;
      })
      .addCase(fetchInvitations.fulfilled, (state, action) => {
        state.invitations.status = 'ready';
        state.invitations.items = action.payload.items ?? [];
      })
      .addCase(fetchInvitations.rejected, (state, action) => {
        state.invitations.status = 'error';
        state.invitations.error = action.payload;
      })

      .addCase(inviteTeacher.pending, (state) => {
        state.invite = { status: 'saving', error: null, result: null };
      })
      .addCase(inviteTeacher.fulfilled, (state, action) => {
        state.invite = { status: 'ready', error: null, result: action.payload };
      })
      .addCase(inviteTeacher.rejected, (state, action) => {
        state.invite = { status: 'error', error: action.payload, result: null };
      });

    for (const mutation of [resendInvitation, revokeInvitation]) {
      builder
        .addCase(mutation.pending, (state, action) => {
          state.savingId = action.meta.arg;
          state.actionError = null;
        })
        .addCase(mutation.fulfilled, (state, action) => {
          state.savingId = null;
          const updated = action.payload?.invitation;
          if (updated) {
            const index = state.invitations.items.findIndex((item) => item.id === updated.id);
            if (index >= 0) state.invitations.items[index] = updated;
          }
        })
        .addCase(mutation.rejected, (state, action) => {
          state.savingId = null;
          state.actionError = action.payload;
        });
    }

    builder
      .addCase(updateTeacher.pending, (state, action) => {
        state.savingId = action.meta.arg.id;
        state.actionError = null;
      })
      .addCase(updateTeacher.fulfilled, (state, action) => {
        state.savingId = null;
        const updated = action.payload?.teacher;
        if (updated) {
          const index = state.list.items.findIndex((item) => item.id === updated.id);
          if (index >= 0) state.list.items[index] = { ...state.list.items[index], ...updated };
        }
      })
      .addCase(updateTeacher.rejected, (state, action) => {
        state.savingId = null;
        state.actionError = action.payload;
      });
  },
});

export const { resetInvite } = teachersSlice.actions;
export default teachersSlice.reducer;
