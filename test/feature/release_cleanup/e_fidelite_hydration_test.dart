// Release cleanup (audit A11) — E-Fidélité loaded the editing draft only from
// a ref.listen on the shop, which fires on CHANGES. Opened with the shop
// already loaded (the usual case: the merchant screens keep it alive), the
// draft stayed on the defaults while the recap showed the real programme;
// « Modifier » → « Enregistrer » would then save the defaults over it.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/e_fidelite/application/e_fidelite_providers.dart';
import 'package:flutter_yuztoo/feature/e_fidelite/presentation/e_fidelite_screen.dart';
import 'package:flutter_yuztoo/feature/merchant/application/providers.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/loyalty_program_config.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'galaxy_a17.dart';

const _program = LoyaltyProgramConfig(programEnabled: true, visitsRequired: 7);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('A11 shop already loaded → the editing draft is the saved '
      'programme, not the defaults', (t) async {
    useGalaxyA17(t);
    final container = ProviderContainer(overrides: [
      currentMerchantForOwnerProvider.overrideWith((ref) async => Merchant(
            id: 'shop-1',
            ownerUid: 'owner-1',
            name: 'Boulangerie Alpha',
            email: '',
            phone: '',
            city: 'Belfort',
            loyaltyEnabled: true,
            loyaltyProgram: _program,
            updatedAt: DateTime(2026, 11, 1),
          )),
    ]);
    addTearDown(container.dispose);
    // The merchant screens already hold the shop when E-Fidélité opens.
    container.listen(currentMerchantForOwnerProvider, (_, __) {});
    await container.read(currentMerchantForOwnerProvider.future);
    expect(LoyaltyProgramConfig.initial().visitsRequired,
        isNot(_program.visitsRequired));

    await t.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: frenchApp(const EFideliteScreen()),
    ));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }

    expect(container.read(loyaltyProgramEditingProvider).visitsRequired, 7,
        reason: 'the editor would save the defaults over the real programme');
  });
}
