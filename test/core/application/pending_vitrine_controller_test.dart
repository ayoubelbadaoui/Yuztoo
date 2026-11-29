import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/application/pending_vitrine_controller.dart';
import 'package:flutter_yuztoo/core/infrastructure/pending_vitrine_store.dart';

class _Store implements PendingVitrineStore {
  final log = <String>[];
  String? persisted;
  @override
  Future<void> save(String merchantId) async {
    log.add('save:$merchantId');
    persisted = merchantId;
  }

  @override
  Future<void> clear() async {
    log.add('clear');
    persisted = null;
  }

  @override
  Future<String?> readFresh() async => persisted;
}

void main() {
  late _Store store;
  late List<String> opened;
  late List<void Function()> frames;
  var ready = false;

  PendingVitrineController make() => PendingVitrineController(
        store: store,
        canOpenNow: () => ready,
        open: opened.add,
        onNextFrame: frames.add,
      );

  setUp(() {
    store = _Store();
    opened = [];
    frames = [];
    ready = false;
  });

  test('ready shell opens at once and persists nothing', () {
    ready = true;
    make().offer('m1');
    expect(opened, ['m1']);
    expect(store.log, isEmpty);
  });

  test('held link is persisted and retried next frame, 400 and 1200 ms', () {
    fakeAsync((async) {
      final c = make()..offer('m1');
      expect(store.log, ['save:m1']);
      expect(c.pendingMerchantId, 'm1');
      frames.single(); // next frame: still splash
      expect(opened, isEmpty);
      async.elapse(const Duration(milliseconds: 399));
      ready = true;
      expect(opened, isEmpty);
      async.elapse(const Duration(milliseconds: 1));
      expect(opened, ['m1'], reason: '400 ms retry');
      expect(store.log.last, 'clear');
      async.elapse(const Duration(seconds: 2));
      expect(opened, ['m1'], reason: 'consumed once');
    });
  });

  test('dispose turns late retries into no-ops', () {
    fakeAsync((async) {
      final c = make()..offer('m1');
      frames.single();
      c.dispose();
      ready = true;
      async.elapse(const Duration(seconds: 2));
      expect(opened, isEmpty);
    });
  });

  test('in-memory hold is not persisted; restore fills only an empty slot',
      () async {
    final c = make()..holdInMemory('m2');
    expect(store.log, isEmpty);
    store.persisted = 'm9';
    await c.restorePersisted();
    expect(c.pendingMerchantId, 'm2');
    ready = true;
    c.tryConsume();
    expect(opened, ['m2']);
    expect(store.persisted, isNull, reason: 'consuming clears the store');
    store.persisted = 'm9';
    await c.restorePersisted();
    expect(c.pendingMerchantId, 'm9');
  });
}
