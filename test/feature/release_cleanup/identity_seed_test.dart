// Release cleanup (audit A18) — the merchant identity screen seeded its
// fields once, as soon as EITHER the profile or the shop had loaded. When the
// shop arrived first, the names stayed empty for good (« Le prénom est requis »
// on save although the merchant never cleared it).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart'
    as auth_providers;
import 'package:flutter_yuztoo/feature/auth/core/application/state/auth_state.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/auth_user.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/user_profile_basics.dart';
import 'package:flutter_yuztoo/feature/merchant/application/providers.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/merchant_settings/presentation/merchant_identity_edit_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'galaxy_a17.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('A18 shop loads before the profile → names still seeded',
      (t) async {
    useGalaxyA17(t);
    final basics = Completer<UserProfileBasics?>();
    await t.pumpWidget(ProviderScope(
      overrides: [
        auth_providers.authStateProvider.overrideWith((ref) => const Authenticated(
              AuthUser(id: 'owner-1', email: 'o@example.com', roles: {'merchant': true}),
            )),
        auth_providers.userProfileBasicsProvider
            .overrideWith((ref, uid) => basics.future),
        currentMerchantForOwnerProvider.overrideWith((ref) async => const Merchant(
              id: 'shop-1',
              ownerUid: 'owner-1',
              name: 'Boulangerie Alpha',
              email: '',
              phone: '0612345678',
              city: 'Belfort',
            )),
      ],
      child: frenchApp(const MerchantIdentityEditScreen()),
    ));
    // Shop is there, profile still loading (a spinner may animate).
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }

    basics.complete(const UserProfileBasics(
      email: 'o@example.com',
      phone: '',
      city: 'Belfort',
      firstName: 'Sara',
      lastName: 'Martin',
    ));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }

    bool hasValue(String v) => find
        .byWidgetPredicate((w) => w is TextField && w.controller?.text == v)
        .evaluate()
        .isNotEmpty;
    expect(hasValue('Sara'), isTrue, reason: 'first name left empty');
    expect(hasValue('Martin'), isTrue, reason: 'last name left empty');
    expect(hasValue('Boulangerie Alpha'), isTrue);
  });
}
