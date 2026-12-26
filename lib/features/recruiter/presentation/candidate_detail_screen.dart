import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/error/error_mapper.dart';
import '../../../core/error/save_failure.dart';
import '../../../core/services/file_saver.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/state_view.dart';
import '../../applications/data/repositories/api_application_repository.dart';
import '../../collaboration/data/repositories/api_collaboration_repository.dart';
import '../../collaboration/data/repositories/mock_collaboration_repository.dart';
import '../../collaboration/data/repositories/mock_note_repository.dart';
import '../../collaboration/domain/models/collaboration_models.dart';
import '../../collaboration/domain/repositories/collaboration_repository.dart';
import '../../collaboration/domain/repositories/note_repository.dart';
import '../../collaboration/presentation/collaboration_labels.dart';
import '../../collaboration/presentation/widgets/activity_list.dart';
import '../../collaboration/presentation/widgets/application_notes_panel.dart';
import '../../collaboration/presentation/widgets/member_picker.dart';
import '../../interviews/data/repositories/api_interview_repository.dart';
import '../../interviews/data/repositories/mock_interview_repository.dart';
import '../../interviews/domain/models/interview_model.dart';
import '../../interviews/domain/repositories/interview_repository.dart';
import '../../interviews/presentation/interview_tile.dart';
import '../../interviews/presentation/schedule_interview_screen.dart';
import '../data/repositories/api_pipeline_stage_repository.dart';
import '../data/repositories/api_recruiter_task_repository.dart';
import '../data/repositories/mock_pipeline_stage_repository.dart';
import '../data/repositories/mock_recruiter_task_repository.dart';
import '../domain/models/pipeline_stage.dart';
import '../domain/models/recruiter_models.dart';
import '../domain/models/recruiter_task.dart';
import '../domain/repositories/pipeline_stage_repository.dart';
import '../domain/repositories/recruiter_repository.dart';
import '../domain/repositories/recruiter_task_repository.dart';
import 'hiring_stages_screen.dart';
import 'widgets/task_card.dart';

/// One candidate's application: status, stage, people, interviews, notes, tasks
/// and history. Mock recruiter mode uses mock collaboration data as well.
class CandidateDetailScreen extends StatefulWidget {
  const CandidateDetailScreen({
    super.key,
    required this.candidate,
    required this.repository,
    this.onStatusChanged,
    this.collaboration,
    this.notes,
    this.tasks,
    this.interviews,
    this.stages,
    this.fileSaver = const DeviceFileSaver(),
  });

  final CandidateApplication candidate;
  final IRecruiterRepository repository;
  final ValueChanged<String>? onStatusChanged;
  final ICollaborationRepository? collaboration;
  final INoteRepository? notes;
  final IRecruiterTaskRepository? tasks;
  final IInterviewRepository? interviews;
  final IPipelineStageRepository? stages;
  final IFileSaver fileSaver;

  @override
  State<CandidateDetailScreen> createState() => _CandidateDetailScreenState();
}

const _statuses = ['Chờ xem', 'Đã xem', 'Phù hợp', 'Được nhận', 'Từ chối'];

/// The server only accepts an invite while the application is still undecided.
const _interviewable = {'Chờ xem', 'Đã xem', 'Phù hợp'};

class _CandidateDetailScreenState extends State<CandidateDetailScreen> {
  late final bool _mock = widget.repository.isMock;
  late final ICollaborationRepository _collaboration =
      widget.collaboration ??
      (_mock ? MockCollaborationRepository() : ApiCollaborationRepository());
  late final IRecruiterTaskRepository _tasksRepository =
      widget.tasks ??
      (_mock ? MockRecruiterTaskRepository() : ApiRecruiterTaskRepository());
  late final IInterviewRepository _interviewRepository =
      widget.interviews ??
      (_mock ? MockInterviewRepository() : ApiInterviewRepository());
  late final IPipelineStageRepository _stageRepository =
      widget.stages ??
      (_mock ? MockPipelineStageRepository() : ApiPipelineStageRepository());
  late final INoteRepository? _noteRepository =
      widget.notes ?? (_mock ? MockNoteRepository() : null);

  late String _status = widget.candidate.status;
  ApplicationDetail? _detail;
  List<PipelineStageModel> _stages = const [];
  List<String> _assignees = const [];
  Map<String, String> _names = const {};
  List<InterviewModel> _interviews = const [];
  List<RecruiterTask>? _tasks;
  String? _detailError;
  String? _peopleError;
  String? _interviewError;
  String? _taskError;
  bool _updating = false;

  String get _id => widget.candidate.id;

  @override
  void initState() {
    super.initState();
    _loadDetail();
    _loadPeople();
    _loadInterviews();
    _loadTasks();
  }

