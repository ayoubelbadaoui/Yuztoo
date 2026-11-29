// Release blocker RB-1 — promotion delivery stays bound to the promotion's
// own store.
//
// Drives the real `setPromotionOnlineProvider` wiring (publisher lookup,
// UpdatePromotion, NotifyFollowersOfPromotion). Only the external edges are
// faked: the promotion/merchant/follower/notification repositories, the
// owner's store selection (`activeMerchantIdProvider`) and the ownership
// check (production reads Firestore directly).
//
// Scenario: one owner manages store A and store B. A promotion of A is
// published while the owner switches the selected store to B.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/failure.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/client_notification/application/promotion_delivery.dart';
import 'package:flutter_yuztoo/feature/client_notification/application/providers.dart';
import 'package:flutter_yuztoo/feature/client_notification/application/use_cases/notify_followers_of_promotion.dart';
import 'package:flutter_yuztoo/feature/client_notification/domain/repositories/client_notification_repository.dart';
import 'package:flutter_yuztoo/feature/followed_merchants/domain/repositories/followed_merchants_repository.dart';
import 'package:flutter_yuztoo/feature/loyalty/domain/repositories/client_loyalty_repository.dart';
import 'package:flutter_yuztoo/feature/merchant/application/providers.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/repositories/merchant_repository.dart';
import 'package:flutter_yuztoo/feature/merchant/infrastructure/merchant_repository_provider.dart';
import 'package:flutter_yuztoo/feature/promotions/application/providers.dart';
import 'package:flutter_yuztoo/feature/promotions/application/use_cases/set_promotion_online.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/entities/promotion.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/repositories/promotion_repository.dart';
import 'package:flutter_yuztoo/feature/promotions/infrastructure/promotion_repository_provider.dart';

const _owner = 'owner-1';
const _storeA = 'shop-a';
const _storeB = 'shop-b';
const _nameA = 'Boulangerie Alpha';
const _nameB = 'Café Bravo';
const _followersA = ['a1', 'a2'];
const _followersB = ['b1', 'b2', 'b3'];

Merchant _store(String id, String name) => Merchant(
      id: id,
      ownerUid: _owner,
      name: name,
      email: '',
      phone: '',
      city: '',
    );

class _Merchants implements MerchantRepository {
  final Map<String, Merchant> byId = {
    _storeA: _store(_storeA, _nameA),
    _storeB: _store(_storeB, _nameB),
  };
  String? failLookupId;

