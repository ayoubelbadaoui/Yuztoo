// Release cleanup — the merchant onboarding welcome offered only
// « Commencer »: a client who opened the merchant side out of curiosity had no
// visible way back (only Android's Back key or an iPhone edge swipe).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/merchant_onboarding/presentation/onboarding_flow_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'galaxy_a17.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('MO-1 merchant onboarding welcome has a visible way back',
      (t) async {
    useGalaxyA17(t);
    var backs = 0;
    await t.pumpWidget(ProviderScope(
      child: frenchApp(MerchantOnboardingFlowScreen(
        onBack: () => backs++,
        onComplete: () {},
      )),
    ));
    await t.pumpAndSettle();
    expect(find.text('Commencer'), findsOneWidget);

    final wayOut = find.text('Plus tard');
    expectAboveNavBar(t, wayOut, what: '« Plus tard »');
    await t.tap(wayOut);
    await t.pumpAndSettle();
    expect(backs, 1);
  });
}
