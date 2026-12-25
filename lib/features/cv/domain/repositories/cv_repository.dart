import '../models/cv_model.dart';

/// The candidate's CV aggregate (CVB-02..CVB-06) served by profile-svc.
/// Writes throw `SaveFailure`.
abstract class ICvRepository {
  Future<CvModel> getCv();

  Future<CvCatalog> getTemplates();

  /// [version] is the `documentVersion` the change is based on.
  Future<void> updateConfig({
    String? templateCode,
    String? styleJson,
    List<String>? sectionOrder,
    String? locale,
    int? version,
  });

  Future<List<CvSupplement>> getSupplements();

  Future<void> createSupplement(Map<String, Object?> body);

  Future<void> updateSupplement(String id, Map<String, Object?> body);

  Future<void> deleteSupplement(String id);

  /// Copies a supplement into the profile.
  Future<void> promoteSupplement(String id);

  /// [format] is `pdf`, `json` or `markdown`.
  Future<CvFile> export(String format);
}
