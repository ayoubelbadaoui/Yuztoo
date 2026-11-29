// W09 — production shell (real YuztooApp / _RootShell) regression tests.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart';
import 'package:flutter_yuztoo/feature/auth/signup/presentation/otp_screen.dart';
import 'package:flutter_yuztoo/types.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'shell_harness.dart';

const _roleSelection = 'Bienvenue : qui êtes-vous ?';
const _clientOnboardingStart = 'Commencer';

ProviderContainer _container(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(MaterialApp)));

Future<void> _walkToOtp(WidgetTester t, ShellHarness h) async {
  h.auth.emitSignedOut();
  await settle(t);
  await t.tap(find.text('Créer un compte').first);
  await settle(t);
  final f = find.byType(TextField);
  await t.enterText(f.at(0), 'sara@test.fr');
  await t.enterText(f.at(1), 'Str0ngPass!');
  await t.enterText(f.at(2), 'Str0ngPass!');
  await t.enterText(f.at(3), '612345678');
  await t.pump();
  await t.ensureVisible(find.text('Créer mon compte'));
  await t.tap(find.text('Créer mon compte'));
  await settle(t, 20);
  expect(find.byType(OTPScreen), findsOneWidget);
}

/// Delivers a native NFC tap the way MainActivity does; returns the reply
/// (null when no Dart handler is registered on the channel).
Future<ByteData?> _nativeNfcTap(WidgetTester t) {
  final reply = Completer<ByteData?>();
  t.binding.defaultBinaryMessenger.handlePlatformMessage(
    'com.yuztoo.app/nfc',
    const StandardMethodCodec().encodeMethodCall(
        const MethodCall('onNfcLink', 'https://yuztoo.web.app/vitrine/m1')),
    reply.complete,
  );
  return reply.future;
}

