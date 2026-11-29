// W07 — real failed read: no Firebase app is initialised, so the default
// FirestorePrivacyRepository throws. Failed on the old screen (usable "off").
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/state/auth_state.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/auth_user.dart';
import 'package:flutter_yuztoo/feature/merchant_settings/presentation/data_privacy_screen.dart';

void main() {
  testWidgets('W07-D1c real failed consent read is not shown as a usable "off"',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authStateProvider.overrideWith((ref) => const Authenticated(
            AuthUser(id: 'u1', email: 'u1@x.fr', role: 'client'))),
      ],
      child: const MaterialApp(home: DataPrivacyScreen()),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final switches = find.byType(Switch);
    final usable = switches.evaluate().map((e) => e.widget as Switch)
        .where((s) => s.onChanged != null).toList();
    expect(usable, isEmpty,
        reason: 'consent is unknown after a failed read; a toggle would '
            'overwrite a value the user never saw (shown: '
            '${usable.map((s) => s.value).toList()})');
    // W11: the failure must surface as « Réessayer », not an endless
    // spinner (the repository throws synchronously here).
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
