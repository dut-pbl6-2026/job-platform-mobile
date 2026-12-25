import 'package:flutter/foundation.dart';

/// One ordered hiring stage of a job (COLLAB-04).
@immutable
class PipelineStageModel {
  final String id;
  final String jobId;
  final String name;
  final int sortOrder;
  final String kind;

  const PipelineStageModel({
    required this.id,
    required this.jobId,
    required this.name,
    this.sortOrder = 0,
    this.kind = 'Active',
  });

  factory PipelineStageModel.fromJson(Map<String, dynamic> json) =>
      PipelineStageModel(
        id: (json['id'] ?? '').toString(),
        jobId: (json['jobId'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
        kind: (json['kind'] ?? 'Active').toString(),
      );
}
