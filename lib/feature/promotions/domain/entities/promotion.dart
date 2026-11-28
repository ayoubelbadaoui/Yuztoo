import 'package:freezed_annotation/freezed_annotation.dart';

part 'promotion.freezed.dart';

/// Client type / offer tier for a promotion.
enum ClientType { gratuit, premium, payant }

extension ClientTypeX on ClientType {
  String get value => switch (this) {
        ClientType.gratuit => 'gratuit',
        ClientType.premium => 'premium',
        ClientType.payant => 'payant',
      };
  static ClientType fromString(String? v) {
    switch (v) {
      case 'premium':
        return ClientType.premium;
      case 'payant':
        return ClientType.payant;
      default:
        return ClientType.gratuit;
    }
  }
}

/// Geographic broadcast zone for payant promotions.
enum PromotionZone { ville, quartier, proche }

extension PromotionZoneX on PromotionZone {
  String get value => switch (this) {
        PromotionZone.ville => 'ville',
        PromotionZone.quartier => 'quartier',
        PromotionZone.proche => 'proche',
      };

  String get label => switch (this) {
        PromotionZone.ville => 'Villes',
        PromotionZone.quartier => 'Quartier',
        PromotionZone.proche => 'Proche de vous',
      };

  int get estimatedReach => switch (this) {
        PromotionZone.ville => 500,
        PromotionZone.quartier => 200,
        PromotionZone.proche => 100,
      };

  static PromotionZone? fromString(String? v) {
    switch (v) {
      case 'ville':
        return PromotionZone.ville;
      case 'quartier':
        return PromotionZone.quartier;
      case 'proche':
        return PromotionZone.proche;
      default:
        return null;
    }
  }
}

/// Promotion entity.
///
/// Generated with Freezed (`promotion.freezed.dart`, see `build.yaml`):
/// - **Identity equality is kept** (`equal: false`): no caller compares
///   promotions by value, and Riverpod/widget state relied on identity.
/// - `copyWith(field: null)` **clears** a nullable field; omitting the
///   argument keeps it. This is an in-memory clear only: the DTO omits null
///   keys, so Firestore keeps its stored value (no editor offers "remove").
/// - [targetSegments] is copied when the promotion is built, so later
///   changes to the caller's list do not leak in, and it is unmodifiable.
@Freezed(equal: false)
class Promotion with _$Promotion {
  factory Promotion({
    required String id,
    required String merchantId,
    required String title,
    required String subtitle,
    required DateTime dateFrom,
    required DateTime dateTo,
    required ClientType selectedClientType,
    required bool isOnline,
    String? imagePath,
    String? imageUrl,
    int viewCount = 0,
    List<String> targetSegments = const [],
    PromotionZone? diffusionZone,
    String? targetScope,
    String? targetZoneLabel,
    int estimatedReach = 0,
  }) =>
      Promotion._snapshot(
        id: id,
        merchantId: merchantId,
        title: title,
        subtitle: subtitle,
        dateFrom: dateFrom,
        dateTo: dateTo,
        selectedClientType: selectedClientType,
        isOnline: isOnline,
        imagePath: imagePath,
        imageUrl: imageUrl,
        viewCount: viewCount,
        targetSegments: List<String>.unmodifiable(targetSegments),
        diffusionZone: diffusionZone,
        targetScope: targetScope,
        targetZoneLabel: targetZoneLabel,
        estimatedReach: estimatedReach,
      );

  const factory Promotion._snapshot({
    required String id,
    required String merchantId,
    required String title,
    required String subtitle,
    required DateTime dateFrom,
    required DateTime dateTo,
    required ClientType selectedClientType,
    required bool isOnline,

    /// Local file path (when picked, before upload). Never persisted.
    String? imagePath,

    /// Storage URL after upload (persisted in Firestore).
    String? imageUrl,

    /// Number of times clients have viewed this promotion.
    @Default(0) int viewCount,

    /// Targeted CRM segments for premium promos (values: 'vip', 'soutien', 'habitue').
    @Default(<String>[]) List<String> targetSegments,

    /// Geographic broadcast zone for payant promos.
    PromotionZone? diffusionZone,

    /// Distribution scope: 'mes_clients' | 'yuztoo' | 'ville' | 'quartier' | 'proche'.
    String? targetScope,

    /// Human-readable zone label (e.g. "Paris 11e").
    String? targetZoneLabel,

    /// Estimated number of clients reached (0 = unknown / not computed yet).
    @Default(0) int estimatedReach,
  }) = _Promotion;
}
