// W03 — force-update gate: the real Firestore adapter (mocked snapshots),
// the real providers and decision, and the real ForceUpdateGate.
//
// Policy (product doc docs/crm-handoff-force-update-and-actu.md + coordinator):
// - unavailable config with nothing confirmed → fail open (app opens);
// - a confirmed mandatory floor keeps blocking through transient errors and
//   resume refreshes in the same session (never persisted);
// - a fresh config, or an installed build at/above the floor, releases it.
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/infrastructure/firebase_providers.dart';
import 'package:flutter_yuztoo/feature/force_update/application/force_update_config_state.dart';
import 'package:flutter_yuztoo/feature/force_update/application/providers.dart';
import 'package:flutter_yuztoo/feature/force_update/domain/force_update_decision.dart';
import 'package:flutter_yuztoo/feature/force_update/domain/repositories/installed_app_version_source.dart';
import 'package:flutter_yuztoo/feature/force_update/infrastructure/firestore_force_update_repository.dart';
import 'package:flutter_yuztoo/feature/force_update/presentation/force_update_gate.dart';
import 'package:mocktail/mocktail.dart';

class _Fs extends Mock implements FirebaseFirestore {}

// ignore: subtype_of_sealed_class
class _Col extends Mock implements CollectionReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _Doc extends Mock implements DocumentReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _Snap extends Mock implements DocumentSnapshot<Map<String, dynamic>> {}

_Snap _snap(Map<String, dynamic>? data) {
  final s = _Snap();
  when(() => s.exists).thenReturn(data != null);
  when(() => s.data()).thenReturn(data);
  return s;
}

const _required = {'force': true, 'android_min_build': 100, 'ios_min_build': 100};
const _released = {'force': false, 'android_min_build': 100, 'ios_min_build': 100};

/// Each `snapshots()` call (= each Firestore listener) gets its own controller.
class _Firestore {
  _Firestore() {
    when(() => fs.collection('app_config')).thenReturn(col);
    when(() => col.doc('force_update')).thenReturn(doc);
    when(() => doc.snapshots()).thenAnswer((_) {
      final c = StreamController<DocumentSnapshot<Map<String, dynamic>>>();
      controllers.add(c);
      return c.stream;
    });
  }
  final fs = _Fs();
  final col = _Col();
  final doc = _Doc();
  final controllers =
      <StreamController<DocumentSnapshot<Map<String, dynamic>>>>[];
}

class _Reader implements InstalledAppVersionSource {
  _Reader([this.build = 81]);
  int build;
  @override
  Future<InstalledAppVersion> read() async => InstalledAppVersion(
      buildNumber: build, versionName: '1.0.10', isIos: false);
}

ProviderContainer _container(_Firestore f, [_Reader? reader]) =>
    ProviderContainer(overrides: [
      firebaseFirestoreProvider.overrideWithValue(f.fs),
      installedAppVersionReaderProvider.overrideWithValue(reader ?? _Reader()),
    ]);

ForceUpdateDecision? _decision(ProviderContainer c) =>
    c.read(forceUpdateDecisionProvider).valueOrNull;

/// Starts listening like the gate does and lets the first read begin.
ProviderContainer _start(FakeAsync async, _Firestore f, [_Reader? reader]) {
  final c = _container(f, reader);
  c.listen(forceUpdateDecisionProvider, (_, __) {});
  async.flushMicrotasks();
  return c;
}

