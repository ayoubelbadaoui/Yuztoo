import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/infrastructure/firebase_providers.dart';
import '../domain/entities/merchant_partner.dart';
import '../domain/merchant_search.dart';
import '../domain/repositories/i_merchant_partner_repository.dart';
import '../infrastructure/firestore_merchant_search.dart';
import '../infrastructure/merchant_partner_repository_impl.dart';

export '../domain/merchant_search.dart' show MerchantSearch, MerchantSearchHit;

final merchantPartnerRepositoryProvider =
    Provider<IMerchantPartnerRepository>((ref) {
  return FirestoreMerchantPartnerRepository(ref.watch(firebaseFirestoreProvider));
});

/// Live stream of partners for [merchantId].
final merchantPartnersProvider =
    StreamProvider.autoDispose.family<List<MerchantPartner>, String>(
  (ref, merchantId) {
    if (merchantId.isEmpty) return Stream.value([]);
    final repo = ref.watch(merchantPartnerRepositoryProvider);
    return repo.getMerchantPartners(merchantId);
  },
);

/// Partner / association merchant search (typed; Firestore adapter injected
/// via [firebaseFirestoreProvider] instead of the global singleton).
final merchantSearchProvider = Provider<MerchantSearch>((ref) {
  return FirestoreMerchantSearch(ref.watch(firebaseFirestoreProvider));
});