  static String _message(Object error, String fallback) =>
      error is SaveFailure ? error.message : fallback;

  Future<void> _loadDetail() async {
    try {
      final detail = await _collaboration.getApplication(_id);
      final stages = await _stageRepository.getStages(widget.candidate.jobId);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _stages = [...stages]
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        _detailError = null;
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => _detailError = _message(e, 'Không tải được giai đoạn hồ sơ.'),
        );
      }
    }
  }

  Future<void> _loadPeople() async {
    try {
      final assignees = await _collaboration.getAssignees(_id);
      if (!mounted) return;
      setState(() {
        _assignees = assignees;
        _peopleError = null;
      });
      final members = await _collaboration.getDirectory();
      if (mounted) {
        setState(
          () => _names = {for (final m in members) m.userId: m.fullName},
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _peopleError = _message(e, 'Không tải được người phụ trách.'),
        );
      }
    }
  }

  Future<void> _loadInterviews() async {
    try {
      final all = await _interviewRepository.getInterviews();
      if (!mounted) return;
      setState(() {
        _interviews = [
          for (final item in all)
            if (item.applicationId == _id) item,
        ];
        _interviewError = null;
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => _interviewError = _message(e, 'Không tải được lịch phỏng vấn.'),
        );
      }
    }
  }

  Future<void> _loadTasks() async {
    try {
      final tasks = await _tasksRepository.getApplicationTasks(_id);
      if (!mounted) return;
      setState(() {
        _tasks = tasks;
        _taskError = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _taskError = _message(e, 'Không tải được công việc.'));
      }
    }
  }

  Future<void> _updateStatus(String status) async {
    final rejecting = status == 'Từ chối';
    if (rejecting || status == 'Được nhận') {
      final confirmed = await confirmAction(
        context,
        title: rejecting ? 'Từ chối ứng viên?' : 'Nhận ứng viên?',
        message: rejecting
            ? '${widget.candidate.name} sẽ được thông báo và các lịch phỏng '
                  'vấn sắp tới sẽ bị hủy.'
            : '${widget.candidate.name} sẽ được thông báo đã trúng tuyển.',
        confirmLabel: rejecting ? 'Từ chối' : 'Nhận ứng viên',
        confirmKey: const Key('confirm_status'),
        destructive: rejecting,
      );
      if (!confirmed || !mounted) return;
    }
    setState(() => _updating = true);
    String message;
    try {
      final ok = await widget.repository.updateCandidateStatus(_id, status);
      if (ok) {
        _status = status;
        widget.onStatusChanged?.call(status);
        message = 'Đã cập nhật trạng thái ứng viên thành: $status';
        await _loadDetail();
        // Rejecting a candidate also calls off their upcoming interviews.
        await _loadInterviews();
      } else {
        message = 'Không thể cập nhật trạng thái ứng viên. Vui lòng thử lại.';
      }
    } catch (e) {
      message = failureMessage(
        e,
        fallback: 'Không cập nhật được trạng thái ứng viên. Vui lòng thử lại.',
      );
    }
    if (!mounted) return;
    setState(() => _updating = false);
    showAppSnack(context, message);
  }

  Future<void> _openCv() async {
    final candidate = widget.candidate;
    final url = candidate.cvUrl?.trim() ?? '';
    if (ApiApplicationRepository.isGatewayCvPath(url)) {
      try {
        final bytes = await widget.repository.downloadCvBytes(url);
        final saved = await widget.fileSaver.save(candidate.cvName, bytes);
        if (saved && mounted) {
          showAppSnack(context, 'Đã lưu ${candidate.cvName}');
        }
      } catch (e) {
        if (!mounted) return;
        showAppSnack(
          context,
          e is ApplicationRepositoryException
              ? e.message
              : 'Không thể tải tệp CV: ${candidate.cvName}',
        );
      }
      return;
    }

    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme.toLowerCase() != 'https' ||
        uri.host.isEmpty) {
      showAppSnack(context, 'Hồ sơ này chưa có tệp CV tải được.');
      return;
    }
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) {
      showAppSnack(context, 'Đã sao chép liên kết tải CV: ${candidate.cvName}');
    }
  }

  /// The server's allowed transitions, one sheet away from the primary action.
  Future<void> _changeStatus() async {
    final allowed = _detail?.nextStatuses
        ?.map((s) => applicationStatusLabels[s] ?? s)
        .toSet();
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
              child: Text('Đổi trạng thái', style: context.text.titleLarge),
            ),
            for (final status in _statuses)
              if (status == _status ||
                  allowed == null ||
                  allowed.contains(status))
                ListTile(
                  key: Key('status_option_$status'),
                  selected: status == _status,
                  title: Text(
                    status,
                    style: status == 'Từ chối'
                        ? TextStyle(color: context.palette.danger.ink)
                        : null,
                  ),
                  trailing: status == _status
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () => Navigator.of(context).pop(status),
                ),
          ],
        ),
      ),
    );
    if (picked == null || picked == _status || !mounted) return;
    await _updateStatus(picked);
  }

  Future<void> _openStages() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => HiringStagesScreen(
          jobId: widget.candidate.jobId,
          repository: _stageRepository,
        ),
      ),
    );
    await _loadDetail();
  }

  Future<void> _moveStage() async {
    final current = _detail?.pipelineStageId;
    // An empty id means "set up the process first".
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
              child: Text(
                'Chuyển sang giai đoạn',
                style: context.text.titleLarge,
              ),
            ),
            if (_stages.isEmpty) ...[
              const ListTile(title: Text('Tin này chưa có giai đoạn nào.')),
              Padding(
                padding: const EdgeInsets.all(AppSpace.lg),
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(''),
                  child: const Text('Thiết lập quy trình'),
                ),
              ),
            ],
            for (final stage in _stages)
              ListTile(
                title: Text(stage.name),
                trailing: stage.id == current
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => Navigator.of(context).pop(stage.id),
              ),
          ],
        ),
      ),
    );
    if (picked == null || picked == current || !mounted) return;
    if (picked.isEmpty) return _openStages();
    try {
      await _collaboration.moveStage(_id, picked, current);
      if (mounted) showAppSnack(context, 'Đã chuyển giai đoạn.');
    } on SaveFailure catch (e) {
      if (mounted) showAppSnack(context, e.message);
    }
    await _loadDetail();
    await _loadTasks();
  }

  Future<void> _schedule() async {
    final saved = await ScheduleInterviewScreen.open(
      context,
      repository: _interviewRepository,
      applicationId: _id,
    );
    if (saved) await _loadInterviews();
  }

  Future<void> _addAssignee() async {
    final member = await showMemberPicker(
      context,
      repository: _collaboration,
      title: 'Phân công cho',
      exclude: _assignees.toSet(),
    );
    if (member == null || !mounted) return;
    try {
      await _collaboration.assign(_id, member.userId);
    } on SaveFailure catch (e) {
      if (mounted) showAppSnack(context, e.message);
    }
    await _loadPeople();
  }

  Future<void> _unassign(String userId) async {
    try {
      await _collaboration.unassign(_id, userId);
    } on SaveFailure catch (e) {
      if (mounted) showAppSnack(context, e.message);
    }
    await _loadPeople();
  }

  @override
  Widget build(BuildContext context) {
    final candidate = widget.candidate;
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(candidate.name, overflow: TextOverflow.ellipsis),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Tổng quan'),
              Tab(text: 'Ghi chú'),
              Tab(text: 'Công việc'),
              Tab(text: 'Hoạt động'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _overview(),
            ListView(
              padding: const EdgeInsets.all(AppSpace.lg),
              children: [
                ApplicationNotesPanel(
                  applicationId: _id,
                  repository: _noteRepository,
                  collaboration: _collaboration,
                ),
              ],
            ),
            _taskTab(),
            ActivityList(repository: _collaboration, applicationId: _id),
          ],
        ),
        bottomNavigationBar: BottomActionBar(child: _actions()),
      ),
    );
  }

  /// Scheduling is the one primary action; the status sheet sits beside it.
  Widget _actions() {
    final canSchedule = _interviewable.contains(_status);
    final status = OutlinedButton(
      key: const Key('candidate_status'),
      onPressed: _updating || _status == 'Đã hủy' ? null : _changeStatus,
      child: _updating
          ? const ButtonSpinner()
          : const Text('Đổi trạng thái', textAlign: TextAlign.center),
    );
    if (!canSchedule) return SizedBox(width: double.infinity, child: status);
    return Row(
      children: [
        Expanded(child: status),
        const SizedBox(width: AppSpace.md),
        Expanded(
          child: FilledButton(
            key: const Key('candidate_schedule'),
            onPressed: _schedule,
            child: const Text('Đặt lịch', textAlign: TextAlign.center),
          ),
        ),
      ],
    );
  }

  Widget _overview() {
    final candidate = widget.candidate;
    final detail = _detail;
    String? stage;
    for (final item in _stages) {
      if (item.id == detail?.pipelineStageId) stage = item.name;
    }
    const gap = SizedBox(height: AppSpace.md);

    return ListView(
      padding: const EdgeInsets.all(AppSpace.lg),
      children: [
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.xs,
          children: [
            StatusPill(_status, tone: applicationStatusTone(_status)),
            StatusPill(
              candidate.isScorePending
                  ? 'Đang chấm điểm AI...'
                  : 'Điểm phù hợp AI: ${candidate.matchScore}%',
              tone: AppTone.info,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        Text(candidate.title, style: context.text.titleMedium),
        if (candidate.appliedDate.isNotEmpty)
          Text(
            'Ứng tuyển ngày ${FormatUtils.formatIsoText(candidate.appliedDate)}',
            style: context.text.bodySmall,
          ),
        gap,
        Card(
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            key: Key('open_candidate_cv_$_id'),
            leading: const Icon(Icons.description_outlined),
            title: Text(
              candidate.cvName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: const Text('Tải CV đính kèm'),
            trailing: const Icon(Icons.download_rounded),
            onTap: _openCv,
          ),
        ),
        gap,
        if (_status == 'Đã hủy') ...[
          const ErrorNote(
            'Tin tuyển dụng đã bị gỡ nên hồ sơ này được hủy. Không thể đổi '
            'trạng thái hay mời phỏng vấn.',
          ),
          gap,
        ] else if (!_interviewable.contains(_status)) ...[
          Text(
            'Hồ sơ đã có kết quả nên không thể mời phỏng vấn.',
            style: context.text.bodySmall,
          ),
          gap,
        ],
        if (_detailError != null) ...[
          ErrorNote(
            _detailError!,
            action: TextButton(
              onPressed: _loadDetail,
              child: const Text('Thử lại'),
            ),
          ),
          gap,
        ],
        if (detail != null) ...[
          SectionCard(
            title: 'Giai đoạn tuyển dụng',
            trailing: TextButton(
              key: const Key('candidate_move_stage'),
              onPressed: _status == 'Đã hủy' ? null : _moveStage,
              child: const Text('Chuyển'),
            ),
            child: Text(
              stage ?? 'Chưa xếp giai đoạn',
              style: context.text.bodyMedium,
            ),
          ),
          gap,
          if (detail.coverLetter?.trim().isNotEmpty == true) ...[
            SectionCard(
              title: 'Thư giới thiệu',
              child: Text(
                detail.coverLetter!.trim(),
                style: context.text.bodyMedium,
              ),
            ),
            gap,
          ],
        ],
        SectionCard(
          title: 'Người phụ trách',
          trailing: TextButton(
            onPressed: _addAssignee,
            child: const Text('Phân công'),
          ),
          child: _peopleError != null
              ? ErrorNote(_peopleError!)
              : _assignees.isEmpty
              ? Text('Chưa phân công ai.', style: context.text.bodySmall)
              : Wrap(
                  spacing: AppSpace.sm,
                  children: [
                    for (final userId in _assignees)
                      InputChip(
                        label: Text(_names[userId] ?? 'Thành viên'),
                        deleteButtonTooltipMessage: 'Bỏ phân công',
                        onDeleted: () => _unassign(userId),
                      ),
                  ],
                ),
        ),
        gap,
        Text('Phỏng vấn', style: context.text.titleLarge),
        const SizedBox(height: AppSpace.sm),
        if (_interviewError != null)
          ErrorNote(_interviewError!)
        else if (_interviews.isEmpty)
          Text('Chưa có buổi phỏng vấn nào.', style: context.text.bodySmall),
        for (final interview in _interviews) ...[
          InterviewCard(
            interview: interview,
            repository: _interviewRepository,
            fileSaver: widget.fileSaver,
            isRecruiter: true,
            onChanged: _loadInterviews,
          ),
          const SizedBox(height: AppSpace.sm),
        ],
      ],
    );
  }

  Widget _taskTab() {
    final tasks = _tasks;
    if (tasks == null) {
      return _taskError == null
          ? const ListSkeleton(count: 3)
          : StateView.error(title: _taskError!, onRetry: _loadTasks);
    }
    return ListView(
      padding: const EdgeInsets.all(AppSpace.lg),
      children: [
        OutlinedButton.icon(
          onPressed: () async {
            if (await openTaskForm(context, _tasksRepository, _id)) {
              await _loadTasks();
            }
          },
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Thêm công việc'),
        ),
        const SizedBox(height: AppSpace.md),
        if (_taskError != null) ErrorNote(_taskError!),
        if (tasks.isEmpty)
          Text(
            'Chưa có công việc cho hồ sơ này.',
            style: context.text.bodySmall,
          ),
        for (final task in tasks) ...[
          TaskCard(
            task: task,
            repository: _tasksRepository,
            collaboration: _collaboration,
            onChanged: _loadTasks,
          ),
          const SizedBox(height: AppSpace.md),
        ],
      ],
    );
  }
}
