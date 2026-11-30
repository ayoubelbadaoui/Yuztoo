import 'package:firebase_core/firebase_core.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/shared/constants/merchant_colors.dart';
import '../../../core/shared/widgets/yuztoo_pull_refresh.dart';
import '../../../core/shared/widgets/yuztoo_tab_header.dart';
import '../../auth/core/application/providers.dart' as auth_providers;
import '../../auth/core/application/state/auth_state.dart';
import '../../merchant/presentation/merchant_ble_scan_screen.dart';
import '../../loyalty/application/client_loyalty_providers.dart'
    show merchantClientLoyaltyProgressProvider;
import '../../merchant/application/providers.dart' as merchant_providers;
import '../../rappels/application/providers.dart' as rappels_providers;
import '../../rappels/presentation/widgets/alertes_section.dart';
import '../../rappels/presentation/widgets/rappels_clients_section.dart';
import '../../rappels/presentation/widgets/recent_likes_section.dart';
import '../../promotions/application/providers.dart'
    show merchantTotalPromoViewsProvider;
import '../application/providers.dart' as crm_providers;
import '../domain/entities/merchant_client_row.dart';
import 'widgets/client_item_card.dart';
import 'widgets/client_qr_box.dart';
import 'widgets/client_validation_tab.dart';

part 'client_list_screen.part.dart';

enum _Section { list, validation, apercu }

enum _ApercuPeriod {
  sevenDays,
  thirtyDays,
  all;

  String get label {
    switch (this) {
      case _ApercuPeriod.sevenDays:
        return '7 jours';
      case _ApercuPeriod.thirtyDays:
        return '30 jours';
      case _ApercuPeriod.all:
        return 'Tout';
    }
  }

  /// Returns null for "all" (no date cutoff), or a cutoff DateTime.
  DateTime? get cutoff {
    switch (this) {
      case _ApercuPeriod.sevenDays:
        return DateTime.now().subtract(const Duration(days: 7));
      case _ApercuPeriod.thirtyDays:
        return DateTime.now().subtract(const Duration(days: 30));
      case _ApercuPeriod.all:
        return null;
    }
  }
}

/// "Vos clients" screen — live Firestore CRM list.
class ClientListScreen extends ConsumerStatefulWidget {
  const ClientListScreen({
    super.key,
    required this.onBack,
    required this.onClientSelect,
    this.isDualProfile = false,
    this.onSwitchRole,
    this.onShowQr,
    this.onNavigate,
  });

  static String get path => '/merchant-clients';

  final VoidCallback onBack;
  final VoidCallback onClientSelect;
  final bool isDualProfile;
  final VoidCallback? onSwitchRole;
  final VoidCallback? onShowQr;
  final ValueChanged<String>? onNavigate;

  @override
  ConsumerState<ClientListScreen> createState() => _ClientListScreenState();
}

class _ClientListScreenState extends ConsumerState<ClientListScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchCtrl = TextEditingController();
  ClientSegment? _segmentFilter;
  String _searchQuery = '';
  _Section _section = _Section.list;
  _ApercuPeriod _apercuPeriod = _ApercuPeriod.thirtyDays;

  late AnimationController _shimmerController;
  late Animation<double> _shimmerAnim;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _shimmerAnim = Tween<double>(begin: 0.35, end: 0.85).animate(
      CurvedAnimation(parent: _shimmerController, curve: Curves.easeInOut),
    );
    _searchCtrl.addListener(() {
      if (_searchCtrl.text != _searchQuery) {
        setState(() => _searchQuery = _searchCtrl.text.trim().toLowerCase());
      }
    });
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshClients(String merchantId) async {
    ref.invalidate(crm_providers.merchantClientsProvider(merchantId));
    ref.invalidate(merchantTotalPromoViewsProvider(merchantId));
    ref.invalidate(rappels_providers.rappelsAlertsProvider(merchantId));
    ref.invalidate(rappels_providers.unseenLikeAlertsProvider(merchantId));
    ref.invalidate(merchant_providers.currentMerchantForOwnerProvider);
    await ref
        .read(crm_providers.merchantClientsProvider(merchantId).future)
        .catchError((_) => <MerchantClientRow>[]);
  }

  List<MerchantClientRow> _applyFilters(List<MerchantClientRow> all) {
    var result = all;
    if (_segmentFilter != null) {
      result = result.where((c) => c.segment == _segmentFilter).toList();
    }
    if (_searchQuery.isNotEmpty) {
      result = result
          .where((c) =>
              c.displayLabel.toLowerCase().contains(_searchQuery) ||
              (c.city?.toLowerCase().contains(_searchQuery) ?? false))
          .toList();
    }
    return result;
  }

  void clearSearch() {
    _searchCtrl.clear();
    setState(() => _searchQuery = '');
  }

  void setSegmentFilter(ClientSegment? seg) =>
      setState(() => _segmentFilter = seg);

  void setSection(_Section s) => setState(() => _section = s);

  void setApercuPeriod(_ApercuPeriod p) =>
      setState(() => _apercuPeriod = p);

  @override
  Widget build(BuildContext context) {
    final merchantAsync =
        ref.watch(merchant_providers.currentMerchantForOwnerProvider);
    final merchantId = merchantAsync.valueOrNull?.id ?? '';
    // No store once loaded = the store could not be read (store-less
    // accounts never reach the merchant area): an error — pull to refresh
    // reloads the store — not « Aucun client pour l'instant ».
    final clientsAsync = merchantId.isNotEmpty
        ? ref.watch(crm_providers.merchantClientsProvider(merchantId))
        : merchantAsync.isLoading
            ? const AsyncValue<List<MerchantClientRow>>.loading()
            : AsyncValue<List<MerchantClientRow>>.error(
                StateError('store unavailable'), StackTrace.current);

    return _buildScaffold(context, clientsAsync, merchantId);
  }

  void _showClientDetail(
      BuildContext context, MerchantClientRow client, String merchantId) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) =>
          _ClientDetailSheet(client: client, merchantId: merchantId),
    );
  }
}
