// Release cleanup — when the followed shops could not be read, the client's
// Fidélité tab showed « Aucune carte de fidélité » instead of its error state
// « Impossible de charger votre fidélité pour le moment. »: the read was
// folded into an empty list, and the first-load error handler published an
// empty list too.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/failure.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart'
    as auth_providers;
import 'package:flutter_yuztoo/feature/auth/core/application/state/auth_state.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/auth_user.dart';
import 'package:flutter_yuztoo/feature/followed_merchants/domain/repositories/followed_merchants_repository.dart';
import 'package:flutter_yuztoo/feature/followed_merchants/infrastructure/followed_merchants_repository_provider.dart';
import 'package:flutter_yuztoo/feature/loyalty/application/client_loyalty_providers.dart';
import 'package:flutter_yuztoo/feature/loyalty/domain/repositories/client_loyalty_repository.dart';
import 'package:flutter_yuztoo/feature/loyalty/infrastructure/client_loyalty_repository_provider.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/repositories/merchant_repository.dart';
import 'package:flutter_yuztoo/feature/merchant/infrastructure/merchant_repository_provider.dart';

class _Followed implements FollowedMerchantsRepository {
  @override
  Stream<List<String>> watchFollowedIds(String userId) =>
      Stream.value(const ['shop-1']);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Shops implements MerchantRepository {
  @override
  Future<Result<Merchant?>> getMerchantByOwnerUid(String u) async =>
      const Right(null);
  @override
  Future<Result<Merchant?>> getMerchantById(String id) async =>
      const Right(null);
  @override
  Future<Result<List<Merchant>>> getMerchantsByIds(List<String> ids) async =>
      const Left(UnexpectedFailure(message: 'unavailable'));
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Loyalty implements ClientLoyaltyRepository {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  test('FID-1 followed shops unreadable → feed error, not « no card »',
      () async {
    final c = ProviderContainer(overrides: [
      auth_providers.authStateProvider.overrideWith((ref) => const Authenticated(
            AuthUser(id: 'client-1', email: 'c@example.com', roles: {'client': true}),
          )),
      followedMerchantsRepositoryProvider.overrideWithValue(_Followed()),
      merchantRepositoryProvider.overrideWithValue(_Shops()),
      clientLoyaltyRepositoryProvider.overrideWithValue(_Loyalty()),
    ]);
    addTearDown(c.dispose);
    final done = Completer<AsyncValue<Object?>>();
    c.listen(clientLoyaltyFeedProvider, (_, next) {
      if (!next.isLoading && !done.isCompleted) done.complete(next);
    }, fireImmediately: true);
    final state = await done.future.timeout(const Duration(seconds: 5));
    expect(state.hasError, isTrue,
        reason: 'an empty carnet says « no loyalty card » on a dead network');
  });
}
