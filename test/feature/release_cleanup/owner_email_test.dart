// Release-cleanup MAIL-1: « E-mail professionnel personnel » (merchant
// identity screen) was saved to users/{uid}.owner_email but never shown
// again: reopening the screen showed an empty field, and emptying it could
// not remove the stored address.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart'
    as auth_providers;
import 'package:flutter_yuztoo/feature/auth/core/application/state/auth_state.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/auth_user.dart';
import 'package:flutter_yuztoo/feature/auth/core/infrastructure/firebase_user_repository.dart';
import 'package:flutter_yuztoo/feature/merchant/application/providers.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/merchant_settings/presentation/merchant_identity_edit_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'galaxy_a17.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<FakeFirebaseFirestore> userWithOwnerEmail() async {
    final db = FakeFirebaseFirestore();
    await db.collection('users').doc('owner-1').set({
      'email': 'o@example.com', 'first_name': 'Sara', 'last_name': 'Martin',
      'owner_email': 'compta@boulangerie.fr',
    });
    return db;
  }

  test('MAIL-1 the profile read carries the saved owner email', () async {
    final repo = FirebaseUserRepository(firestore: await userWithOwnerEmail());
    final basics = (await repo.getUserProfileBasics('owner-1')).fold((_) => null, (b) => b);
    expect(basics?.ownerEmail, 'compta@boulangerie.fr');
  });

  test('MAIL-1 an emptied field removes the stored owner email', () async {
    final db = await userWithOwnerEmail();
    final repo = FirebaseUserRepository(firestore: db);
    await repo.updateClientBasicInfo(uid: 'owner-1', firstName: 'Sara', ownerEmail: '');
    final doc = await db.collection('users').doc('owner-1').get();
    expect(doc.data()!.containsKey('owner_email'), isFalse);
  });

  test('control: no ownerEmail argument leaves it unchanged', () async {
    final db = await userWithOwnerEmail();
    final repo = FirebaseUserRepository(firestore: db);
    await repo.updateClientBasicInfo(uid: 'owner-1', firstName: 'Sara');
    final doc = await db.collection('users').doc('owner-1').get();
    expect(doc.data()!['owner_email'], 'compta@boulangerie.fr');
  });

  testWidgets('MAIL-1 the identity screen shows the saved owner email', (t) async {
    useGalaxyA17(t);
    final db = await t.runAsync(userWithOwnerEmail) as FakeFirebaseFirestore;
    final repo = FirebaseUserRepository(firestore: db);
    await t.pumpWidget(ProviderScope(
      overrides: [
        auth_providers.authStateProvider.overrideWith((ref) => const Authenticated(
              AuthUser(id: 'owner-1', email: 'o@example.com', roles: {'merchant': true}),
            )),
        auth_providers.userProfileBasicsProvider.overrideWith((ref, uid) async =>
            (await repo.getUserProfileBasics(uid)).fold((_) => null, (b) => b)),
        currentMerchantForOwnerProvider.overrideWith((ref) async => const Merchant(
              id: 'shop-1', ownerUid: 'owner-1', name: 'Boulangerie Alpha',
              email: '', phone: '0612345678', city: 'Belfort')),
      ],
      child: frenchApp(const MerchantIdentityEditScreen()),
    ));
    for (var i = 0; i < 10; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(
      find.byWidgetPredicate(
          (w) => w is TextField && w.controller?.text == 'compta@boulangerie.fr'),
      findsOneWidget,
    );
  });
}
