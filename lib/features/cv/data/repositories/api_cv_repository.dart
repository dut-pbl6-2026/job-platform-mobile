import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/config/mock_fallback.dart';
import '../../../../core/error/save_failure.dart';
import '../../../../core/network/dio_provider.dart';
import '../../domain/models/cv_model.dart';
import '../../domain/repositories/cv_repository.dart';
import 'mock_cv_repository.dart';

/// The CV aggregate through the API gateway only (Section 1.1). The CV read may
/// fall back to the mock CV when mocks are enabled and the failure is
/// transport/5xx; writes and exports never do.
class ApiCvRepository implements ICvRepository {
  final Dio _dio;
  final MockCvRepository _fallback = MockCvRepository();
  final bool _enableMocks;

  ApiCvRepository({Dio? dio, bool? enableMockFallback})
    : _dio = dio ?? DioProvider.instance.dio,
      _enableMocks = enableMockFallback ?? kEnableMocks;

  @override
  Future<CvModel> getCv() async {
    try {
      final response = await _dio.get('/api/cv');
      return CvModel.fromJson(Map<String, dynamic>.from(response.data as Map));
    } on DioException catch (e) {
      if (!shouldUseMockFallback(
        enabled: _enableMocks,
        statusCode: e.response?.statusCode,
      )) {
        if (kDebugMode) {
          debugPrint(
            'Fetch CV through Gateway failed (${e.response?.statusCode ?? e.type}).',
          );
        }
        rethrow;
      }
      return _fallback.getCv();
    }
  }

  @override
  Future<CvCatalog> getTemplates() async {
    final response = await _dio.get('/api/cv/templates');
    return CvCatalog.fromJson(Map<String, dynamic>.from(response.data as Map));
  }

  @override
  Future<void> updateConfig({
    String? templateCode,
    String? styleJson,
    List<String>? sectionOrder,
    String? locale,
    int? version,
  }) => _write(
    () => _dio.put(
      '/api/cv',
      data: {
        'templateCode': ?templateCode,
        'styleJson': ?styleJson,
        'sectionOrder': ?sectionOrder,
        'locale': ?locale,
        'version': ?version,
      },
    ),
    fallback: 'Không lưu được thiết lập CV. Vui lòng thử lại.',
    messages: const {
      409: 'CV vừa được thay đổi ở nơi khác. Hãy mở lại và lưu lần nữa.',
    },
  );

  @override
  Future<List<CvSupplement>> getSupplements() async {
    final response = await _dio.get('/api/cv/supplements');
    return [
      for (final item in (response.data as List).whereType<Map>())
        CvSupplement.fromJson(Map<String, dynamic>.from(item)),
    ];
  }

  @override
  Future<void> createSupplement(Map<String, Object?> body) => _write(
    () => _dio.post('/api/cv/supplements', data: body),
    fallback: 'Không thêm được nội dung. Vui lòng thử lại.',
  );

  @override
  Future<void> updateSupplement(String id, Map<String, Object?> body) => _write(
    () => _dio.put('/api/cv/supplements/$id', data: body),
    fallback: 'Không lưu được nội dung. Vui lòng thử lại.',
  );

  @override
  Future<void> deleteSupplement(String id) => _write(
    () => _dio.delete('/api/cv/supplements/$id'),
    fallback: 'Không xóa được nội dung. Vui lòng thử lại.',
  );

  @override
  Future<void> promoteSupplement(String id) => _write(
    () => _dio.post('/api/cv/supplements/$id/promote'),
    fallback: 'Không lưu được vào hồ sơ. Vui lòng thử lại.',
    messages: const {
      400:
          'Còn thiếu thông tin để lưu vào hồ sơ. Kinh nghiệm cần công ty và ngày bắt đầu; học vấn cần ngày bắt đầu; ngoại ngữ cần trình độ; liên kết cần địa chỉ.',
      409: 'Mục này đã được lưu vào hồ sơ.',
    },
  );

  @override
  Future<CvFile> export(String format) async {
    try {
      final response = await _dio.get<List<int>>(
        '/api/cv/export',
        queryParameters: {'format': format},
        options: Options(responseType: ResponseType.bytes),
      );
      final extension = format == 'markdown' ? 'md' : format;
      final disposition = response.headers.value('content-disposition') ?? '';
      final name = RegExp(
        r'filename="?([^";]+)',
      ).firstMatch(disposition)?.group(1);
      return CvFile(
        name: name ?? 'cv.$extension',
        bytes: Uint8List.fromList(response.data ?? const []),
      );
    } on DioException catch (e) {
      throw SaveFailure.fromDio(
        e,
        fallback: 'Không xuất được CV. Vui lòng thử lại.',
        messages: const {
          422: 'Không dựng được tệp PDF từ nội dung CV hiện tại.',
          503:
              'Dịch vụ xuất PDF đang tạm ngừng. Thử lại sau hoặc xuất Markdown.',
        },
      );
    }
  }

  Future<void> _write(
    Future<Response<dynamic>> Function() request, {
    required String fallback,
    Map<int, String> messages = const {},
  }) async {
    try {
      await request();
    } on DioException catch (e) {
      throw SaveFailure.fromDio(e, fallback: fallback, messages: messages);
    }
  }
}
