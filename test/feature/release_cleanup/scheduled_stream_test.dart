// Release-cleanup A20: the « Programmées » list of « Notification rapide »
// and the « Notifications programmées » screen subscribed to Firestore again
// on every rebuild (each keystroke in the message field): a new listener and
// a spinner flash per character. One subscription per store now.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/merchant/application/providers.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/rappels/domain/entities/scheduled_notification.dart';
import 'package:flutter_yuztoo/feature/rappels/domain/repositories/scheduled_notification_repository.dart';
import 'package:flutter_yuztoo/feature/rappels/infrastructure/scheduled_notification_repository_provider.dart';
import 'package:flutter_yuztoo/feature/rappels/presentation/scheduled_notifications_screen.dart';
import 'package:flutter_yuztoo/feature/rappels/presentation/widgets/quick_send_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'galaxy_a17.dart';

class _CountingRepo implements ScheduledNotificationRepository {
  int subscriptions = 0;
  @override
  Stream<List<ScheduledNotification>> watchAll(String merchantId) {
    subscriptions++;
    return Stream.value(const <ScheduledNotification>[]);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('A20 typing a quick message does not resubscribe « Programmées »',
      (t) async {
    // Subscriptions only: wide view so the square test glyphs do not overflow
    // (layout at phone size with real fonts is LAYOUT-1).
    t.view.physicalSize = const Size(2400, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final repo = _CountingRepo();
    await t.pumpWidget(ProviderScope(
      overrides: [scheduledNotificationRepositoryProvider.overrideWithValue(repo)],
      child: frenchApp(Scaffold(
        body: SingleChildScrollView(
          child: QuickSendSection(
            merchantId: 'm1',
            merchantName: 'Shop',
            createdByUid: 'm1',
            onSend: (_, __, ___) async {},
          ),
        ),
      )),
    ));
    await t.pump();
    final afterOpen = repo.subscriptions;
    expect(afterOpen, greaterThanOrEqualTo(1));
    final field = find.byType(TextField).first;
    for (final text in ['B', 'Bo', 'Bon', 'Bonj', 'Bonjour']) {
      await t.enterText(field, text);
      await t.pump();
    }
    expect(repo.subscriptions, afterOpen, reason: 'one subscription per keystroke');
  });

  testWidgets('A20 « Notifications programmées » keeps one subscription',
      (t) async {
    useGalaxyA17(t);
    final repo = _CountingRepo();
    await t.pumpWidget(ProviderScope(
      overrides: [
        scheduledNotificationRepositoryProvider.overrideWithValue(repo),
        currentMerchantForOwnerProvider.overrideWith((ref) async => Merchant(
            id: 'm1', ownerUid: 'm1', name: 'Shop', email: '', phone: '',
            city: 'Belfort', updatedAt: DateTime(2026))),
      ],
      child: frenchApp(ScheduledNotificationsScreen(onBack: () {})),
    ));
    await t.pump();
    await t.pump();
    final afterOpen = repo.subscriptions;
    expect(afterOpen, 1);
    for (var i = 0; i < 3; i++) {
      // Any rebuild (keyboard, MediaQuery, parent) created a new stream.
      t.element(find.byType(ScheduledNotificationsScreen)).markNeedsBuild();
      await t.pump();
    }
    expect(repo.subscriptions, afterOpen);
  });
}
