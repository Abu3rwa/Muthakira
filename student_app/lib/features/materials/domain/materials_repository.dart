import 'material_models.dart';

/// Student-owned materials and their generation jobs. All charges are server-side.
abstract interface class MaterialsRepository {
  Future<List<MaterialItem>> listMaterials();

  Future<MaterialItem> addText({
    required String classLevel,
    required String subject,
    required String language,
    required String text,
  });

  Future<MaterialItem> addFile({
    required String classLevel,
    required String subject,
    required String language,
    required List<int> bytes,
    required String fileName,
    required String contentType,
  });

  /// Starts an immediate-ready run. The operation key is stable, so a retry
  /// after a lost response resumes the same run instead of paying twice.
  Future<GenerationRun> startGeneration(
    String materialId, {
    required int count,
    required String operationKey,
  });

  /// Reads the run by its key; costs nothing and never retries the work.
  Future<GenerationRun> generationRun(String operationKey);

  Future<List<GenerationJob>> listGenerations();

  Future<GenerationJob> generation(String id);
}
