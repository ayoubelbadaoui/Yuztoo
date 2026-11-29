import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/repositories/privacy_repository.dart';
import 'providers.dart' show privacyRepositoryProvider;

/// What the privacy screen knows about the analytics consent of one user.
sealed class AnalyticsConsentState {
  const AnalyticsConsentState();
}

final class ConsentLoading extends AnalyticsConsentState {
  const ConsentLoading();
}

/// The read failed (offline, permission denied…). The value is **unknown**:
/// it must not be shown as "off" nor be toggled.
final class ConsentUnavailable extends AnalyticsConsentState {
  const ConsentUnavailable(this.error);
  final Object error;
}

/// [confirmed] is the last value known to be persisted; [pending] is an
/// optimistic value whose save is in flight.
final class ConsentReady extends AnalyticsConsentState {
  const ConsentReady({
    required this.confirmed,
    this.pending,
    this.lastSaveFailed = false,
  });

  final bool confirmed;
  final bool? pending;
  final bool lastSaveFailed;

  bool get value => pending ?? confirmed;
  bool get saving => pending != null;
}

/// One controller per user id: a save finishing after an account switch
/// only touches the previous user's (disposed) controller.
class AnalyticsConsentController
    extends AutoDisposeFamilyNotifier<AnalyticsConsentState, String> {
  int _latestSave = 0;
  int _latestConfirmed = 0;
  bool _disposed = false;

  PrivacyRepository get _repo => ref.read(privacyRepositoryProvider);

  @override
  AnalyticsConsentState build(String uid) {
    ref.onDispose(() => _disposed = true);
    // Start after build returns: a synchronous failure (the repository
    // cannot even be created) would otherwise be emitted during build and
    // then overwritten by the returned ConsentLoading — an endless spinner
    // instead of « Réessayer » (W11 review of W07-D1c).
    Future<void>.microtask(_load);
    return const ConsentLoading();
  }

  void _emit(AnalyticsConsentState next) {
    if (!_disposed) state = next;
  }

  Future<void> _load() async {
    try {
      final value = await _repo.readAnalyticsConsent(arg);
      _emit(ConsentReady(confirmed: value));
    } catch (e) {
      _emit(ConsentUnavailable(e));
    }
  }

  /// Re-reads after [ConsentUnavailable].
  Future<void> retry() async {
    _emit(const ConsentLoading());
    await _load();
  }

  /// Optimistic save. Ignored while the value is unknown. On failure the
  /// switch returns to the last **confirmed** value — only the newest save
  /// decides the outcome when saves overlap.
  Future<void> setConsent(bool value) async {
    final current = state;
    if (current is! ConsentReady) return;
    final seq = ++_latestSave;
    _emit(ConsentReady(confirmed: current.confirmed, pending: value));
    try {
      await _repo.saveAnalyticsConsent(arg, value: value);
      final now = state;
      if (now is! ConsentReady) return;
      final confirmed = seq > _latestConfirmed ? value : now.confirmed;
      if (seq > _latestConfirmed) _latestConfirmed = seq;
      _emit(ConsentReady(
        confirmed: confirmed,
        pending: seq == _latestSave ? null : now.pending,
      ));
    } catch (_) {
      final now = state;
      if (now is! ConsentReady || seq != _latestSave) return;
      _emit(ConsentReady(confirmed: now.confirmed, lastSaveFailed: true));
    }
  }
}

final analyticsConsentControllerProvider = NotifierProvider.autoDispose
    .family<AnalyticsConsentController, AnalyticsConsentState, String>(
  AnalyticsConsentController.new,
);
