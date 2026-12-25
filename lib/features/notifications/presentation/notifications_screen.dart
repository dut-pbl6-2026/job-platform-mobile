import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_parts.dart';
import '../../../core/widgets/state_view.dart';
import '../data/repositories/api_notification_repository.dart';
import '../domain/models/app_notification.dart';
import '../domain/repositories/notification_repository.dart';

/// In-app notification list (PUSH-01): read, mark one read, mark all read.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.repository});

  final INotificationRepository? repository;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final INotificationRepository _repository =
      widget.repository ?? ApiNotificationRepository();

  List<AppNotification>? _items;
  int _unread = 0;
  String? _error;
  bool _loading = true;
  bool _unreadOnly = false;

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
      final items = await _repository.getNotifications(
        unreadOnly: _unreadOnly ? true : null,
      );
      final unread = await _repository.getUnreadCount();
      if (!mounted) return;
      setState(() {
        _items = items;
        _unread = unread;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Không tải được thông báo.';
        _loading = false;
      });
    }
  }

  Future<void> _markRead(AppNotification item) async {
    if (item.isRead) return;
    try {
      await _repository.markAsRead(item.id);
      await _load();
    } catch (_) {
      if (!mounted) return;
      showAppSnack(context, 'Không cập nhật được thông báo.');
    }
  }

  Future<void> _markAll() async {
    try {
      await _repository.markAllAsRead();
      await _load();
    } catch (_) {
      if (!mounted) return;
      showAppSnack(context, 'Không cập nhật được thông báo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông báo'),
        actions: [
          TextButton(
            onPressed: _unread == 0 ? null : _markAll,
            child: const Text('Đọc tất cả'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('Chưa đọc'),
                selected: _unreadOnly,
                onSelected: (value) {
                  setState(() => _unreadOnly = value);
                  _load();
                },
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(onRefresh: _load, child: _body()),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading && _items == null) return const ListSkeleton();
    if (_error != null && _items == null) {
      return StateView.error(title: _error!, onRetry: _load);
    }

    final items = _items ?? const <AppNotification>[];
    if (items.isEmpty) {
      return const StateView(
        icon: Icons.notifications_none_rounded,
        title: 'Chưa có thông báo nào',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpace.lg),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          child: ListTile(
            onTap: () => _markRead(item),
            leading: Icon(_icon(item.type), color: context.palette.accent),
            title: Text(
              item.title,
              style: TextStyle(
                fontWeight: item.isRead ? FontWeight.w400 : FontWeight.w700,
              ),
            ),
            subtitle: Text(
              item.body,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _formatDate(item.createdAt),
                  style: context.text.bodySmall,
                ),
                if (!item.isRead) ...[
                  const SizedBox(height: 4),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: context.palette.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  static IconData _icon(NotificationType type) {
    switch (type) {
      case NotificationType.applicationStatus:
        return Icons.assignment_turned_in_outlined;
      case NotificationType.newJobMatch:
        return Icons.work_outline_rounded;
      case NotificationType.interviewInvite:
        return Icons.event_outlined;
      case NotificationType.system:
        return Icons.info_outline_rounded;
    }
  }

  static String _formatDate(DateTime value) {
    final local = value.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day/$month';
  }
}
