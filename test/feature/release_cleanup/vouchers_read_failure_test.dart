// Release-cleanup VOUCH-1: when the client's bons (users/{uid}/loyalty_bons)
// could not be read, « Mes avantages » went on with no bons: stored vouchers
// vanished (and the legacy inference took over), then the screen said
// « Aucun bon pour l'instant ». The read failure is now an error.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart' as auth_providers;
import 'package:flutter_yuztoo/feature/auth/core/application/state/auth_state.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/auth_user.dart';
import 'package:flutter_yuztoo/feature/loyalty/application/client_loyalty_providers.dart';
import 'package:flutter_yuztoo/feature/loyalty/domain/entities/client_bon.dart';
import 'package:flutter_yuztoo/feature/loyalty/domain/entities/client_merchant_loyalty_progress.dart';
import 'package:flutter_yuztoo/feature/loyalty/domain/repositories/client_bon_repository.dart';
import 'package:flutter_yuztoo/feature/loyalty/infrastructure/client_bon_repository_provider.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/loyalty_program_config.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';

class _Bons implements ClientBonRepository {
  _Bons(this.stream);
  final Stream<List<ClientBon>> stream;
  @override
  Stream<List<ClientBon>> watchAll(String clientId) => stream;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

ProviderContainer _container(Stream<List<ClientBon>> bons) {
  final shop = Merchant(
      id: 'shop', ownerUid: 'o', name: 'Shop', email: '', phone: '',
      city: 'Belfort', updatedAt: DateTime(2026),
      welcomeGiftDescription: 'Un café offert');
  final c = ProviderContainer(overrides: [
    auth_providers.authStateProvider.overrideWith((ref) => const Authenticated(
        AuthUser(id: 'c1', email: 'c1@x.fr', roles: {'client': true}))),
    clientLoyaltyFeedProvider.overrideWith((ref) => Stream.value([
          ClientLoyaltyEntry(merchant: shop, config: const LoyaltyProgramConfig(programEnabled: true)),
        ])),
    clientLoyaltyProgressForMerchantProvider.overrideWith(
        (ref, id) => Stream.value(const ClientMerchantLoyaltyProgress.empty())),
    clientBonRepositoryProvider.overrideWithValue(_Bons(bons)),
  ]);
  c.listen(availableClientRewardsProvider, (_, __) {});
  return c;
}

void main() {
  test('VOUCH-1 unreadable bons → error, not « no voucher »', () async {
    final c = _container(Stream.error(Exception('unavailable')));
    addTearDown(c.dispose);
    await expectLater(c.read(availableClientRewardsProvider.future), throwsA(anything));
  });

  test('control: readable (empty) bons → the welcome gift is offered', () async {
    final c = _container(Stream.value(const <ClientBon>[]));
    addTearDown(c.dispose);
    final rewards = await c.read(availableClientRewardsProvider.future);
    expect(rewards.map((r) => r.title), ['Bon de bienvenue']);
  });
}
