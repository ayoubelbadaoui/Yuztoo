// W07 — privacy screen consent + export request through PrivacyRepository.
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/providers.dart';
import 'package:flutter_yuztoo/feature/auth/core/application/state/auth_state.dart';
import 'package:flutter_yuztoo/feature/auth/core/domain/entities/auth_user.dart';
import 'package:flutter_yuztoo/feature/merchant_settings/application/analytics_consent_controller.dart';
import 'package:flutter_yuztoo/feature/merchant_settings/application/providers.dart';
import 'package:flutter_yuztoo/feature/merchant_settings/domain/repositories/privacy_repository.dart';
import 'package:flutter_yuztoo/feature/merchant_settings/presentation/data_privacy_screen.dart';

class _Repo implements PrivacyRepository {
  final stored = <String, bool>{};
  Object? readError;
  final saves = <(String, bool)>[];

  /// Each save waits for its own completer when [gateSaves] is true.
  bool gateSaves = false;
  final gates = <Completer<void>>[];
  final exportRequests = <(String, String?)>[];

  @override
  Future<bool> readAnalyticsConsent(String uid) async {
    if (readError != null) throw readError!;
    return stored[uid] ?? false;
  }

  @override
  Future<void> saveAnalyticsConsent(String uid, {required bool value}) async {
    saves.add((uid, value));
    if (gateSaves) {
      final c = Completer<void>();
      gates.add(c);
      await c.future;
    }
    stored[uid] = value;
  }

  @override
  Future<void> requestDataExport({required String uid, String? email}) async {
    exportRequests.add((uid, email));
  }
}

AuthState _user(String id) =>
    Authenticated(AuthUser(id: id, email: '$id@x.fr', role: 'client'));

final _auth = StateProvider<AuthState>((ref) => _user('u1'));

Widget _app(_Repo repo) => ProviderScope(
      overrides: [
        privacyRepositoryProvider.overrideWithValue(repo),
        authStateProvider.overrideWith((ref) => ref.watch(_auth)),
      ],
      child: const MaterialApp(home: DataPrivacyScreen()),
    );

