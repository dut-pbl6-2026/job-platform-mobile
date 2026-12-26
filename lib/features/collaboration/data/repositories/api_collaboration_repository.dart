import 'package:dio/dio.dart';

import '../../../../core/error/save_failure.dart';
import '../../../../core/network/dio_provider.dart';
import '../../domain/models/collaboration_models.dart';
import '../../domain/repositories/collaboration_repository.dart';

/// Status copy shared by the hiring collaboration endpoints.
const collaborationMessages = {
  403: 'Bạn chỉ có quyền xem hoặc không thuộc nhóm tuyển dụng của tin này.',
  404: 'Không tìm thấy dữ liệu này trong công ty của bạn.',
  503: 'Danh bạ công ty đang tạm ngừng. Vui lòng thử lại sau.',
};

/// Runs a collaboration request and turns its failure into a [SaveFailure].
Future<T> collaborationCall<T>(
  Future<T> Function() request, {
  required String fallback,
  Map<int, String> messages = const {},
  Map<String, String> codes = const {},
}) async {
  try {
    return await request();
  } on DioException catch (e) {
    throw SaveFailure.fromDio(
      e,
      fallback: fallback,
      messages: {...collaborationMessages, ...messages},
      codes: codes,
    );
  }
}

class ApiCollaborationRepository implements ICollaborationRepository {
  ApiCollaborationRepository({Dio? dio})
    : _dio = dio ?? DioProvider.instance.dio;

  final Dio _dio;

  static const _save = 'Không lưu được thay đổi. Vui lòng thử lại.';

  Future<dynamic> _get(
    String path,
    String fallback, [
    Map<String, Object?>? query,
  ]) => collaborationCall(
    () async => (await _dio.get(path, queryParameters: query)).data,
    fallback: fallback,
  );

  Future<void> _write(
    Future<Response<dynamic>> Function() request, {
    Map<int, String> messages = const {},
  }) => collaborationCall(
    () async => await request(),
    fallback: _save,
    messages: messages,
  );

  @override
  Future<List<CompanyMember>> getDirectory() async {
    final data = await _get(
      '/api/hiring-teams/directory',
      'Không tải được danh bạ công ty.',
    );
    return parseList((data as Map)['items'], CompanyMember.fromJson);
  }

  @override
  Future<List<HiringTeam>> getTeams(String jobId) async => parseList(
    await _get(
      '/api/jobs/$jobId/hiring-teams',
      'Không tải được nhóm tuyển dụng.',
    ),
    HiringTeam.fromJson,
  );

  @override
  Future<void> createTeam(String jobId, String name) => _write(
    () => _dio.post('/api/jobs/$jobId/hiring-teams', data: {'name': name}),
  );

  @override
  Future<void> renameTeam(String teamId, String name) =>
      _write(() => _dio.put('/api/hiring-teams/$teamId', data: {'name': name}));

  @override
  Future<void> deleteTeam(String teamId) =>
      _write(() => _dio.delete('/api/hiring-teams/$teamId'));

  @override
  Future<void> addMember(String teamId, String userId, String role) => _write(
    () => _dio.post(
      '/api/hiring-teams/$teamId/members',
      data: {'userId': userId, 'role': role},
    ),
    messages: const {409: 'Người này đã ở trong nhóm.'},
  );

  static const _lastOwner = {409: 'Nhóm phải còn ít nhất một chủ nhóm.'};

  @override
  Future<void> changeMemberRole(String teamId, String userId, String role) =>
      _write(
        () => _dio.put(
          '/api/hiring-teams/$teamId/members/$userId',
          data: {'role': role},
        ),
        messages: _lastOwner,
      );

  @override
  Future<void> removeMember(String teamId, String userId) => _write(
    () => _dio.delete('/api/hiring-teams/$teamId/members/$userId'),
    messages: _lastOwner,
  );

  @override
  Future<List<String>> getAssignees(String applicationId) async => parseList(
    await _get(
      '/api/applications/$applicationId/assignments',
      'Không tải được người phụ trách.',
    ),
    (json) => '${json['userId']}',
  );

  @override
  Future<void> assign(String applicationId, String userId) => _write(
    () => _dio.post(
      '/api/applications/$applicationId/assignments',
      data: {'userId': userId},
    ),
    messages: const {409: 'Người này đã được phân công.'},
  );

  @override
  Future<void> unassign(String applicationId, String userId) => _write(
    () => _dio.delete('/api/applications/$applicationId/assignments/$userId'),
  );

  @override
  Future<ApplicationDetail> getApplication(String applicationId) async {
    final data = await _get(
      '/api/applications/$applicationId',
      'Không tải được hồ sơ ứng tuyển.',
    );
    return ApplicationDetail.fromJson(Map<String, dynamic>.from(data as Map));
  }

  @override
  Future<void> moveStage(
    String applicationId,
    String stageId,
    String? expectedStageId,
  ) => _write(
    () => _dio.put(
      '/api/applications/$applicationId/stage',
      data: {'stageId': stageId, 'expectedStageId': expectedStageId},
    ),
    messages: const {
      409: 'Ứng viên vừa được người khác chuyển giai đoạn. Đã tải lại.',
    },
  );

  @override
  Future<ActivityPage> getActivity({
    String? jobId,
    String? applicationId,
    int page = 0,
  }) async {
    final path = applicationId != null
        ? '/api/applications/$applicationId/activity'
        : '/api/jobs/$jobId/activity';
    final data = await _get(path, 'Không tải được hoạt động.', {
      'page': page,
      'size': 20,
    });
    final items = parseList((data as Map)['items'], ActivityEntry.fromJson);
    return ActivityPage(
      items: items,
      total: (data['total'] as num?)?.toInt() ?? items.length,
    );
  }
}
