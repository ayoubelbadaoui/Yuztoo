import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/infrastructure/firestore_field_readers.dart';
import '../../merchant/domain/entities/loyalty_program_config.dart';
import '../../merchant/infrastructure/loyalty_program_firestore_mapper.dart';
import '../domain/entities/active_validation_request.dart';

/// Wire format of `merchants/{merchantId}/active_validations/{clientUid}`.
///
/// Moved out of the domain entity (W05): the entity keeps session policy
/// (status, staleness, identity); field names, timestamp sentinels, defaults
/// for legacy/missing values and omitted optional keys live here. The
/// Firestore rules allowlist depends on the exact create payload keys.
abstract final class ActiveValidationFirestoreMapper {
  /// Reads a document. [merchantId] comes from the parent path and
  /// [clientUid] is the document id (one recycled doc per client).
  static ActiveValidationRequest fromMap({
    required String merchantId,
    required String clientUid,
    required Map<String, dynamic> data,
  }) {
    final snapshot = LoyaltyProgramFirestoreMapper.fromFirestoreMap(
          data['program_snapshot'],
        ) ??
        LoyaltyProgramConfig.initial();
    return ActiveValidationRequest(
      merchantId: merchantId,
      clientUid: clientUid,
      clientDisplayName: (fsString(data['client_display_name'])) ?? '',
      clientPhotoUrl: fsString(data['client_photo_url']),
      status: _statusFromWire(fsString(data['status'])),
      programSnapshot: snapshot,
      createdAt: (fsTimestamp(data['created_at']))?.toDate(),
      openedAt: (fsTimestamp(data['opened_at']))?.toDate(),
      cancelReason: fsString(data['cancel_reason']),
      declaredSpendEuros: (fsNum(data['declared_spend_euros']))?.toDouble(),
      resultValidatedDelta: (fsNum(data['result_validated_delta']))?.toInt(),
      resultSpendDelta: (fsNum(data['result_spend_delta']))?.toDouble(),
      completedAt: (fsTimestamp(data['completed_at']))?.toDate(),
      source: _sourceFromWire(fsString(data['source'])),
      clientBleConnectedAt:
          (fsTimestamp(data['client_ble_connected_at']))?.toDate(),
      merchantBleConnectedAt:
          (fsTimestamp(data['merchant_ble_connected_at']))?.toDate(),
      merchantDisplayName: (fsString(data['merchant_display_name']))?.trim(),
    );
  }

  /// Payload the client writes when creating a vitrine session.
  /// `created_at` is stamped server-side; `client_photo_url` is omitted when
  /// blank so the rule allowlist still matches.
  static Map<String, dynamic> createPayload({
    required String clientUid,
    required String clientDisplayName,
    String? clientPhotoUrl,
    required LoyaltyProgramConfig programSnapshot,
  }) {
    final map = <String, dynamic>{
      'client_uid': clientUid,
      'client_display_name': clientDisplayName,
      'status': statusToWire(ActiveValidationStatus.awaiting),
      'created_at': FieldValue.serverTimestamp(),
      'program_snapshot':
          LoyaltyProgramFirestoreMapper.toFirestoreMap(programSnapshot),
    };
    if (clientPhotoUrl != null && clientPhotoUrl.trim().isNotEmpty) {
      map['client_photo_url'] = clientPhotoUrl.trim();
    }
    return map;
  }

  /// Client BLE handshake: vitrine payload + BLE metadata. A blank merchant
  /// name is omitted.
  static Map<String, dynamic> bleCreatePayload({
    required String clientUid,
    required String clientDisplayName,
    String? clientPhotoUrl,
    required LoyaltyProgramConfig programSnapshot,
    required String merchantDisplayName,
  }) {
    final map = createPayload(
      clientUid: clientUid,
      clientDisplayName: clientDisplayName,
      clientPhotoUrl: clientPhotoUrl,
      programSnapshot: programSnapshot,
    );
    map['source'] = 'ble';
    map['client_ble_connected_at'] = FieldValue.serverTimestamp();
    final name = merchantDisplayName.trim();
    if (name.isNotEmpty) {
      map['merchant_display_name'] = name;
    }
    return map;
  }

  static String statusToWire(ActiveValidationStatus s) => switch (s) {
        ActiveValidationStatus.awaiting => 'awaiting',
        ActiveValidationStatus.completed => 'completed',
        ActiveValidationStatus.cancelled => 'cancelled',
      };

  /// Unknown / missing → awaiting (legacy default).
  static ActiveValidationStatus _statusFromWire(String? raw) => switch (raw) {
        'completed' => ActiveValidationStatus.completed,
        'cancelled' => ActiveValidationStatus.cancelled,
        _ => ActiveValidationStatus.awaiting,
      };

  /// Unknown / missing → vitrine (legacy default).
  static ActiveValidationSource _sourceFromWire(String? raw) =>
      raw == 'ble' ? ActiveValidationSource.ble : ActiveValidationSource.vitrine;
}
