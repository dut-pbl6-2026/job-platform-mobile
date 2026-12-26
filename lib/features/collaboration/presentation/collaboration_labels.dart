import '../../../core/theme/app_theme.dart';
import '../domain/models/collaboration_models.dart';

const teamRoleLabels = {
  'Owner': 'Chủ nhóm',
  'Reviewer': 'Người đánh giá',
  'Observer': 'Người theo dõi',
};

const taskStatusLabels = {
  'Todo': 'Cần làm',
  'InProgress': 'Đang làm',
  'Blocked': 'Bị chặn',
  'Done': 'Đã xong',
  'Cancelled': 'Đã hủy',
};

const taskPriorityLabels = {
  'Low': 'Thấp',
  'Normal': 'Bình thường',
  'High': 'Cao',
  'Urgent': 'Khẩn cấp',
};

const applicationStatusLabels = {
  'Pending': 'Chờ xem',
  'Reviewed': 'Đã xem',
  'Shortlisted': 'Phù hợp',
  'Accepted': 'Được nhận',
  'Rejected': 'Từ chối',
  'Cancelled': 'Đã hủy',
};

AppTone taskStatusTone(String status) => switch (status) {
  'InProgress' => AppTone.info,
  'Blocked' => AppTone.warning,
  'Done' => AppTone.success,
  _ => AppTone.neutral,
};

/// Accepts the server value or the Vietnamese label used by the recruiter list.
AppTone applicationStatusTone(String status) =>
    switch (applicationStatusLabels[status] ?? status) {
      'Được nhận' || 'Phù hợp' => AppTone.success,
      'Đã xem' => AppTone.info,
      'Từ chối' => AppTone.danger,
      'Đã hủy' => AppTone.neutral,
      _ => AppTone.warning,
    };

/// One Vietnamese sentence for a feed entry. Unknown types stay readable and
/// never show the raw code.
String activitySentence(
  ActivityEntry entry,
  String Function(String userId) userName,
) {
  final actor = entry.actorName?.trim().isNotEmpty == true
      ? entry.actorName!
      : 'Một thành viên';
  final who = entry.subjectUserId == null
      ? 'một thành viên'
      : userName(entry.subjectUserId!);
  final label = entry.label == null ? '' : ' "${entry.label}"';
  final from = entry.from ?? '';
  final to = entry.to ?? '';
  String status(String value) => taskStatusLabels[value] ?? value;
  String role(String value) => teamRoleLabels[value] ?? value;

  final action = switch (entry.type) {
    'note.created' => 'đã thêm một ghi chú',
    'note.updated' => 'đã sửa một ghi chú',
    'note.deleted' => 'đã xóa một ghi chú',
    'assignment.added' => 'đã phân công $who',
    'assignment.removed' => 'đã bỏ phân công $who',
    'stage.created' => 'đã tạo giai đoạn$label',
    'stage.updated' => 'đã cập nhật giai đoạn$label',
    'stage.deleted' => 'đã xóa giai đoạn$label',
    'application.stage_moved' =>
      from.isEmpty
          ? 'đã chuyển ứng viên sang "$to"'
          : 'đã chuyển ứng viên từ "$from" sang "$to"',
    'task.created' => 'đã tạo công việc$label',
    'task.updated' => 'đã cập nhật công việc$label',
    'task.deleted' => 'đã xóa công việc$label',
    'task.assigned' => 'đã giao công việc$label cho $who',
    'task.status_changed' => 'đã chuyển công việc$label sang "${status(to)}"',
    'task.checklist_item_added' => 'đã thêm mục "$to" vào công việc$label',
    'task.checklist_item_removed' => 'đã xóa mục "$from" khỏi công việc$label',
    'task.checklist_item_completed' => 'đã hoàn thành mục "$to"',
    'task.checklist_item_reopened' => 'đã mở lại mục "$to"',
    'team.created' => 'đã tạo nhóm$label',
    'team.renamed' => 'đã đổi tên nhóm "$from" thành "$to"',
    'team.deleted' => 'đã xóa nhóm$label',
    'team.member_added' => 'đã thêm $who vào nhóm$label (${role(to)})',
    'team.member_removed' => 'đã xóa $who khỏi nhóm$label',
    'team.member_role_changed' => 'đã đổi vai trò của $who thành "${role(to)}"',
    _ => 'đã cập nhật hồ sơ tuyển dụng',
  };
  return '$actor $action';
}
