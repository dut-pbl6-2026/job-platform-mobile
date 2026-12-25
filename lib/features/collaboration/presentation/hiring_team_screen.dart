import 'package:flutter/material.dart';

import '../../../core/error/save_failure.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/entry_form.dart';
import '../../../core/widgets/state_view.dart';
import '../data/repositories/api_collaboration_repository.dart';
import '../domain/models/collaboration_models.dart';
import '../domain/repositories/collaboration_repository.dart';
import 'collaboration_labels.dart';
import 'widgets/member_picker.dart';

/// Hiring teams of one job. The server decides who may change them; a refusal is
/// shown as it comes back.
class HiringTeamScreen extends StatefulWidget {
  const HiringTeamScreen({super.key, required this.jobId, this.repository});

  final String jobId;
  final ICollaborationRepository? repository;

  @override
  State<HiringTeamScreen> createState() => _HiringTeamScreenState();
}

class _HiringTeamScreenState extends State<HiringTeamScreen> {
  late final ICollaborationRepository _repository =
      widget.repository ?? ApiCollaborationRepository();

  List<HiringTeam>? _teams;
  Map<String, CompanyMember> _members = const {};
  String? _error;
  String? _directoryError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _directoryError = null;
    });
    try {
      final teams = await _repository.getTeams(widget.jobId);
      if (mounted) setState(() => _teams = teams);
    } on SaveFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
      return;
    }
    try {
      final members = await _repository.getDirectory();
      if (mounted) {
        setState(() => _members = {for (final m in members) m.userId: m});
      }
    } on SaveFailure catch (e) {
      if (mounted) setState(() => _directoryError = e.message);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      await _load();
    } on SaveFailure catch (e) {
      if (mounted) showAppSnack(context, e.message);
    }
  }

  Future<void> _editName([HiringTeam? team]) async {
    final saved = await EntryFormScreen.open(
      context,
      title: team == null ? 'Tạo nhóm tuyển dụng' : 'Đổi tên nhóm',
      fields: const [
        FieldSpec('name', 'Tên nhóm', required: true, maxLength: 100),
      ],
      initial: {'name': team?.name},
      onSubmit: (values) => team == null
          ? _repository.createTeam(widget.jobId, values['name']! as String)
          : _repository.renameTeam(team.id, values['name']! as String),
    );
    if (saved && mounted) await _load();
  }

  Future<String?> _pickRole([String? current]) => showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final role in teamRoleLabels.entries)
            ListTile(
              title: Text(role.value),
              subtitle: Text(switch (role.key) {
                'Owner' => 'Quản lý nhóm, giai đoạn và đánh giá ứng viên',
                'Reviewer' => 'Ghi chú, phân công và đánh giá ứng viên',
                _ => 'Chỉ xem hồ sơ ứng viên',
              }),
              trailing: role.key == current
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () => Navigator.of(context).pop(role.key),
            ),
        ],
      ),
    ),
  );

  Future<void> _addMember(HiringTeam team) async {
    final member = await showMemberPicker(
      context,
      repository: _repository,
      title: 'Thêm vào ${team.name}',
      exclude: {for (final m in team.members) m.userId},
    );
    if (member == null || !mounted) return;
    final role = await _pickRole();
    if (role == null) return;
    await _run(() => _repository.addMember(team.id, member.userId, role));
  }

  Future<void> _memberAction(
    HiringTeam team,
    TeamMember member,
    String action,
  ) async {
    if (action == 'role') {
      final role = await _pickRole(member.role);
      if (role == null || role == member.role) return;
      await _run(
        () => _repository.changeMemberRole(team.id, member.userId, role),
      );
    } else {
      final confirmed = await confirmAction(
        context,
        title: 'Xóa khỏi nhóm?',
        message:
            '${_name(member.userId)} sẽ không còn trong nhóm ${team.name}.',
        confirmLabel: 'Xóa',
      );
      if (confirmed) {
        await _run(() => _repository.removeMember(team.id, member.userId));
      }
    }
  }

  Future<void> _deleteTeam(HiringTeam team) async {
    final confirmed = await confirmAction(
      context,
      title: 'Xóa nhóm?',
      message: 'Nhóm "${team.name}" và phân quyền của nhóm sẽ bị xóa.',
      confirmLabel: 'Xóa',
    );
    if (confirmed) await _run(() => _repository.deleteTeam(team.id));
  }

  String _name(String userId) => _members[userId]?.fullName ?? 'Thành viên';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Nhóm tuyển dụng')),
    body: _body(),
    bottomNavigationBar: _teams == null
        ? null
        : BottomActionBar(
            child: FilledButton.icon(
              onPressed: _editName,
              icon: const Icon(Icons.group_add_outlined, size: 18),
              label: const Text('Tạo nhóm'),
            ),
          ),
  );

  Widget _body() {
    final teams = _teams;
    if (teams == null) {
      return _error == null
          ? const ListSkeleton(count: 3)
          : StateView.error(title: _error!, onRetry: _load);
    }
    if (teams.isEmpty) {
      return const StateView(
        icon: Icons.groups_outlined,
        title: 'Chưa có nhóm tuyển dụng',
        message:
            'Khi chưa có nhóm, mọi nhà tuyển dụng của công ty đều xem được hồ sơ của tin này.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpace.lg),
        children: [
          if (_error != null) ...[
            ErrorNote(_error!),
            const SizedBox(height: AppSpace.md),
          ],
          if (_directoryError != null) ...[
            ErrorNote(_directoryError!),
            const SizedBox(height: AppSpace.md),
          ],
          for (final team in teams) ...[
            SectionCard(
              title: team.name,
              trailing: PopupMenuButton<String>(
                tooltip: 'Tùy chọn nhóm ${team.name}',
                onSelected: (value) =>
                    value == 'rename' ? _editName(team) : _deleteTeam(team),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'rename', child: Text('Đổi tên')),
                  PopupMenuItem(value: 'delete', child: Text('Xóa nhóm')),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final member in team.members)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_name(member.userId)),
                      subtitle: Text(
                        teamRoleLabels[member.role] ?? 'Thành viên',
                      ),
                      trailing: PopupMenuButton<String>(
                        tooltip: 'Tùy chọn ${_name(member.userId)}',
                        onSelected: (value) =>
                            _memberAction(team, member, value),
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'role',
                            child: Text('Đổi vai trò'),
                          ),
                          PopupMenuItem(
                            value: 'remove',
                            child: Text('Xóa khỏi nhóm'),
                          ),
                        ],
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => _addMember(team),
                    icon: const Icon(Icons.person_add_alt_outlined, size: 18),
                    label: const Text('Thêm thành viên'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.md),
          ],
        ],
      ),
    );
  }
}
