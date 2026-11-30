// Release cleanup (audit A10) — when the merchant's shop could not be read,
// the storefront showed « Commerce introuvable. » / « Impossible de charger
// la boutique. » with no way to retry.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/merchant/application/providers.dart';
import 'package:flutter_yuztoo/feature/storefront/application/providers.dart';
import 'package:flutter_yuztoo/feature/storefront/presentation/storefront_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'galaxy_a17.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final failing in [false, true]) {
    testWidgets(
        'A10 storefront ${failing ? 'read error' : 'shop not found'} → '
        '« Réessayer » re-reads the shop', (t) async {
      useGalaxyA17(t);
      var reads = 0;
      await t.pumpWidget(ProviderScope(
        overrides: [
          activeMerchantIdProvider.overrideWith((ref) => Stream.value(null)),
          storefrontProvider.overrideWith((ref) async {
            reads++;
            if (failing) throw Exception('unavailable');
            return null;
          }),
        ],
        child: frenchApp(const StorefrontScreen()),
      ));
      await t.pumpAndSettle();
      expect(reads, 1);

      final retry = find.text('Réessayer');
      expect(retry, findsOneWidget, reason: 'dead end without retry');
      await t.tap(retry);
      await t.pumpAndSettle();
      expect(reads, 2);
    });
  }
}
