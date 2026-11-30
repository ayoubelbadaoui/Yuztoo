import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/infrastructure/firebase_providers.dart';
import '../../../core/utils/city_input.dart';
import '../../auth/core/application/providers.dart' as auth_providers;
import '../../client_home/application/providers.dart'
    show followedMerchantIdsForCurrentUserProvider;
import '../../merchant/domain/entities/merchant.dart';
import '../../merchant/infrastructure/merchant_repository_provider.dart';
import '../../merchant_partners/application/providers.dart'
    as partners_providers;
import '../../profile/application/user_safety_providers.dart'
    show blockedMerchantIdsProvider;
import '../domain/city_agglomeration_expander.dart';
import '../domain/discovery_association_filter.dart';
import '../domain/discovery_proche_filter.dart';
import '../domain/discovery_recommended_partners.dart';
import '../domain/discovery_subscription_visibility.dart';

/// 'recommandes' | 'proche' | 'associations' | 'artiste'
final discoveryMerchantTypeFilterProvider =
    StateProvider<String>((ref) => 'proche');

/// Max shops returned for the connected-cities (département) catalogue.
const int _kDiscoveryCityLimit = 150;

List<Merchant> _activeOnly(List<Merchant> merchants) =>
    merchants.where((m) => m.status == 'active').toList();

List<Merchant> _discoveryCatalogMerchants(List<Merchant> merchants) =>
    filterDiscoverySubscriptionVisibility(_activeOnly(merchants));

/// City / global catalogue slice for Découvrir — expensive Firestore scan.
/// Cached separately so follow/unfollow only refreshes [discoveryMerchantsProvider].
///
/// Connected cities are expanded to their local area — the whole Territoire
/// de Belfort for a 90 city, otherwise the city's intercommunalité
/// (Héricourt, Montbéliard stay separate). See [CityAgglomerationExpander].
final discoveryCityMerchantsProvider =
    FutureProvider<List<Merchant>>((ref) async {
  final userId = ref.watch(auth_providers.currentUserIdProvider);
  final repo = ref.watch(merchantRepositoryProvider);

  List<Merchant> merchants;

  if (userId == null) {
    final result = await repo.listMerchants(limit: 50);
    // Guests too: a failed read is an error, not an empty catalog.
    merchants = result.fold((failure) => throw failure, (list) => list);
  } else {
    final connectedCities = await ref.watch(
      auth_providers.connectedCitiesProvider(userId).future,
    );
    final cities = <String>{
      ...connectedCities
          .map((c) => c.trim())
          .where((c) => c.isNotEmpty && !CityInput.isPlaceholder(c)),
    };

    if (cities.isEmpty) {
      final merchantResult = await repo.getMerchantById(userId);
      final merchantCity =
          merchantResult.fold((_) => null, (m) => m?.city.trim());
      if (merchantCity != null &&
          merchantCity.isNotEmpty &&
          !CityInput.isPlaceholder(merchantCity)) {
        cities.add(merchantCity);
      }
    }

    if (cities.isEmpty) {
      final result = await repo.listMerchants(limit: 50);
      // A failed read is an error (Découvrir shows « Réessayer »), not
      // « no shop around you ».
      merchants = result.fold((failure) => throw failure, (list) => list);
    } else {
      final knownMetadata = await ref.watch(
        auth_providers.connectedCitiesMetadataProvider(userId).future,
      );
      final catalog = ref.watch(cityCatalogRepositoryProvider);
      final expander = CityAgglomerationExpander(catalog: catalog);
      final area = await expander.expandArea(
        cities,
        knownMetadata: knownMetadata,
      );
      final expanded = area.names;

      // Active shops, newest first, whose city is one of the expanded
      // communes — filtered by Firestore (`city_keys`), so only matching shops
      // are read. No distance rule: Belfort, Héricourt and Montbéliard stay
      // separate areas.
      final result = await repo.listMerchants(
        limit: _kDiscoveryCityLimit,
        cityFilters: expanded,
      );
      // Same-name commune in another département (Héricourt 62 for a
      // Héricourt 70 client): drop it when both sides say so.
      merchants = result
          .fold<List<Merchant>>((failure) => throw failure, (list) => list)
          .where((m) => area.allowsShop(city: m.city, commune: m.commune))
          .toList();
    }
  }

  return _discoveryCatalogMerchants(merchants);
});

/// Every visible active merchant, any city — the Découvrir **search** pool.
///
/// Browsing stays local (connected cities + département), but typing a shop
/// name must find it wherever it is (Belfort client → Montbéliard shop), as
/// search did before it was narrowed to the city catalogue.
final discoveryAllActiveMerchantsProvider =
    FutureProvider<List<Merchant>>((ref) async {
  final repo = ref.watch(merchantRepositoryProvider);
  final result = await repo.listMerchants(limit: 500, cityFetchCap: 500);
  final merchants = result.fold((failure) => <Merchant>[], (list) => list);
  return _discoveryCatalogMerchants(merchants);
});

/// National artiste catalogue — no city filter (all active artistes France).
final discoveryArtisteMerchantsProvider =
    FutureProvider<List<Merchant>>((ref) async {
  final all = await ref.watch(discoveryAllActiveMerchantsProvider.future);
  return filterArtisteMerchants(all);
});

