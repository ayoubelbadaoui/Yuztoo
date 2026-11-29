// Release blockers RB-1 + RB-2 combined, through the real
// `setPromotionOnlineProvider` wiring and the real Firestore CRM adapter.
//
// Store A's targeted (new customers only) promotion is saved; A's segment
// read fails before any notification is written; the owner switches to
// store B; the delivery-only retry then reaches A's eligible followers once.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/client_notification/application/promotion_delivery.dart';
import 'package:flutter_yuztoo/feature/client_notification/application/providers.dart';
import 'package:flutter_yuztoo/feature/client_notification/application/use_cases/notify_followers_of_promotion.dart';
import 'package:flutter_yuztoo/feature/client_notification/domain/repositories/client_notification_repository.dart';
import 'package:flutter_yuztoo/feature/followed_merchants/domain/repositories/followed_merchants_repository.dart';
import 'package:flutter_yuztoo/feature/loyalty/infrastructure/firestore_client_loyalty_repository.dart';
import 'package:flutter_yuztoo/feature/merchant/application/providers.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/repositories/merchant_repository.dart';
import 'package:flutter_yuztoo/feature/merchant/infrastructure/merchant_repository_provider.dart';
import 'package:flutter_yuztoo/feature/promotions/application/providers.dart';
import 'package:flutter_yuztoo/feature/promotions/application/use_cases/set_promotion_online.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/entities/promotion.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/repositories/promotion_repository.dart';
import 'package:flutter_yuztoo/feature/promotions/infrastructure/promotion_repository_provider.dart';

import '../../../core/testing/flaky_firestore.dart';

const _owner = 'owner-1';
const _a = 'shop-a';
const _b = 'shop-b';

Merchant _store(String id, String name) => Merchant(
    id: id, ownerUid: _owner, name: name, email: '', phone: '', city: '');

class _Merchants implements MerchantRepository {
  final byId = {
    _a: _store(_a, 'Boulangerie Alpha'),
    _b: _store(_b, 'Café Bravo')
  };
  @override
  Future<Result<Merchant?>> getMerchantById(String id) async => Right(byId[id]);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Promos implements PromotionRepository {
  int updates = 0;
  @override
  Future<Result<Promotion>> update(Promotion p, {String? imageFilePath}) async {
    updates++;
    return Right(p);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Followers implements FollowedMerchantsRepository {
  @override
  Future<Result<List<String>>> getFollowerIds(String merchantId) async =>
      Right(switch (merchantId) {
        _a => const ['a_new', 'a_vip'],
        _b => const ['b_new'],
        _ => const <String>[],
      });
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Inbox implements ClientNotificationRepository {
  final created = <({String clientId, String merchantId, String name})>[];
  @override
  Future<Result<ClientNotification>> create(ClientNotification n) async {
    created.add(
        (clientId: n.clientId, merchantId: n.merchantId, name: n.merchantName));
    return Right(n);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

final _selected = StateProvider<String>((ref) => _a);

void main() {
  test(
      'RB-1+RB-2 combined: A\'s targeted promo, segment read fails before any '
      'write, owner switches to B, retry delivers once to A\'s eligible '
      'followers only', () async {
    final firestore = FlakyFirestore(FakeFirebaseFirestore());
    await firestore.inner
        .collection('merchants/$_a/loyalty_clients')
        .doc('a_vip')
        .set({
      'validated_passages': 12,
      'last_passage_at': Timestamp.fromDate(DateTime.now()),
    });
    final promos = _Promos();
    final inbox = _Inbox();
    final container = ProviderContainer(overrides: [
      merchantRepositoryProvider.overrideWithValue(_Merchants()),
      activeMerchantIdProvider
          .overrideWith((ref) => Stream.value(ref.watch(_selected))),
      promotionRepositoryProvider.overrideWithValue(promos),
      notifyFollowersOfPromotionProvider.overrideWithValue(
        NotifyFollowersOfPromotion(
          followedRepo: _Followers(),
          notificationRepo: inbox,
          loyaltyRepo: FirestoreClientLoyaltyRepository(firestore: firestore),
          isOwner: (id, uid) async => uid == _owner && (id == _a || id == _b),
        ),
      ),
    ]);
    addTearDown(container.dispose);
    container.listen(currentMerchantForOwnerProvider, (_, __) {});
    expect(
        (await container.read(currentMerchantForOwnerProvider.future))?.id, _a);

    final promo = Promotion(
      id: 'promo-a',
      merchantId: _a,
      title: 'Bienvenue',
      subtitle: 'Sub',
      dateFrom: DateTime(2026, 1, 1),
      dateTo: DateTime(2099, 1, 1),
      selectedClientType: ClientType.premium,
      targetSegments: const ['nouveau'],
      isOnline: false,
    );

    firestore.failing.add('merchants/$_a/loyalty_clients');
    final workflow = container.read(setPromotionOnlineProvider);
    final first =
        await workflow(promotion: promo, isOnline: true, callerUid: _owner)
            as PromotionPublished;

    expect(first.promotion.isOnline, isTrue, reason: 'A\'s promotion is saved');
    expect(first.delivery, isA<PromotionDeliveryAudienceUnavailable>());
    expect((first.delivery as PromotionDeliveryAudienceUnavailable).gap,
        PromotionAudienceGap.segments);
    expect(first.delivery.canRetrySafely, isTrue);
    expect(inbox.created, isEmpty, reason: 'nothing written before retry');

    container.read(_selected.notifier).state = _b;
    expect(
        (await container.read(currentMerchantForOwnerProvider.future))?.id, _b);
    firestore.failing.clear();

    final retried = await container
        .read(setPromotionOnlineProvider)
        .notifyFollowers(promotion: first.promotion, callerUid: _owner);

    expect(retried, isA<PromotionDeliveryRecorded>());
    expect(retried.canRetrySafely, isFalse, reason: 'no second retry offered');
    expect(inbox.created, [
      (clientId: 'a_new', merchantId: _a, name: 'Boulangerie Alpha'),
    ]);
    expect(promos.updates, 1, reason: 'retry never republishes');
  });
}
