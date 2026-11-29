// Release blocker RB-4b — a failed installed-version re-read must not lift a
// confirmed mandatory update.
//
// Real Firestore adapter (mocked snapshots), real providers and decision,
// the real ForceUpdateGate and the production resume refresh
// (refreshForceUpdateProviders). Only the installed-version reader is faked.
//
// Defensive case: package_info_plus caches its first successful read, so in
// the shipped app a re-read is not expected to fail. The gate must still not
// open on such a failure.
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/infrastructure/firebase_providers.dart';
import 'package:flutter_yuztoo/feature/force_update/application/providers.dart';
import 'package:flutter_yuztoo/feature/force_update/domain/force_update_decision.dart';
import 'package:flutter_yuztoo/feature/force_update/domain/repositories/installed_app_version_source.dart';
import 'package:flutter_yuztoo/feature/force_update/presentation/force_update_gate.dart';
import 'package:mocktail/mocktail.dart';

class _Fs extends Mock implements FirebaseFirestore {}

// ignore: subtype_of_sealed_class
class _Col extends Mock implements CollectionReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _Doc extends Mock implements DocumentReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _Snap extends Mock implements DocumentSnapshot<Map<String, dynamic>> {}

_Snap _snap(Map<String, dynamic> data) {
  final s = _Snap();
  when(() => s.exists).thenReturn(true);
  when(() => s.data()).thenReturn(data);
  return s;
}

const _required = {'force': true, 'android_min_build': 100, 'ios_min_build': 100};
const _released = {'force': false, 'android_min_build': 100, 'ios_min_build': 100};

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

/// Installed build 81 (below the floor of 100) unless told otherwise.
class _Reader implements InstalledAppVersionSource {
  int build = 81;
  bool fails = false;
  int reads = 0;
  @override
  Future<InstalledAppVersion> read() async {
    reads++;
    if (fails) throw StateError('PackageInfo unavailable');
    return InstalledAppVersion(
        buildNumber: build, versionName: '1.0.$build', isIos: false);
  }
}

class _Harness {
  final firestore = _Firestore();
  final reader = _Reader();
  late final container = ProviderContainer(overrides: [
    firebaseFirestoreProvider.overrideWithValue(firestore.fs),
    installedAppVersionReaderProvider.overrideWithValue(reader),
  ]);
  late WidgetRef ref;

  Widget get app => UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Consumer(builder: (context, r, _) {
            ref = r;
            return const ForceUpdateGate(child: Text('app ouverte'));
          }),
        ),
      );

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 4; i++) {
      await t.pump();
    }
  }

  /// What the app does on AppLifecycleState.resumed.
  Future<void> resume(WidgetTester t) async {
    refreshForceUpdateProviders(ref);
    await settle(t);
  }

  Future<void> confirmBlock(WidgetTester t) async {
    await t.pumpWidget(app);
    firestore.controllers.single.add(_snap(_required));
    await settle(t);
    expect(find.text('Mise à jour requise'), findsOneWidget,
        reason: 'precondition: installed 81 < floor 100, block confirmed');
  }
}

final _blocked = find.text('Mise à jour requise');
final _open = find.text('app ouverte');

void main() {
  testWidgets(
      'RB-4b confirmed block → resume → installed-version read fails: the '
      'block stays', (tester) async {
    final h = _Harness();
    addTearDown(h.container.dispose);
    await h.confirmBlock(tester);

    h.reader.fails = true;
    await h.resume(tester);
    h.firestore.controllers.last.add(_snap(_required)); // still mandatory
    await h.settle(tester);

    expect(h.reader.reads, greaterThanOrEqualTo(2),
        reason: 'precondition: the re-read actually ran and failed');
    expect(_blocked, findsOneWidget,
        reason: 'a failed re-read must not lift a confirmed block');
    expect(_open, findsNothing);
    final decision = h.container.read(forceUpdateDecisionProvider).valueOrNull;
    expect(decision?.required, isTrue);
  });

  group('RB-4b controls', () {
    testWidgets('first launch, installed version unreadable → app opens '
        '(fail open)', (tester) async {
      final h = _Harness()..reader.fails = true;
      addTearDown(h.container.dispose);
      await tester.pumpWidget(h.app);
      h.firestore.controllers.single.add(_snap(_required));
      await h.settle(tester);
      expect(_open, findsOneWidget);
      expect(_blocked, findsNothing);
    });

    testWidgets('block, re-read fails, then a fresh released config → app '
        'opens', (tester) async {
      final h = _Harness();
      addTearDown(h.container.dispose);
      await h.confirmBlock(tester);
      h.reader.fails = true;
      await h.resume(tester);
      h.firestore.controllers.last.add(_snap(_released));
      await h.settle(tester);
      expect(_open, findsOneWidget);
    });

    testWidgets('block, then a verified build at the floor → app opens',
        (tester) async {
      final h = _Harness();
      addTearDown(h.container.dispose);
      await h.confirmBlock(tester);
      h.reader.build = 100; // the store update was installed
      await h.resume(tester);
      h.firestore.controllers.last.add(_snap(_required));
      await h.settle(tester);
      expect(_open, findsOneWidget);
    });

    testWidgets('block, re-read fails, then a later re-read succeeds below '
        'the floor → still blocked', (tester) async {
      final h = _Harness();
      addTearDown(h.container.dispose);
      await h.confirmBlock(tester);
      h.reader.fails = true;
      await h.resume(tester);
      h.reader.fails = false;
      await h.resume(tester);
      h.firestore.controllers.last.add(_snap(_required));
      await h.settle(tester);
      expect(_blocked, findsOneWidget);
    });
  });
}