  @override
  Future<Result<Merchant?>> getMerchantById(String merchantId) async {
    if (merchantId == failLookupId) {
      return const Left(UnexpectedFailure(message: 'unavailable'));
    }
    return Right(byId[merchantId]);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Holds the promotion write in flight until [release] is called.
class _HeldPromoRepo implements PromotionRepository {
  final List<Promotion> updates = [];
  Completer<void>? _gate;

  void hold() => _gate = Completer<void>();
  void release() => _gate?.complete();

  @override
  Future<Result<Promotion>> update(Promotion p, {String? imageFilePath}) async {
    updates.add(p);
    await _gate?.future;
    return Right(p);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Followers implements FollowedMerchantsRepository {
  final Set<String> failingFor = {};
  final List<String> lookedUp = [];

  @override
  Future<Result<List<String>>> getFollowerIds(String merchantId) async {
    lookedUp.add(merchantId);
    if (failingFor.contains(merchantId)) {
      return const Left(UnexpectedFailure(message: 'offline'));
    }
    return Right(switch (merchantId) {
      _storeA => _followersA,
      _storeB => _followersB,
      _ => const <String>[],
    });
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Notifications implements ClientNotificationRepository {
  final List<ClientNotification> created = [];
  @override
  Future<Result<ClientNotification>> create(ClientNotification n) async {
    created.add(n);
    return Right(n);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _NoSegments implements ClientLoyaltyRepository {
  @override
  Future<Result<Map<String, String>>> getClientSegments(
          String merchantId) async =>
      const Right({});
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

final _selectedStore = StateProvider<String>((ref) => _storeA);

Promotion _promoOfA() => Promotion(
      id: 'promo-a',
      merchantId: _storeA,
      title: 'Croissant offert',
      subtitle: 'Sub',
      dateFrom: DateTime(2026, 1, 1),
      dateTo: DateTime(2099, 1, 1),
      selectedClientType: ClientType.gratuit,
      isOnline: false,
    );

class _Harness {
  _Harness({Set<String> owned = const {_storeA, _storeB}}) {
    container = ProviderContainer(overrides: [
      merchantRepositoryProvider.overrideWithValue(merchants),
      activeMerchantIdProvider
          .overrideWith((ref) => Stream.value(ref.watch(_selectedStore))),
      promotionRepositoryProvider.overrideWithValue(promos),
      notifyFollowersOfPromotionProvider.overrideWithValue(
        NotifyFollowersOfPromotion(
          followedRepo: followers,
          notificationRepo: notifications,
          loyaltyRepo: _NoSegments(),
          isOwner: (merchantId, callerUid) async =>
              callerUid == _owner && owned.contains(merchantId),
        ),
      ),
    ]);
    // The merchant screens keep the selected store alive.
    container.listen(currentMerchantForOwnerProvider, (_, __) {});
  }

  final merchants = _Merchants();
  final promos = _HeldPromoRepo();
  final followers = _Followers();
  final notifications = _Notifications();
  late final ProviderContainer container;

  SetPromotionOnline get workflow => container.read(setPromotionOnlineProvider);

  Future<void> selectStore(String id) async {
    container.read(_selectedStore.notifier).state = id;
    final selected =
        await container.read(currentMerchantForOwnerProvider.future);
    expect(selected?.id, id, reason: 'precondition: the selection switched');
  }

  Iterable<ClientNotification> writesFor(String merchantId) =>
      notifications.created.where((n) => n.merchantId == merchantId);
}

void main() {
  test(
      'RB-1 store switch mid-publish: A\'s promotion reaches only A\'s '
      'followers, under A\'s name', () async {
    final h = _Harness();
    addTearDown(h.container.dispose);
    await h.selectStore(_storeA);

    h.promos.hold();
    final publishing = h.workflow(
      promotion: _promoOfA(),
      isOnline: true,
      callerUid: _owner,
    );
    await h.selectStore(_storeB); // owner switches while A is publishing
    h.promos.release();
    final result = await publishing;

    expect(result, isA<PromotionPublished>());
    expect((result as PromotionPublished).delivery,
        isA<PromotionDeliveryRecorded>());
    expect(h.writesFor(_storeB), isEmpty,
        reason: 'store B must receive zero writes for A\'s promotion');
    expect(h.notifications.created.map((n) => n.clientId),
        unorderedEquals(_followersA));
    expect(h.notifications.created.map((n) => n.merchantId),
        everyElement(_storeA));
    expect(h.notifications.created.map((n) => n.merchantName),
        everyElement(_nameA));
    expect(h.notifications.created.map((n) => n.body),
        everyElement('$_nameA : Croissant offert'));
    expect(h.followers.lookedUp, [_storeA]);
    expect(h.promos.updates, hasLength(1));
  });

  test(
      'RB-1 delivery-only retry with B selected notifies A\'s followers once '
      'and never republishes', () async {
    final h = _Harness();
    addTearDown(h.container.dispose);
    await h.selectStore(_storeA);

    h.followers.failingFor.add(_storeA);
    final first = await h.workflow(
      promotion: _promoOfA(),
      isOnline: true,
      callerUid: _owner,
    ) as PromotionPublished;
    expect(first.delivery, isA<PromotionDeliveryAudienceUnavailable>());
    expect(first.delivery.canRetrySafely, isTrue);
    expect(h.notifications.created, isEmpty);

    await h.selectStore(_storeB);
    h.followers.failingFor.clear();
    final retried = await h.workflow.notifyFollowers(
      promotion: first.promotion,
      callerUid: _owner,
    );

    expect(retried, isA<PromotionDeliveryRecorded>());
    expect((retried as PromotionDeliveryRecorded).recorded, _followersA.length);
    expect(h.writesFor(_storeB), isEmpty);
    expect(h.notifications.created.map((n) => n.clientId),
        unorderedEquals(_followersA));
    expect(h.notifications.created.map((n) => n.merchantName),
        everyElement(_nameA));
    expect(h.promos.updates, hasLength(1), reason: 'retry must not republish');
  });

  group('RB-1 controls: originating store unresolved or not authorized', () {
    test('A no longer exists → not attempted, zero writes, B untouched',
        () async {
      final h = _Harness();
      addTearDown(h.container.dispose);
      await h.selectStore(_storeB);
      h.merchants.byId.remove(_storeA);

      final r = await h.workflow(
          promotion: _promoOfA(), isOnline: true, callerUid: _owner);

      expect((r as PromotionPublished).delivery,
          isA<PromotionDeliveryNotAttempted>());
      expect(h.notifications.created, isEmpty);
      expect(h.followers.lookedUp, isEmpty);
    });

    test('A cannot be read → not attempted (retryable), zero writes', () async {
      final h = _Harness();
      addTearDown(h.container.dispose);
      await h.selectStore(_storeB);
      h.merchants.failLookupId = _storeA;

      final r = await h.workflow(
          promotion: _promoOfA(), isOnline: true, callerUid: _owner);

      final delivery = (r as PromotionPublished).delivery;
      expect(delivery, isA<PromotionDeliveryNotAttempted>());
      expect(delivery.canRetrySafely, isTrue);
      expect(h.notifications.created, isEmpty);
    });

    test('caller owns B but not A → not attempted, zero writes', () async {
      final h = _Harness(owned: const {_storeB});
      addTearDown(h.container.dispose);
      await h.selectStore(_storeB);

      final r = await h.workflow(
          promotion: _promoOfA(), isOnline: true, callerUid: _owner);

      expect((r as PromotionPublished).delivery,
          isA<PromotionDeliveryNotAttempted>());
      expect(h.notifications.created, isEmpty);
    });

    test('single-store owner, nothing switched → A\'s followers (unchanged)',
        () async {
      final h = _Harness(owned: const {_storeA});
      addTearDown(h.container.dispose);
      await h.selectStore(_storeA);

      final r = await h.workflow(
          promotion: _promoOfA(), isOnline: true, callerUid: _owner);

      expect(
          ((r as PromotionPublished).delivery as PromotionDeliveryRecorded)
              .recorded,
          2);
      expect(h.notifications.created.map((n) => n.merchantName),
          everyElement(_nameA));
    });
  });
}
