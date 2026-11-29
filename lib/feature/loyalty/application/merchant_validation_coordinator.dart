// Merchant passage validation: which live request to show, when, and when
// to confirm it automatically.
//
// Owns the queue / session decisions (pending push, handled sessions, one
// sheet at a time, auto-confirm). The shell presents the sheet and owns the
// queue subscription, role switching and lifecycles; no BuildContext here.
import 'dart:async';

import '../../merchant/domain/entities/merchant.dart';
import '../domain/entities/active_validation_request.dart';
import '../domain/entities/client_merchant_loyalty_progress.dart';
import '../domain/loyalty_passage_program_policy.dart';

/// Show the validation sheet for [session] of [merchant].
final class ValidationSheetRequest {
  const ValidationSheetRequest({required this.merchant, required this.session});
  final Merchant merchant;
  final ActiveValidationRequest session;
}

/// Shell operations the coordinator needs.
class MerchantValidationShell {
  const MerchantValidationShell({
    required this.isActive,
    required this.signedIn,
    required this.inMerchantShell,
    required this.hasMerchantAccount,
    required this.switchToMerchantShell,
    required this.ensureListening,
    required this.showCommunityTab,
    required this.present,
  });

  /// The shell is still mounted.
  final bool Function() isActive;
  final bool Function() signedIn;
  final bool Function() inMerchantShell;
  final Future<bool> Function() hasMerchantAccount;
  final Future<void> Function() switchToMerchantShell;

  /// Start the live queue subscription when it is not running.
  final void Function() ensureListening;
  final void Function() showCommunityTab;

  /// Completes when the sheet is closed.
  final Future<void> Function(ValidationSheetRequest request) present;
}

class MerchantValidationCoordinator {
  MerchantValidationCoordinator({
    required this.shell,
    required this.readMerchant,
    required this.cachedMerchant,
    required this.readClientSession,
    required this.readProgress,
    required this.confirm,
    required this.refreshQueue,
    required this.currentQueue,
  });

  final MerchantValidationShell shell;

  /// The signed-in owner's merchant (waits for the load).
  final Future<Merchant?> Function() readMerchant;

  /// Same, without waiting (null while loading).
  final Merchant? Function() cachedMerchant;
  final Future<ActiveValidationRequest?> Function(
      String merchantId, String clientUid) readClientSession;
  final Future<ClientMerchantLoyaltyProgress?> Function(
      String merchantId, String clientUid) readProgress;

  /// True when the passage was recorded.
  final Future<bool> Function(Merchant merchant, ActiveValidationRequest s)
      confirm;
  final void Function() refreshQueue;
  final List<ActiveValidationRequest>? Function() currentQueue;

  static const sessionReadAttempts = 8;
  static const sessionReadInterval = Duration(milliseconds: 400);

  /// One request per (merchant, client, createdAt): a recycled client doc
  /// (new createdAt) is a new request.
  static String sessionKey(ActiveValidationRequest session) =>
      '${session.merchantId}__${session.clientUid}__'
      '${session.createdAt?.millisecondsSinceEpoch ?? 0}';

  /// BLE detections get a confirmation sheet only in automatic mode.
  static bool presentsBleDetection(Merchant? merchant) =>
      merchant != null && isAutomaticPassageAllowedForMerchant(merchant);

  final _handled = <String>{};
  bool _sheetOpen = false;
  bool _listening = false;
  String? _pendingClientUid;
  String? _pendingMerchantId;
  bool _pushInFlight = false;

  bool get sheetOpen => _sheetOpen;

  /// The live queue subscription started.
  void start() => _listening = true;

  /// Role loss / sign-out: forget handled sessions; a sheet closing later
  /// does not re-run the queue.
  void stop() {
    _listening = false;
    _handled.clear();
    _sheetOpen = false;
  }

  /// Manual passage request push (background, killed app or foreground).
  void passageRequested({required String clientUid, String? merchantId}) {
    if (clientUid.isEmpty) return;
    _pendingClientUid = clientUid;
    _pendingMerchantId = merchantId;
    unawaited(consumePendingPush());
  }

  void _clearPending() {
    _pendingClientUid = null;
    _pendingMerchantId = null;
  }