Future<void> _frames(WidgetTester t, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Switch? _switch(WidgetTester t) {
  final f = find.byType(Switch);
  return f.evaluate().isEmpty ? null : t.widget<Switch>(f);
}

ProviderContainer _container(WidgetTester t) => ProviderScope.containerOf(
    t.element(find.byType(DataPrivacyScreen)));

void main() {
  group('W07 consent load', () {
    testWidgets('W07-C1 stored consent is shown and toggleable', (t) async {
      final repo = _Repo()..stored['u1'] = true;
      await t.pumpWidget(_app(repo));
      await _frames(t);
      expect(_switch(t)!.value, isTrue);
      expect(_switch(t)!.onChanged, isNotNull);
    });

    testWidgets('W07-D1 failed read (unknown) → Réessayer, no fake "off"',
        (t) async {
      final repo = _Repo()
        ..stored['u1'] = true
        ..readError = Exception('offline');
      await t.pumpWidget(_app(repo));
      await _frames(t);
      expect(_switch(t), isNull);
      expect(find.text('Réessayer'), findsOneWidget);

      repo.readError = null;
      await t.tap(find.text('Réessayer'));
      await _frames(t);
      expect(_switch(t)!.value, isTrue, reason: 'retry reads the real value');
    });

    testWidgets('W07-D1b denied read (permission-denied) → unknown, not "off"',
        (t) async {
      final repo = _Repo()
        ..readError = FirebaseException(
            plugin: 'cloud_firestore', code: 'permission-denied');
      await t.pumpWidget(_app(repo));
      await _frames(t);
      expect(_switch(t), isNull);
      expect(find.text('Réessayer'), findsOneWidget);
      expect(repo.saves, isEmpty, reason: 'nothing can be written while unknown');
    });
  });

  group('W07 consent save', () {
    testWidgets(
        'W07-D2 failed optimistic save → back to confirmed value + message',
        (t) async {
      final repo = _Repo()..gateSaves = true;
      await t.pumpWidget(_app(repo));
      await _frames(t);
      await t.tap(find.byType(Switch));
      await t.pump();
      expect(_switch(t)!.value, isTrue, reason: 'optimistic');
      expect(_switch(t)!.onChanged, isNull, reason: 'disabled while saving');

      repo.gates.single.completeError(Exception('offline'));
      await _frames(t);
      expect(_switch(t)!.value, isFalse);
      expect(_switch(t)!.onChanged, isNotNull);
      expect(find.text('Impossible d\'enregistrer votre choix. Réessayez.'),
          findsOneWidget);
    });

    testWidgets('W07-C2 successful save persists through the repository',
        (t) async {
      final repo = _Repo();
      await t.pumpWidget(_app(repo));
      await _frames(t);
      await t.tap(find.byType(Switch));
      await _frames(t);
      expect(repo.saves, [('u1', true)]);
      expect(_switch(t)!.value, isTrue);
    });

    testWidgets(
        'W07-D3 account switch with an outstanding save: the new account '
        'shows its own value; the old save cannot leak', (t) async {
      final repo = _Repo()
        ..stored['u2'] = true
        ..gateSaves = true;
      await t.pumpWidget(_app(repo));
      await _frames(t);
      await t.tap(find.byType(Switch)); // u1: false → true, pending
      await t.pump();

      _container(t).read(_auth.notifier).state = _user('u2');
      await _frames(t);
      expect(_switch(t)!.value, isTrue, reason: "u2's stored value");
      expect(_switch(t)!.onChanged, isNotNull,
          reason: "u1's pending save must not disable u2's switch");

      repo.gates.single.completeError(Exception('late failure for u1'));
      await _frames(t);
      expect(_switch(t)!.value, isTrue);
      expect(find.text('Impossible d\'enregistrer votre choix. Réessayez.'),
          findsNothing);
      expect(repo.saves, [('u1', true)]);
    });
  });

  group('W07 overlapping saves (controller)', () {
    Future<(ProviderContainer, _Repo)> ready() async {
      final repo = _Repo()..gateSaves = true;
      final c = ProviderContainer(overrides: [
        privacyRepositoryProvider.overrideWithValue(repo),
      ]);
      c.listen(analyticsConsentControllerProvider('u1'), (_, __) {});
      await Future<void>.delayed(Duration.zero);
      return (c, repo);
    }

    AnalyticsConsentState st(ProviderContainer c) =>
        c.read(analyticsConsentControllerProvider('u1'));

    for (final (aOk, bOk, expected) in [
      (false, false, false),
      (false, true, false),
      (true, false, true),
      (true, true, false),
    ]) {
      test('W07-C3 on→off, first ${aOk ? 'ok' : 'fails'}, second '
          '${bOk ? 'ok' : 'fails'} → $expected', () async {
        final (c, repo) = await ready();
        final n = c.read(analyticsConsentControllerProvider('u1').notifier);
        final a = n.setConsent(true);
        await Future<void>.delayed(Duration.zero);
        final b = n.setConsent(false);
        await Future<void>.delayed(Duration.zero);
        aOk ? repo.gates[0].complete() : repo.gates[0].completeError('x');
        await a;
        expect((st(c) as ConsentReady).saving, isTrue,
            reason: 'the newest save is still in flight');
        bOk ? repo.gates[1].complete() : repo.gates[1].completeError('x');
        await b;
        final s = st(c) as ConsentReady;
        expect(s.value, expected);
        expect(s.saving, isFalse);
        c.dispose();
      });
    }

    test('W11-C3b saves finishing out of order: the newer (off) finishes '
        'first, the older (on) later → stays off', () async {
      final (c, repo) = await ready();
      final n = c.read(analyticsConsentControllerProvider('u1').notifier);
      final a = n.setConsent(true);
      await Future<void>.delayed(Duration.zero);
      final b = n.setConsent(false);
      await Future<void>.delayed(Duration.zero);
      repo.gates[1].complete(); // newest first
      await b;
      expect((st(c) as ConsentReady).value, isFalse);
      repo.gates[0].complete(); // stale success arrives last
      await a;
      final s = st(c) as ConsentReady;
      expect((s.confirmed, s.value), (false, false));
      c.dispose();
    });
  });

  testWidgets('W07-C4 export request goes through the repository', (t) async {
    final repo = _Repo();
    await t.pumpWidget(_app(repo));
    await _frames(t);
    final cta = find.textContaining('Demander');
    await t.ensureVisible(cta.first);
    await t.tap(cta.first);
    await _frames(t);
    expect(repo.exportRequests, [('u1', 'u1@x.fr')]);
    expect(find.text('Votre demande a été enregistrée.'), findsOneWidget);
  });
}
