// Release-cleanup CL-1: the merchant client list read the store id as '' when
// the store could not be loaded, listened to the clients of store '' and
// showed « Aucun client pour l'instant » — to a merchant with clients.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/client_list/presentation/client_list_screen.dart';
import 'package:flutter_yuztoo/feature/merchant/application/providers.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'galaxy_a17.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('CL-1 unloadable store → « Impossible de charger », not « Aucun client »',
      (t) async {
    t.view.physicalSize = const Size(2400, 4000); // behaviour, not layout
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(
      overrides: [
        currentMerchantForOwnerProvider.overrideWith((ref) async => null as Merchant?),
      ],
      child: frenchApp(ClientListScreen(onBack: () {}, onClientSelect: () {})),
    ));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('Aucun client'), findsNothing);
    expect(find.text('Impossible de charger vos clients'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