/// Merchants the current user follows (for Découvrir empty states / previews).
/// Includes inactive merchants so a followed vitrine still appears after follow.
final discoveryFollowedMerchantsProvider =
    FutureProvider<List<Merchant>>((ref) async {
  final userId = ref.watch(auth_providers.currentUserIdProvider);
  if (userId == null) return [];

  final followedIds =
      await ref.watch(followedMerchantIdsForCurrentUserProvider.future);
  final ids = followedIds.where((id) => id != userId).toList();
  if (ids.isEmpty) return [];

  final repo = ref.watch(merchantRepositoryProvider);
  final result = await repo.getMerchantsByIds(ids);
  return result.fold((_) => <Merchant>[], (list) => list);
});

/// Partner-based recommendations: merchants listed as accepted partners by
/// businesses the client follows (`merchants/{id}/partners`).
///
/// Shows the **recommended** business (e.g. Imigo), never merchants the client
/// already follows (e.g. Lkhobz). No city filter — partners may be in any city.
final discoveryRecommendedMerchantsProvider =
    FutureProvider<List<Merchant>>((ref) async {
  final userId = ref.watch(auth_providers.currentUserIdProvider);
  if (userId == null) return [];

  final followedIds =
      await ref.watch(followedMerchantIdsForCurrentUserProvider.future);
  if (followedIds.isEmpty) return [];

  final followedSet = followedIds.toSet();
  final blockedIds =
      ref.watch(blockedMerchantIdsProvider).valueOrNull ?? const <String>{};

  final repo = ref.watch(merchantRepositoryProvider);
  final partnerRepo = ref.watch(partners_providers.merchantPartnerRepositoryProvider);
  final partnerSnapshots = <String, DiscoveryPartnerSnapshot>{};

  await Future.wait(followedIds.map((merchantId) async {
    // Ids are decoded at the adapter (string or legacy DocumentReference).
    final rows = await partnerRepo.listMerchantPartners(merchantId);
    for (final row in rows) {
      if (row.isPending) continue;
      final pid = row.partnerMerchantId;
      if (pid.isEmpty) continue;
      if (!shouldIncludeInDiscoveryRecommendations(
        partnerMerchantId: pid,
        currentUserId: userId,
        followedMerchantIds: followedSet,
        blockedMerchantIds: blockedIds,
      )) {
        continue;
      }
      partnerSnapshots.putIfAbsent(
        pid,
        () => DiscoveryPartnerSnapshot(
          partnerMerchantId: pid,
          partnerName: row.partnerName.trim(),
          partnerLogoUrl: row.partnerLogoUrl,
          partnerCity: row.partnerCity,
        ),
      );
    }
  }));

  if (partnerSnapshots.isEmpty) return [];

  final orderedIds = partnerSnapshots.keys.toList();
  final result = await repo.getMerchantsByIds(orderedIds);
  final loaded = result.fold((_) => <Merchant>[], (list) => list);
  final byId = {for (final m in loaded) m.id: m};

  final merchants = <Merchant>[];
  for (final id in orderedIds) {
    final full = byId[id];
    if (full != null) {
      merchants.add(full);
    } else {
      final snap = partnerSnapshots[id]!;
      if (snap.partnerName.isNotEmpty) {
        merchants.add(merchantFromPartnerSnapshot(snap));
      }
    }
  }
  return _discoveryCatalogMerchants(merchants);
});

/// Merchants list for Découvrir.
/// 'artiste' → all active artistes (any city).
/// 'proche' → same-city active, excluding followed + own.
/// 'recommandes' → partner businesses of followed merchants.
/// 'associations' → all associations in the user's city catalogue.
final discoveryMerchantsProvider = FutureProvider<List<Merchant>>((ref) async {
  final userId = ref.watch(auth_providers.currentUserIdProvider);
  final typeFilter = ref.watch(discoveryMerchantTypeFilterProvider);

  if (typeFilter == 'recommandes') {
    return ref.watch(discoveryRecommendedMerchantsProvider.future);
  }

  if (typeFilter == 'artiste') {
    return ref.watch(discoveryArtisteMerchantsProvider.future);
  }

  final cityMerchants = await ref.watch(discoveryCityMerchantsProvider.future);

  if (typeFilter == 'associations') {
    return filterAssociationMerchants(cityMerchants);
  }

  final followedIds = userId == null
      ? const <String>[]
      : await ref.watch(followedMerchantIdsForCurrentUserProvider.future);

  return filterProcheDeMoiMerchants(
    cityMerchants: cityMerchants,
    followedMerchantIds: followedIds.toSet(),
    currentUserId: userId,
  );
});

void _invalidateDiscoveryCatalog(
  void Function(ProviderOrFamily provider) invalidate,
) {
  invalidate(discoveryCityMerchantsProvider);
  invalidate(discoveryAllActiveMerchantsProvider);
  invalidate(discoveryArtisteMerchantsProvider);
  invalidate(discoveryRecommendedMerchantsProvider);
  invalidate(discoveryFollowedMerchantsProvider);
  invalidate(discoveryMerchantsProvider);
}

/// Refreshes Découvrir catalog providers (call after merchant city / vitrine save).
void invalidateDiscoveryCatalog(Ref ref) =>
    _invalidateDiscoveryCatalog(ref.invalidate);

/// Same as [invalidateDiscoveryCatalog] for [WidgetRef] (Consumer widgets).
void invalidateDiscoveryCatalogWidget(WidgetRef ref) =>
    _invalidateDiscoveryCatalog(ref.invalidate);
