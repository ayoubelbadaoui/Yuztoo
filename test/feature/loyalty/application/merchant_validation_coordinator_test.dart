import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/feature/loyalty/application/merchant_validation_coordinator.dart';
import 'package:flutter_yuztoo/feature/loyalty/domain/entities/active_validation_request.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/loyalty_program_config.dart';
import 'package:flutter_yuztoo/feature/merchant/domain/entities/merchant.dart';

Merchant _merchant({bool automatic = false}) => Merchant(
      id: 'm1',
      ownerUid: 'owner-1',
      name: 'Café Test',
      email: 'cafe@test.app',
      phone: '+33600000000',
      city: 'Paris',
      status: 'active',
      loyaltyEnabled: true,
      loyaltyProgram: const LoyaltyProgramConfig(programEnabled: true),
      rappelsAutoPassageValidation: automatic,
    );

ActiveValidationRequest _session(
  String clientUid, {
  DateTime? createdAt,
  ActiveValidationSource source = ActiveValidationSource.vitrine,
  ActiveValidationStatus status = ActiveValidationStatus.awaiting,
  String merchantId = 'm1',
}) =>
    ActiveValidationRequest(
      merchantId: merchantId,
      clientUid: clientUid,
      clientDisplayName: clientUid,
      status: status,
      programSnapshot: const LoyaltyProgramConfig(programEnabled: true),
      createdAt:
          createdAt ?? DateTime.now().subtract(const Duration(minutes: 1)),
      source: source,
    );

class _World {
  _World({bool automatic = false}) : merchant = _merchant(automatic: automatic);

  Merchant merchant;
  bool active = true;
  bool merchantShell = true;
  bool hasMerchant = true;
  final presented = <String>[];
  final confirmed = <String>[];
  final sheets = <Completer<void>>[];
  List<ActiveValidationRequest> queue = [];
  final sessions = <String, ActiveValidationRequest?>{};
  int sessionReads = 0;
  int communityTabs = 0;
  int listens = 0;
  int refreshes = 0;
  int switches = 0;

  late final MerchantValidationCoordinator c = MerchantValidationCoordinator(
    shell: MerchantValidationShell(
      isActive: () => active,
      signedIn: () => true,
      inMerchantShell: () => merchantShell,
      hasMerchantAccount: () async => hasMerchant,
      switchToMerchantShell: () async {
        switches++;
        merchantShell = true;
      },
      ensureListening: () => listens++,
      showCommunityTab: () => communityTabs++,
      present: (r) {
        presented.add('${r.session.clientUid}@${r.session.createdAt}');
        final done = Completer<void>();
        sheets.add(done);
        return done.future;
      },
    ),
    readMerchant: () async => merchant,
    cachedMerchant: () => merchant,
    readClientSession: (merchantId, clientUid) async {
      sessionReads++;
      return sessions[clientUid];
    },
    readProgress: (_, __) async => throw StateError('no progress doc'),
    confirm: (m, s) async {
      confirmed.add(s.clientUid);
      return true;
    },
    refreshQueue: () => refreshes++,
    currentQueue: () => queue,
  )..start();

  Future<void> closeSheet() async {
    sheets.removeAt(0).complete();
    await pumpEventQueue();
  }
}

