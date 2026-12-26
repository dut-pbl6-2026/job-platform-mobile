import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/save_failure.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_view.dart';
import '../../domain/models/collaboration_models.dart';
import '../../domain/repositories/collaboration_repository.dart';

/// Searchable list of the company's recruiters. Returns the chosen member.
Future<CompanyMember?> showMemberPicker(
  BuildContext context, {
  required ICollaborationRepository repository,
  String title = 'Chọn thành viên',
  Set<String> exclude = const {},
}) => showModalBottomSheet<CompanyMember>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: _MemberPicker(
      repository: repository,
      title: title,
      exclude: exclude,
    ),
  ),
);

class _MemberPicker extends StatefulWidget {
  const _MemberPicker({
    required this.repository,
    required this.title,
    required this.exclude,
  });

  final ICollaborationRepository repository;
  final String title;
  final Set<String> exclude;

  @override
  State<_MemberPicker> createState() => _MemberPickerState();
}

class _MemberPickerState extends State<_MemberPicker> {
  late Future<List<CompanyMember>> _members = widget.repository.getDirectory();
  String _query = '';

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * 0.7,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Text(widget.title, style: context.text.titleLarge),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Tìm theo tên hoặc email',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (value) =>
                setState(() => _query = value.trim().toLowerCase()),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<CompanyMember>>(
            future: _members,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                final error = snapshot.error;
                return StateView.error(
                  title: error is SaveFailure
                      ? error.message
                      : 'Không tải được danh bạ công ty.',
                  onRetry: () => setState(
                    () => _members = widget.repository.getDirectory(),
                  ),
                );
              }
              if (!snapshot.hasData) return const ListSkeleton(count: 3);
              final members = [
                for (final member in snapshot.data!)
                  if (!widget.exclude.contains(member.userId) &&
                      '${member.fullName} ${member.email}'
                          .toLowerCase()
                          .contains(_query))
                    member,
              ];
              if (members.isEmpty) {
                final router = GoRouter.maybeOf(context);
                return StateView(
                  icon: Icons.person_search_outlined,
                  title: 'Không còn thành viên phù hợp',
                  action: _query.isNotEmpty || router == null
                      ? null
                      : FilledButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            router.push(AppRoutes.recruiterInviteCodes);
                          },
                          child: const Text('Mời thành viên'),
                        ),
                );
              }
              return ListView.builder(
                itemCount: members.length,
                itemBuilder: (context, index) => ListTile(
                  title: Text(members[index].fullName),
                  subtitle: Text(members[index].email),
                  onTap: () => Navigator.of(context).pop(members[index]),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}
