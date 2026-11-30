// Release cleanup (audit A12) — when the followed shops could not be read,
// the client home showed an EMPTY carnet (« Suivez des commerces… ») instead
// of its error state « Impossible de charger votre carnet » + retry: the feed
// provider turned the failure into an empty list, and its stream caught any
// other error into an empty feed too.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/failure.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart'
    as auth_providers;
import 'package:flutter_yuztoo/feature/client_home/application/providers.dart';
import 'package:flutter_yuztoo/feature/followed_merchants/domain/repositories/followed_merchants_repository.dart';
import 'package:flutter_yuztoo/feature/followed_merchants/infrastructure/followed_merchants_repository_provider.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/repositories/merchant_repository.dart';
import 'package:flutter_yuztoo/feature/merchant/infrastructure/merchant_repository_provider.dart';
import 'package:flutter_yuztoo/feature/profile/application/user_safety_providers.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/entities/promotion.dart';
import 'package:flutter_yuztoo/feature/promotions/domain/repositories/promotion_repository.dart';
import 'package:flutter_yuztoo/feature/promotions/infrastructure/promotion_repository_provider.dart';

class _Followed implements FollowedMerchantsRepository {
  @override
  Stream<List<String>> watchFollowedIds(String userId) =>
      Stream.value(const ['shop-1', 'shop-2']);
  @override
  Future<Result<Map<String, int>>> getFollowedHeartLevels(String u) async =>
      const Right({});
  @override
  Future<Result<Map<String, int>>> getFollowedSortIndexes(String u) async =>
      const Right({});
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Shops implements MerchantRepository {
  _Shops({required this.fail});
  final bool fail;
  @override
  Future<Result<Merchant?>> getMerchantByOwnerUid(String u) async =>
      const Right(null);
  @override
  Future<Result<Merchant?>> getMerchantById(String id) async =>
      const Right(null);
  @override
  Future<Result<List<Merchant>>> getMerchantsByIds(List<String> ids) async =>
      fail
          ? const Left(UnexpectedFailure(message: 'unavailable'))
          : Right([
              for (final id in ids)
                Merchant(
                    id: id, ownerUid: 'o', name: id, email: '', phone: '', city: ''),
            ]);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Promos implements PromotionRepository {
  @override
  Future<Result<List<Promotion>>> listByMerchantId(String id) async =>
      const Right([]);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<AsyncValue<ClientHomeFeed>> _feed({required bool fail}) async {
  final c = ProviderContainer(overrides: [
    auth_providers.currentUserIdProvider.overrideWith((ref) => 'client-1'),
    blockedMerchantIdsProvider.overrideWith((ref) => Stream.value(<String>{})),
    followedMerchantsRepositoryProvider.overrideWithValue(_Followed()),
    merchantRepositoryProvider.overrideWithValue(_Shops(fail: fail)),
    promotionRepositoryProvider.overrideWithValue(_Promos()),
  ]);
  addTearDown(c.dispose);
  final done = Completer<void>();
  c.listen<AsyncValue<ClientHomeFeed>>(clientHomeFeedProvider, (_, next) {
    if (!next.isLoading && !done.isCompleted) done.complete();
  }, fireImmediately: true);
  await done.future.timeout(const Duration(seconds: 5));
  return c.read(clientHomeFeedProvider);
}

void main() {
  test('A12 followed shops unreadable → the feed is an error, not an empty '
      'carnet', () async {
    final feed = await _feed(fail: true);
    expect(feed.hasError, isTrue,
        reason: 'an empty carnet tells a following user to follow shops');
  });

  test('control: followed shops readable → 2 shops in the carnet', () async {
    final feed = await _feed(fail: false);
    expect(feed.value?.merchants.map((m) => m.id), ['shop-1', 'shop-2']);
  });
}
