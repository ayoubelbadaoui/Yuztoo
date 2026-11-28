import 'package:equatable/equatable.dart';

import '../../../merchant/domain/entities/loyalty_program_config.dart';

enum ActiveValidationStatus { awaiting, completed, cancelled }

/// How the validation session was opened.
enum ActiveValidationSource { vitrine, ble }

/// Synchronous merchant-validates-client session. Lives at
/// `merchants/{merchantId}/active_validations/{clientUid}` — one doc per pair,
/// recycled on each new request (doc id = clientUid).
///
/// The merchant's app listens on the per-merchant collection and pops a smart
/// per-program form when a new 'awaiting' doc appears. The client's app
/// listens on its own doc to drive the live banner + celebration overlay.
///
/// Pure domain: the Firestore wire format lives in
/// `infrastructure/active_validation_firestore_mapper.dart`.
class ActiveValidationRequest extends Equatable {
  const ActiveValidationRequest({
    required this.merchantId,
    required this.clientUid,
    required this.clientDisplayName,
    required this.status,
    required this.programSnapshot,
    this.clientPhotoUrl,
    this.createdAt,
    this.openedAt,
    this.cancelReason,
    this.declaredSpendEuros,
    this.resultValidatedDelta,
    this.resultSpendDelta,
    this.completedAt,
    this.source = ActiveValidationSource.vitrine,
    this.clientBleConnectedAt,
    this.merchantBleConnectedAt,
    this.merchantDisplayName,
  });

  final String merchantId;
  final String clientUid;
  final String clientDisplayName;
  final String? clientPhotoUrl;
  final ActiveValidationStatus status;
  final LoyaltyProgramConfig programSnapshot;
  final DateTime? createdAt;
  final DateTime? openedAt;
  final String? cancelReason;
  final double? declaredSpendEuros;
  final int? resultValidatedDelta;
  final double? resultSpendDelta;
  final DateTime? completedAt;
  final ActiveValidationSource source;
  final DateTime? clientBleConnectedAt;
  final DateTime? merchantBleConnectedAt;
  final String? merchantDisplayName;

  bool get isBle => source == ActiveValidationSource.ble;
  bool get isMerchantBleConnected => merchantBleConnectedAt != null;

  bool get isAwaiting => status == ActiveValidationStatus.awaiting;
  bool get isCompleted => status == ActiveValidationStatus.completed;
  bool get isCancelled => status == ActiveValidationStatus.cancelled;
  bool get isOpened => openedAt != null && isAwaiting;

  /// Sessions older than 15 minutes still in 'awaiting' are treated as stale.
  bool get isExpired {
    if (!isAwaiting || createdAt == null) return false;
    return DateTime.now().difference(createdAt!) > const Duration(minutes: 15);
  }

  @override
  List<Object?> get props => <Object?>[
        merchantId,
        clientUid,
        clientDisplayName,
        clientPhotoUrl,
        status,
        programSnapshot,
        createdAt,
        openedAt,
        cancelReason,
        declaredSpendEuros,
        resultValidatedDelta,
        resultSpendDelta,
        completedAt,
        source,
        clientBleConnectedAt,
        merchantBleConnectedAt,
        merchantDisplayName,
      ];

}
