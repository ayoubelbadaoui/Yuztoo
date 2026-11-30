// Release-cleanup LAYOUT-1: the main client and merchant screens, with
// realistic long French data, at the Galaxy A17 size (384×832 points) and the
// app's real fonts (Inter / Outfit, bundled), at normal and 130 % text size:
// no overflow, no layout exception. Found the « Alertes » loading error and
// the « Statistiques » empty-month overflow.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_yuztoo/l10n/app_localizations.dart';
import 'package:flutter_yuztoo/theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_yuztoo/core/infrastructure/firebase_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/account_preferences/presentation/account_preferences_screen.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart' as auth_providers;
import 'package:flutter_yuztoo/feature/auth/core/application/state/auth_state.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/auth_user.dart';
import 'package:flutter_yuztoo/feature/client_home/presentation/client_home_screen.dart';
import 'package:flutter_yuztoo/feature/client_notification/application/providers.dart';
import 'package:flutter_yuztoo/feature/client_list/presentation/client_list_screen.dart';
import 'package:flutter_yuztoo/feature/loyalty/presentation/loyalty_cards_screen.dart';
import 'package:flutter_yuztoo/feature/merchant/application/providers.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/merchant_notifications/presentation/merchant_notifications_hub_screen.dart';
import 'package:flutter_yuztoo/feature/merchant_partners/presentation/merchant_partners_screen.dart';
import 'package:flutter_yuztoo/feature/merchant_settings/presentation/data_privacy_screen.dart';
import 'package:flutter_yuztoo/feature/merchant_settings/presentation/identification_security_screen.dart';
import 'package:flutter_yuztoo/feature/merchant_settings/presentation/merchant_profile_summary_screen.dart';
import 'package:flutter_yuztoo/feature/merchant_settings/presentation/merchant_settings_screen.dart';
import 'package:flutter_yuztoo/feature/merchant_stats/presentation/merchant_stats_screen.dart';
import 'package:flutter_yuztoo/feature/notifications/presentation/notifications_screen.dart';
import 'package:flutter_yuztoo/feature/profile/presentation/client_profile_screen.dart';
import 'package:flutter_yuztoo/feature/profile/presentation/personal_information_screen.dart';
import 'package:flutter_yuztoo/feature/promotions/presentation/promotions_management_screen.dart';
import 'package:flutter_yuztoo/feature/rappels/presentation/notifications_auto_screen.dart';
import 'package:flutter_yuztoo/feature/rappels/presentation/rappels_screen.dart';
import 'package:flutter_yuztoo/feature/rappels/presentation/scheduled_notifications_screen.dart';
import 'package:flutter_yuztoo/feature/storefront/presentation/storefront_edit_profile_screen.dart';
import 'package:flutter_yuztoo/feature/storefront/presentation/storefront_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'galaxy_a17.dart';


