import 'package:flutter/material.dart';

import '../data/repositories/api_collaboration_repository.dart';
import '../domain/repositories/collaboration_repository.dart';
import 'widgets/activity_list.dart';

class JobActivityScreen extends StatelessWidget {
  const JobActivityScreen({super.key, required this.jobId, this.repository});

  final String jobId;
  final ICollaborationRepository? repository;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Hoạt động của tin')),
    body: ActivityList(
      repository: repository ?? ApiCollaborationRepository(),
      jobId: jobId,
    ),
  );
}
