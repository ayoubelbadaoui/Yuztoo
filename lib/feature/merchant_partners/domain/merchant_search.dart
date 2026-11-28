import '../../../core/utils/text_search.dart';
import '../../discovery/domain/discovery_merchant_search.dart';

/// A merchant document reduced to what partner / association search needs.
/// Built by the adapter from raw Firestore data; null = field missing.
class MerchantSearchCandidate {
  const MerchantSearchCandidate({
    required this.id,
    this.name,
    this.displayName,
    this.city,
    this.logoUrl,
    this.merchantType,
    this.subcategoryTitle,
    this.categoryId,
    this.categories = const [],
  });

  final String id;
  final String? name;
  final String? displayName;
  final String? city;
  final String? logoUrl;

  /// Raw `merchant_type` (anything; normalized in [MerchantSearchHit]).
  final String? merchantType;
  final String? subcategoryTitle;
  final String? categoryId;

  /// String entries of `categories` (untrimmed, as stored).
  final List<String> categories;
}

/// One search result shown by the partner-invite and association screens.
class MerchantSearchHit {
  const MerchantSearchHit({
    required this.id,
    required this.name,
    required this.city,
    required this.merchantType,
    required this.category,
    this.logoUrl,
  });

  final String id;

  /// Stored `name` ('' when missing) — not `display_name`.
  final String name;
  final String city;
  final String? logoUrl;

  /// 'b2b' or 'b2c' (unknown values → 'b2c').
  final String merchantType;

  /// Subcategory title, else first non-blank category, else raw category id.
  final String category;
}

/// Search contract used by the merchant-partners and associations screens.
abstract interface class MerchantSearch {
  /// Approximate, accent-insensitive search on name and commerce type over
  /// the first [candidateCap] merchants; at most [resultLimit] hits.
  /// [merchantType] ('b2b' / 'b2c') filters **before** the limit.
  Future<List<MerchantSearchHit>> search(
    String query, {
    String? merchantType,
  });
}

/// Same candidate window as before the typed contract (W06).
const int merchantSearchCandidateCap = 200;
const int merchantSearchResultLimit = 20;

/// Pure ranking (formerly inline in `searchMerchantsProvider`): best
/// [fuzzyMatchScore] over the discovery labels, score > 0 kept, sorted by
/// score then lower-cased name, type filter, then [limit].
List<MerchantSearchHit> rankMerchantSearchCandidates(
  Iterable<MerchantSearchCandidate> candidates,
  String query, {
  String? merchantType,
  int limit = merchantSearchResultLimit,
}) {
  if (normalizeForSearch(query).isEmpty) return const [];
  final scored = <({MerchantSearchHit hit, double score})>[];
  for (final c in candidates) {
    final labels = discoverySearchLabelsForFields(
      displayName: c.displayName,
      name: c.name,
      subcategoryTitle: c.subcategoryTitle,
      categoryId: c.categoryId,
      categories: c.categories,
    );
    final score = labels.fold<double>(0, (best, label) {
      final s = fuzzyMatchScore(query: query, candidate: label);
      return s > best ? s : best;
    });
    if (score <= 0) continue;
    final subcategory = c.subcategoryTitle ?? '';
    final categories = c.categories
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final rawType = c.merchantType;
    scored.add((
      hit: MerchantSearchHit(
        id: c.id,
        name: c.name ?? '',
        city: c.city ?? '',
        logoUrl: c.logoUrl,
        merchantType: (rawType == 'b2b' || rawType == 'b2c') ? rawType! : 'b2c',
        category: subcategory.isNotEmpty
            ? subcategory
            : (categories.isNotEmpty ? categories.first : (c.categoryId ?? '')),
      ),
      score: score,
    ));
  }
  scored.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    return a.hit.name.toLowerCase().compareTo(b.hit.name.toLowerCase());
  });
  final hits = scored.map((e) => e.hit);
  return (merchantType == null
          ? hits
          : hits.where((h) => h.merchantType == merchantType))
      .take(limit)
      .toList();
}