void main() {
  test('duplicate push + queue arrival for the same session: one sheet',
      () async {
    final w = _World();
    final s = _session('c1');
    w.sessions['c1'] = s;
    w.queue = [s];
    w.c.passageRequested(clientUid: 'c1', merchantId: 'm1');
    w.c.onQueue(w.queue); // queue snapshot lands while the push is handled
    await pumpEventQueue();
    w.c.onQueue(w.queue);
    await pumpEventQueue();
    expect(w.presented, hasLength(1));
  });

  test(
      'recycled client doc (new createdAt) is a new request; the same one '
      'is not shown twice', () async {
    final w = _World();
    final t1 = DateTime.now().subtract(const Duration(minutes: 5));
    final t2 = DateTime.now().subtract(const Duration(minutes: 1));
    w.queue = [_session('c1', createdAt: t1)];
    w.c.onQueue(w.queue);
    await pumpEventQueue();
    await w.closeSheet();
    w.c.onQueue(w.queue);
    await pumpEventQueue();
    expect(w.presented, hasLength(1));
    w.queue = [_session('c1', createdAt: t2)];
    w.c.onQueue(w.queue);
    await pumpEventQueue();
    expect(w.presented, hasLength(2));
    expect(
        MerchantValidationCoordinator.sessionKey(_session('c1', createdAt: t1)),
        'm1__c1__${t1.millisecondsSinceEpoch}');
  });

  test('one sheet at a time; the next queued session opens on close', () async {
    final w = _World();
    w.queue = [_session('c1'), _session('c2')];
    w.c.onQueue(w.queue);
    await pumpEventQueue();
    w.c.onQueue(w.queue); // snapshot while the first sheet is open
    await pumpEventQueue();
    expect(w.presented.map((p) => p.split('@').first), ['c1']);
    await w.closeSheet();
    expect(w.presented.map((p) => p.split('@').first), ['c1', 'c2']);
  });

  test('BLE, expired and finished sessions never pop a sheet', () async {
    final w = _World();
    w.c.onQueue([
      _session('b', source: ActiveValidationSource.ble),
      _session('old',
          createdAt: DateTime.now().subtract(const Duration(minutes: 20))),
      _session('done', status: ActiveValidationStatus.completed),
    ]);
    await pumpEventQueue();
    expect(w.presented, isEmpty);
  });

  test('automatic mode confirms without a sheet and refreshes the queue',
      () async {
    final w = _World(automatic: true);
    w.c.onQueue([_session('c1')]);
    await pumpEventQueue();
    expect(w.confirmed, ['c1']);
    expect(w.refreshes, 1);
    expect(w.presented, isEmpty);
  });

  test('role loss while a sheet is open: closing it does not re-run the queue',
      () async {
    final w = _World();
    w.queue = [_session('c1'), _session('c2')];
    w.c.onQueue(w.queue);
    await pumpEventQueue();
    w.c.stop(); // switched to the client shell / signed out
    w.merchantShell = false;
    await w.closeSheet();
    expect(w.presented, hasLength(1));
  });

  test(
      'push for a client shell user with a merchant account switches role, '
      'shows « Vos clients » and polls the session until it appears', () {
    fakeAsync((async) {
      final w = _World()..merchantShell = false;
      w.c.passageRequested(clientUid: 'c1', merchantId: 'm1');
      async.flushMicrotasks();
      expect(w.switches, 1);
      expect(w.listens, 1);
      async.elapse(const Duration(milliseconds: 800)); // 3 reads so far
      w.sessions['c1'] = _session('c1');
      async.elapse(const Duration(milliseconds: 400));
      expect(w.sessionReads, 4);
      expect(w.communityTabs, 1);
      expect(w.presented, hasLength(1));
    });
  });

  test('push for another merchant, or without a merchant account, is dropped',
      () async {
    final w = _World()..sessions['c1'] = _session('c1');
    w.c.passageRequested(clientUid: 'c1', merchantId: 'other');
    await pumpEventQueue();
    expect(w.sessionReads, 0);
    final x = _World()
      ..merchantShell = false
      ..hasMerchant = false;
    x.c.passageRequested(clientUid: 'c1');
    await pumpEventQueue();
    expect(x.switches, 0);
    // Dropped, not kept for the queue: a later snapshot is the normal path.
    x.merchantShell = true;
    x.c.onQueue([_session('c1')]);
    await pumpEventQueue();
    expect(x.presented, hasLength(1));
  });

  test('BLE detection sheet only in automatic mode', () {
    expect(MerchantValidationCoordinator.presentsBleDetection(null), isFalse);
    expect(MerchantValidationCoordinator.presentsBleDetection(_merchant()),
        isFalse);
    expect(
        MerchantValidationCoordinator.presentsBleDetection(
            _merchant(automatic: true)),
        isTrue);
  });
}
