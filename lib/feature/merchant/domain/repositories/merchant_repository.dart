import '../../../../core/domain/core/result.dart';
import '../entities/merchant.dart';
import 'gratification_config_writer.dart';
import 'merchant_creator.dart';
import 'merchant_updater.dart';

export 'gratification_config_writer.dart';
export 'merchant_creator.dart';
export 'merchant_updater.dart';

/// Repository interface for merchant operations in Firestore.
///
/// This interface is in the domain layer and contains no Firebase types.
/// Implementations should be in the infrastructure layer.
///
/// Full contract. Clients that need only one capability depend on the narrow
/// interface instead ([MerchantUpdater], [MerchantCreator],
/// [GratificationConfigWriter]) so their test doubles implement only that.
abstract class MerchantRepository
    implements MerchantUpdater, MerchantCreator, GratificationConfigWriter {
  /// Get merchant by owner UID.
  ///
  /// [ownerUid] - User ID of the merchant owner
  ///
  /// Returns Result<Merchant?> - Merchant if found, null if not found
  Future<Result<Merchant?>> getMerchantByOwnerUid(String ownerUid);

  /// Every store owned by [ownerUid] (oldest first). Soft-deleted stores are
  /// excluded.
  Future<Result<List<Merchant>>> getMerchantsByOwnerUid(String ownerUid);

  /// Get merchant by document ID (for client store profile).
  ///
  /// [merchantId] - Firestore document ID of the merchant
  ///
  /// Returns Result<Merchant?> - Merchant if found, null if not found
  Future<Result<Merchant?>> getMerchantById(String merchantId);

  /// List merchants for client home / discovery (e.g. "Mon carnet").
  ///
  /// [limit] - Max number of merchants to return (default 20)
  /// [cityFilter] - Single-city convenience filter (case-insensitive). Kept
  ///   for backward compatibility with callers that only care about one city.
  /// [cityFilters] - Multi-city OR-filter (case-insensitive). When non-empty,
  ///   takes precedence over [cityFilter] and returns merchants whose city
  ///   matches ANY entry. Used by Découvrir so a client with multiple
  ///   "connected cities" sees merchants from all of them.
  /// [cityFetchCap] - When any city filter is active, scans up to this many
  ///   recently-updated documents so commerces that just set their city still
  ///   appear for matching clients.
  ///
  /// Returns Result<List<Merchant>> - List of merchants, ordered by updated_at descending
  Future<Result<List<Merchant>>> listMerchants({
    int limit = 20,
    String? cityFilter,
    List<String>? cityFilters,
    int cityFetchCap = 500,
  });

  /// List merchants by their document IDs (e.g. for followed merchants).
  ///
  /// [ids] - List of merchant document IDs
  ///
  /// Returns Result<List<Merchant>> - Merchants that exist, in the order of [ids] where possible
  Future<Result<List<Merchant>>> getMerchantsByIds(List<String> ids);

  /// Link an existing merchant to a user (recovery for edge case: merchant exists but user not linked).
  ///
  /// This method handles the edge case where a merchant document exists but the user
  /// document doesn't have the merchant_id field set. This can happen in rare scenarios
  /// like partial batch failures or data inconsistencies.
  ///
  /// [merchantId] - ID of the existing merchant
  /// [userId] - User ID to link the merchant to
  ///
  /// Returns Result<Unit> on success, Result with failure on error
  Future<Result<Unit>> linkExistingMerchantToUser({
    required String merchantId,
    required String userId,
  });
}