void main() {
  setUpAll(initShellTestFirebase);

  group('W09 OTP seam (production composition)', () {
    testWidgets(
        'W09-C1 authentication mid-OTP keeps the same OTP State and the typed '
        'digits while the celebration overlay wraps the shell body', (t) async {
      final h = ShellHarness();
      await h.boot(t);
      await _walkToOtp(t, h);
      final digits = find.descendant(
          of: find.byType(OTPScreen), matching: find.byType(TextField));
      for (var i = 0; i < 3; i++) {
        await t.enterText(digits.at(i), '${i + 1}');
      }
      await t.pump();
      final before = t.state(find.byType(OTPScreen));

      // What the OTP flow does: mark the profile pending, then Firebase
      // signs the new account in before the profile is written.
      _container(t)
          .read(oauthFirestoreProfilePendingProvider.notifier)
          .state = true;
      h.auth.emitUser('new-client');
      await settle(t);

      expect(find.byType(OTPScreen), findsOneWidget);
      expect(identical(t.state(find.byType(OTPScreen)), before), isTrue,
          reason: 'the OTP State must be reparented, not rebuilt');
      final texts = [
        for (var i = 0; i < 3; i++)
          (t.widget<TextField>(digits.at(i))).controller?.text
      ];
      expect(texts, ['1', '2', '3']);
    });

    testWidgets(
        'W09-C1b a system inset change mid-OTP (status-bar strip inserted '
        'beside the body) keeps the same OTP State', (t) async {
      final h = ShellHarness();
      await h.boot(t);
      t.view.padding = FakeViewPadding.zero;
      await _walkToOtp(t, h);
      final digits = find.descendant(
          of: find.byType(OTPScreen), matching: find.byType(TextField));
      await t.enterText(digits.at(0), '7');
      final before = t.state(find.byType(OTPScreen));

      t.view.padding = const FakeViewPadding(top: 72);
      await settle(t, 3);
      _container(t)
          .read(oauthFirestoreProfilePendingProvider.notifier)
          .state = true;
      h.auth.emitUser('new-client');
      await settle(t, 5);
      t.view.padding = FakeViewPadding.zero;
      await settle(t, 3);

      expect(identical(t.state(find.byType(OTPScreen)), before), isTrue);
      expect(t.widget<TextField>(digits.at(0)).controller?.text, '7');
    });
  });

  group('W09 native NFC handler ownership', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    testWidgets('W09-D1 a disposed shell leaves no NFC handler behind',
        (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final h = ShellHarness();
      await h.boot(t);
      h.auth.emitSignedOut();
      await settle(t);
      expect(await _nativeNfcTap(t), isNotNull, reason: 'live shell handles taps');

      await t.pumpWidget(const SizedBox());
      await t.pump();
      expect(await _nativeNfcTap(t), isNull,
          reason: 'handler must be removed with its owner');
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets(
        'W09-D1b replacing the shell keeps the new owner\'s handler '
        '(old dispose must not remove it)', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final a = ShellHarness();
      SharedPreferences.setMockInitialValues({});
      await t.pumpWidget(KeyedSubtree(key: const ValueKey('a'), child: a.app()));
      await t.pump();
      final b = ShellHarness();
      await t.pumpWidget(KeyedSubtree(key: const ValueKey('b'), child: b.app()));
      await t.pump();
      b.auth.emitSignedOut();
      await settle(t);
      expect(await _nativeNfcTap(t), isNotNull);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('W09 stale auth resolution', () {
    testWidgets(
        'W09-D2 sign-out while the role lookup is still running → role '
        'selection, not the previous account\'s onboarding', (t) async {
      final h = ShellHarness();
      await h.boot(t);
      h.auth.emitUser('u1');
      await settle(t, 5);
      expect(h.users.roleLookups, contains('u1'));

      h.auth.emitSignedOut();
      await settle(t, 5);
      h.users.releaseRole('u1', UserRole.client); // stale completion
      await settle(t, 20);

      expect(find.text(_roleSelection), findsOneWidget);
      expect(find.text(_clientOnboardingStart), findsNothing);
    });

    testWidgets(
        'W09-D2b another account signs in mid-lookup → the stale lookup '
        'never signs the new account out', (t) async {
      final h = ShellHarness();
      await h.boot(t);
      h.auth.emitUser('u1');
      await settle(t, 5);
      h.auth.emitUser('u2');
      await settle(t, 5);

      h.users.releaseRole('u2', UserRole.client);
      await settle(t, 20);
      expect(find.text(_clientOnboardingStart), findsOneWidget);

      // u1 has no profile: on its own that is "sign out and go back".
      h.users.releaseRole('u1', null); // stale completion
      await settle(t, 40);
      expect(h.auth.signOutCalls, 0, reason: 'u2 must stay signed in');
      expect(find.text(_clientOnboardingStart), findsOneWidget);
    });

    testWidgets(
        'W09-C2 a current account without a profile clears its push token '
        'before signing out, then role selection', (t) async {
      final h = ShellHarness();
      await h.boot(t);
      h.auth.emitUser('ghost');
      await settle(t, 3);
      h.users.releaseRole('ghost', null);
      await settle(t, 40);
      expect(h.effects.where((e) => !e.startsWith('registerToken')),
          ['clearToken:ghost', 'signOut']);
      expect(find.text(_roleSelection), findsOneWidget);
    });

    testWidgets(
        'W09-D2c repeated same-uid emissions mid-lookup route once to the '
        'account\'s destination', (t) async {
      final h = ShellHarness();
      await h.boot(t);
      h.auth.emitUser('u1');
      await settle(t, 3);
      h.auth.emitUser('u1'); // profile refresh while still on splash
      await settle(t, 3);
      h.users.releaseRole('u1', UserRole.client);
      await settle(t, 20);
      expect(find.text(_clientOnboardingStart), findsOneWidget);
      expect(h.auth.signOutCalls, 0);
    });

    testWidgets(
        'W09-D2d a brief signed-out tick during routing does not bounce the '
        'user to role selection', (t) async {
      final h = ShellHarness();
      await h.boot(t);
      h.auth.emitUser('u1');
      await settle(t, 3);
      h.auth.emitSignedOut();
      h.auth.emitUser('u1');
      await settle(t, 3);
      h.users.releaseRole('u1', UserRole.client);
      await settle(t, 20);
      expect(find.text(_clientOnboardingStart), findsOneWidget);
      expect(find.text(_roleSelection), findsNothing);
    });
  });
}
