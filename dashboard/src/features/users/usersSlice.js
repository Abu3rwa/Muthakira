import { createAsyncThunk, createSlice } from '@reduxjs/toolkit';
import { api } from '../../lib/api.js';
import { addListCases, initialDetailState, initialListState, mergeQuery, patchItem, reject } from '../listState.js';

export const fetchUsers = createAsyncThunk('users/list', async (arg = {}, { getState, rejectWithValue }) => {
  try {
    return await api.get('/admin/users', mergeQuery(getState().users, arg));
  } catch (error) {
    return rejectWithValue(reject(error));
  }
});

export const fetchUser = createAsyncThunk('users/detail', async (id, { rejectWithValue }) => {
  try {
    return await api.get(`/admin/users/${id}`);
  } catch (error) {
    return rejectWithValue(reject(error));
  }
});

export const blockUser = createAsyncThunk('users/block', async ({ id, reason }, { rejectWithValue }) => {
  try {
    return await api.post(`/admin/users/${id}/block`, { reason });
  } catch (error) {
    return rejectWithValue(reject(error));
  }
});

export const unblockUser = createAsyncThunk('users/unblock', async (id, { rejectWithValue }) => {
  try {
    return await api.post(`/admin/users/${id}/unblock`);
  } catch (error) {
    return rejectWithValue(reject(error));
  }
});

export const grantCredits = createAsyncThunk(
  'users/grantCredits',
  async ({ userId, credits, reason, expiresInDays, notifyStudent = false }, { rejectWithValue }) => {
    try {
      const body = { credits, reason, notifyStudent };
      if (expiresInDays !== null && expiresInDays !== undefined) body.expiresInDays = expiresInDays;
      return await api.post(`/admin/credits/users/${userId}/grant`, body);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const resendGiftEmail = createAsyncThunk(
  'users/resendGiftEmail',
  async ({ userId, lotId }, { rejectWithValue }) => {
    try {
      return await api.post(`/admin/credits/users/${userId}/gifts/${lotId}/email`);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const adjustCredits = createAsyncThunk(
  'users/adjustCredits',
  async ({ userId, amount, reason }, { rejectWithValue }) => {
    try {
      return await api.post(`/admin/credits/users/${userId}/adjust`, { amount, reason });
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const fetchUserDevices = createAsyncThunk(
  'users/devices',
  async (userId, { rejectWithValue }) => {
    try {
      return { userId, ...(await api.get(`/admin/simulations/devices/${userId}`)) };
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const overrideUserDevice = createAsyncThunk(
  'users/deviceOverride',
  async ({ userId, device_id, reason }, { rejectWithValue }) => {
    try {
      await api.post(`/admin/simulations/devices/${userId}/override`, { device_id, reason });
      return { userId };
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

const usersSlice = createSlice({
  name: 'users',
  initialState: {
    ...initialListState({ q: '' }, 20),
    detail: { ...initialDetailState(), saving: false },
    devices: { byUser: {}, status: 'idle', error: null, saving: false },
  },
  reducers: {
    resetUsers(state) {
      state.status = 'idle';
      state.items = [];
      state.total = 0;
      state.skip = 0;
      state.error = null;
    },
  },
  extraReducers: (builder) => {
    addListCases(builder, fetchUsers);
    builder
      .addCase(fetchUser.pending, (state, action) => {
        state.detail.status = 'loading';
        state.detail.currentId = action.meta.arg;
        state.detail.error = null;
      })
      .addCase(fetchUser.fulfilled, (state, action) => {
        state.detail.status = 'ready';
        state.detail.byId[action.payload.user.id] = action.payload;
        state.detail.currentId = action.payload.user.id;
      })
      .addCase(fetchUser.rejected, (state, action) => {
        state.detail.status = 'error';
        state.detail.error = action.payload;
      });

    for (const thunk of [blockUser, unblockUser]) {
      builder
        .addCase(thunk.pending, (state) => {
          state.detail.saving = true;
        })
        .addCase(thunk.fulfilled, (state, action) => {
          state.detail.saving = false;
          patchItem(state, action.payload.user.id, action.payload.user);
          const detail = state.detail.byId[action.payload.user.id];
          if (detail) detail.user = { ...detail.user, ...action.payload.user };
        })
        .addCase(thunk.rejected, (state, action) => {
          state.detail.saving = false;
          state.detail.error = action.payload;
        });
    }

    builder
      .addCase(fetchUserDevices.pending, (state) => {
        state.devices.status = 'loading';
        state.devices.error = null;
      })
      .addCase(fetchUserDevices.fulfilled, (state, action) => {
        state.devices.status = 'ready';
        state.devices.byUser[action.payload.userId] = action.payload;
      })
      .addCase(fetchUserDevices.rejected, (state, action) => {
        state.devices.status = 'error';
        state.devices.error = action.payload;
      })
      .addCase(overrideUserDevice.pending, (state) => {
        state.devices.saving = true;
        state.devices.error = null;
      })
      .addCase(overrideUserDevice.fulfilled, (state) => {
        state.devices.saving = false;
      })
      .addCase(overrideUserDevice.rejected, (state, action) => {
        state.devices.saving = false;
        state.devices.error = action.payload;
      });

    for (const thunk of [grantCredits, adjustCredits, resendGiftEmail]) {
      builder
        .addCase(thunk.pending, (state) => {
          state.detail.saving = true;
          state.detail.error = null;
        })
        .addCase(thunk.fulfilled, (state, action) => {
          state.detail.saving = false;
          const detail = state.detail.byId[action.meta.arg.userId];
          if (detail && action.payload.wallet) detail.wallet = action.payload.wallet;
        })
        .addCase(thunk.rejected, (state, action) => {
          state.detail.saving = false;
          state.detail.error = action.payload;
        });
    }
  },
});

export const { resetUsers } = usersSlice.actions;
export default usersSlice.reducer;
