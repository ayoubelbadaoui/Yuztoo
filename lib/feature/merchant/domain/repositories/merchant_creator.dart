import '../../../../core/domain/core/result.dart';
import '../entities/merchant.dart';

/// Capability: create a merchant for its owner (onboarding).
///
/// Used by CreateMerchantUseCase and CompleteMerchantOnboarding.
/// [MerchantRepository] implements it.
abstract interface class MerchantCreator {
  /// Check if a merchant already exists for the given owner UID.
  ///
  /// [ownerUid] - User ID of the merchant owner
  ///
  /// Returns Result<bool> - true if merchant exists, false otherwise
  Future<Result<bool>> merchantExists(String ownerUid);

  /// Create a merchant document and link it to the user atomically.
  ///
  /// This operation uses a Firestore batch write to ensure atomicity:
  /// - Creates merchant document in /merchants/{merchantId}
  /// - Updates user document in /users/{uid} with merchant_id field
  ///
  /// [merchant] - Merchant entity to create
  /// [userId] - User ID to link the merchant to
  ///
  /// Returns Result<Merchant> on success, Result with failure on error
  Future<Result<Merchant>> createMerchantAndLinkUser({
    required Merchant merchant,
    required String userId,
  });
}