  /// Opens the sheet for the pending push: switches to the merchant shell
  /// when needed and reads the session directly when the queue lags.
  Future<void> consumePendingPush() async {
    if (_pushInFlight) return;
    final clientUid = _pendingClientUid;
    if (clientUid == null || clientUid.isEmpty) return;

    _pushInFlight = true;
    try {
      if (!shell.isActive() || !shell.signedIn()) return;

      if (!shell.inMerchantShell()) {
        var hasMerchant = false;
        try {
          hasMerchant = await shell.hasMerchantAccount();
        } catch (_) {}
        if (!hasMerchant) {
          _clearPending();
          return;
        }
        await shell.switchToMerchantShell();
        if (!shell.isActive() || !shell.inMerchantShell()) return;
      }

      shell.ensureListening();

      final merchant = await readMerchant();
      if (!shell.isActive() || merchant == null) return;

      final pushMerchantId = _pendingMerchantId;
      if (pushMerchantId != null &&
          pushMerchantId.isNotEmpty &&
          merchant.id != pushMerchantId) {
        _clearPending();
        return;
      }

      if (_sheetOpen) return;

      ActiveValidationRequest? session;
      for (var attempt = 0; attempt < sessionReadAttempts; attempt++) {
        session = await readClientSession(merchant.id, clientUid);
        if (session != null && session.isAwaiting && !session.isExpired) {
          break;
        }
        session = null;
        if (attempt < sessionReadAttempts - 1) {
          await Future<void>.delayed(sessionReadInterval);
        }
        if (!shell.isActive()) return;
      }

      if (session == null || !session.isAwaiting || session.isExpired) return;
      if (session.isBle) {
        _clearPending();
        return;
      }

      _clearPending();

      if (await _isAutoConfirmed(merchant, session)) return;
      if (!shell.isActive()) return;

      final key = sessionKey(session);
      if (_handled.contains(key)) return;
      _handled.add(key);

      shell.showCommunityTab();
      await _open(session);
    } finally {
      _pushInFlight = false;
    }
  }

  /// New queue snapshot: the pushed client first, then the oldest new
  /// awaiting request; one sheet at a time, the next on close.
  void onQueue(List<ActiveValidationRequest> queue) {
    if (!shell.isActive()) return;

    final pendingUid = _pendingClientUid;
    if (pendingUid != null && !_sheetOpen) {
      for (final session in queue) {
        if (session.clientUid != pendingUid) continue;
        if (!session.isAwaiting || session.isExpired || session.isBle) continue;
        _clearPending();
        final key = sessionKey(session);
        if (_handled.contains(key)) return;
        _handled.add(key);
        unawaited(_open(session));
        return;
      }
    }

    if (_sheetOpen) return;
    for (final session in queue) {
      if (!session.isAwaiting || session.isExpired) continue;
      // BLE sessions require explicit merchant proximity confirmation
      // (detection sheet or « Valider un passage »), not a shell popup.
      if (session.isBle) continue;
      final key = sessionKey(session);
      if (_handled.contains(key)) continue;
      _handled.add(key);
      final merchant = cachedMerchant();
      if (merchant != null &&
          merchant.id == session.merchantId &&
          isAutomaticPassageAllowedForMerchant(merchant)) {
        unawaited(_autoConfirmOrOpen(session, merchant, key));
        continue;
      }
      unawaited(_open(session));
      break; // Open one at a time; the next is picked up on close.
    }
  }

  Future<bool> _isAutoConfirmed(
    Merchant merchant,
    ActiveValidationRequest session,
  ) async {
    ClientMerchantLoyaltyProgress? progress;
    try {
      progress = await readProgress(merchant.id, session.clientUid);
    } catch (_) {}
    return isPassageSessionAutoConfirmed(
      merchant: merchant,
      session: session,
      clientProgress: progress,
    );
  }

  /// Automatic mode: confirm at once when nothing has to be entered (the
  /// backend races us on the same transaction guard — only one wins).
  /// Amount-based programmes still need the merchant's form.
  Future<void> _autoConfirmOrOpen(
    ActiveValidationRequest session,
    Merchant merchant,
    String key,
  ) async {
    if (!await _isAutoConfirmed(merchant, session)) {
      if (!shell.isActive()) return;
      if (_sheetOpen) {
        // Picked up again when the open sheet closes and the queue re-runs.
        _handled.remove(key);
        return;
      }
      await _open(session);
      return;
    }
    if (await confirm(merchant, session)) refreshQueue();
  }

  Future<void> _open(ActiveValidationRequest session) async {
    final merchant = await readMerchant();
    if (!shell.isActive() ||
        merchant == null ||
        merchant.id != session.merchantId) {
      return;
    }
    _sheetOpen = true;
    await shell.present(
      ValidationSheetRequest(merchant: merchant, session: session),
    );
    if (!shell.isActive()) return;
    _sheetOpen = false;
    if (!_listening) return; // stopped while the sheet was open
    // Re-process the queue in case another request landed while the sheet
    // was open — the provider always holds the current state.
    final next = currentQueue();
    if (next != null) onQueue(next);
  }
}
