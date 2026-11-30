import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/infrastructure/firestore_field_readers.dart';
import '../../../core/utils/text_search.dart';
import '../domain/merchant_search.dart';

/// [MerchantSearch] over active `merchants` (first
/// [merchantSearchCandidateCap] documents, default document-id order). Field decoding is tolerant: a wrongly typed field reads as missing
/// instead of failing the whole search.
class FirestoreMerchantSearch implements MerchantSearch {
  FirestoreMerchantSearch(this._firestore);

  final FirebaseFirestore _firestore;

  static MerchantSearchCandidate candidateFrom(
    String id,
    Map<String, dynamic> data,
  ) {
    final rawCategories = data['categories'];
    return MerchantSearchCandidate(
      id: id,
      name: fsString(data['name']),
      displayName: fsString(data['display_name']),
      city: fsString(data['city']),
      logoUrl: fsString(data['logo_url']),
      merchantType: fsString(data['merchant_type']),
      subcategoryTitle: fsString(data['subcategory_title']),
      categoryId: fsString(data['category_id']),
      categories: rawCategories is List
          ? rawCategories.whereType<String>().toList()
          : const [],
    );
  }

  @override
  Future<List<MerchantSearchHit>> search(
    String query, {
    String? merchantType,
  }) async {
    // Same early exit as before: no Firestore read for an empty query.
    if (normalizeForSearch(query).isEmpty) return const [];
    // Only stores clients can see: an « inactive » store is never shown, so
    // recommending it as a partner shows nothing (and it filled the cap).
    final snap = await _firestore
        .collection('merchants')
        .where('status', isEqualTo: 'active')
        .limit(merchantSearchCandidateCap)
        .get();
    return rankMerchantSearchCandidates(
      [for (final d in snap.docs) candidateFrom(d.id, d.data())],
      query,
      merchantType: merchantType,
    );
  }
}
