import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/domain/entities/french_commune.dart';
import '../../../../core/utils/city_input.dart';
import 'client_gratification_config.dart';
import 'loyalty_program_config.dart';
import 'merchant_storefront_link.dart';
import '../notification_quota_policy.dart';
import 'merchant_subscription_plan.dart';
import 'mobility_accessibility.dart';

part 'merchant.freezed.dart';

/// Domain representation of a merchant business entity.
///
/// This entity is separate from user identity and represents a business
/// that can be owned by a user.
///
/// Generated with Freezed (`merchant.freezed.dart`, listed in `build.yaml`).
/// Value equality over every field (same as the former Equatable `props`).
/// `makeCollectionsUnmodifiable: false` keeps lists/maps stored as given,
/// exactly as before. `copyWith(field: null)` now clears a nullable field.
@Freezed(makeCollectionsUnmodifiable: false)
class Merchant with _$Merchant {
  const Merchant._();

  const factory Merchant({
    /// Unique identifier for the merchant document
    required String id,

    /// User ID of the merchant owner
    required String ownerUid,

    /// Business name
    required String name,

    /// Business email address
    required String email,

    /// Business phone number
    required String phone,

    /// City where the business is located
    required String city,

    /// Optional official commune metadata. [city] remains for legacy readers.
    FrenchCommune? commune,

    /// Business address (optional)
    String? address,

    /// List of business categories (optional)
    List<String>? categories,

    /// Business description (optional)
    String? description,

    /// Business hours (optional, typically a map or structured data)
    Map<String, dynamic>? hours,

    /// Merchant visibility: `active` = en ligne, `inactive` = hors ligne (défaut)
    @Default('inactive') String status,

    /// Timestamp when the merchant was created
    DateTime? createdAt,

    /// Timestamp when the merchant was last updated
    DateTime? updatedAt,

    /// Display name for storefront (optional, defaults to name if not set)
    String? displayName,

    /// Logo URL from Firebase Storage (optional)
    String? logoUrl,

    /// Website URL (optional)
    String? websiteUrl,

    /// Enseigne this store belongs to (`organizations/{id}`); null for an
    /// independent shop.
    String? organizationId,

    /// Short name distinguishing stores of one enseigne (e.g. "Belfort Centre").
    String? storeLabel,

    /// Banner image URL from Firebase Storage (optional)
    String? bannerUrl,

    /// Actualite image URLs for storefront slider (optional)
    List<String>? newsImageUrls,

    /// Loyalty program toggle (required by merchant data model).
    @Default(false) bool loyaltyEnabled,

    /// Detailed loyalty settings when present on the merchant document.
    LoyaltyProgramConfig? loyaltyProgram,

    /// Service toggle: messaging / conciergerie (default true).
    @Default(true) bool messagingEnabled,

    /// Service toggle: automatic notifications (default true).
    @Default(true) bool notificationsAutoEnabled,

    /// Service toggle: photo gallery visible on storefront (default true).
    @Default(true) bool galerieEnabled,

    /// Rappels: auto-validate new clients (default true)
    bool? rappelsAutoClientValidation,

    /// Rappels: auto-validate passage (default true)
    bool? rappelsAutoPassageValidation,

    /// When true (default), the same client cannot earn two passages within 1 h.
    bool? passageCooldownEnabled,

    /// Rappels: clients connectés ce mois (agrégat Firestore, défaut 0)
    @Default(0) int rappelsMonthlyConnectedClients,

    /// Rappels: passages validés ce mois (agrégat Firestore, défaut 0)
    @Default(0) int rappelsMonthlyValidatedPassages,

    /// Number of manual notifications sent this week.
    @Default(0) int weeklyNotifSentCount,

    /// When the weekly counter was last reset. Null = never sent.
    DateTime? weeklyNotifResetAt,

    /// Merchant type: 'b2c' (default, sells to consumers) or 'b2b' (service providers).
    @Default('b2c') String merchantType,

    /// Optional description of a welcome gift for new followers.
    String? welcomeGiftDescription,

    /// Onboarding category ID (e.g. 'food', 'beauty'). Saved at creation.
    String? categoryId,

    /// Onboarding subcategory / precise type (e.g. 'Boulangerie & Pâtisserie').
    String? subcategoryTitle,

    /// Merchant-configured client tier thresholds and visibility settings.
    /// Falls back to [ClientGratificationConfig.defaults] when null.
    ClientGratificationConfig? gratificationConfig,

    /// Server-maintained: Firestore `public_followers_count` (vitrine "Suivi").
    @Default(0) int publicFollowersCount,

    /// Custom vitrine links (reservation, menu, social, etc.).
    @Default(<MerchantStorefrontLink>[]) List<MerchantStorefrontLink> storefrontLinks,

    /// Billing tier (`subscription_plan` in Firestore). Drives Découvrir visibility.
    @Default(MerchantSubscriptionPlan.gratuit) MerchantSubscriptionPlan subscriptionPlan,

    /// Declared PMR / wheelchair accessibility of the premises.
    @Default(MobilityAccessibility.defaultValue) MobilityAccessibility mobilityAccessibility,
  }) = _Merchant;

