import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/infrastructure/firestore_field_readers.dart';

import '../../domain/entities/merchant_partner.dart';

class MerchantPartnerDto {
  const MerchantPartnerDto({
    required this.id,
    required this.merchantId,
    required this.partnerMerchantId,
    required this.partnerName,
    required this.addedAt,
    this.partnerLogoUrl,
    this.partnerCity,
    this.partnerMerchantType,
    this.isPending = false,
  });

  final String id;
  final String merchantId;
  final String partnerMerchantId;
  final String partnerName;
  final String? partnerLogoUrl;
  final String? partnerCity;
  final String? partnerMerchantType;
  final DateTime addedAt;
  final bool isPending;

  /// `partner_merchant_id` is a string id on current rows and a
  /// DocumentReference on legacy ones. Strings are trimmed; anything else
  /// (missing, number, …) decodes to '' (row kept, id unknown — discovery
  /// skips it).
  static String partnerMerchantIdFromWire(Object? raw) {
    if (raw is String) return raw.trim();
    if (raw is DocumentReference) return raw.id;
    return '';
  }

  static MerchantPartnerDto? fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
    String merchantId,
  ) {
    final data = doc.data();
    if (data == null) return null;
    final addedAtRaw = data['added_at'];
    final addedAt = addedAtRaw is Timestamp
        ? addedAtRaw.toDate()
        : DateTime.now();
    // Defensive: only accept the wire values we ship. Anything else
    // (typo, future value) becomes null so the UI treats the partner
    // as "type unknown" rather than displaying garbage in the badge.
    final rawType = fsString(data['partner_merchant_type']);
    final partnerType =
        (rawType == 'b2b' || rawType == 'b2c') ? rawType : null;
    return MerchantPartnerDto(
      id: doc.id,
      merchantId: merchantId,
      partnerMerchantId: partnerMerchantIdFromWire(data['partner_merchant_id']),
      partnerName: fsString(data['partner_name']) ?? '',
      partnerLogoUrl: fsString(data['partner_logo_url']),
      partnerCity: fsString(data['partner_city']),
      partnerMerchantType: partnerType,
      addedAt: addedAt,
      isPending: fsBool(data['is_pending']) ?? false,
    );
  }

  MerchantPartner toDomain() => MerchantPartner(
        id: id,
        merchantId: merchantId,
        partnerMerchantId: partnerMerchantId,
        partnerName: partnerName,
        partnerLogoUrl: partnerLogoUrl,
        partnerCity: partnerCity,
        partnerMerchantType: partnerMerchantType,
        addedAt: addedAt,
        isPending: isPending,
      );

  Map<String, dynamic> toFirestore() => {
        'partner_merchant_id': partnerMerchantId,
        'partner_name': partnerName,
        if (partnerLogoUrl != null) 'partner_logo_url': partnerLogoUrl,
        if (partnerCity != null) 'partner_city': partnerCity,
        if (partnerMerchantType != null)
          'partner_merchant_type': partnerMerchantType,
        'added_at': Timestamp.fromDate(addedAt),
        'is_pending': isPending,
      };
}