Future<FakeFirebaseFirestore> _seed() async {
  final db = FakeFirebaseFirestore();
  final now = Timestamp.fromDate(DateTime(2026, 11, 20));
  await db.collection('users').doc('owner-1').set({
    'roles': {'client': true, 'merchant': true},
    'merchant_id': 'shop-1', 'first_name': 'Marie-Christine', 'last_name': 'de la Fontaine-Beaumarchais',
    'display_name': 'Marie-Christine de la Fontaine-Beaumarchais', 'email': 'marie-christine.delafontaine@example.com',
    'phone': '+33612345678', 'city': 'Belfort', 'connected_cities': ['Belfort'],
    'client_onboarding_completed': true, 'merchant_onboarding_completed': true, 'created_at': now,
  });
  for (var i = 1; i <= 6; i++) {
    await db.collection('merchants').doc('shop-$i').set({
      'name': i == 1 ? 'Boulangerie Pâtisserie Artisanale du Centre-Ville' : 'Épicerie Fine et Cave à Vins des Quatre Saisons $i',
      'name_lowercase': 'shop $i', 'owner_uid': i == 1 ? 'owner-1' : 'owner-$i', 'status': 'active',
      'city': 'Belfort', 'city_keys': ['belfort'], 'address': '12 boulevard du Maréchal Joffre, 90000 Belfort',
      'email': 'contact-tres-long-pour-tester@boulangerie-du-centre-ville.fr', 'phone': '0612345678',
      'description': 'Pains au levain, viennoiseries pur beurre et pâtisseries de saison préparées chaque matin dans notre fournil. ' * 3,
      'categories': ['Alimentation', 'Boulangerie'], 'subcategory_title': 'Boulangerie-pâtisserie artisanale',
      'merchant_type': 'commerce', 'loyalty_enabled': true, 'public_followers_count': 1234,
      'welcome_gift_description': 'Un croissant offert lors de votre première visite en boutique',
      'loyalty_program': {'program_enabled': true, 'trigger_type': 'visit_count', 'visits_required': 7,
        'reward_kind': 'free_product', 'free_product_summary_label': 'Une baguette tradition et un pain au chocolat offerts'},
      'hours': {'monday': '07:00-19:30'}, 'website_url': 'https://www.boulangerie-du-centre-ville-belfort.fr',
      'created_at': now, 'updated_at': now,
    });
    if (i > 1) {
      await db.collection('users').doc('owner-1').collection('followed_merchants').doc('shop-$i')
          .set({'merchant_id': 'shop-$i', 'followed_at': now, 'heart_level': 1});
      await db.collection('merchants').doc('shop-$i').collection('loyalty_clients').doc('owner-1')
          .set({'validated_passages': 4, 'first_visit_at': now, 'cumulative_spend_euros': 42.5});
    }
    await db.collection('merchants').doc('shop-$i').collection('promotions').doc('promo-$i').set({
      'title': 'Offre spéciale fêtes de fin d’année : -20 % sur toutes les bûches pâtissières',
      'subtitle': 'Valable sur présentation de l’application en boutique, dans la limite des stocks disponibles',
      'date_from': Timestamp.fromDate(DateTime(2026, 11, 1)), 'date_to': Timestamp.fromDate(DateTime(2026, 12, 31)),
      'is_online': true, 'target_scope': 'all', 'client_type': 'all', 'view_count': 87, 'created_at': now,
    });
  }
  for (var c = 1; c <= 4; c++) {
    await db.collection('users').doc('client-$c').set({'first_name': 'Jean-Baptiste', 'last_name': 'Montgolfier-Desrosiers $c', 'city': 'Belfort'});
    await db.collection('merchants').doc('shop-1').collection('loyalty_clients').doc('client-$c')
        .set({'validated_passages': c * 3, 'first_visit_at': now, 'last_visit_at': now, 'cumulative_spend_euros': 120.0 * c});
    await db.collection('merchants').doc('shop-1').collection('clients').doc('client-$c')
        .set({'first_name': 'Jean-Baptiste', 'last_name': 'Montgolfier-Desrosiers $c', 'created_at': now, 'followed_at': now});
  }
  return db;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));
  GoogleFonts.config.allowRuntimeFetching = false;
  final screens = <String, Widget>{
    'Storefront': const StorefrontScreen(),
    'PromotionsManagement': const PromotionsManagementScreen(),
    'ClientList': ClientListScreen(onBack: () {}, onClientSelect: () {}),
    'MerchantSettings': const MerchantSettingsScreen(),
    'MerchantStats': MerchantStatsScreen(onBack: () {}),
    'Rappels': const RappelsScreen(),
    'NotificationsAuto': const NotificationsAutoScreen(),
    'MerchantProfileSummary': const MerchantProfileSummaryScreen(),
    'StorefrontEditProfile': const StorefrontEditProfileScreen(),
    'ClientHome': ClientHomeScreen(onNavigate: (_) {}),
    'LoyaltyCards': LoyaltyCardsScreen(onBack: () {}, onNotifications: () {}, onScan: () {}),
    'Notifications': const NotificationsScreen(),
    'ClientProfile': const ClientProfileScreen(),
    'PersonalInformation': const PersonalInformationScreen(),
    'MerchantPartners': MerchantPartnersScreen(onBack: () {}),
    'ScheduledNotifications': ScheduledNotificationsScreen(onBack: () {}),
    'MerchantNotificationsHub': const MerchantNotificationsHubScreen(),
    'AccountPreferences': const AccountPreferencesScreen(),
    'IdentificationSecurity': const IdentificationSecurityScreen(),
    'DataPrivacy': const DataPrivacyScreen(),
  };
  for (final scale in [1.0, 1.3])
  for (final MapEntry(key: name, value: screen) in screens.entries) {
    testWidgets('LAYOUT-1 $name at x$scale text', (t) async {
      useGalaxyA17(t);
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final db = await t.runAsync(_seed) as FakeFirebaseFirestore;
      final problems = <String>[];
      final oldOnError = FlutterError.onError;
      FlutterError.onError = (d) {
        final full = d.toString();
        final m = RegExp(r'(error-causing widget was:?\s*\n?\s*[^\n]+\n?[^\n]*)').firstMatch(full);
        final st = d.stack?.toString().split('\n').where((l) => l.contains('package:flutter_yuztoo')).take(3).join(' <- ') ?? '';
        problems.add('${d.exceptionAsString().split('\n').first} @@ ${m?.group(1)?.replaceAll('\n', ' ') ?? ''} ## $st');
      };
      addTearDown(() => FlutterError.onError = oldOnError);
      await t.pumpWidget(ProviderScope(
        overrides: [
          auth_providers.authStateProvider.overrideWith((ref) => const Authenticated(AuthUser(
              id: 'owner-1', email: 'owner@example.com', displayName: 'Sara Martin',
              roles: {'client': true, 'merchant': true, 'provider': true}))),
          firebaseFirestoreProvider.overrideWithValue(db),
          clientNotificationsStreamProvider.overrideWith((ref) => Stream.value([
                for (final type in ClientNotificationType.values)
                  ClientNotification(id: 'n-${type.name}', clientId: 'owner-1', merchantId: 'shop-2',
                      merchantName: 'Épicerie Fine et Cave à Vins des Quatre Saisons 2', type: type,
                      title: 'Offre spéciale fêtes de fin d’année : -20 % sur toutes les bûches pâtissières',
                      body: 'Valable sur présentation de l’application en boutique, dans la limite des stocks disponibles jusqu’au 31 décembre.',
                      isRead: type.index.isEven, createdAt: DateTime(2026, 11, 29, 10)),
              ])),
        ],
        child: MaterialApp(
          theme: buildTheme(),
          locale: const Locale('fr'),
          localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Column(children: [Text('Accueil', key: const ValueKey('probe'), style: GoogleFonts.inter(fontSize: 14)), Expanded(child: screen)]),
        ),
      ));
      await t.pump();
      await t.runAsync(() => GoogleFonts.pendingFonts().timeout(const Duration(seconds: 3), onTimeout: () => const []));
      problems.clear();
      for (var i = 0; i < 8; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 150));
      }
      Object? e;
      while ((e = t.takeException()) != null) {
        problems.add(e.toString().split('\n').first);
      }
      FlutterError.onError = oldOnError; // before asserting: failures stay clean
      final overflows = problems.where((p) => p.contains('overflowed')).toSet();
      final others = problems.where((p) => !p.contains('overflowed')).toSet();
      final probe = t.getSize(find.byKey(const ValueKey('probe'))).width;
      expect(probe, lessThan(7 * 14 * scale * 0.7),
          reason: 'real fonts not loaded (square test glyphs): widths would be wrong');
      expect(overflows, isEmpty, reason: '$name overflows on a Galaxy A17');
      expect(others, isEmpty, reason: '$name throws while laying out');
    });
  }
}
