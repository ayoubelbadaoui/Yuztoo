// Release-cleanup regressions for the client inbox (« Alertes » screen):
// NOTIF-1 the loading placeholder of every tab lays out without errors,
// NOTIF-2 a failed inbox read says so (with « Réessayer ») instead of
// « Pas encore d'alertes », NOTIF-3 « Ma ville » fails when every promotion
// read failed instead of claiming the city has none.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/state/auth_state.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/auth_user.dart';
import 'package:flutter_yuztoo/feature/client_home/application/providers.dart';
import 'package:flutter_yuztoo/feature/client_notification/application/providers.dart';
import 'package:flutter_yuztoo/feature/discovery/application/providers.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/notifications/application/providers.dart';
import 'package:flutter_yuztoo/feature/notifications/presentation/notifications_screen.dart';
import 'package:flutter_yuztoo/feature/profile/application/user_safety_providers.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/entities/promotion.dart';
import 'package:flutter_yuztoo/core/domain/core/failure.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/promotion_failure.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/repositories/promotion_repository.dart';
import 'package:flutter_yuztoo/feature/promotions/infrastructure/promotion_repository_provider.dart';
import 'package:flutter_yuztoo/feature/yuztoo_news/application/providers.dart';

import 'galaxy_a17.dart';

const _user = Authenticated(AuthUser(id: 'c1', email: 'c1@x.fr', roles: {'client': true}));

List<Override> _base({
  required Stream<List<ClientNotification>> Function() inbox,
  AsyncValue<List<Promotion>> homePromos = const AsyncValue.loading(),
  Future<List<Promotion>> Function()? cityPromos,
}) =>
    [
      authStateProvider.overrideWith((ref) => _user),
      clientNotificationsStreamProvider.overrideWith((ref) => inbox()),
      clientHomePromotionsProvider.overrideWithValue(homePromos),
      clientHomeMerchantsProvider.overrideWithValue(const AsyncValue.data(<Merchant>[])),
      clientCityPromotionsProvider.overrideWith(
          (ref) => cityPromos?.call() ?? Completer<List<Promotion>>().future),
      discoveryCityMerchantsProvider.overrideWith((ref) async => const <Merchant>[]),
      yuztooNewsFeedProvider.overrideWith((ref) => Stream.value(const [])),
    ];

class _PromoRepo implements PromotionRepository {
  _PromoRepo(this.byMerchant);
  final Map<String, Result<List<Promotion>>> byMerchant;
  @override
  Future<Result<List<Promotion>>> listByMerchantId(String merchantId) async =>
      byMerchant[merchantId]!;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Merchant _shop(String id) => Merchant(
    id: id, ownerUid: 'o-$id', name: 'Shop $id', email: '', phone: '',
    city: 'Belfort', updatedAt: DateTime(2026));

Promotion _promo(String merchantId) => Promotion(
    id: 'p-$merchantId', merchantId: merchantId, title: 'Promo', subtitle: '',
    dateFrom: DateTime(2026, 1, 1), dateTo: DateTime.now().add(const Duration(days: 9)),
    selectedClientType: ClientType.gratuit, isOnline: true);

void main() {
  for (final tab in ['Alertes', 'Ma ville', 'Promotions']) {
    testWidgets('NOTIF-1 « $tab » loading placeholder lays out cleanly', (t) async {
      useGalaxyA17(t);
      await t.pumpWidget(ProviderScope(
        overrides: _base(inbox: () => StreamController<List<ClientNotification>>().stream),
        child: frenchApp(const NotificationsScreen()),
      ));
      await t.pump();
      if (tab != 'Alertes') {
        await t.tap(find.text(tab).last);
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
      }
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('NOTIF-2 failed inbox read → error + Réessayer, not « no alerts »',
      (t) async {
    useGalaxyA17(t);
    var subscriptions = 0;
    await t.pumpWidget(ProviderScope(
      overrides: _base(inbox: () {
        subscriptions++;
        return Stream.error(Exception('permission-denied'));
      }),
      child: frenchApp(const NotificationsScreen()),
    ));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text("Pas encore d'alertes"), findsNothing);
    expect(find.text('Impossible de charger vos alertes'), findsOneWidget);
    final before = subscriptions;
    await t.tap(find.text('Réessayer'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(subscriptions, greaterThan(before));
    await t.pump(const Duration(milliseconds: 400)); // refresh settle delay
  });

  group('NOTIF-3 « Ma ville » promotions', () {
    ProviderContainer container(Map<String, Result<List<Promotion>>> reads) {
      final c = ProviderContainer(overrides: [
        blockedMerchantIdsProvider.overrideWith((ref) => Stream.value(const <String>{})),
        discoveryCityMerchantsProvider
            .overrideWith((ref) async => reads.keys.map(_shop).toList()),
        promotionRepositoryProvider.overrideWithValue(_PromoRepo(reads)),
      ]);
      addTearDown(c.dispose);
      c.listen(clientCityPromotionsProvider, (_, __) {});
      return c;
    }

    const failed = Left<AppFailure, List<Promotion>>(
        PromotionUnexpectedFailure(message: 'unavailable'));

    test('every read failed → error, not « no promotion in your city »', () async {
      final c = container({'a': failed, 'b': failed});
      await expectLater(c.read(clientCityPromotionsProvider.future), throwsA(anything));
    });

    test('control: one shop failing still shows the others', () async {
      final c = container({'a': failed, 'b': Right([_promo('b')])});
      final promos = await c.read(clientCityPromotionsProvider.future);
      expect(promos.map((p) => p.merchantId), ['b']);
    });
  });
}
