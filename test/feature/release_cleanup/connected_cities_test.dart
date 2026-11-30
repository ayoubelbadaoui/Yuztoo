// Release-cleanup CITY-1/2: « Villes connectées » saved `[...current, new]`
// where `current` was `[]` while the list was loading — or when the read had
// failed, which the provider reported as an empty list. Adding one city then
// replaced every connected city with that one.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/domain/core/either.dart';
import 'package:flutter_yuztoo/core/domain/core/failure.dart';
import 'package:flutter_yuztoo/core/domain/core/result.dart';
import 'package:flutter_yuztoo/core/shared/widgets/city_search_sheet.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/state/auth_state.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/use_cases/get_connected_cities.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/auth_user.dart';
import 'package:flutter_yuztoo/feature/profile/presentation/personal_information_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'galaxy_a17.dart';

class _FailingCities implements GetConnectedCities {
  @override
  Future<Result<List<String>>> call(String uid) async =>
      const Left(UnexpectedFailure(message: 'unavailable'));
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('CITY-2 a failed read is an error, not « no connected city »', () async {
    final c = ProviderContainer(overrides: [
      getConnectedCitiesProvider.overrideWithValue(_FailingCities()),
    ]);
    addTearDown(c.dispose);
    c.listen(connectedCitiesProvider('u1'), (_, __) {});
    await expectLater(c.read(connectedCitiesProvider('u1').future), throwsA(anything));
  });

  for (final state in ['loading', 'failed']) {
    testWidgets('CITY-1 « + » does nothing while the list is $state', (t) async {
      // Behaviour only (phone-size layout with real fonts is LAYOUT-1).
      t.view.physicalSize = const Size(2400, 4000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => const Authenticated(
              AuthUser(id: 'u1', email: 'u1@x.fr', roles: {'client': true}))),
          connectedCitiesProvider.overrideWith((ref, uid) => state == 'loading'
              ? Completer<List<String>>().future
              : Future<List<String>>.error(Exception('unavailable'))),
        ],
        child: frenchApp(const PersonalInformationScreen()),
      ));
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      final add = find.byIcon(Icons.add_rounded);
      await t.ensureVisible(add.last);
      await t.tap(add.last, warnIfMissed: false);
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(CitySearchSheet), findsNothing,
          reason: 'picking a city now would save it as the only one');
      expect(t.takeException(), isNull);
    });
  }
}
