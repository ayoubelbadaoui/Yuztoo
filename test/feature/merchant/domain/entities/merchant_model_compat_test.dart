// W04 — Merchant model compatibility (hand-written Equatable → Freezed).
//
// Same file runs on both implementations: value equality over every field,
// constructor defaults, copyWith keep/replace, and collection storage are
// characterized; the explicit-null clear is the one intended new contract.
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/entities/french_commune.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/client_gratification_config.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/loyalty_program_config.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant_storefront_link.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant_subscription_plan.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/mobility_accessibility.dart';

Merchant _full() => Merchant(
      id: 'm1',
      ownerUid: 'u1',
      name: 'Boulangerie',
      email: 'b@x.fr',
      phone: '+33600000000',
      city: 'Belfort',
      commune: const FrenchCommune(name: 'Belfort', inseeCode: '90010'),
      address: '1 rue X',
      categories: ['food'],
      description: 'Pain',
      hours: {'mon': '8-18'},
      status: 'active',
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 2, 1),
      displayName: 'Boulangerie du coin',
      logoUrl: 'https://cdn/logo.png',
      websiteUrl: 'https://b.fr',
      organizationId: 'org1',
      storeLabel: 'Centre',
      bannerUrl: 'https://cdn/banner.png',
      newsImageUrls: ['https://cdn/n1.png'],
      loyaltyEnabled: true,
      loyaltyProgram: const LoyaltyProgramConfig(programEnabled: true),
      messagingEnabled: false,
      notificationsAutoEnabled: false,
      galerieEnabled: false,
      rappelsAutoClientValidation: true,
      rappelsAutoPassageValidation: false,
      passageCooldownEnabled: true,
      rappelsMonthlyConnectedClients: 3,
      rappelsMonthlyValidatedPassages: 4,
      weeklyNotifSentCount: 2,
      weeklyNotifResetAt: DateTime(2026, 3, 1),
      merchantType: 'b2b',
      welcomeGiftDescription: 'Café offert',
      categoryId: 'food',
      subcategoryTitle: 'Boulangerie & Pâtisserie',
      gratificationConfig: const ClientGratificationConfig(vipThreshold: 12),
      publicFollowersCount: 9,
      storefrontLinks: const [MerchantStorefrontLink(label: 'Menu', value: 'https://m')],
      subscriptionPlan: MerchantSubscriptionPlan.essentiel,
      mobilityAccessibility: MobilityAccessibility.assisted,
    );

/// One change per field: each must make the merchant unequal.
final Map<String, Merchant Function(Merchant)> _oneFieldChanged = {
  'id': (m) => m.copyWith(id: 'm2'),
  'ownerUid': (m) => m.copyWith(ownerUid: 'u2'),
  'name': (m) => m.copyWith(name: 'Autre'),
  'email': (m) => m.copyWith(email: 'c@x.fr'),
  'phone': (m) => m.copyWith(phone: '+33611111111'),
  'city': (m) => m.copyWith(city: 'Lyon'),
  'commune': (m) => m.copyWith(commune: const FrenchCommune(name: 'Lyon')),
  'address': (m) => m.copyWith(address: '2 rue Y'),
  'categories': (m) => m.copyWith(categories: ['beauty']),
  'description': (m) => m.copyWith(description: 'Gâteaux'),
  'hours': (m) => m.copyWith(hours: {'mon': '9-17'}),
  'status': (m) => m.copyWith(status: 'inactive'),
  'createdAt': (m) => m.copyWith(createdAt: DateTime(2025)),
  'updatedAt': (m) => m.copyWith(updatedAt: DateTime(2025)),
  'displayName': (m) => m.copyWith(displayName: 'X'),
  'logoUrl': (m) => m.copyWith(logoUrl: 'https://cdn/2.png'),
  'websiteUrl': (m) => m.copyWith(websiteUrl: 'https://c.fr'),
  'organizationId': (m) => m.copyWith(organizationId: 'org2'),
  'storeLabel': (m) => m.copyWith(storeLabel: 'Gare'),
  'bannerUrl': (m) => m.copyWith(bannerUrl: 'https://cdn/b2.png'),
  'newsImageUrls': (m) => m.copyWith(newsImageUrls: ['https://cdn/n2.png']),
  'loyaltyEnabled': (m) => m.copyWith(loyaltyEnabled: false),
  'loyaltyProgram': (m) =>
      m.copyWith(loyaltyProgram: const LoyaltyProgramConfig(visitsRequired: 5)),
  'messagingEnabled': (m) => m.copyWith(messagingEnabled: true),
  'notificationsAutoEnabled': (m) => m.copyWith(notificationsAutoEnabled: true),
  'galerieEnabled': (m) => m.copyWith(galerieEnabled: true),
  'rappelsAutoClientValidation': (m) =>
      m.copyWith(rappelsAutoClientValidation: false),
  'rappelsAutoPassageValidation': (m) =>
      m.copyWith(rappelsAutoPassageValidation: true),
  'passageCooldownEnabled': (m) => m.copyWith(passageCooldownEnabled: false),
  'rappelsMonthlyConnectedClients': (m) =>
      m.copyWith(rappelsMonthlyConnectedClients: 30),
  'rappelsMonthlyValidatedPassages': (m) =>
      m.copyWith(rappelsMonthlyValidatedPassages: 40),
  'weeklyNotifSentCount': (m) => m.copyWith(weeklyNotifSentCount: 5),
  'weeklyNotifResetAt': (m) => m.copyWith(weeklyNotifResetAt: DateTime(2025)),
  'merchantType': (m) => m.copyWith(merchantType: 'b2c'),
  'welcomeGiftDescription': (m) => m.copyWith(welcomeGiftDescription: 'Thé'),
  'categoryId': (m) => m.copyWith(categoryId: 'beauty'),
  'subcategoryTitle': (m) => m.copyWith(subcategoryTitle: 'Coiffure'),
  'gratificationConfig': (m) => m.copyWith(
      gratificationConfig: const ClientGratificationConfig(vipThreshold: 20)),
  'publicFollowersCount': (m) => m.copyWith(publicFollowersCount: 10),
  'storefrontLinks': (m) => m.copyWith(storefrontLinks: const []),
  'subscriptionPlan': (m) =>
      m.copyWith(subscriptionPlan: MerchantSubscriptionPlan.gratuit),
  'mobilityAccessibility': (m) => m.copyWith(
      mobilityAccessibility: MobilityAccessibility.wheelchairAccessible),
};

