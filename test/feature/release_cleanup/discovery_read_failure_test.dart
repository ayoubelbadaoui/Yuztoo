// Release cleanup — when the shops could not be read, Découvrir showed an
// EMPTY catalog (the providers turned the failure into an empty list, and the
// screen's error branch drew the same empty content) instead of an error
// with a way to retry.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/discovery/application/providers.dart';
import 'package:flutter_yuztoo/feature/discovery/presentation/discovery_screen.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'galaxy_a17.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('DISC-1 shops unreadable → error + « Réessayer » re-reads',
      (t) async {
    useGalaxyA17(t);
    var reads = 0;
    await t.pumpWidget(ProviderScope(
      overrides: [
        discoveryMerchantsProvider.overrideWith((ref) async {
          reads++;
          throw Exception('unavailable');
        }),
      ],
      child: frenchApp(DiscoveryScreen(
        onBack: () {},
        onNotifications: () {},
        onStoreSelect: (_) {},
      )),
    ));
    await t.pumpAndSettle();

    expect(find.text('Impossible de charger les commerces'), findsOneWidget);
    final readsBefore = reads;
    await t.tap(find.text('Réessayer'));
    await t.pumpAndSettle();
    expect(reads, greaterThan(readsBefore));
  });

  testWidgets('control: shops read → no error state', (t) async {
    useGalaxyA17(t);
    await t.pumpWidget(ProviderScope(
      overrides: [
        discoveryMerchantsProvider.overrideWith((ref) async => <Merchant>[]),
      ],
      child: frenchApp(DiscoveryScreen(
        onBack: () {},
        onNotifications: () {},
        onStoreSelect: (_) {},
      )),
    ));
    await t.pumpAndSettle();
    expect(find.text('Impossible de charger les commerces'), findsNothing);
  });
}
