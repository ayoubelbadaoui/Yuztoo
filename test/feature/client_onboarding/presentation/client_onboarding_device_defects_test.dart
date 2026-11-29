// Release blocker RB-3 — client onboarding defects first seen on a Samsung
// Galaxy A17 (SM-A175F, Android 17) running integration_test/
// onboarding_flow_test.dart. Each defect has its own named regression here,
// on the real ClientOnboardingScreen, so it runs in the normal suite.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/state/auth_state.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/auth_user.dart';
import 'package:flutter_yuztoo/feature/client_onboarding/presentation/client_onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _user = AuthUser(
  id: 'u1',
  email: 'sara@example.com',
  roles: {'client': true, 'merchant': false, 'provider': false},
  primaryRole: 'client',
);

/// Galaxy A17 as measured with `adb shell wm density` / `dumpsys window`:
/// 1080×2340 px at 450 dpi, status bar 100 px, navigation bar 135 px,
/// Samsung keyboard (with its toolbar) 1008 px.
const _dpr = 450 / 160;
const _physical = Size(1080, 2340);
const _keyboardPx = 1008.0;
const _keyboardTop = (2340 - _keyboardPx) / _dpr; // ≈ 473.6 logical px

Future<void> _galaxyA17(WidgetTester tester) async {
  tester.view.devicePixelRatio = _dpr;
  tester.view.physicalSize = _physical;
  tester.view.padding = const FakeViewPadding(top: 100, bottom: 135);
  tester.view.viewPadding = const FakeViewPadding(top: 100, bottom: 135);
  addTearDown(tester.view.reset);
}

Future<void> _pumpScreen(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authStateProvider.overrideWith((ref) => const Authenticated(_user)),
      ],
      child: MaterialApp(home: ClientOnboardingScreen(onComplete: () {})),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _fillName(WidgetTester tester) async {
  await tester.tap(find.text('Commencer'));
  await tester.pumpAndSettle();
  expect(find.text('Comment vous appelez-vous ?'), findsOneWidget);
  await tester.enterText(find.widgetWithText(TextField, 'Prénom'), 'Sara');
  await tester.enterText(
      find.widgetWithText(TextField, 'Nom de famille'), 'Test');
  await tester.pumpAndSettle();
}

/// The soft keyboard opens. Like the Android engine, the navigation-bar
/// padding drops to 0 while the keyboard covers it.
Future<void> _openKeyboard(WidgetTester tester) async {
  tester.view.viewInsets = const FakeViewPadding(bottom: _keyboardPx);
  tester.view.padding = const FakeViewPadding(top: 100, bottom: 0);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
      'RB-3a Galaxy A17, keyboard open on the name step: « Suivant » is '
      'visible above the keyboard and a plain tap moves on', (tester) async {
    await _galaxyA17(tester);
    await _pumpScreen(tester);
    await _fillName(tester);
    await _openKeyboard(tester);

    // No ensureVisible / scrolling here: the user only sees what is on
    // screen above the keyboard.
    final cta = find.text('Suivant');
    expect(tester.getRect(cta).bottom, lessThanOrEqualTo(_keyboardTop),
        reason: '« Suivant » is hidden behind the keyboard');
    expect(cta.hitTestable(), findsOneWidget);
    // The field being typed in stays on screen too.
    expect(tester.getRect(find.widgetWithText(TextField, 'Nom de famille')).top,
        greaterThanOrEqualTo(0));

    await tester.tap(cta);
    await tester.pumpAndSettle();
    expect(find.text('Date de naissance'), findsOneWidget);
  });

  testWidgets(
      'RB-3b fast double tap on « Passer cette étape » (date of birth) '
      'lands on the city step, never past it', (tester) async {
    await _galaxyA17(tester);
    await _pumpScreen(tester);
    await _fillName(tester); // no keyboard: RB-3a is a separate defect
    await tester.tap(find.text('Suivant'));
    await tester.pumpAndSettle();
    expect(find.text('Date de naissance'), findsOneWidget);

    final pos = tester.getCenter(find.text('Passer cette étape'));
    await tester.tapAt(pos);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(pos); // second tap while the steps cross-fade
    await tester.pumpAndSettle();

    expect(find.text('Dans quelle ville êtes-vous ?'), findsOneWidget,
        reason: 'the second tap skipped the city step');
  });

  testWidgets('RB-3b control: one tap per step still walks every step',
      (tester) async {
    await _galaxyA17(tester);
    await _pumpScreen(tester);
    await _fillName(tester);
    await tester.tap(find.text('Suivant'));
    await tester.pumpAndSettle();
    expect(find.text('Date de naissance'), findsOneWidget);

    await tester.tap(find.text('Passer cette étape'));
    await tester.pumpAndSettle();
    expect(find.text('Dans quelle ville êtes-vous ?'), findsOneWidget);
    await tester.tap(find.text('Passer cette étape'));
    await tester.pumpAndSettle();
    expect(find.text('Photo de profil'), findsOneWidget);
  });
}