void main() {
  group('W04 Merchant equality (characterization)', () {
    test('W04-M-C1 equal field values are ==, with equal hashCodes', () {
      final a = _full();
      final b = _full(); // fresh lists/maps with the same contents
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect({a, b}, hasLength(1));
    });

    test('W04-M-C1b the change table covers all 42 fields', () {
      expect(_oneFieldChanged, hasLength(42));
    });

    for (final entry in _oneFieldChanged.entries) {
      test('W04-M-C2 [${entry.key}] takes part in equality', () {
        expect(entry.value(_full()) == _full(), isFalse);
      });
    }
  });

  group('W04 Merchant construction and copyWith (characterization)', () {
    test('W04-M-C3 constructor defaults', () {
      const m = Merchant(
          id: 'm', ownerUid: 'u', name: 'n', email: 'e', phone: 'p', city: 'c');
      expect(m.status, 'inactive');
      expect(m.loyaltyEnabled, isFalse);
      expect(m.messagingEnabled, isTrue);
      expect(m.notificationsAutoEnabled, isTrue);
      expect(m.galerieEnabled, isTrue);
      expect(m.rappelsMonthlyConnectedClients, 0);
      expect(m.rappelsMonthlyValidatedPassages, 0);
      expect(m.weeklyNotifSentCount, 0);
      expect(m.merchantType, 'b2c');
      expect(m.publicFollowersCount, 0);
      expect(m.storefrontLinks, isEmpty);
      expect(m.subscriptionPlan, MerchantSubscriptionPlan.gratuit);
      expect(m.mobilityAccessibility, MobilityAccessibility.defaultValue);
      expect([m.commune, m.categories, m.hours, m.loyaltyProgram, m.createdAt],
          everyElement(isNull));
    });

    test('W04-M-C4 copyWith with no arguments keeps every field', () {
      expect(_full().copyWith(), _full());
    });

    test('W04-M-C5 copyWith of non-null values replaces only those fields', () {
      final m = _full().copyWith(name: 'Autre', description: 'Gâteaux');
      expect(m.name, 'Autre');
      expect(m.description, 'Gâteaux');
      expect(m.copyWith(name: 'Boulangerie', description: 'Pain'), _full());
    });

    test('W04-M-C6 collections are stored as given (no copy, still mutable)', () {
      final categories = <String>['food'];
      final m = Merchant(
          id: 'm', ownerUid: 'u', name: 'n', email: 'e', phone: 'p', city: 'c',
          categories: categories);
      categories.add('beauty');
      expect(m.categories, ['food', 'beauty']);
      m.categories!.add('bio');
      expect(m.categories, ['food', 'beauty', 'bio']);
    });

    test('W04-M-C7 derived getters unchanged', () {
      final m = _full();
      expect(m.hasSavedLoyaltyProgram, isTrue);
      expect(m.effectiveGratificationConfig.vipThreshold, 12);
      expect(m.isValid(), isTrue);
    });
  });

  group('W04 Merchant explicit clear (new contract)', () {
    test('W04-M-N1 copyWith(field: null) clears a nullable field', () {
      final m = _full().copyWith(description: null, logoUrl: null, commune: null);
      expect(m.description, isNull);
      expect(m.logoUrl, isNull);
      expect(m.commune, isNull);
      expect(m.name, 'Boulangerie');
    });
  });
}
