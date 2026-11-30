// Release-cleanup NAUTO-1: « Notifications auto. » read `storefrontAsync.value`
// in build; on a failed store load `.value` rethrows, so the whole screen was
// replaced by an error box (grey in release).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/rappels/presentation/notifications_auto_screen.dart';
import 'package:flutter_yuztoo/feature/storefront/application/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'galaxy_a17.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('NAUTO-1 a failed store load does not crash the screen', (t) async {
    t.view.physicalSize = const Size(2400, 4000); // behaviour, not layout
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(
      overrides: [
        storefrontProvider.overrideWith((ref) => Future.error(Exception('unavailable'))),
      ],
      child: frenchApp(const NotificationsAutoScreen()),
    ));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(t.takeException(), isNull);
    expect(find.byType(ErrorWidget), findsNothing);
    expect(find.text('Notifications auto.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10)); // screen timers settle
  });
}
