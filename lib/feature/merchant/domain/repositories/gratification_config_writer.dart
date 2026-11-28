import '../../../../core/domain/core/result.dart';
import '../entities/client_gratification_config.dart';

/// Capability: save the merchant's client-tier (gratification) settings.
/// [MerchantRepository] implements it.
abstract interface class GratificationConfigWriter {
  /// Persist the merchant's client gratification configuration.
  Future<Result<void>> updateGratificationConfig({
    required String merchantId,
    required ClientGratificationConfig config,
  });
}
