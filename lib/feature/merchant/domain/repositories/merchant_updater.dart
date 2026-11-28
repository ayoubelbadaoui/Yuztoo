import '../../../../core/domain/core/result.dart';
import '../../../../core/domain/entities/french_commune.dart';
import '../entities/loyalty_program_config.dart';
import '../entities/merchant.dart';
import '../entities/merchant_storefront_link.dart';
import '../entities/mobility_accessibility.dart';

/// Capability: partial update of a merchant document (null = keep).
///
/// Used by update-only clients (UpdateStorefront, service settings, loyalty
/// program, storefront links). [MerchantRepository] implements it.
abstract interface class MerchantUpdater {
  /// Update merchant storefront fields.
  ///
  /// Updates display_name, description, categories, logo_url, phone, address,
  /// website_url, banner_url, and hours in Firestore.
  ///
  /// [merchantId] - ID of the merchant to update
  /// [displayName] - Display name for storefront (optional)
  /// [description] - Business description (optional)
  /// [categories] - List of categories (optional)
  /// [logoUrl] - Logo URL from Firebase Storage (optional)
  /// [phone] - Business phone (optional)
  /// [address] - Business address (optional)
  /// [websiteUrl] - Website URL (optional)
  /// [bannerUrl] - Banner image URL from Firebase Storage (optional)
  /// [newsImageUrls] - Actualite slider image URLs (optional)
  /// [status] - Merchant visibility status ('active' or 'inactive')
  /// [hours] - Business hours map (optional)
  /// [rappelsAutoClientValidation] - Rappels: auto-validate new clients (optional)
  /// [rappelsAutoPassageValidation] - Rappels: auto-validate passage (optional)
  /// [passageCooldownEnabled] - 1 h minimum between passages per client (default on)
  /// [loyaltyProgram] - Full loyalty questionnaire payload (optional)
  /// [clearCityField] - When true and [city] is null, removes `city` on the merchant (and syncs user doc).
  ///
  /// Returns Result<Merchant> on success, Result with failure on error
  Future<Result<Merchant>> updateMerchant({
    required String merchantId,
    String? displayName,
    String? description,
    List<String>? categories,
    String? logoUrl,
    String? phone,
    String? email,
    String? address,
    String? city,
    FrenchCommune? commune,
    String? websiteUrl,
    String? bannerUrl,
    List<String>? newsImageUrls,
    String? status,
    Map<String, dynamic>? hours,
    String? welcomeGiftDescription,
    bool? rappelsAutoClientValidation,
    bool? rappelsAutoPassageValidation,
    bool? passageCooldownEnabled,
    LoyaltyProgramConfig? loyaltyProgram,
    bool? messagingEnabled,
    bool? notificationsAutoEnabled,
    bool? galerieEnabled,
    bool? loyaltyEnabledStandalone,
    String? merchantType,
    String? categoryId,
    String? subcategoryTitle,
    bool clearCityField = false,
    List<MerchantStorefrontLink>? storefrontLinks,
    MobilityAccessibility? mobilityAccessibility,
  });
}
