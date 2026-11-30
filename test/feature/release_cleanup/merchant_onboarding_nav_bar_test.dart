// Release cleanup — merchant onboarding drew its steps under Android's
// navigation bar (only the top inset was reserved). On the prod app the hours
// step's « Passer » sat on the bar's edge (Galaxy A17, 3-button navigation).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/merchant_onboarding/application/onboarding_flow_provider.dart';
import 'package:flutter_yuztoo/feature/merchant_onboarding/presentation/onboarding_flow_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'galaxy_a17.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  // 5 Images · 7 Description · 8 Hours: the steps ending with « Passer ».
  for (final step in [5, 7, 8]) {
    testWidgets('NAV-4 merchant onboarding step $step: « Passer » stays above '
        'the navigation bar', (t) async {
      useGalaxyA17(t);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(onboardingFlowProvider.notifier).restore(
            const MerchantOnboardingData(
              ownerFirstName: 'Sara',
              ownerLastName: 'Test',
              fullName: 'Boulangerie Test',
              city: 'Belfort',
              address: '1 rue de la Paix',
              merchantType: 'b2c',
            ),
          );
      await t.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: frenchApp(MerchantOnboardingFlowScreen(
          onBack: () {},
          onComplete: () {},
          initialStep: step,
        )),
      ));
      await t.pumpAndSettle();
      final skip = find.text('Passer');
      expect(skip, findsOneWidget);
      // Scroll to the very end, as a user would to reach the last action.
      final scrollables = find.byType(Scrollable);
      if (scrollables.evaluate().isNotEmpty) {
        await t.drag(scrollables.first, const Offset(0, -3000));
        await t.pumpAndSettle();
      }
      expectAboveNavBar(t, skip, what: '« Passer » (step $step)');
    });
  }
}
