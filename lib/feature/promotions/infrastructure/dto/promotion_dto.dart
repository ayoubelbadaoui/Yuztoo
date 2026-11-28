import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/infrastructure/firestore_field_readers.dart';

import '../../domain/entities/promotion.dart';

/// DTO for Promotion in Firestore.
/// Path: merchants/{merchantId}/promotions/{promoId}
class PromotionDto {
  const PromotionDto({
    required this.id,
    required this.merchantId,
    required this.title,
    required this.subtitle,
    required this.dateFrom,
    required this.dateTo,
    required this.clientType,
    required this.isOnline,
    this.imageUrl,
    this.viewCount = 0,
    this.targetSegments = const [],
    this.diffusionZone,
    this.targetScope,
    this.targetZoneLabel,
    this.estimatedReach = 0,
  });

  final String id;
  final String merchantId;
  final String title;
  final String subtitle;
  final DateTime dateFrom;
  final DateTime dateTo;
  final String clientType;
  final bool isOnline;
  final String? imageUrl;
  final int viewCount;
  final List<String> targetSegments;
  final String? diffusionZone;
  final String? targetScope;
  final String? targetZoneLabel;
  final int estimatedReach;

  /// Every persisted field of [p]. Single mapping used by create and update
  /// so no field is silently dropped (e.g. `target_scope`) or reset
  /// (e.g. `estimated_reach` → 0). [Promotion.imagePath] is local-only and
  /// [Promotion.viewCount] is server-incremented: neither is written.
  factory PromotionDto.fromDomain(Promotion p) => PromotionDto(
        id: p.id,
        merchantId: p.merchantId,
        title: p.title,
        subtitle: p.subtitle,
        dateFrom: p.dateFrom,
        dateTo: p.dateTo,
        clientType: p.selectedClientType.value,
        isOnline: p.isOnline,
        imageUrl: p.imageUrl,
        viewCount: p.viewCount,
        targetSegments: p.targetSegments,
        diffusionZone: p.diffusionZone?.value,
        targetScope: p.targetScope,
        targetZoneLabel: p.targetZoneLabel,
        estimatedReach: p.estimatedReach,
      );

  static PromotionDto? fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
    String merchantId,
  ) {
    final data = doc.data();
    if (data == null) return null;

    DateTime parseDate(dynamic v) {
      if (v == null) return DateTime.now();
      if (v is Timestamp) return v.toDate();
      if (v is DateTime) return v;
      return DateTime.now();
    }

    List<String> parseSegments(dynamic v) {
      if (v == null) return const [];
      if (v is! List) return const [];
      return v.whereType<String>().toList();
    }

    return PromotionDto(
      id: doc.id,
      merchantId: merchantId,
      title: fsString(data['title']) ?? '',
      subtitle: fsString(data['subtitle']) ?? '',
      dateFrom: parseDate(data['date_from']),
      dateTo: parseDate(data['date_to']),
      clientType: fsString(data['client_type']) ?? 'gratuit',
      isOnline: data['is_online'] == true,
      imageUrl: fsString(data['image_url']),
      viewCount: fsNum(data['view_count'])?.toInt() ?? 0,
      targetSegments: parseSegments(data['target_segments']),
      diffusionZone: fsString(data['diffusion_zone']),
      targetScope: fsString(data['target_scope']),
      targetZoneLabel: fsString(data['target_zone_label']),
      estimatedReach: fsNum(data['estimated_reach'])?.toInt() ?? 0,
    );
  }

  Promotion toDomain() => Promotion(
        id: id,
        merchantId: merchantId,
        title: title,
        subtitle: subtitle,
        dateFrom: dateFrom,
        dateTo: dateTo,
        selectedClientType: ClientTypeX.fromString(clientType),
        isOnline: isOnline,
        imageUrl: imageUrl,
        viewCount: viewCount,
        targetSegments: targetSegments,
        diffusionZone: PromotionZoneX.fromString(diffusionZone),
        targetScope: targetScope,
        targetZoneLabel: targetZoneLabel,
        estimatedReach: estimatedReach,
      );

  Map<String, dynamic> toFirestore() => {
        'title': title,
        'subtitle': subtitle,
        'date_from': Timestamp.fromDate(dateFrom),
        'date_to': Timestamp.fromDate(dateTo),
        'client_type': clientType,
        'is_online': isOnline,
        if (imageUrl != null) 'image_url': imageUrl,
        'target_segments': targetSegments,
        if (diffusionZone != null) 'diffusion_zone': diffusionZone,
        if (targetScope != null) 'target_scope': targetScope,
        if (targetZoneLabel != null) 'target_zone_label': targetZoneLabel,
        'estimated_reach': estimatedReach,
      };
}
