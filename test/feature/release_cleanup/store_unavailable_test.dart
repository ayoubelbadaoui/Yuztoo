// Release-cleanup STORE-1: inside the merchant area a store always exists
// (store-less accounts are routed to onboarding), so « no store » there means
// the store could not be loaded. E-Fidélité said « Terminez l'onboarding
// marchand » and « Notifications programmées » « Connectez-vous comme
// commerçant ». Both now say the store could not be loaded, with
// « Réessayer ».
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/e_fidelite/presentation/e_fidelite_screen.dart';
import 'package:flutter_yuztoo/feature/merchant/application/providers.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/rappels/presentation/scheduled_notifications_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'galaxy_a17.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final screens = <String, Widget>{
    'E-Fidélité': const EFideliteScreen(),
    'Notifications programmées': ScheduledNotificationsScreen(onBack: () {}),
  };
  for (final MapEntry(key: name, value: screen) in screens.entries) {
    testWidgets('STORE-1 $name: unloadable store → retry, not « no store »',
        (t) async {
      t.view.physicalSize = const Size(2400, 4000); // behaviour, not layout
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      var loads = 0;
      await t.pumpWidget(ProviderScope(
        overrides: [
          currentMerchantForOwnerProvider.overrideWith((ref) async {
            loads++;
            return null as Merchant?;
          }),
        ],
        child: frenchApp(screen),
      ));
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('onboarding'), findsNothing);
      expect(find.textContaining('Connectez-vous comme commerçant'), findsNothing);
      expect(find.textContaining('Impossible de charger votre commerce'), findsOneWidget);
      final before = loads;
      await t.tap(find.text('Réessayer'));
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(loads, greaterThan(before));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
