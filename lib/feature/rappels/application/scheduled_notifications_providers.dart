import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/entities/scheduled_notification.dart';
import '../infrastructure/scheduled_notification_repository_provider.dart';

/// Live scheduled notifications of one store — one Firestore listener per
/// store, shared by every widget showing them (a stream created in `build`
/// resubscribed on each rebuild, e.g. every keystroke in « Notification
/// rapide »).
final scheduledNotificationsProvider = StreamProvider.autoDispose
    .family<List<ScheduledNotification>, String>((ref, merchantId) {
  return ref
      .watch(scheduledNotificationRepositoryProvider)
      .watchAll(merchantId);
});
