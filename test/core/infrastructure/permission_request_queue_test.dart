import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_yuztoo/core/infrastructure/permission_request_queue.dart';

void main() {
  test('runs requests one at a time, in call order', () async {
    final log = <String>[];
    final first = Completer<void>();

    final a = PermissionRequestQueue.run(() async {
      log.add('a start');
      await first.future;
      log.add('a end');
      return 'a';
    });
    final b = PermissionRequestQueue.run(() async {
      log.add('b start');
      return 'b';
    });

    await Future<void>.delayed(Duration.zero);
    expect(log, ['a start']);

    first.complete();
    expect(await a, 'a');
    expect(await b, 'b');
    expect(log, ['a start', 'a end', 'b start']);
  });

  test('a failed request does not block the next one', () async {
    final failing = PermissionRequestQueue.run<String>(
      () async => throw StateError('already running'),
    );
    final next = PermissionRequestQueue.run(() async => 'ok');

    await expectLater(failing, throwsStateError);
    expect(await next, 'ok');
  });

  // Audit A13: a prompt that never completes (OS dialog dismissed oddly,
  // plugin stuck) blocked every later permission request for the session.
  test('A13 a hung request does not block the queue forever', () {
    fakeAsync((async) {
      PermissionRequestQueue.resetForTest();
      final hung = Completer<String>();
      String? lateResult;
      PermissionRequestQueue.run(() => hung.future)
          .then((v) => lateResult = v);
      var nextStarted = false;
      PermissionRequestQueue.run(() async {
        nextStarted = true;
        return 'next';
      });

      async.elapse(const Duration(seconds: 30));
      expect(nextStarted, isFalse, reason: 'a real prompt may take a while');

      async.elapse(PermissionRequestQueue.maxWait);
      expect(nextStarted, isTrue,
          reason: 'the queue must move on after maxWait');

      // The caller of the hung request still gets its answer if it comes.
      hung.complete('granted');
      async.flushMicrotasks();
      expect(lateResult, 'granted');
    });
  });
}
