import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;

/// Runs OS permission prompts one at a time.
///
/// Android and iOS reject a second permission request while one is still on
/// screen ("A request for permissions is already running"). Startup fires
/// several (notifications, Bluetooth), so every prompt goes through here.
class PermissionRequestQueue {
  PermissionRequestQueue._();

  static Future<void> _tail = Future<void>.value();

  /// How long the queue waits for one prompt before letting the next one
  /// go. A prompt that never completes (dismissed oddly, plugin stuck) used
  /// to block every later request for the rest of the session (audit A13).
  /// The caller still gets that prompt's answer if it arrives later.
  static const Duration maxWait = Duration(seconds: 90);

  static Future<T> run<T>(Future<T> Function() request) {
    final result = _tail.then((_) => request());
    final settled = result.then<void>((_) {}, onError: (_) {});
    _tail = Future.any<void>([settled, Future<void>.delayed(maxWait)]);
    return result;
  }

  /// Starts the queue afresh (tests running under a fake clock).
  @visibleForTesting
  static void resetForTest() => _tail = Future<void>.value();
}
