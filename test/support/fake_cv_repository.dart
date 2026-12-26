import 'dart:typed_data';

import 'package:job_platform_mobile/core/error/save_failure.dart';
import 'package:job_platform_mobile/features/cv/data/repositories/mock_cv_repository.dart';
import 'package:job_platform_mobile/features/cv/domain/models/cv_model.dart';

/// The mock CV, or an empty one, with a controllable PDF export.
class FakeCvRepository extends MockCvRepository {
  FakeCvRepository({this.empty = false, this.failExport = false, this.size});

  final bool empty;
  bool failExport;

  /// Size of the rendered PDF in bytes.
  final int? size;
  int exports = 0;

  @override
  Future<CvModel> getCv() async => empty
      ? const CvModel(locale: 'vi', fullName: 'Nguyễn Văn An')
      : await super.getCv();

  @override
  Future<CvFile> export(String format) async {
    exports++;
    if (failExport) throw const SaveFailure('renderer down');
    return CvFile(name: 'cv-20261226.pdf', bytes: Uint8List(size ?? 2048));
  }
}
