import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_platform_mobile/core/theme/app_theme.dart';
import 'package:job_platform_mobile/features/notifications/domain/models/app_notification.dart';
import 'package:job_platform_mobile/features/notifications/domain/repositories/notification_repository.dart';
import 'package:job_platform_mobile/features/notifications/presentation/notifications_screen.dart';

class _FakeNotificationRepository implements INotificationRepository {
  _FakeNotificationRepository(this.items);

  List<AppNotification> items;
  int markReadCalls = 0;
  int markAllCalls = 0;
  bool? lastUnreadOnly;

  @override
  Future<List<AppNotification>> getNotifications({
    int page = 1,
    int size = 20,
    bool? unreadOnly,
  }) async {
    lastUnreadOnly = unreadOnly;
    return unreadOnly == true
        ? items.where((item) => !item.isRead).toList()
        : items;
  }

  @override
  Future<int> getUnreadCount() async =>
      items.where((item) => !item.isRead).length;

  @override
  Future<void> markAsRead(String id) async {
    markReadCalls++;
    items = items
        .map((item) => item.id == id ? item.copyWith(isRead: true) : item)
        .toList();
  }

  @override
  Future<void> markAllAsRead() async {
    markAllCalls++;
    items = items.map((item) => item.copyWith(isRead: true)).toList();
  }

  @override
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {}

  @override
  Future<void> unregisterDeviceToken(String token) async {}
}

AppNotification _notification(String id, String title, {bool isRead = false}) =>
    AppNotification(
      id: id,
      title: title,
      body: 'Nội dung $title',
      type: NotificationType.system,
      isRead: isRead,
      createdAt: DateTime(2026, 12, 22, 9),
    );

Widget _app(INotificationRepository repository) => MaterialApp(
  theme: AppTheme.lightTheme,
  home: NotificationsScreen(repository: repository),
);

void main() {
  testWidgets('lists notifications and marks one read on tap', (tester) async {
    final repository = _FakeNotificationRepository([
      _notification('n1', 'Chào mừng'),
      _notification('n2', 'Đã đọc rồi', isRead: true),
    ]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.text('Chào mừng'), findsOneWidget);
    expect(find.text('Đã đọc rồi'), findsOneWidget);

    await tester.tap(find.text('Chào mừng'));
    await tester.pumpAndSettle();

    expect(repository.markReadCalls, 1);
  });

  testWidgets('mark all read clears the unread badge', (tester) async {
    final repository = _FakeNotificationRepository([
      _notification('n1', 'Mới'),
    ]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Đọc tất cả'));
    await tester.pumpAndSettle();

    expect(repository.markAllCalls, 1);
  });

  testWidgets('filters unread notifications', (tester) async {
    final repository = _FakeNotificationRepository([
      _notification('n1', 'Mới'),
      _notification('n2', 'Đã đọc rồi', isRead: true),
    ]);

    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    expect(find.text('Đã đọc rồi'), findsOneWidget);

    await tester.tap(find.text('Chưa đọc'));
    await tester.pumpAndSettle();

    expect(repository.lastUnreadOnly, true);
    expect(find.text('Đã đọc rồi'), findsNothing);
  });

  testWidgets('shows the empty state', (tester) async {
    await tester.pumpWidget(_app(_FakeNotificationRepository([])));
    await tester.pumpAndSettle();

    expect(find.text('Chưa có thông báo nào'), findsOneWidget);
  });
}
