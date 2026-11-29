// Shared harness for the real StoreProfileScreen (W08).
//
// Firestore is a FakeFirebaseFirestore behind firebaseFirestoreProvider, so
// the real follow / view / like repositories run in memory. Auth, the
// selected merchant and the page data are test-controlled; the scan funnel
// and heart saves can be replaced by controllable fakes.
import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/failure.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/core/infrastructure/firebase_providers.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/state/auth_state.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/auth_user.dart';
import 'package:flutter_yuztoo/feature/followed_merchants/application/providers.dart';
import 'package:flutter_yuztoo/feature/followed_merchants/application/use_cases/ensure_followed_and_set_heart_level.dart';
import 'package:flutter_yuztoo/feature/loyalty/application/client_loyalty_providers.dart';
import 'package:flutter_yuztoo/feature/loyalty/application/use_cases/process_vitrine_scan_visit.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/profile/application/user_safety_providers.dart';
import 'package:flutter_yuztoo/feature/profile/infrastructure/firestore_user_safety_repository.dart';
import 'package:flutter_yuztoo/feature/promotions/application/providers.dart'
    show recordPromoViewsProvider;
import 'package:flutter_yuztoo/feature/promotions/application/use_cases/record_promo_views.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/entities/promotion.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/repositories/promotion_repository.dart';
import 'package:flutter_yuztoo/feature/store_profile/application/providers.dart';
import 'package:flutter_yuztoo/feature/store_profile/presentation/store_profile_screen.dart';

const viewerId = 'client-1';

Merchant shop({String id = 'm1', String name = 'Boulangerie du Coin'}) =>
    Merchant(
      id: id,
      ownerUid: 'owner-$id',
      name: name,
      email: 'shop@x.fr',
      phone: '+33600000000',
      city: 'Belfort',
      status: 'active',
      description: 'Pain au levain',
    );

Promotion promo({
  String id = 'p1',
  String merchantId = 'm1',
  String title = 'Croissant offert',
}) =>
    Promotion(
      id: id,
      merchantId: merchantId,
      title: title,
      subtitle: 'Toute la semaine',
      dateFrom: DateTime.now().subtract(const Duration(days: 1)),
      dateTo: DateTime.now().add(const Duration(days: 10)),
      selectedClientType: ClientType.gratuit,
      isOnline: true,
    );

AuthState signedIn([String id = viewerId]) =>
    Authenticated(AuthUser(id: id, email: '$id@x.fr', role: 'client'));

/// Records scan-funnel calls; returns [result].
class FakeScanVisit implements ProcessVitrineScanVisit {
  FakeScanVisit([this.result = const ScanVisitLoyaltyInactive()]);
  ScanVisitResult result;
  final calls = <({String merchantId, bool isFollowing, bool ready})>[];

  @override
  Future<ScanVisitResult> call({
    required AuthUser? client,
    required Merchant merchant,
    required bool isFollowing,
    required bool isFollowListReady,
  }) async {
    calls.add((
      merchantId: merchant.id,
      isFollowing: isFollowing,
      ready: isFollowListReady,
    ));
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Heart saves that complete only when the test says so.
class FakeHeartSaves implements EnsureFollowedAndSetHeartLevel {
  final calls = <int>[];
  final gates = <Completer<Result<Unit>>>[];

  @override
  Future<Result<Unit>> call({
    required String userId,
    required String merchantId,
    required int heartLevel,
  }) {
    calls.add(heartLevel);
    final c = Completer<Result<Unit>>();
    gates.add(c);
    return c.future;
  }

  void complete(int index, {bool ok = true}) => gates[index].complete(ok
      ? const Right(unit)
      : const Left(UnexpectedFailure(message: 'save failed')));

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Promotion views are fire-and-forget; the real repository needs Storage.
class _NoopPromotionRepo implements PromotionRepository {
  final viewed = <String>[];
  @override
  Future<void> recordViews({
    required String merchantId,
    required List<String> promotionIds,
  }) async =>
      viewed.addAll(promotionIds);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class StoreProfileHarness {
  StoreProfileHarness({
    Map<String, (Merchant, List<Promotion>)>? shops,
    this.initialMerchantId = 'm1',
    this.initialAuth,
    this.scan,
    this.hearts,
    this.extraOverrides = const [],
  }) : shops = shops ?? {'m1': (shop(), const <Promotion>[])};

  final Map<String, (Merchant, List<Promotion>)> shops;
  final String initialMerchantId;
  final AuthState? initialAuth;
  final FakeScanVisit? scan;
  final FakeHeartSaves? hearts;
  final List<Override> extraOverrides;
  final db = FakeFirebaseFirestore();
  final backTaps = <int>[];
  final showScreen = ValueNotifier(true);

  late final testAuthProvider =
      StateProvider<AuthState>((ref) => initialAuth ?? signedIn());

  Future<void> follow(String merchantId) => db
      .doc('users/$viewerId/followed_merchants/$merchantId')
      .set({'merchant_id': merchantId, 'heart_level': 1});

  Widget app() => ProviderScope(
        overrides: [
          firebaseFirestoreProvider.overrideWithValue(db),
          userSafetyRepositoryProvider
              .overrideWithValue(FirestoreUserSafetyRepository(firestore: db)),
          authStateProvider.overrideWith((ref) => ref.watch(testAuthProvider)),
          currentUserIdProvider.overrideWith((ref) {
            final a = ref.watch(testAuthProvider);
            return a is Authenticated ? a.user.id : null;
          }),
          selectedStoreMerchantIdProvider
              .overrideWith((ref) => initialMerchantId),
          storeProfilePageDataProvider.overrideWith((ref) async {
            final id = ref.watch(selectedStoreMerchantIdProvider);
            final entry = shops[id];
            return entry == null
                ? (merchant: null, promotions: const <Promotion>[])
                : (merchant: entry.$1, promotions: entry.$2);
          }),
          recordPromoViewsProvider
              .overrideWithValue(RecordPromoViews(_NoopPromotionRepo())),
          if (scan != null) processVitrineScanVisitProvider.overrideWithValue(scan!),
          if (hearts != null)
            ensureFollowedAndSetHeartLevelProvider.overrideWithValue(hearts!),
          ...extraOverrides,
        ],
        child: MaterialApp(
          home: ValueListenableBuilder<bool>(
            valueListenable: showScreen,
            builder: (_, visible, __) => visible
                ? StoreProfileScreen(onBack: () => backTaps.add(1))
                : const Scaffold(body: Text('ailleurs')),
          ),
        ),
      );
}

/// The skeleton shimmer animates forever, so pumpAndSettle never returns.
Future<void> frames(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

ProviderContainer containerOf(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(MaterialApp)));
