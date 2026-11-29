// Release blocker RB-2 — a failed CRM read must not widen a targeted
// promotion's audience.
//
// Real path: FirestoreClientLoyaltyRepository.getClientSegments (over an
// in-memory Firestore) → NotifyFollowersOfPromotion → SetPromotionOnline.
// Only the follower list and the notification writes are in-memory fakes; a
// thin Firestore wrapper (FlakyFirestore) makes chosen reads fail like an
// unavailable backend.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/client_notification/application/promotion_delivery.dart';
import 'package:flutter_yuztoo/feature/client_notification/application/use_cases/notify_followers_of_promotion.dart';
import 'package:flutter_yuztoo/feature/client_notification/domain/entities/client_notification.dart';
import 'package:flutter_yuztoo/feature/client_notification/domain/repositories/client_notification_repository.dart';
import 'package:flutter_yuztoo/feature/followed_merchants/domain/repositories/followed_merchants_repository.dart';
import 'package:flutter_yuztoo/feature/loyalty/infrastructure/firestore_client_loyalty_repository.dart';
import 'package:flutter_yuztoo/feature/promotions/application/use_cases/set_promotion_online.dart';
import 'package:flutter_yuztoo/feature/promotions/application/use_cases/update_promotion.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/entities/promotion.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/repositories/promotion_repository.dart';
import 'package:flutter_yuztoo/feature/rappels/application/use_cases/send_merchant_notification.dart';
import 'package:flutter_yuztoo/feature/rappels/domain/entities/sent_notification.dart';
import 'package:flutter_yuztoo/feature/rappels/domain/repositories/i_sent_notification_repository.dart';

import '../../../core/testing/flaky_firestore.dart';

const _m = 'shop-a';
const _loyaltyPath = 'merchants/$_m/loyalty_clients';
const _overridesPath = 'merchants/$_m/clients';
const _merchantDocPath = 'merchants/$_m';

