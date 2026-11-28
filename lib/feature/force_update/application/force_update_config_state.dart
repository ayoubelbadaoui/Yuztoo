import 'dart:async';

import '../domain/entities/force_update_config.dart';

/// What the app knows about `app_config/force_update` right now.
sealed class ForceUpdateConfigState {
  const ForceUpdateConfigState();
}

/// A value was just read from Firestore.
final class ForceUpdateConfigFresh extends ForceUpdateConfigState {
  const ForceUpdateConfigFresh(this.config);
  final ForceUpdateConfig config;
}

/// The read is failing. [lastConfirmed] is the last config read successfully
/// in this session (null if none yet). A retry is already scheduled.
final class ForceUpdateConfigUnavailable extends ForceUpdateConfigState {
  const ForceUpdateConfigUnavailable(this.error, {this.lastConfirmed});
  final Object error;
  final ForceUpdateConfig? lastConfirmed;
}

/// Session-only memory of the last confirmed config. Survives a resume
/// refresh (the stream is re-created) but is never persisted, so a stale
/// block can never outlive the app process.
class ForceUpdateSessionMemory {
  ForceUpdateConfig? lastConfirmed;
}

/// Delay before re-subscribing after the [failures]-th consecutive failure.
Duration forceUpdateRetryDelay(int failures) {
  const steps = [5, 15, 30, 60];
  final i = (failures - 1).clamp(0, steps.length - 1);
  return Duration(seconds: steps[i]);
}

/// Turns the repository's config stream (values + errors) into explicit
/// [ForceUpdateConfigState]s, and keeps it alive:
///
/// - every value is [ForceUpdateConfigFresh] and is remembered in [memory];
/// - an error (or the listener ending) emits [ForceUpdateConfigUnavailable]
///   carrying the last confirmed config, then re-subscribes after
///   [retryDelay] — a Firestore listener is dead after an error, so without
///   this a released floor would never be observed until the next resume;
/// - cancelling the returned stream cancels the subscription and any
///   pending retry.
Stream<ForceUpdateConfigState> watchForceUpdateConfigState({
  required Stream<ForceUpdateConfig> Function() subscribe,
  required ForceUpdateSessionMemory memory,
  Duration Function(int failures) retryDelay = forceUpdateRetryDelay,
}) {
  late final StreamController<ForceUpdateConfigState> out;
  StreamSubscription<ForceUpdateConfig>? sub;
  Timer? retry;
  var failures = 0;
  var closed = false;

  late final void Function() connect;

  void lost(Object error) {
    if (closed) return;
    sub = null;
    out.add(ForceUpdateConfigUnavailable(error,
        lastConfirmed: memory.lastConfirmed));
    failures++;
    retry?.cancel();
    retry = Timer(retryDelay(failures), connect);
  }

  connect = () {
    if (closed) return;
    retry = null;
    sub = subscribe().listen(
      (config) {
        failures = 0;
        memory.lastConfirmed = config;
        out.add(ForceUpdateConfigFresh(config));
      },
      onError: (Object e, StackTrace _) => lost(e),
      onDone: () => lost(StateError('force_update listener closed')),
      cancelOnError: true,
    );
  };

  out = StreamController<ForceUpdateConfigState>(
    onListen: connect,
    onCancel: () {
      closed = true;
      retry?.cancel();
      retry = null;
      return sub?.cancel();
    },
  );
  return out.stream;
}
