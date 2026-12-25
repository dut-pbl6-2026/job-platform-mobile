import 'package:flutter/foundation.dart';

/// One checklist entry of a recruiter task (TASK-01/TASK-02).
@immutable
class RecruiterChecklistItem {
  final String id;
  final String label;
  final bool isDone;

  const RecruiterChecklistItem({
    required this.id,
    required this.label,
    this.isDone = false,
  });

  factory RecruiterChecklistItem.fromJson(Map<String, dynamic> json) {
    return RecruiterChecklistItem(
      id: (json['id'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      isDone: json['isDone'] == true,
    );
  }

  RecruiterChecklistItem copyWith({bool? isDone}) {
    return RecruiterChecklistItem(
      id: id,
      label: label,
      isDone: isDone ?? this.isDone,
    );
  }
}

/// A task assigned to a recruiter, with its checklist (TASK-01/TASK-02).
@immutable
class RecruiterTask {
  final String id;
  final String title;
  final String status;
  final String priority;
  final DateTime? dueAt;
  final bool isOverdue;
  final List<RecruiterChecklistItem> checklist;
  final String? description;
  final String? assigneeId;
  final String? applicationId;
  final String visibility;

  const RecruiterTask({
    required this.id,
    required this.title,
    this.status = 'Todo',
    this.priority = 'Normal',
    this.dueAt,
    this.isOverdue = false,
    this.checklist = const [],
    this.description,
    this.assigneeId,
    this.applicationId,
    this.visibility = 'Team',
  });

  bool get isOpen => status != 'Done' && status != 'Cancelled';

  bool get isDone => status == 'Done';

  int get doneCount => checklist.where((item) => item.isDone).length;

  factory RecruiterTask.fromJson(Map<String, dynamic> json) {
    final rawChecklist = json['checklist'];
    return RecruiterTask(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      status: (json['status'] ?? 'Todo').toString(),
      priority: (json['priority'] ?? 'Normal').toString(),
      dueAt: DateTime.tryParse(json['dueAtUtc']?.toString() ?? ''),
      isOverdue: json['isOverdue'] == true,
      description: json['description']?.toString(),
      assigneeId: json['assigneeId']?.toString(),
      applicationId: json['applicationId']?.toString(),
      visibility: (json['visibility'] ?? 'Team').toString(),
      checklist: rawChecklist is List
          ? rawChecklist
                .whereType<Map>()
                .map(
                  (item) => RecruiterChecklistItem.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : const [],
    );
  }

  RecruiterTask copyWith({
    String? status,
    List<RecruiterChecklistItem>? checklist,
  }) {
    return RecruiterTask(
      id: id,
      title: title,
      status: status ?? this.status,
      priority: priority,
      dueAt: dueAt,
      isOverdue: isOverdue,
      checklist: checklist ?? this.checklist,
      description: description,
      assigneeId: assigneeId,
      applicationId: applicationId,
      visibility: visibility,
    );
  }
}
