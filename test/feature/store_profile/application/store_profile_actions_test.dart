// W08 step 4 — StoreProfileActions owns durable calls + invalidations.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/failure.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/followed_merchants/application/use_cases/ensure_followed_and_set_heart_level.dart';
import 'package:flutter_yuztoo/feature/followed_merchants/application/use_cases/toggle_merchant_follow.dart';
import 'package:flutter_yuztoo/feature/store_profile/application/providers.dart';
import 'package:flutter_yuztoo/feature/store_profile/application/store_profile_actions.dart';
import 'package:flutter_yuztoo/feature/storefront/application/profile_view_providers.dart'
    show recordProfileViewProvider;

class _Toggle implements ToggleMerchantFollow {
  _Toggle(this.result);
  final Result<Unit> result;
  final calls = <bool>[];
  @override
  Future<Result<Unit>> call({
    required String userId,
    required String merchantId,
    required bool currentlyFollowing,
  }) async {
    calls.add(currentlyFollowing);
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Heart implements EnsureFollowedAndSetHeartLevel {
  _Heart(this.result);
  final Result<Unit> result;
  @override
  Future<Result<Unit>> call({
    required String userId,
    required String merchantId,
    required int heartLevel,
  }) async =>
      result;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

const _fail = Left<AppFailure, Unit>(UnexpectedFailure(message: 'x'));

StoreProfileActions _actions({
  Result<Unit> toggle = const Right(unit),
  Result<Unit> heart = const Right(unit),
  List<Object>? invalidated,
  List<String>? views,
}) =>
    StoreProfileActions(
      toggleFollow: _Toggle(toggle),
      setHeartLevel: _Heart(heart),
      recordProfileView: ({required merchantId, required viewerId}) async =>
          views?.add('$viewerId::$merchantId'),
      invalidate: (p) => invalidated?.add(p),
    );

void main() {
  test('W08-A1 follow success → FollowChanged + lists and count refreshed',
      () async {
    final inv = <Object>[];
    final r = await _actions(invalidated: inv)
        .follow(viewerId: 'u', merchantId: 'm1', currentlyFollowing: false);
    expect((r as FollowChanged).isFollowingNow, isTrue);
    expect(inv, contains(followedMerchantIdsForCurrentUserProvider));
    expect(inv, contains(clientHomeFeedProvider));
    expect(inv, contains(discoveryRecommendedMerchantsProvider));
    expect(inv, contains(storeFollowersCountProvider('m1')));
  });

  test('W08-A2 follow failure → FollowFailed, nothing refreshed', () async {
    final inv = <Object>[];
    final r = await _actions(toggle: _fail, invalidated: inv)
        .follow(viewerId: 'u', merchantId: 'm1', currentlyFollowing: true);
    expect(r, isA<FollowFailed>());
    expect(inv, isEmpty);
  });

  test('W08-A3 heart outcomes are typed; refresh is explicit', () async {
    final inv = <Object>[];
    final a = _actions(heart: _fail, invalidated: inv);
    expect(await a.setHeart(viewerId: 'u', merchantId: 'm1', level: 2),
        isA<HeartFailed>());
    expect(inv, isEmpty);
    a.refreshAfterHeartSave('m1');
    expect(inv, contains(followedMerchantHeartLevelsForCurrentUserProvider));
  });

  test('W08-A4 recordView forwards viewer and merchant', () async {
    final views = <String>[];
    await _actions(views: views).recordView(viewerId: 'u', merchantId: 'm1');
    expect(views, ['u::m1']);
  });

  test('W08-A5 provider wiring builds from the existing use cases', () {
    final c = ProviderContainer(overrides: [
      toggleMerchantFollowProvider
          .overrideWithValue(_Toggle(const Right(unit))),
      ensureFollowedAndSetHeartLevelProvider
          .overrideWithValue(_Heart(const Right(unit))),
      recordProfileViewProvider.overrideWithValue(
          ({required String merchantId, required String viewerId}) async {}),
    ]);
    addTearDown(c.dispose);
    expect(c.read(storeProfileActionsProvider), isA<StoreProfileActions>());
  });
}
