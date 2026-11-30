// DISC-2: the city catalog provider reports a failed read instead of an empty
// list (« no shop around you »).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/failure.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart'
    as auth_providers;
import 'package:flutter_yuztoo/feature/discovery/application/providers.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/repositories/merchant_repository.dart';
import 'package:flutter_yuztoo/feature/merchant/infrastructure/merchant_repository_provider.dart';

class _Shops implements MerchantRepository {
  @override
  Future<Result<List<Merchant>>> listMerchants({
    int limit = 20,
    String? cityFilter,
    List<String>? cityFilters,
    int cityFetchCap = 500,
  }) async =>
      const Left(UnexpectedFailure(message: 'unavailable'));
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  test('DISC-2 guest (no city) and shops unreadable → error, not empty',
      () async {
    final c = ProviderContainer(overrides: [
      auth_providers.currentUserIdProvider.overrideWith((ref) => null),
      merchantRepositoryProvider.overrideWithValue(_Shops()),
    ]);
    addTearDown(c.dispose);
    await expectLater(
        c.read(discoveryCityMerchantsProvider.future), throwsA(anything));
  });
}