class _Followers implements FollowedMerchantsRepository {
  _Followers(this.ids);
  final List<String> ids;
  @override
  Future<Result<List<String>>> getFollowerIds(String merchantId) async =>
      Right(ids);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Inbox implements ClientNotificationRepository {
  final List<ClientNotification> created = [];
  @override
  Future<Result<ClientNotification>> create(ClientNotification n) async {
    created.add(n);
    return Right(n);
  }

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

class _SentLog implements ISentNotificationRepository {
  final List<SentNotification> records = [];
  @override
  Future<Result<SentNotification>> create(SentNotification n) async {
    records.add(n);
    return Right(n.copyWith(id: 'sent-${records.length}'));
  }

  @override
  Future<void> updateSentCount(String m, String id, int count) async {}

  @override
  Future<void> incrementWeeklyNotifCount(String merchantId) async {}

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Promotion _promo(
        {List<String> targets = const ['nouveau'],
        ClientType type = ClientType.premium}) =>
    Promotion(
      id: 'promo-1',
      merchantId: _m,
      title: 'Bienvenue',
      subtitle: 'Sub',
      dateFrom: DateTime(2026, 1, 1),
      dateTo: DateTime(2099, 1, 1),
      selectedClientType: type,
      targetSegments: targets,
      isOnline: false,
    );

class _Harness {
  _Harness(List<String> followers)
      : followed = _Followers(followers),
        firestore = FlakyFirestore(FakeFirebaseFirestore());

  final FlakyFirestore firestore;
  final _Followers followed;
  final inbox = _Inbox();
  final promos = _Promos();

  late final notify = NotifyFollowersOfPromotion(
    followedRepo: followed,
    notificationRepo: inbox,
    loyaltyRepo: FirestoreClientLoyaltyRepository(firestore: firestore),
    isOwner: (_, __) async => true,
  );

  late final workflow = SetPromotionOnline(
    updatePromotion: UpdatePromotion(promos),
    notifyFollowers: notify,
    resolvePublisher: (id) async => (id: id, name: 'Boulangerie Alpha'),
  );

  Future<void> seedPassages(String uid, int validated) =>
      firestore.inner.collection(_loyaltyPath).doc(uid).set({
        'validated_passages': validated,
        'last_passage_at': Timestamp.fromDate(DateTime.now()),
        'updated_at': Timestamp.fromDate(DateTime.now()),
      });

  Future<void> seedManual(String uid, String segment) => firestore.inner
      .collection(_overridesPath)
      .doc(uid)
      .set({'manual_segment': segment});

  Future<void> seedThresholds({required int habitue, required int vip}) =>
      firestore.inner.doc(_merchantDocPath).set({
        'gratification_config': {
          'habituel_threshold': habitue,
          'vip_threshold': vip,
        },
      });

  final sentLog = _SentLog();
  late final manualSend = SendMerchantNotification(
    followedRepo: followed,
    notificationRepo: inbox,
    sentNotifRepo: sentLog,
    loyaltyRepo: FirestoreClientLoyaltyRepository(firestore: firestore),
    isOwner: (_, __) async => true,
  );

  Future<Result<int>> sendManual(List<String> segments) => manualSend(
        merchantId: _m,
        merchantName: 'Boulangerie Alpha',
        text: 'Bienvenue !',
        audience: 'Certains clients',
        segments: segments,
        callerUid: 'owner-1',
      );

  Future<PromotionDelivery> send(Promotion p) => notify(
      merchantId: _m,
      merchantName: 'Boulangerie Alpha',
      promotion: p,
      callerUid: 'owner-1');

  List<String> get recipients => inbox.created.map((n) => n.clientId).toList();
}

void main() {
  group('RB-2 failed CRM read never widens a targeted audience', () {
    test(
        'RB-2a loyalty_clients read fails → audience unavailable, zero writes '
        '(new-customer promo is not sent to the known VIP)', () async {
      final h = _Harness(['f_new', 'f_vip']);
      await h.seedPassages('f_vip', 12);
      h.firestore.failing.add(_loyaltyPath);

      final r = await h.send(_promo());

      expect(h.recipients, isEmpty,
          reason: 'unknown segments must not be classified as nouveau');
      expect(r, isA<PromotionDeliveryAudienceUnavailable>());
      expect(r.canRetrySafely, isTrue);
    });

    test(
        'RB-2b manual_segment override read fails → audience unavailable, '
        'zero writes (a client labelled VIP is not sent the new-customer promo)',
        () async {
      final h = _Harness(['f_new', 'f_labelled_vip']);
      await h.seedManual('f_labelled_vip', 'vip');
      h.firestore.failing.add(_overridesPath);

      final r = await h.send(_promo());

      expect(h.recipients, isEmpty,
          reason: 'a missing manual label changes eligibility');
      expect(r, isA<PromotionDeliveryAudienceUnavailable>());
    });

    test(
        'RB-2c merchant thresholds read fails → audience unavailable, zero '
        'writes (default thresholds would reclassify clients)', () async {
      // Merchant: VIP from 4 passages. Defaults would call 4 passages
      // « habitue », so a habitue-only promo would reach this VIP.
      final h = _Harness(['f_four']);
      await h.seedThresholds(habitue: 2, vip: 4);
      await h.seedPassages('f_four', 4);
      h.firestore.failing.add(_merchantDocPath);

      final r = await h.send(_promo(targets: const ['habitue']));

      expect(h.recipients, isEmpty);
      expect(r, isA<PromotionDeliveryAudienceUnavailable>());
    });
  });

  group('RB-2d merchant manual send (same CRM read)', () {
    test(
        'RB-2d targeted manual send: loyalty read fails → Left, zero inbox '
        'writes, no sent record', () async {
      final h = _Harness(['f_new', 'f_vip']);
      await h.seedPassages('f_vip', 12);
      h.firestore.failing.add(_loyaltyPath);

      final r = await h.sendManual(const ['nouveau']);

      expect(h.recipients, isEmpty,
          reason: 'unknown segments must not be classified as nouveau');
      expect(r.isLeft, isTrue);
      expect(h.sentLog.records, isEmpty);
    });

    test('control: targeted manual send after a good read → nouveau only',
        () async {
      final h = _Harness(['f_new', 'f_vip']);
      await h.seedPassages('f_vip', 12);

      final r = await h.sendManual(const ['nouveau']);

      expect(r.fold((_) => -1, (n) => n), 1);
      expect(h.recipients, ['f_new']);
    });
  });

  group('RB-2 controls (successful reads)', () {
    test('genuinely new follower (no loyalty row) → nouveau, notified',
        () async {
      final h = _Harness(['f_new', 'f_vip']);
      await h.seedPassages('f_vip', 12);

      final r = await h.send(_promo());

      expect(h.recipients, ['f_new']);
      expect((r as PromotionDeliveryRecorded).recorded, 1);
    });

    test('known non-matching follower only → no recipients, zero writes',
        () async {
      final h = _Harness(['f_vip']);
      await h.seedPassages('f_vip', 12);

      final r = await h.send(_promo());

      expect(h.recipients, isEmpty);
      expect(r, isA<PromotionDeliveryNoRecipients>());
    });

    test('manual override wins over the computed segment', () async {
      final h = _Harness(['f_new', 'f_labelled_vip']);
      await h.seedManual('f_labelled_vip', 'vip');

      final r = await h.send(_promo(targets: const ['vip']));

      expect(h.recipients, ['f_labelled_vip']);
      expect((r as PromotionDeliveryRecorded).recorded, 1);
    });

    test('merchant thresholds are applied when readable', () async {
      final h = _Harness(['f_four']);
      await h.seedThresholds(habitue: 2, vip: 4);
      await h.seedPassages('f_four', 4);

      expect(await h.send(_promo(targets: const ['habitue'])),
          isA<PromotionDeliveryNoRecipients>());
      expect(await h.send(_promo(targets: const ['vip'])),
          isA<PromotionDeliveryRecorded>());
      expect(h.recipients, ['f_four']);
    });

    test(
        'untargeted promotion needs no CRM read: everyone, even when the '
        'CRM is down', () async {
      final h = _Harness(['f_new', 'f_vip']);
      h.firestore.failing.addAll({_loyaltyPath, _overridesPath});

      final r = await h.send(_promo(type: ClientType.gratuit, targets: []));

      expect(h.recipients, unorderedEquals(['f_new', 'f_vip']));
      expect((r as PromotionDeliveryRecorded).recorded, 2);
    });
  });

  test(
      'RB-2 retry: publish succeeds, segment read fails before any write, '
      'retry delivers once to eligible followers without republishing',
      () async {
    final h = _Harness(['f_new', 'f_vip']);
    await h.seedPassages('f_vip', 12);
    h.firestore.failing.add(_loyaltyPath);

    final first = await h.workflow(
      promotion: _promo(),
      isOnline: true,
      callerUid: 'owner-1',
    ) as PromotionPublished;
    expect(first.promotion.isOnline, isTrue, reason: 'publication stands');
    expect(first.delivery, isA<PromotionDeliveryAudienceUnavailable>());
    expect(first.delivery.canRetrySafely, isTrue);
    expect(h.inbox.created, isEmpty);

    h.firestore.failing.clear();
    final retried = await h.workflow
        .notifyFollowers(promotion: first.promotion, callerUid: 'owner-1');

    expect((retried as PromotionDeliveryRecorded).recorded, 1);
    expect(h.recipients, ['f_new']);
    expect(h.promos.updates, 1, reason: 'retry must not republish');
  });
}
