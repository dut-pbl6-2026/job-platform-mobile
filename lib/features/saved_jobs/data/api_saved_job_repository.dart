import 'package:dio/dio.dart';

import '../../../core/error/save_failure.dart';
import '../../../core/network/dio_provider.dart';
import '../../jobs/domain/models/job_model.dart';
import '../domain/saved_job_repository.dart';

class ApiSavedJobRepository implements ISavedJobRepository {
  ApiSavedJobRepository({Dio? dio}) : _dio = dio ?? DioProvider.instance.dio;

  final Dio _dio;

  Future<T> _call<T>(Future<T> Function() request, String fallback) async {
    try {
      return await request();
    } on DioException catch (e) {
      throw SaveFailure.fromDio(
        e,
        fallback: fallback,
        messages: const {404: 'Tin tuyển dụng không còn tồn tại.'},
      );
    }
  }

  @override
  Future<SavedJobPage> list({int page = 1}) => _call(() async {
    final response = await _dio.get(
      '/api/saved-jobs',
      queryParameters: {'page': page, 'size': 20},
    );
    final data = response.data as Map;
    return SavedJobPage(
      totalPages: (data['totalPages'] as num?)?.toInt() ?? 1,
      items: [
        for (final item in (data['items'] as List).whereType<Map>())
          if (item['job'] is Map)
            SavedJob(
              job: JobModel.fromJson(Map<String, dynamic>.from(item['job'])),
              status: '${item['status']}',
            ),
      ],
    );
  }, 'Không tải được việc đã lưu.');

  // The API has no single-job lookup, so the list is scanned.
  @override
  Future<bool> isSaved(String jobId) async {
    var page = 1;
    while (true) {
      final result = await list(page: page);
      if (result.items.any((item) => item.job.id == jobId)) return true;
      if (page >= result.totalPages) return false;
      page++;
    }
  }

  @override
  Future<void> save(String jobId) => _call(
    () async => await _dio.put('/api/saved-jobs/$jobId'),
    'Không lưu được việc làm.',
  );

  @override
  Future<void> unsave(String jobId) => _call(
    () async => await _dio.delete('/api/saved-jobs/$jobId'),
    'Không bỏ lưu được việc làm.',
  );
}
