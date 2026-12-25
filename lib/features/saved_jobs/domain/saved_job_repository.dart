import 'package:flutter/foundation.dart';

import '../../jobs/domain/models/job_model.dart';

@immutable
class SavedJob {
  const SavedJob({required this.job, this.status = 'Published'});

  final JobModel job;

  /// Posting status from job-svc; anything but `Published` no longer accepts
  /// applications.
  final String status;

  bool get isOpen => status == 'Published' || status == 'Active';
}

@immutable
class SavedJobPage {
  const SavedJobPage({required this.items, this.totalPages = 1});

  final List<SavedJob> items;
  final int totalPages;
}

/// Jobs a candidate bookmarked. Writes throw `SaveFailure`.
abstract class ISavedJobRepository {
  /// [page] is 1-based.
  Future<SavedJobPage> list({int page = 1});

  Future<bool> isSaved(String jobId);

  Future<void> save(String jobId);

  Future<void> unsave(String jobId);
}
