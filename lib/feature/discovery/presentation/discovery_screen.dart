import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';

import '../../client_home/application/providers.dart' as client_home_providers;
import '../../../core/shared/constants/merchant_colors.dart';
import '../../../core/shared/widgets/yuztoo_tab_header.dart';
import '../../../core/shared/widgets/yuztoo_pull_refresh.dart';
import '../application/providers.dart';
import '../domain/discovery_merchant_search.dart';
import '../../merchant/domain/entities/merchant.dart';

part 'discovery_screen.part.dart';

/// Découvrir / Recommandations – design.md layout, MerchantColors, real data from Firestore.
class DiscoveryScreen extends ConsumerStatefulWidget {
  const DiscoveryScreen({
    super.key,
    required this.onBack,
    required this.onNotifications,
    required this.onStoreSelect,
    this.isDualProfile = false,
  });

  static String get path => '/discovery';

  final VoidCallback onBack;
  final VoidCallback onNotifications;

  /// Called with merchant id when user taps a business (featured or grid).
  final ValueChanged<String> onStoreSelect;

  /// True when the user also has a merchant account.
  final bool isDualProfile;

  @override
  ConsumerState<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends ConsumerState<DiscoveryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<Map<String, dynamic>> _searchResults = [];
  bool _searchLoading = false;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    // Fresh catalog when opening Découvrir (new merchants / city updates).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _reloadCatalog();
    });
  }

  /// Re-reads every Découvrir list (on open and on « Réessayer »).
  void _reloadCatalog() {
    ref.invalidate(discoveryCityMerchantsProvider);
    ref.invalidate(discoveryAllActiveMerchantsProvider);
    ref.invalidate(discoveryArtisteMerchantsProvider);
    ref.invalidate(discoveryRecommendedMerchantsProvider);
    ref.invalidate(discoveryFollowedMerchantsProvider);
    ref.invalidate(discoveryMerchantsProvider);
  }

  /// A failed read used to render as an empty catalog (« no shop around
  /// you »). Say what happened and offer to retry.
  Widget _buildLoadError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              color: MerchantColors.gold.withValues(alpha: 0.5),
              size: 36,
            ),
            const SizedBox(height: 12),
            Text(
              'Impossible de charger les commerces',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Vérifiez votre connexion puis réessayez.',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: MerchantColors.textGrey,
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: _reloadCatalog,
              child: Text(
                'Réessayer',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: MerchantColors.gold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchQueryChanged(String v) {
    _searchDebounce?.cancel();
    setState(() => _searchQuery = v);
    if (v.trim().length >= 2) {
      setState(() => _searchLoading = true);
      _searchDebounce = Timer(
        const Duration(milliseconds: 350),
        () => _performSearch(v.trim()),
      );
    } else {
      setState(() {
        _searchResults = [];
        _searchLoading = false;
      });
    }
  }

  Future<void> _performSearch(String q) async {
    try {
      final cityMerchants =
          await ref.read(discoveryCityMerchantsProvider.future);
      // Any city: a shop outside the client's area must still be findable
      // by name. City catalogue first so its order wins on duplicates.
      final allMerchants =
          await ref.read(discoveryAllActiveMerchantsProvider.future);
      final pool = <String, Merchant>{
        for (final m in cityMerchants) m.id: m,
        for (final m in allMerchants) m.id: m,
      };
      final matches = filterDiscoverySearchMerchants(
        merchants: pool.values.toList(),
        query: q,
      );
      // Client's own area first, other cities after (each keeps score order).
      final localIds = {for (final m in cityMerchants) m.id};
      final ordered = [
        ...matches.where((m) => localIds.contains(m.id)),
        ...matches.where((m) => !localIds.contains(m.id)),
      ];
      final results = ordered.map(discoverySearchResultRow).toList();
      if (mounted && _searchQuery.trim() == q) {
        setState(() => _searchResults = results);
      }
    } catch (_) {
      if (mounted && _searchQuery.trim() == q) {
        setState(() => _searchResults = []);
      }
    } finally {
      if (mounted && _searchQuery.trim() == q) {
        setState(() => _searchLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final merchantsAsync = ref.watch(discoveryMerchantsProvider);
    final viewedIdsAsync = ref
        .watch(client_home_providers.viewedMerchantIdsForCurrentUserProvider);
    final followedIdsAsync = ref
        .watch(client_home_providers.followedMerchantIdsForCurrentUserProvider);
    final isSearching = _searchQuery.trim().length >= 2;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: MerchantColors.bgHeader,
        statusBarBrightness: Brightness.dark,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: MerchantColors.bgHeader,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: MerchantColors.bgMain,
        body: Column(
          children: [
            _buildHeader(context),
            // Outside the branch below on purpose: the search bar keeps its
            // element (and the keyboard focus) while the body swaps between
            // results and catalog as the user types.
            _buildSearchBar(),
            Expanded(
              child: isSearching
                  ? _buildSearchResults(
                      context,
                      followedIdsAsync.valueOrNull?.toSet() ?? const <String>{},
                    )
                  : merchantsAsync.when(
                      data: (merchants) => _buildContent(
                        context,
                        merchants,
                        viewedIdsAsync.valueOrNull ?? const <String>{},
                        followedIdsAsync.valueOrNull?.toSet() ??
                            const <String>{},
                      ),
                      loading: () => const Center(
                        child: SizedBox(
                          width: 32,
                          height: 32,
                          child: CircularProgressIndicator(
                            color: MerchantColors.gold,
                            strokeWidth: 2,
                          ),
                        ),
                      ),
                      error: (_, __) => _buildLoadError(),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
