import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/failure.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/client_notification/application/promotion_delivery.dart';
import 'package:flutter_yuztoo/feature/client_notification/application/use_cases/notify_followers_of_promotion.dart';
import 'package:flutter_yuztoo/feature/client_notification/domain/entities/client_notification.dart';
import 'package:flutter_yuztoo/feature/client_notification/domain/repositories/client_notification_repository.dart';
import 'package:flutter_yuztoo/feature/followed_merchants/domain/repositories/followed_merchants_repository.dart';
import 'package:flutter_yuztoo/feature/loyalty/domain/repositories/client_loyalty_repository.dart';
import 'package:flutter_yuztoo/feature/promotions/application/use_cases/set_promotion_online.dart';
import 'package:flutter_yuztoo/feature/promotions/application/use_cases/update_promotion.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/entities/promotion.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/promotion_failure.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/repositories/promotion_repository.dart';

class _PromoRepo implements PromotionRepository {
  _PromoRepo({this.fail = false});
  final bool fail;
  final List<bool> savedStates = [];
  @override
  Future<Result<Promotion>> update(Promotion p, {String? imageFilePath}) async {
    savedStates.add(p.isOnline);
    return fail
        ? const Left(PromotionUnexpectedFailure(message: 'permission-denied'))
        : Right(p);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Followed implements FollowedMerchantsRepository {
  _Followed(this.ids, {this.fail = false});
  final List<String> ids;
  bool fail;
  int lookups = 0;
  @override
  Future<Result<List<String>>> getFollowerIds(String merchantId) async {
    lookups++;
    return fail
        ? const Left(UnexpectedFailure(message: 'Impossible de charger les abonnés'))
        : Right(ids);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Notif implements ClientNotificationRepository {
  final List<ClientNotification> created = [];
  @override
  Future<Result<ClientNotification>> create(ClientNotification n) async {
    created.add(n);
    return Right(n);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Loyalty implements ClientLoyaltyRepository {
  @override
  Future<Result<Map<String, String>>> getClientSegments(String merchantId) async =>
      const Right({});
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Promotion _promo({bool online = false}) => Promotion(
      id: 'p1',
      merchantId: 'm1',
      title: 'Croissant offert',
      subtitle: 'Sub',
      dateFrom: DateTime(2026, 1, 1),
      dateTo: DateTime(2099, 1, 1),
      selectedClientType: ClientType.gratuit,
      isOnline: online,
    );

class _Harness {
  _Harness({
    bool updateFails = false,
    bool lookupFails = false,
    this.publisher = (id: 'm1', name: 'Boulangerie'),
  })  : repo = _PromoRepo(fail: updateFails),
        followed = _Followed(const ['a', 'b'], fail: lookupFails);

  final _PromoRepo repo;
  final _Followed followed;
  final _Notif notif = _Notif();
  final PromotionPublisher? publisher;

  late final SetPromotionOnline workflow = SetPromotionOnline(
    updatePromotion: UpdatePromotion(repo),
    notifyFollowers: NotifyFollowersOfPromotion(
      followedRepo: followed,
      notificationRepo: notif,
      loyaltyRepo: _Loyalty(),
      isOwner: (_, __) async => true,
    ),
    resolvePublisher: (_) async => publisher,
  );
}

void main() {
  group('SetPromotionOnline', () {
    test('going online publishes once, then records one notification per follower',
        () async {
      final h = _Harness();
      final events = <String>[];
      final result = await h.workflow(
        promotion: _promo(),
        isOnline: true,
        callerUid: 'owner-1',
        onStateSaved: (p) => events.add('saved:${p.isOnline}'),
      );
      expect(h.repo.savedStates, [true]);
      expect(events, ['saved:true']);
      final published = result as PromotionPublished;
      expect(published.promotion.isOnline, isTrue);
      expect((published.delivery as PromotionDeliveryRecorded).recorded, 2);
      expect(h.notif.created.map((n) => n.body),
          everyElement('Boulangerie : Croissant offert'));
    });

    test('going offline never notifies', () async {
      final h = _Harness();
      final result = await h.workflow(
          promotion: _promo(online: true), isOnline: false, callerUid: 'owner-1');
      expect(result, isA<PromotionTakenOffline>());
      expect(h.followed.lookups, 0);
      expect(h.notif.created, isEmpty);
    });

    test('rejected update (permission denied) → ToggleFailed, nobody notified',
        () async {
      final h = _Harness(updateFails: true);
      var saved = false;
      final result = await h.workflow(
        promotion: _promo(),
        isOnline: true,
        callerUid: 'owner-1',
        onStateSaved: (_) => saved = true,
      );
      expect((result as PromotionToggleFailed).failure.message, 'permission-denied');
      expect(saved, isFalse);
      expect(h.followed.lookups, 0);
      expect(h.notif.created, isEmpty);
    });

    test('W02-D2 delivery failure keeps the publication and is reported', () async {
      final h = _Harness(lookupFails: true);
      final result = await h.workflow(
          promotion: _promo(), isOnline: true, callerUid: 'owner-1');
      final published = result as PromotionPublished;
      expect(published.promotion.isOnline, isTrue);
      expect(published.delivery, isA<PromotionDeliveryAudienceUnavailable>());
      expect(h.repo.savedStates, [true], reason: 'published exactly once');
      expect(h.notif.created, isEmpty);
    });

    test('retry re-runs delivery only, never republishes', () async {
      final h = _Harness(lookupFails: true);
      final first = await h.workflow(
          promotion: _promo(), isOnline: true, callerUid: 'owner-1');
      final published = first as PromotionPublished;
      expect(published.delivery.canRetrySafely, isTrue);

      h.followed.fail = false;
      final retried = await h.workflow.notifyFollowers(
          promotion: published.promotion, callerUid: 'owner-1');
      expect((retried as PromotionDeliveryRecorded).recorded, 2);
      expect(h.repo.savedStates, [true], reason: 'no second publish');
      expect(h.notif.created, hasLength(2));
    });

    test('unknown merchant → NotAttempted, nothing written', () async {
      final h = _Harness(publisher: null);
      final result = await h.workflow(
          promotion: _promo(), isOnline: true, callerUid: 'owner-1');
      final delivery = (result as PromotionPublished).delivery;
      expect(delivery, isA<PromotionDeliveryNotAttempted>());
      expect(delivery.canRetrySafely, isTrue);
      expect(h.followed.lookups, 0);
      expect(h.notif.created, isEmpty);
    });

    test('signed-out caller → NotAttempted, nothing written', () async {
      final h = _Harness();
      final result =
          await h.workflow(promotion: _promo(), isOnline: true, callerUid: '');
      expect((result as PromotionPublished).delivery,
          isA<PromotionDeliveryNotAttempted>());
      expect(h.notif.created, isEmpty);
    });

    test('empty merchant name falls back to the caller-provided name', () async {
      final h = _Harness(publisher: (id: 'm1', name: ''));
      await h.workflow(
        promotion: _promo(),
        isOnline: true,
        callerUid: 'owner-1',
        fallbackMerchantName: 'Chez Sara',
      );
      expect(h.notif.created.first.merchantName, 'Chez Sara');
    });
  });
}