void main() {
  group('W03 force-update gate', () {
    test('W03-D1 adapter delivers errors downstream', () async {
      final f = _Firestore();
      final events = <String>[];
      final sub = FirestoreForceUpdateRepository(f.fs).watchConfig().listen(
            (c) => events.add('config:${c.force}'),
            onError: (Object _) => events.add('error'),
          );
      final c = f.controllers.single;
      c.addError(Exception('permission-denied'));
      c.add(_snap(_required));
      c.addError(Exception('unavailable'));
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      expect(events, ['error', 'config:true', 'error']);
    });

    test('W03-D2 first-event failure yields an explicit fail-open decision', () {
      fakeAsync((async) {
        final f = _Firestore();
        final container = _start(async, f);
        f.controllers.single.addError(Exception('unavailable'));
        async.flushMicrotasks();
        final decision = container.read(forceUpdateDecisionProvider);
        expect(decision.hasValue, isTrue,
            reason: 'stuck in ${decision.runtimeType}');
        expect(decision.value!.required, isFalse);
        expect(decision.value!.basis, ForceUpdateConfigBasis.unavailable);
        container.dispose();
      });
    });

    test('W03-D3 after required → error, a released config is observed', () {
      fakeAsync((async) {
        final f = _Firestore();
        final container = _start(async, f);
        f.controllers.first.add(_snap(_required));
        async.flushMicrotasks();
        expect(_decision(container)?.required, isTrue);
        f.controllers.first.addError(Exception('unavailable'));
        f.controllers.first.close();
        async.elapse(const Duration(minutes: 2));
        expect(f.controllers.length, greaterThanOrEqualTo(2),
            reason: 'listener died and was never re-subscribed');
        f.controllers.last.add(_snap(_released));
        async.flushMicrotasks();
        expect(_decision(container)?.required, isFalse);
        expect(_decision(container)?.basis, ForceUpdateConfigBasis.fresh);
        container.dispose();
      });
    });

    test('W03-C1 required → transient error keeps the block', () {
      fakeAsync((async) {
        final f = _Firestore();
        final container = _start(async, f);
        f.controllers.first.add(_snap(_required));
        async.flushMicrotasks();
        f.controllers.first.addError(Exception('unavailable'));
        async.elapse(const Duration(seconds: 1));
        expect(_decision(container)?.required, isTrue);
        expect(_decision(container)?.basis,
            ForceUpdateConfigBasis.lastConfirmed);
        container.dispose();
      });
    });

    test('W03-C2 missing document → disabled, app opens', () {
      fakeAsync((async) {
        final f = _Firestore();
        final container = _start(async, f);
        f.controllers.single.add(_snap(null));
        async.flushMicrotasks();
        expect(_decision(container)?.required, isFalse);
        expect(_decision(container)?.basis, ForceUpdateConfigBasis.fresh);
        container.dispose();
      });
    });

    test('W03-C3 error → recovery: a later read can still block', () {
      fakeAsync((async) {
        final f = _Firestore();
        final container = _start(async, f);
        f.controllers.single.addError(Exception('offline'));
        async.flushMicrotasks();
        expect(_decision(container)?.required, isFalse); // fail open
        async.elapse(forceUpdateRetryDelay(1));
        expect(f.controllers, hasLength(2));
        f.controllers.last.add(_snap(_required));
        async.flushMicrotasks();
        expect(_decision(container)?.required, isTrue);
        container.dispose();
      });
    });

    test('W03-C4 resume refresh whose first read fails keeps a confirmed block',
        () {
      fakeAsync((async) {
        final f = _Firestore();
        final container = _start(async, f);
        f.controllers.first.add(_snap(_required));
        async.flushMicrotasks();
        // What refreshForceUpdateProviders does on AppLifecycleState.resumed.
        container.invalidate(installedAppVersionProvider);
        container.invalidate(forceUpdateConfigProvider);
        async.elapse(Duration.zero);
        container.read(forceUpdateDecisionProvider);
        async.flushMicrotasks();
        expect(f.controllers, hasLength(2), reason: 'resume re-subscribes');
        f.controllers.last.addError(Exception('offline'));
        async.flushMicrotasks();
        expect(_decision(container)?.required, isTrue);
        expect(_decision(container)?.basis,
            ForceUpdateConfigBasis.lastConfirmed);
        container.dispose();
      });
    });

    test('W03-C5 installing a build at the floor releases the block', () {
      fakeAsync((async) {
        final f = _Firestore();
        final reader = _Reader(81);
        final container = _start(async, f, reader);
        f.controllers.first.add(_snap(_required));
        async.flushMicrotasks();
        expect(_decision(container)?.required, isTrue);
        reader.build = 100; // back from the store
        container.invalidate(installedAppVersionProvider);
        async.elapse(Duration.zero);
        container.read(forceUpdateDecisionProvider);
        async.flushMicrotasks();
        expect(_decision(container)?.required, isFalse);
        container.dispose();
      });
    });

    test('W03-C6 a confirmed non-mandatory decision is kept through errors', () {
      fakeAsync((async) {
        final f = _Firestore();
        final container = _start(async, f);
        f.controllers.first.add(_snap(_released));
        async.flushMicrotasks();
        f.controllers.first.addError(Exception('offline'));
        async.flushMicrotasks();
        expect(_decision(container)?.required, isFalse);
        expect(_decision(container)?.basis,
            ForceUpdateConfigBasis.lastConfirmed);
        container.dispose();
      });
    });

    test('W03-C7 disposal cancels the listener and any pending retry', () {
      fakeAsync((async) {
        final f = _Firestore();
        final container = _start(async, f);
        f.controllers.first.addError(Exception('offline'));
        async.flushMicrotasks();
        container.dispose();
        async.flushMicrotasks();
        expect(f.controllers.first.hasListener, isFalse);
        async.elapse(const Duration(minutes: 5));
        expect(f.controllers, hasLength(1), reason: 'no retry after dispose');
      });
    });

    test('W03-C8 retry backoff grows and is capped', () {
      expect(
        [1, 2, 3, 4, 9].map((n) => forceUpdateRetryDelay(n).inSeconds),
        [5, 15, 30, 60, 60],
      );
    });

    test('W03-C9 consecutive failures back off; a value resets the backoff', () {
      fakeAsync((async) {
        final f = _Firestore();
        final container = _start(async, f);
        f.controllers.last.addError(Exception('offline')); // failure 1 → 5s
        async.elapse(const Duration(seconds: 5));
        expect(f.controllers, hasLength(2));
        f.controllers.last.addError(Exception('offline')); // failure 2 → 15s
        async.elapse(const Duration(seconds: 14));
        expect(f.controllers, hasLength(2));
        async.elapse(const Duration(seconds: 1));
        expect(f.controllers, hasLength(3));
        f.controllers.last.add(_snap(_released)); // success resets
        f.controllers.last.addError(Exception('offline')); // failure 1 → 5s
        async.elapse(const Duration(seconds: 5));
        expect(f.controllers, hasLength(4));
        container.dispose();
      });
    });
  });

  group('ForceUpdateGate', () {
    Widget gate(ProviderContainer c) => UncontrolledProviderScope(
          container: c,
          child: const MaterialApp(
            home: ForceUpdateGate(child: Text('app ouverte')),
          ),
        );

    testWidgets('shows the update screen while blocked, the app once released',
        (tester) async {
      final f = _Firestore();
      final container = _container(f);
      addTearDown(container.dispose);
      await tester.pumpWidget(gate(container));
      expect(find.text('app ouverte'), findsOneWidget, reason: 'loading → open');

      f.controllers.single.add(_snap(_required));
      await tester.pump();
      await tester.pump();
      expect(find.text('Mise à jour requise'), findsOneWidget);
      expect(find.text('app ouverte'), findsNothing);

      f.controllers.single.addError(Exception('offline'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Mise à jour requise'), findsOneWidget,
          reason: 'a confirmed block survives a transient error');

      // Retry fires (5 s), the new listener reads a released config.
      await tester.pump(const Duration(seconds: 5));
      f.controllers.last.add(_snap(_released));
      await tester.pump();
      await tester.pump();
      expect(find.text('app ouverte'), findsOneWidget);
    });

    testWidgets('read failing before any value → the app opens', (tester) async {
      final f = _Firestore();
      final container = _container(f);
      addTearDown(container.dispose);
      await tester.pumpWidget(gate(container));
      f.controllers.single.addError(Exception('permission-denied'));
      await tester.pump();
      await tester.pump();
      expect(find.text('app ouverte'), findsOneWidget);
      expect(find.text('Mise à jour requise'), findsNothing);
    });
  });
}
