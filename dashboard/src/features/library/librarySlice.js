import { createAsyncThunk, createSlice } from '@reduxjs/toolkit';
import { api } from '../../lib/api.js';
import { addListCases, initialListState, patchItem, reject } from '../listState.js';

export const fetchSubjects = createAsyncThunk('library/list', async (arg = {}, { rejectWithValue }) => {
  try {
    return await api.get('/admin/library/subjects', arg);
  } catch (error) {
    return rejectWithValue(reject(error));
  }
});

export const fetchCatalog = createAsyncThunk('library/catalog', async (_arg, { rejectWithValue }) => {
  try {
    return await api.get('/admin/library/catalog');
  } catch (error) {
    return rejectWithValue(reject(error));
  }
});

export const runDeliveryDiagnostics = createAsyncThunk(
  'library/deliveryDiagnostics',
  async (_arg, { rejectWithValue }) => {
    try {
      return await api.get('/admin/library/diagnostics/delivery');
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const setSubjectFamily = createAsyncThunk(
  'library/subjectFamily',
  async ({ id, subject_family: family }, { rejectWithValue }) => {
    try {
      return await api.patch(`/admin/library/subjects/${id}`, { subject_family: family });
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const updateLessonParts = createAsyncThunk(
  'library/lessonParts',
  async ({ id, ...body }, { rejectWithValue }) => {
    try {
      return await api.put(`/admin/library/lessons/${id}/parts`, body);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const saveCard = createAsyncThunk(
  'library/saveCard',
  async ({ subjectId, cardId, body }, { rejectWithValue }) => {
    try {
      return cardId
        ? await api.put(`/admin/library/cards/${cardId}`, body)
        : await api.post(`/admin/library/subjects/${subjectId}/cards`, body);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const previewImport = createAsyncThunk('library/preview', async (csv, { rejectWithValue }) => {
  try {
    return await api.post('/admin/library/import', { dryRun: true, csv });
  } catch (error) {
    return rejectWithValue(reject(error));
  }
});

export const applyImport = createAsyncThunk('library/apply', async (csv, { rejectWithValue }) => {
  try {
    return await api.post('/admin/library/import', { dryRun: false, csv });
  } catch (error) {
    return rejectWithValue(reject(error));
  }
});

export const previewCardImport = createAsyncThunk(
  'library/previewCards',
  async ({ id, csv }, { rejectWithValue }) => {
    try {
      return await api.post(`/admin/library/subjects/${id}/cards/import`, { dryRun: true, csv });
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const applyCardImport = createAsyncThunk(
  'library/applyCards',
  async ({ id, csv }, { rejectWithValue }) => {
    try {
      return await api.post(`/admin/library/subjects/${id}/cards/import`, { dryRun: false, csv });
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const fetchSubject = createAsyncThunk('library/subject', async (id, { rejectWithValue }) => {
  try {
    return await api.get(`/admin/library/subjects/${id}`);
  } catch (error) {
    return rejectWithValue(reject(error));
  }
});

export const setSubjectPublished = createAsyncThunk(
  'library/publishSubject',
  async ({ id, published }, { rejectWithValue }) => {
    try {
      return await api.post(`/admin/library/subjects/${id}/${published ? 'publish' : 'unpublish'}`);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const deleteSubject = createAsyncThunk(
  'library/deleteSubject',
  async (id, { rejectWithValue }) => {
    try {
      return await api.delete(`/admin/library/subjects/${id}`);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const setLessonPublished = createAsyncThunk(
  'library/publishLesson',
  async ({ id, published }, { rejectWithValue }) => {
    try {
      return await api.post(`/admin/library/lessons/${id}/${published ? 'publish' : 'unpublish'}`);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const fetchLessonExercises = createAsyncThunk(
  'library/lessonExercises',
  async (lessonId, { rejectWithValue }) => {
    try {
      return await api.get(`/admin/library/lessons/${lessonId}/exercises`);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const saveExercise = createAsyncThunk(
  'library/saveExercise',
  async ({ lessonId, exerciseId, body }, { rejectWithValue }) => {
    try {
      return exerciseId
        ? await api.put(`/admin/library/exercises/${exerciseId}`, body)
        : await api.post(`/admin/library/lessons/${lessonId}/exercises`, body);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const removeExercise = createAsyncThunk(
  'library/removeExercise',
  async (exerciseId, { rejectWithValue }) => {
    try {
      return await api.delete(`/admin/library/exercises/${exerciseId}`);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const moveExercises = createAsyncThunk(
  'library/moveExercises',
  async ({ lessonId, ids }, { rejectWithValue }) => {
    try {
      return await api.post(`/admin/library/lessons/${lessonId}/exercises/order`, { ids });
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const checkExercise = createAsyncThunk(
  'library/checkExercise',
  async ({ lessonId, body }, { rejectWithValue }) => {
    try {
      return await api.post(`/admin/library/lessons/${lessonId}/exercises/validate`, body);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const fetchSources = createAsyncThunk('library/sources', async (subjectId, { rejectWithValue }) => {
  try {
    return await api.get(`/admin/library/subjects/${subjectId}/sources`);
  } catch (error) {
    return rejectWithValue(reject(error));
  }
});

export const createSource = createAsyncThunk(
  'library/createSource',
  async ({ subjectId, body }, { rejectWithValue }) => {
    try {
      return await api.post(`/admin/library/subjects/${subjectId}/sources`, body);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

export const updateSource = createAsyncThunk(
  'library/updateSource',
  async ({ id, body }, { rejectWithValue }) => {
    try {
      return await api.patch(`/admin/library/sources/${id}`, body);
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

// Verification is a separate recorded decision, never a side effect of editing
// metadata: the server audits who verified which rights basis and when.
export const verifySource = createAsyncThunk(
  'library/verifySource',
  async ({ id, status }, { rejectWithValue }) => {
    try {
      return await api.post(`/admin/library/sources/${id}/verification`, { status });
    } catch (error) {
      return rejectWithValue(reject(error));
    }
  },
);

const initialState = {
  ...initialListState({}, 100),
  catalog: null,
  catalogStatus: 'idle',
  catalogError: null,
  diagnostics: null,
  diagnosticsStatus: 'idle',
  diagnosticsError: null,
  familySavingId: null,
  familyError: null,
  preview: null,
  previewStatus: 'idle',
  previewError: null,
  applying: false,
  applyError: null,
  cardSubjectId: null,
  cardPreview: null,
  cardPreviewStatus: 'idle',
  cardPreviewError: null,
  cardApplying: false,
  cardApplyError: null,
  detail: null,
  detailId: null,
  detailStatus: 'idle',
  detailError: null,
  mutatingId: null,
  mutationError: null,
  exerciseLessonId: null,
  exerciseLesson: null,
  exercises: [],
  exerciseStatus: 'idle',
  exerciseError: null,
  exerciseMutatingId: null,
  exerciseMutationError: null,
  sourceSubjectId: null,
  sources: [],
  sourceStatus: 'idle',
  sourceError: null,
  sourceMutatingId: null,
  sourceMutationError: null,
};

const librarySlice = createSlice({
  name: 'library',
  initialState,
  reducers: {
    clearPreview(state) {
      state.preview = null;
      state.previewStatus = 'idle';
      state.previewError = null;
      state.applyError = null;
    },
    clearCardPreview(state) {
      state.cardSubjectId = null;
      state.cardPreview = null;
      state.cardPreviewStatus = 'idle';
      state.cardPreviewError = null;
      state.cardApplyError = null;
    },
    clearDetail(state) {
      state.detail = null;
      state.detailId = null;
      state.detailStatus = 'idle';
      state.detailError = null;
    },
    clearMutationError(state) {
      state.mutationError = null;
    },
    clearExercises(state) {
      state.exerciseLessonId = null;
      state.exerciseLesson = null;
      state.exercises = [];
      state.exerciseStatus = 'idle';
      state.exerciseError = null;
      state.exerciseMutatingId = null;
      state.exerciseMutationError = null;
    },
    clearSources(state) {
      state.sourceSubjectId = null;
      state.sources = [];
      state.sourceStatus = 'idle';
      state.sourceError = null;
      state.sourceMutatingId = null;
      state.sourceMutationError = null;
    },
  },
  extraReducers: (builder) => {
    addListCases(builder, fetchSubjects);
    builder
      .addCase(fetchCatalog.pending, (state) => {
        state.catalogStatus = 'loading';
        state.catalogError = null;
      })
      .addCase(fetchCatalog.fulfilled, (state, action) => {
        state.catalogStatus = 'ready';
        state.catalog = action.payload ?? null;
      })
      .addCase(fetchCatalog.rejected, (state, action) => {
        state.catalogStatus = 'error';
        state.catalogError = action.payload;
      })
      .addCase(runDeliveryDiagnostics.pending, (state) => {
        state.diagnosticsStatus = 'loading';
        state.diagnosticsError = null;
      })
      .addCase(runDeliveryDiagnostics.fulfilled, (state, action) => {
        state.diagnosticsStatus = 'ready';
        state.diagnostics = action.payload ?? null;
      })
      .addCase(runDeliveryDiagnostics.rejected, (state, action) => {
        state.diagnosticsStatus = 'error';
        state.diagnosticsError = action.payload;
      })
      .addCase(setSubjectFamily.pending, (state, action) => {
        state.familySavingId = action.meta.arg.id;
        state.familyError = null;
      })
      .addCase(setSubjectFamily.fulfilled, (state, action) => {
        state.familySavingId = null;
        const subject = action.payload?.subject;
        if (!subject?.id) return;
        patchItem(state, subject.id, { subject_family: subject.subject_family });
        if (state.detail?.id === subject.id) state.detail.subject_family = subject.subject_family;
      })
      .addCase(setSubjectFamily.rejected, (state, action) => {
        state.familySavingId = null;
        state.familyError = action.payload;
      })
      .addCase(previewImport.pending, (state) => {
        state.previewStatus = 'loading';
        state.previewError = null;
        state.preview = null;
      })
      .addCase(previewImport.fulfilled, (state, action) => {
        state.previewStatus = 'ready';
        state.preview = action.payload;
      })
      .addCase(previewImport.rejected, (state, action) => {
        state.previewStatus = 'error';
        state.previewError = action.payload;
        const errors = action.payload?.details?.errors;
        state.preview = errors?.length ? { errors, warnings: action.payload.details.warnings ?? [] } : null;
      })
      .addCase(applyImport.pending, (state) => {
        state.applying = true;
        state.applyError = null;
      })
      .addCase(applyImport.fulfilled, (state, action) => {
        state.applying = false;
        state.preview = null;
        state.previewStatus = 'idle';
        state.lastImport = action.payload ?? null;
      })
      .addCase(applyImport.rejected, (state, action) => {
        state.applying = false;
        state.applyError = action.payload;
      })
      .addCase(previewCardImport.pending, (state, action) => {
        state.cardSubjectId = action.meta.arg.id;
        state.cardPreviewStatus = 'loading';
        state.cardPreviewError = null;
        state.cardPreview = null;
      })
      .addCase(previewCardImport.fulfilled, (state, action) => {
        state.cardPreviewStatus = 'ready';
        state.cardPreview = action.payload;
      })
      .addCase(previewCardImport.rejected, (state, action) => {
        state.cardPreviewStatus = 'error';
        state.cardPreviewError = action.payload;
        const errors = action.payload?.details?.errors;
        state.cardPreview = errors?.length ? { errors, warnings: action.payload.details.warnings ?? [] } : null;
      })
      .addCase(applyCardImport.pending, (state) => {
        state.cardApplying = true;
        state.cardApplyError = null;
      })
      .addCase(applyCardImport.fulfilled, (state, action) => {
        state.cardApplying = false;
        state.cardPreview = null;
        state.cardPreviewStatus = 'idle';
        state.lastImport = action.payload ?? null;
      })
      .addCase(applyCardImport.rejected, (state, action) => {
        state.cardApplying = false;
        state.cardApplyError = action.payload;
      })
      .addCase(fetchSubject.pending, (state, action) => {
        state.detailId = action.meta.arg;
        state.detailStatus = 'loading';
        state.detailError = null;
        state.detail = null;
      })
      .addCase(fetchSubject.fulfilled, (state, action) => {
        state.detailStatus = 'ready';
        state.detail = action.payload;
      })
      .addCase(fetchSubject.rejected, (state, action) => {
        state.detailStatus = 'error';
        state.detailError = action.payload;
      })
      .addCase(setSubjectPublished.pending, (state, action) => {
        state.mutatingId = action.meta.arg.id;
        state.mutationError = null;
      })
      .addCase(setSubjectPublished.fulfilled, (state, action) => {
        state.mutatingId = null;
        const subject = action.payload?.subject;
        if (subject) {
          patchItem(state, subject.id, {
            published: subject.published,
            lesson_count: subject.lesson_count,
            published_lesson_count: subject.published_lesson_count ?? (subject.published ? subject.lesson_count : 0),
          });
        }
        if (state.detail?.id === subject?.id) state.detail.published = subject.published;
      })
      .addCase(setSubjectPublished.rejected, (state, action) => {
        state.mutatingId = null;
        state.mutationError = action.payload;
      })
      .addCase(deleteSubject.pending, (state, action) => {
        state.mutatingId = action.meta.arg;
        state.mutationError = null;
      })
      .addCase(deleteSubject.fulfilled, (state, action) => {
        state.mutatingId = null;
        const id = action.payload?.id ?? action.meta.arg;
        state.items = state.items.filter((item) => item.id !== id);
        state.total = Math.max(0, state.total - 1);
        if (state.detail?.id === id) {
          state.detail = null;
          state.detailId = null;
          state.detailStatus = 'idle';
          state.detailError = null;
        }
      })
      .addCase(deleteSubject.rejected, (state, action) => {
        state.mutatingId = null;
        state.mutationError = action.payload;
      })
      .addCase(setLessonPublished.pending, (state, action) => {
        state.mutatingId = action.meta.arg.id;
        state.mutationError = null;
      })
      .addCase(setLessonPublished.fulfilled, (state, action) => {
        state.mutatingId = null;
        const lesson = action.payload;
        if (!lesson) return;
        for (const unit of state.detail?.units ?? []) {
          const index = unit.lessons.findIndex((entry) => entry.id === lesson.id);
          if (index >= 0) unit.lessons[index] = lesson;
        }
      })
      .addCase(setLessonPublished.rejected, (state, action) => {
        state.mutatingId = null;
        state.mutationError = action.payload;
      })
      .addCase(fetchLessonExercises.pending, (state, action) => {
        state.exerciseLessonId = action.meta.arg;
        state.exerciseStatus = 'loading';
        state.exerciseError = null;
        state.exerciseMutationError = null;
      })
      .addCase(fetchLessonExercises.fulfilled, (state, action) => {
        state.exerciseStatus = 'ready';
        state.exerciseLesson = action.payload?.lesson ?? null;
        state.exercises = action.payload?.exercises ?? [];
      })
      .addCase(fetchLessonExercises.rejected, (state, action) => {
        state.exerciseStatus = 'error';
        state.exerciseError = action.payload;
      })
      .addCase(saveExercise.pending, (state, action) => {
        state.exerciseMutatingId = action.meta.arg.exerciseId ?? action.meta.arg.lessonId;
        state.exerciseMutationError = null;
      })
      .addCase(saveExercise.fulfilled, (state, action) => {
        state.exerciseMutatingId = null;
        const exercise = action.payload?.exercise;
        if (!exercise?.id) return;
        const rest = state.exercises.filter((entry) => entry.id !== exercise.id);
        state.exercises = [...rest, exercise].sort(
          (left, right) => (left.position ?? 0) - (right.position ?? 0),
        );
        if (state.exerciseLesson) state.exerciseLesson.exercise_count = state.exercises.length;
      })
      .addCase(saveExercise.rejected, (state, action) => {
        state.exerciseMutatingId = null;
        state.exerciseMutationError = action.payload;
      })
      .addCase(removeExercise.pending, (state, action) => {
        state.exerciseMutatingId = action.meta.arg;
        state.exerciseMutationError = null;
      })
      .addCase(removeExercise.fulfilled, (state, action) => {
        state.exerciseMutatingId = null;
        state.exercises = state.exercises.filter((entry) => entry.id !== action.payload?.id);
        if (state.exerciseLesson) state.exerciseLesson.exercise_count = state.exercises.length;
      })
      .addCase(removeExercise.rejected, (state, action) => {
        state.exerciseMutatingId = null;
        state.exerciseMutationError = action.payload;
      })
      .addCase(moveExercises.pending, (state, action) => {
        state.exerciseMutatingId = action.meta.arg.lessonId;
        state.exerciseMutationError = null;
      })
      .addCase(moveExercises.fulfilled, (state, action) => {
        state.exerciseMutatingId = null;
        state.exercises = action.payload?.exercises ?? state.exercises;
      })
      .addCase(moveExercises.rejected, (state, action) => {
        state.exerciseMutatingId = null;
        state.exerciseMutationError = action.payload;
      })
      .addCase(fetchSources.pending, (state, action) => {
        state.sourceSubjectId = action.meta.arg;
        state.sourceStatus = 'loading';
        state.sourceError = null;
        state.sourceMutationError = null;
        state.sources = [];
      })
      .addCase(fetchSources.fulfilled, (state, action) => {
        state.sourceStatus = 'ready';
        state.sources = action.payload?.items ?? [];
      })
      .addCase(fetchSources.rejected, (state, action) => {
        state.sourceStatus = 'error';
        state.sourceError = action.payload;
      })
      .addCase(createSource.pending, (state, action) => {
        state.sourceMutatingId = action.meta.arg.subjectId;
        state.sourceMutationError = null;
      })
      .addCase(createSource.fulfilled, (state, action) => {
        state.sourceMutatingId = null;
        const source = action.payload?.source;
        if (source?.id) state.sources = [...state.sources, source];
      })
      .addCase(createSource.rejected, (state, action) => {
        state.sourceMutatingId = null;
        state.sourceMutationError = action.payload;
      })
      .addCase(updateSource.pending, (state, action) => {
        state.sourceMutatingId = action.meta.arg.id;
        state.sourceMutationError = null;
      })
      .addCase(updateSource.fulfilled, (state, action) => {
        state.sourceMutatingId = null;
        const source = action.payload?.source;
        if (!source?.id) return;
        state.sources = state.sources.map((entry) => (entry.id === source.id ? source : entry));
      })
      .addCase(updateSource.rejected, (state, action) => {
        state.sourceMutatingId = null;
        state.sourceMutationError = action.payload;
      })
      .addCase(verifySource.pending, (state, action) => {
        state.sourceMutatingId = action.meta.arg.id;
        state.sourceMutationError = null;
      })
      .addCase(verifySource.fulfilled, (state, action) => {
        state.sourceMutatingId = null;
        const source = action.payload?.source;
        if (!source?.id) return;
        state.sources = state.sources.map((entry) => (entry.id === source.id ? source : entry));
      })
      .addCase(verifySource.rejected, (state, action) => {
        state.sourceMutatingId = null;
        state.sourceMutationError = action.payload;
      });
  },
});

export const {
  clearPreview,
  clearCardPreview,
  clearDetail,
  clearMutationError,
  clearExercises,
  clearSources,
} = librarySlice.actions;
export default librarySlice.reducer;