  /// Returns the effective gratification config (never null).
  ClientGratificationConfig get effectiveGratificationConfig =>
      gratificationConfig ?? ClientGratificationConfig.defaults;

  /// Legacy seed value written by an old default; it does not describe the
  /// business and must never be surfaced to clients.
  static const String _corruptedLegacyCategory = 'Artisan Jewelry';

  /// Category label safe for client-facing display (discovery cards, fiche
  /// commerçant…). Prefers the precise onboarding subcategory, then the first
  /// stored category. Returns null when nothing displayable is stored.
  String? get displayCategory {
    final sub = subcategoryTitle?.trim() ?? '';
    if (sub.isNotEmpty && sub != _corruptedLegacyCategory) return sub;
    final first =
        (categories?.isNotEmpty ?? false) ? categories!.first.trim() : '';
    if (first.isNotEmpty && first != _corruptedLegacyCategory) return first;
    return null;
  }

  /// Whether manual notifications are capped for this merchant
  /// (see `weeklyNotificationQuotaApplies`).
  bool get hasWeeklyNotificationQuota =>
      weeklyNotificationQuotaApplies(subscriptionPlan);

  /// False only when the merchant has a quota and has used it up.
  bool get canSendNotification => canSendManualNotification(
        plan: subscriptionPlan,
        sentCount: weeklyNotifSentCount,
        resetAt: weeklyNotifResetAt,
      );

  /// Current week quota label, e.g. "2/5"; null when sends are unlimited.
  String? get weeklyQuotaLabel => manualNotificationQuotaLabel(
        plan: subscriptionPlan,
        sentCount: weeklyNotifSentCount,
        resetAt: weeklyNotifResetAt,
      );

  /// Firestore has a persisted `loyalty_program` map (E-Fidélité wizard save).
  bool get hasSavedLoyaltyProgram => loyaltyProgram != null;

  /// Saved program exists and is enabled for clients.
  bool get isLoyaltyLive =>
      hasSavedLoyaltyProgram && loyaltyProgram!.programEnabled;

  /// Résumé fidélité pour vitrine marchand et fiche client. `null` si [loyaltyEnabled] est faux.
  String? get loyaltyClientSummaryForDisplay {
    if (!loyaltyEnabled) return null;
    final config = loyaltyProgram ??
        LoyaltyProgramConfig.fallbackFromFlags(loyaltyEnabled: true);
    return config.clientSummaryText;
  }

  /// Creates a copy of the merchant with updated fields

  /// Validates that required fields are not empty.
  ///
  /// Phone is optional (onboarding « Votre adresse » step and signup, App
  /// Store 5.1.1): requiring it here left merchants without a phone unable to
  /// create their shop, with « Impossible de créer votre commerce » forever.
  bool isValid() {
    return id.isNotEmpty &&
        ownerUid.isNotEmpty &&
        name.isNotEmpty &&
        email.isNotEmpty &&
        city.isNotEmpty &&
        !CityInput.isPlaceholder(city) &&
        status.isNotEmpty;
  }
}
