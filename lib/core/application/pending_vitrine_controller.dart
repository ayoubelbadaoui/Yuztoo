import 'dart:async';

import '../infrastructure/pending_vitrine_store.dart';

/// Holds one shop link until the shell can open it.
///
/// Kept in memory first (still works when the disk write fails) and
/// persisted through [PendingVitrineStore] for cold starts. Auth usually
/// still shows splash when a link arrives, so opening is retried on the next
/// frame and again at 400 / 1200 ms.
class PendingVitrineController {
  PendingVitrineController({
    required PendingVitrineStore store,
    required bool Function() canOpenNow,
    required void Function(String merchantId) open,
    required void Function(void Function() callback) onNextFrame,
  })  : _store = store,
        _canOpenNow = canOpenNow,
        _open = open,
        _onNextFrame = onNextFrame;

  static const List<Duration> retryDelays = [
    Duration(milliseconds: 400),
    Duration(milliseconds: 1200),
  ];

  final PendingVitrineStore _store;
  final bool Function() _canOpenNow;
  final void Function(String merchantId) _open;
  final void Function(void Function() callback) _onNextFrame;

  String? _pending;
  bool _disposed = false;

  String? get pendingMerchantId => _pending;

  /// A link arrived: open it now, or hold it (persisted) and retry.
  void offer(String merchantId) {
    if (_canOpenNow()) {
      _open(merchantId);
      return;
    }
    _pending = merchantId;
    unawaited(_store.save(merchantId));
    scheduleRetries();
  }

  /// Deferred install link (Play referrer / clipboard): hold and persist.
  void holdAndPersist(String merchantId) {
    _pending = merchantId;
    unawaited(_store.save(merchantId));
  }

  /// Hold for this session only (guest asked to log in from a shop).
  void holdInMemory(String merchantId) => _pending = merchantId;

  /// Cold start: restore a fresh persisted link when none is held.
  Future<void> restorePersisted() async {
    if (_pending != null) return;
    final id = await _store.readFresh();
    if (_disposed || id == null) return;
    _pending = id;
  }

  /// Opens the held link if the shell can show it now.
  void tryConsume() {
    final id = _pending;
    if (_disposed || id == null || id.isEmpty) return;
    if (!_canOpenNow()) return;
    _pending = null;
    unawaited(_store.clear());
    _open(id);
  }

  void scheduleRetries() {
    void attempt() {
      if (_disposed || _pending == null) return;
      tryConsume();
    }

    _onNextFrame(() {
      attempt();
      for (final d in retryDelays) {
        Future<void>.delayed(d, attempt);
      }
    });
  }

  /// Late timers and restores become no-ops.
  void dispose() => _disposed = true;
}
