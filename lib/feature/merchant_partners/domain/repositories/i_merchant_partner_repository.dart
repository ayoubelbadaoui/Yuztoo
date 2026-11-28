import '../entities/merchant_partner.dart';

abstract class IMerchantPartnerRepository {
  Stream<List<MerchantPartner>> getMerchantPartners(String merchantId);

  /// One-shot read of [merchantId]'s partner rows (document-id order, no
  /// added_at sort). Read failures throw, as the stream does.
  Future<List<MerchantPartner>> listMerchantPartners(String merchantId);

  Future<void> addPartner({
    required String merchantId,
    required String partnerMerchantId,
    required String partnerName,
    String? partnerLogoUrl,
    String? partnerCity,
    String? partnerMerchantType,
  });

  Future<void> removePartner({
    required String merchantId,
    required String partnerId,
  });
}
