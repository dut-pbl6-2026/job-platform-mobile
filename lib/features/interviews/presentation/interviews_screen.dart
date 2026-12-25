import 'package:flutter/material.dart';

import '../../../core/services/file_saver.dart';
import '../../../core/session/auth_session.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_view.dart';
import '../../auth/domain/models/user_model.dart';
import '../data/repositories/api_interview_repository.dart';
import '../domain/models/interview_model.dart';
import '../domain/repositories/interview_repository.dart';
import 'interview_labels.dart';
import 'interview_tile.dart';

/// Interviews of the signed-in user (INTV-01/INTV-03).
class InterviewsScreen extends StatefulWidget {
  const InterviewsScreen({
    super.key,
    this.repository,
    this.fileSaver = const DeviceFileSaver(),
    this.isRecruiter,
  });

  final IInterviewRepository? repository;
  final IFileSaver fileSaver;

  /// Overrides the signed-in role (used by tests).
  final bool? isRecruiter;

  @override
  State<InterviewsScreen> createState() => _InterviewsScreenState();
}

class _InterviewsScreenState extends State<InterviewsScreen> {
  late final IInterviewRepository _repository =
      widget.repository ?? ApiInterviewRepository();

  List<InterviewModel>? _interviews;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final interviews = await _repository.getInterviews();
      if (!mounted) return;
      setState(() {
        _interviews = interviews;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Không tải được lịch phỏng vấn.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Lịch phỏng vấn')),
    body: RefreshIndicator(onRefresh: _load, child: _body()),
  );

  Widget _body() {
    final interviews = _interviews;
    if (interviews == null) {
      if (_loading) return const ListSkeleton();
      return StateView.error(title: _error!, onRetry: _load);
    }
    if (interviews.isEmpty) {
      return const StateView(
        icon: Icons.event_busy_outlined,
        title: 'Chưa có lịch phỏng vấn',
        message:
            'Khi có lời mời, buổi phỏng vấn sẽ xuất hiện ở đây và trong email của bạn.',
      );
    }

    final now = DateTime.now();
    final upcoming = <InterviewModel>[];
    final past = <InterviewModel>[];
    final cancelled = <InterviewModel>[];
    for (final item in interviews) {
      final ends = item.endsAt;
      if (ends != null && ends.isBefore(now)) {
        past.add(item);
      } else if (item.isCancelled) {
        cancelled.add(item);
      } else {
        upcoming.add(item);
      }
    }
    int byStart(InterviewModel a, InterviewModel b) =>
        (a.startsAtUtc ?? now).compareTo(b.startsAtUtc ?? now);
    upcoming.sort(byStart);
    past.sort((a, b) => byStart(b, a));

    final recruiter =
        widget.isRecruiter ??
        AuthSession.instance.resolvedRole == UserRole.recruiter;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.lg),
      children: [
        Text(
          'Thời gian theo ${timeZoneLabel(now)}',
          style: context.text.bodySmall,
        ),
        for (final (title, items) in [
          ('Sắp tới', upcoming),
          ('Đã hủy', cancelled),
          ('Đã qua', past),
        ])
          if (items.isNotEmpty) ...[
            const SizedBox(height: AppSpace.lg),
            Text(title, style: context.text.titleLarge),
            for (final item in items) ...[
              const SizedBox(height: AppSpace.sm),
              InterviewCard(
                interview: item,
                repository: _repository,
                fileSaver: widget.fileSaver,
                isRecruiter: recruiter,
                onChanged: _load,
              ),
            ],
          ],
      ],
    );
  }
}
