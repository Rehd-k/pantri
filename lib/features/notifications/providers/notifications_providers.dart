import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notifications/push_service.dart';
import '../../auth/providers/auth_notifier.dart';
import '../../auth/providers/auth_state.dart';
import '../data/notifications_api.dart';
import '../domain/app_notification.dart';

final notificationsProvider =
    AsyncNotifierProvider<NotificationsNotifier, List<AppNotification>>(
      NotificationsNotifier.new,
    );

final unreadNotificationCountProvider = Provider<int>((ref) {
  final items = ref.watch(notificationsProvider).asData?.value ?? const [];
  return items.where((n) => !n.isRead).length;
});

class NotificationsNotifier extends AsyncNotifier<List<AppNotification>> {
  @override
  Future<List<AppNotification>> build() async {
    final auth = ref.watch(authNotifierProvider);
    if (auth is! AuthAuthenticated) return const [];

    final sub = ref.read(pushServiceProvider).received.listen((_) {
      unawaited(refresh());
    });
    ref.onDispose(sub.cancel);

    return ref.read(notificationsApiProvider).list();
  }

  Future<void> refresh() async {
    final next = await AsyncValue.guard(
      () => ref.read(notificationsApiProvider).list(),
    );
    if (next.hasValue || !state.hasValue) state = next;
  }

  Future<void> markRead(AppNotification notification) async {
    if (notification.isRead) return;
    _update((n) => n.id == notification.id ? n.markedRead() : n);
    try {
      await ref.read(notificationsApiProvider).markRead(notification.id);
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    _update((n) => n.markedRead());
    try {
      await ref.read(notificationsApiProvider).markAllRead();
    } catch (_) {}
  }

  void _update(AppNotification Function(AppNotification) change) {
    final items = state.asData?.value;
    if (items == null) return;
    state = AsyncData(items.map(change).toList());
  }
}
