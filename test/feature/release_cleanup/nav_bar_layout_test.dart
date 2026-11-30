// Release cleanup — layouts on a phone with Android's 3-button navigation bar
// (Galaxy A17, seen on the prod app): the last action must stay above the bar.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/auth/signup/presentation/widgets/country_code_modal.dart';
import 'package:flutter_yuztoo/feature/client_notification/application/notification_permission_prompt.dart';
import 'package:flutter_yuztoo/feature/role_selection/presentation/role_selection_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'galaxy_a17.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
      'NAV-1 welcome: « Se connecter » is visible and tappable without '
      'scrolling', (t) async {
    useGalaxyA17(t);
    await t.pumpWidget(ProviderScope(
      child: frenchApp(RoleSelectionScreen(onSelectRole: (_) {})),
    ));
    await t.pump(const Duration(milliseconds: 500));

    expectAboveNavBar(
      t,
      find.textContaining('Se connecter', findRichText: true),
      what: '« Vous avez déjà un compte ? Se connecter »',
    );
  });

  testWidgets(
      'NAV-2 notification soft-ask sheet: « Plus tard » stays above the '
      'navigation bar', (t) async {
    useGalaxyA17(t);
    await t.pumpWidget(frenchApp(Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () =>
                showNotificationSoftAskSheet(context, forMerchant: false),
            child: const Text('open'),
          ),
        ),
      ),
    )));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    expectAboveNavBar(t, find.text('Plus tard'), what: '« Plus tard »');
  });

  testWidgets(
      'NAV-3 country-code picker: its list ends above the navigation bar',
      (t) async {
    useGalaxyA17(t);
    final phone = TextEditingController();
    addTearDown(phone.dispose);
    await t.pumpWidget(frenchApp(Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => CountryCodeModal.show(
              context,
              selectedCountryCode: '+33',
              onCountrySelected: (_, __, ___) {},
              phoneController: phone,
              onPhoneNumberUpdate: (_) {},
              onRevalidatePhone: () {},
              phoneFieldHasBeenValidated: false,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    )));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    final list = find.byType(ListView);
    expect(list, findsOneWidget);
    expect(t.getRect(list).bottom, lessThanOrEqualTo(galaxyNavBarTop),
        reason: 'the last countries are hidden under the navigation bar');
  });
}
