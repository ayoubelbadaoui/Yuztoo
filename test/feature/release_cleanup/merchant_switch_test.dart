// Release cleanup — a client with the merchant ROLE but no shop opened an
// empty storefront (« Commerce introuvable. ») from « Tableau de bord
// commerçant » / the home shop icon, and « Modifier mon profil commerçant »
// opened a blank pro profile; the merchant tabs still offered to add
// promotions and partners. Seen on the prod app with the QA account.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/app/application/merchant_switch_target.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/failure.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart'
    as auth_providers;
import 'package:flutter_yuztoo/feature/auth/core/application/state/auth_state.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/auth_user.dart';
import 'package:flutter_yuztoo/feature/merchant/application/providers.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/repositories/merchant_repository.dart';
import 'package:flutter_yuztoo/feature/merchant/infrastructure/merchant_repository_provider.dart';

const _uid = 'client-with-merchant-role';

class _Shops implements MerchantRepository {
  _Shops(this.owned, {this.fails = false});
  final List<Merchant> owned;
  final bool fails;

  @override
  Future<Result<List<Merchant>>> getMerchantsByOwnerUid(String ownerUid) async =>
      fails
          ? const Left(UnexpectedFailure(message: 'unavailable'))
          : Right(owned);

  @override
  Future<Result<Merchant?>> getMerchantById(String merchantId) async =>
      const Right(null);

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

ProviderContainer _container(_Shops shops) => ProviderContainer(overrides: [
      auth_providers.authStateProvider.overrideWith((ref) => const Authenticated(
            AuthUser(
              id: _uid,
              email: 'qa@example.com',
              roles: {'client': true, 'merchant': true, 'provider': true},
              primaryRole: 'client',
            ),
          )),
      merchantRepositoryProvider.overrideWithValue(shops),
      currentMerchantForOwnerProvider.overrideWith((ref) async => null),
    ]);

const _shop = Merchant(
    id: 's1', ownerUid: _uid, name: 'Shop', email: '', phone: '', city: '');

void main() {
  group('MS-1 merchant switch for a client', () {
    test('MS-1 merchant role, no shop → onboarding (not an empty storefront)',
        () async {
      final c = _container(_Shops(const []));
      addTearDown(c.dispose);
      final ownsStore = await c.read(ownsMerchantStoreProvider.future);
      // Root cause: the previous criterion trusted the role alone.
      expect(await c.read(hasLinkedMerchantAccountProvider.future), isTrue,
          reason: 'old switch criterion: role ⇒ storefront');
      expect(ownsStore, isFalse);
      expect(
        decideMerchantSwitchTarget(
          ownsStore: ownsStore,
          onboardingCompleted: false,
          hasMerchantAccountFallback: true,
        ),
        MerchantSwitchTarget.onboarding,
      );
    });

    test('control: a shop exists → storefront', () async {
      final c = _container(_Shops(const [_shop]));
      addTearDown(c.dispose);
      final ownsStore = await c.read(ownsMerchantStoreProvider.future);
      expect(ownsStore, isTrue);
      expect(
        decideMerchantSwitchTarget(
            ownsStore: ownsStore,
            onboardingCompleted: null,
            hasMerchantAccountFallback: false),
        MerchantSwitchTarget.storefront,
      );
    });

    test('control: shops unreadable → previous behaviour (no onboarding for a '
        'real merchant on a bad network)', () async {
      final c = _container(_Shops(const [], fails: true));
      addTearDown(c.dispose);
      final ownsStore = await c.read(ownsMerchantStoreProvider.future);
      expect(ownsStore, isNull);
      expect(
        decideMerchantSwitchTarget(
            ownsStore: ownsStore,
            onboardingCompleted: true,
            hasMerchantAccountFallback: false),
        MerchantSwitchTarget.storefront,
      );
      expect(
        decideMerchantSwitchTarget(
            ownsStore: ownsStore,
            onboardingCompleted: false,
            hasMerchantAccountFallback: false),
        MerchantSwitchTarget.onboarding,
      );
    });
  });
}
